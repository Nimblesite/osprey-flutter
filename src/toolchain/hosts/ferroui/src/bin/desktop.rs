//! [FLUTTER-RENDERER-HOST] Native macOS `FerroUI` `ProGPU` windowed host for Dart-flavor Flutter apps.
//! Uses `FerroUI.Native` for `AppKit` windowing and `FerroUI.ProGPU.Rust` (Metal via wgpu 31, zero Skia).
//! `--title <title> --fonts <folder>`; `OSPREY_MACOS_SMOKE_TAPS=<n>` taps the FAB n times, reports and exits.

#[cfg(not(target_os = "macos"))]
fn main() -> std::process::ExitCode {
    use std::io::Write;
    drop(writeln!(std::io::stderr().lock(), "desktop host only runs on macOS"));
    std::process::ExitCode::FAILURE
}

#[cfg(target_os = "macos")]
#[path = "../display.rs"]
pub mod display;

#[cfg(target_os = "macos")]
#[path = "../bench.rs"]
pub mod bench;

#[cfg(target_os = "macos")]
fn main() -> std::process::ExitCode {
    macos::run()
}

/// The `AppKit` window, its paint and input, and the smoke run.
#[cfg(target_os = "macos")]
pub mod macos {
    #![expect(unsafe_code, reason = "starts the linked Osprey app through its C ABI")]

    use super::bench;
    use super::display::{capture_frame, log, osprey_main, report, Frame, APP_STAMP};
    use ferroui_base::input::raw::{RawPointerEventArgs, RawPointerEventType};
    use ferroui_base::input::{FocusManager, IInputRoot, InputElement};
    use ferroui_base::platform::{
        IPlatformGraphics, IPlatformRenderInterface, IPlatformRenderInterfaceContext, IRenderTarget,
        RenderTargetSceneInfo,
    };
    use ferroui_base::rendering::composition::CompositionTransparencyLevel;
    use ferroui_base::threading::{CancellationToken, Dispatcher, DispatcherPriority, DispatcherTimer};
    use ferroui_base::{FerroLocator, LocatorExtensions, Matrix, PixelPoint, PixelSize, Point, Ref, Size};
    use ferroui_controls::platform::{IWindowImpl, IWindowingPlatform};
    use ferroui_controls::WindowResizeReason;
    use ferroui_native::{FerroNativePlatform, FerroNativePlatformOptions, FerroNativeRenderingMode};
    use std::cell::{Cell, RefCell};
    use std::path::PathBuf;
    use std::process::ExitCode;
    use std::rc::Rc;
    use std::sync::Arc;
    use std::time::{Duration, Instant};

    /// The window's input root: one element, no focus.
    struct InputRoot {
        /// The only element.
        root: Ref<InputElement>,
        /// The element under the pointer.
        pointer_over: RefCell<Option<Ref<InputElement>>>,
        /// The element whose cursor shows.
        cursor: RefCell<Option<Ref<InputElement>>>,
    }

    impl IInputRoot for InputRoot {
        fn focus_manager(&self) -> Option<Rc<FocusManager>> { None }
        fn pointer_over_element(&self) -> Option<Ref<InputElement>> { self.pointer_over.borrow().clone() }
        fn set_pointer_over_element(&self, value: Option<Ref<InputElement>>) { drop(self.pointer_over.replace(value)); }
        fn cursor_element(&self) -> Option<Ref<InputElement>> { self.cursor.borrow().clone() }
        fn set_cursor_element(&self, value: Option<Ref<InputElement>>) { drop(self.cursor.replace(value)); }
        fn root_element(&self) -> Ref<InputElement> { self.root.clone() }
        fn focus_root(&self) -> Ref<InputElement> { self.root.clone() }
        fn pointer_over_invalidated(&self) {}
    }

