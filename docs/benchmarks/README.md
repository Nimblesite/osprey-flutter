# ⏱️ Startup and frame rate: stock Flutter and the Osprey port

> Osprey Flutter is not affiliated with, endorsed or sponsored by Flutter or Google.

Written by `scripts/bench/bench.py` (Python-flavor Osprey) on Mac16,6 (Apple M4 Max), macOS 26.7.1, Flutter 3.47.4 • channel stable • https://github.com/flutter/flutter.git, Osprey v0.46.3, on the built-in Liquid Retina XDR display (120 Hz); 5-minute load average 5.87 at the start. Other work shares the machine, so read medians and minimums. Every number is over 10 runs per side, the sides alternating; the first run of each starts cold.

- 🧩 **Same app, same pixels.** Stock Flutter runs the unmodified upstream Dart as a macOS release build (Impeller, Metal); Osprey compiles its port of the same file and FerroUI's ProGPU host (wgpu, Metal) draws it. Both windows are 393×852 points at 2× on the same display, and neither takes focus. Stock Flutter's `defaultTargetPlatform` is fixed to Android, its only change, so it takes the Android look the port and the fidelity references draw; Roboto is bundled.
- 🚀 **Startup** is from the moment the runner starts the process to the first frame rasterized (Flutter: `waitUntilFirstFrameRasterized`; Osprey: the first frame handed to the GPU).
- 🎞️ **Frames:** for 5 s every frame rebuilds, lays out and repaints the whole tree. That is what the Osprey host does for each frame; stock Flutter is made to by marking every element and render object dirty. *Build* is building, layout and painting into a display list (Flutter's UI thread; the Osprey frame); *raster* is drawing that list with the GPU. Flutter's frames are paced by vsync, so its frames/s is the refresh rate; the Osprey host draws back to back, unpaced, so its frames/s swings with the presentation queue. *Ceiling* is 1000 / frame p50, the rate the per-frame work alone allows; Flutter builds and rasters on separate threads that overlap, so its real ceiling is up to 1000 / max(build, raster).

## 🚀 Startup (ms to first frame)

| App | Flutter median | Osprey median | Flutter min–max | Osprey min–max |
|---|---:|---:|---:|---:|
| demo | 191 | 175 | 158–268 | 150–209 |
| cards | 264 | 176 | 218–397 | 154–299 |
| buttons | 211 | 171 | 157–316 | 144–248 |

## 🎞️ Frames (whole tree every frame)

| App | Side | Frames/s | Ceiling | Build p50 / p99 (ms) | Raster p50 / p99 (ms) | Frame p50 / p99 (ms) |
|---|---|---:|---:|---:|---:|---:|
| demo | Flutter | 120 | 1259 | 0.57 / 0.73 | 0.21 / 0.33 | 0.79 / 1.02 |
| demo | Osprey | 338 | 342 | 2.25 / 2.49 | 0.64 / 1.20 | 2.91 / 3.56 |
| cards | Flutter | 120 | 1886 | 0.28 / 0.41 | 0.24 / 0.35 | 0.53 / 0.75 |
| cards | Osprey | 1363 | 1632 | 0.02 / 0.07 | 0.58 / 1.82 | 0.61 / 1.86 |
| buttons | Flutter | 120 | 1061 | 0.70 / 0.92 | 0.23 / 0.35 | 0.94 / 1.24 |
| buttons | Osprey | 398 | 395 | 2.31 / 3.12 | 0.19 / 0.37 | 2.52 / 3.45 |

## 📸 The same pixels

Each side's first frame, screenshotted from its window; *difference* is the comparer's map against Flutter's frame (CIEDE2000, tolerance 2, the fidelity gate's).

### demo: 99.751% of pixels within dE 2, worst dE 23.99; 0 glyphs, ink at most 0.00 px off

| Flutter | Osprey | Difference |
|---|---|---|
| ![demo Flutter](demo.flutter.png) | ![demo Osprey](demo.osprey.png) | ![demo difference](demo.difference.png) |

### cards: 99.716% of pixels within dE 2, worst dE 21.44; 0 glyphs, ink at most 0.00 px off

| Flutter | Osprey | Difference |
|---|---|---|
| ![cards Flutter](cards.flutter.png) | ![cards Osprey](cards.osprey.png) | ![cards difference](cards.difference.png) |

### buttons: 99.813% of pixels within dE 2, worst dE 23.34; 0 glyphs, ink at most 0.00 px off

| Flutter | Osprey | Difference |
|---|---|---|
| ![buttons Flutter](buttons.flutter.png) | ![buttons Osprey](buttons.osprey.png) | ![buttons difference](buttons.difference.png) |