    /// The window and what each paint needs.
    struct HostState {
        /// The `AppKit` window.
        window: Rc<dyn IWindowImpl>,
        /// `ProGPU`'s context for the window's surfaces.
        backend: Rc<dyn IPlatformRenderInterfaceContext>,
        /// The window's render target, made on the first paint.
        render_target: RefCell<Option<Rc<dyn IRenderTarget>>>,
        /// The Material font folder passed on the command line.
        font_dir: Option<PathBuf>,
        /// The last frame Osprey drew.
        last_good: RefCell<Frame>,
        /// The tap the next frame handles.
        pending_tap: Cell<Option<Point>>,
        /// How many frames were presented.
        paints: Cell<u32>,
    }

    impl HostState {
        /// Runs one Osprey frame and presents it.
        fn paint(&self) {
            let (size, scale) = (self.window.client_size(), self.window.render_scaling());
            let pixels = PixelSize::from_size(size, scale);
            if pixels.width <= 0 || pixels.height <= 0 { return; }
            let started = Instant::now();
            match capture_frame(size.width, size.height, self.pending_tap.take(), self.font_dir.as_deref()) {
                Ok(frame) => *self.last_good.borrow_mut() = frame,
                Err(reason) => log(&format!("refused frame (keeping last good): {reason}")),
            }
            let built = started.elapsed();
            self.present(pixels, scale);
            bench::frame(built, started.elapsed().saturating_sub(built));
        }

        /// Replays the last good frame into the window's surface and presents it.
        fn present(&self, pixels: PixelSize, scale: f64) {
            let target = Rc::clone(
                self.render_target
                    .borrow_mut()
                    .get_or_insert_with(|| self.backend.create_render_target(&self.window.surfaces())),
            );
            let info = RenderTargetSceneInfo::new(pixels, scale, CompositionTransparencyLevel::None);
            let (mut ctx, _) = target.create_drawing_context(&info);
            ctx.set_transform(Matrix::create_scale(scale, scale));
            self.last_good.borrow().replay(&mut *ctx);
            ctx.dispose();
            self.paints.set(self.paints.get().saturating_add(1));
        }

        /// Runs a frame that handles a tap at `point`.
        fn tap(&self, point: Point) {
            self.pending_tap.set(Some(point));
            self.paint();
        }
    }

    /// The window title and font folder from `--title` and `--fonts`.
    fn parse_args(args: &[String]) -> (String, Option<PathBuf>) {
        let mut parsed = ("Osprey Flutter (FerroUI ProGPU)".to_owned(), None);
        for pair in args.get(1..).unwrap_or_default().as_chunks::<2>().0 {
            match pair {
                [flag, title] if flag == "--title" => parsed.0.clone_from(title),
                [flag, fonts] if flag == "--fonts" => parsed.1 = Some(PathBuf::from(fonts)),
                _ => {}
            }
        }
        parsed
    }

    /// Smoke step `step` of `taps`: reports the texts, then taps the FAB, or at the end checks the texts changed.
    fn smoke_step(state: &HostState, step: u32, taps: u32, initial: &RefCell<Vec<String>>, ok: &Cell<bool>) {
        let current = state.last_good.borrow().texts();
        report(&format!("smoke step {step} ({} paints, app {APP_STAMP}): {current:?}", state.paints.get()));
        if step == 0 {
            initial.borrow_mut().clone_from(&current);
        }
        if step < taps {
            let center = state.last_good.borrow().fab_center();
            if let Some(pt) = center {
                state.tap(pt);
            }
        } else {
            ok.set(*initial.borrow() != current && state.paints.get() > 0);
            state.window.dispose();
        }
    }

    /// Schedules the smoke run's steps, 250 ms apart.
    fn wire_smoke(state: &Rc<HostState>, taps: u32, ok: &Rc<Cell<bool>>) {
        let initial = Rc::new(RefCell::new(Vec::new()));
        for step in 0..=taps {
            let (st, init, done) = (Rc::clone(state), Rc::clone(&initial), Rc::clone(ok));
            let delay = Duration::from_millis(u64::from(step).saturating_mul(250).saturating_add(350));
            let run = move || smoke_step(&st, step, taps, &init, &done);
            drop(DispatcherTimer::run_once(run, delay, DispatcherPriority::NORMAL).detach());
        }
    }

    /// Starts `FerroUI.Native` and `ProGPU`, and opens the window's state.
    fn open(title: &str, font_dir: Option<PathBuf>) -> Rc<HostState> {
        let options = FerroNativePlatformOptions {
            rendering_mode: vec![FerroNativeRenderingMode::Metal, FerroNativeRenderingMode::Software],
            ..FerroNativePlatformOptions::default()
        };
        bench::keep_focus();
        FerroNativePlatform::initialize(options).setup_application_name_with(Some(title));
        ferroui_progpu_rust::initialize();
        ferroui_progpu_rust::initialize_text_shaping();
        let locator = FerroLocator::current();
        let gfx = locator.get_service::<Arc<dyn IPlatformGraphics>>().map(|g| g.create_context());
        let render = locator.get_required_service::<dyn IPlatformRenderInterface>();
        Rc::new(HostState {
            window: locator.get_required_service::<dyn IWindowingPlatform>().create_window(),
            backend: render.create_backend_context(gfx),
            render_target: RefCell::new(None),
            font_dir,
            last_good: RefCell::new(Frame::default()),
            pending_tap: Cell::new(None),
            paints: Cell::new(0),
        })
    }

    /// Paints on request, taps on a left-button release, and ends the loop when the window closes.
    fn wire_window(state: &Rc<HostState>, cancel: &CancellationToken) {
        let window = &state.window;
        let root = InputElement::new();
        window.set_input_root(Rc::new(InputRoot { root, pointer_over: RefCell::new(None), cursor: RefCell::new(None) }));
        let on_paint = Rc::downgrade(state);
        window.set_paint(Some(Rc::new(move |_| on_paint.upgrade().iter().for_each(|st| st.paint()))));
        let on_input = Rc::downgrade(state);
        window.set_input(Some(Rc::new(move |e| {
            if let (Some(st), Some(ptr)) = (on_input.upgrade(), e.downcast_ref::<RawPointerEventArgs>())
                && ptr.type_() == RawPointerEventType::LeftButtonUp
            {
                st.tap(ptr.position());
            }
        })));
        let (on_closed, stop) = (Rc::downgrade(state), cancel.clone());
        window.set_closed(Some(Rc::new(move || {
            if let Some(target) = on_closed.upgrade().and_then(|st| st.render_target.borrow_mut().take()) {
                target.dispose();
            }
            stop.cancel();
        })));
    }

    /// Runs the app in a phone-sized window until it closes.
    pub fn run() -> ExitCode {
        // SAFETY: called once on the single host UI thread before any frame export.
        if unsafe { osprey_main() } != 0 {
            log("osprey_main returned non-zero");
            return ExitCode::FAILURE;
        }
        let (title, font_dir) = parse_args(&std::env::args().collect::<Vec<_>>());
        let (state, cancel) = (open(&title, font_dir), CancellationToken::new());
        wire_window(&state, &cancel);
        state.window.set_title(Some(&title));
        state.window.resize(Size::new(393.0, 852.0), WindowResizeReason::Application);
        let (painter, closer) = (Rc::clone(&state), Rc::clone(&state));
        bench::start(Rc::new(move || painter.paint()), Rc::new(move || closer.window.dispose()));
        state.window.move_(bench::position().unwrap_or_else(|| PixelPoint::new(160, 120)));
        state.window.show(!bench::active(), false);
        let smoke_ok = Rc::new(Cell::new(true));
        if let Some(taps) = std::env::var("OSPREY_MACOS_SMOKE_TAPS").ok().and_then(|v| v.parse::<u32>().ok()) {
            smoke_ok.set(false);
            wire_smoke(&state, taps, &smoke_ok);
        }
        Dispatcher::ui_thread().main_loop(&cancel);
        if smoke_ok.get() { ExitCode::SUCCESS } else { ExitCode::FAILURE }
    }
}
