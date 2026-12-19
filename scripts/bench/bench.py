# osprey: flavor=python
# [FLUTTER-BENCH] Startup time and frame rate of stock Flutter against the Osprey port on FerroUI's ProGPU host.
# Runs what `make _stock-flutter-bench` and scripts/bench/build.sh built (`make _bench` runs both of its own steps).
# Runs alternate, BENCH_RUNS per side (default 10), each window's top-left corner at BENCH_X, BENCH_Y (screen
# points) on the display BENCH_DISPLAY names. Each side's first frame is screenshotted and the Osprey shot scored
# against Flutter's with the fidelity comparer. Writes docs/benchmarks/README.md and the screenshots.

class Config:
    runs: int
    x: str
    y: str
    fonts: str
    display: str

class Run:
    startup: int
    fps: int
    builds: list[int]
    rasters: list[int]
    costs: list[int]

class Pair:
    flutter: Run
    osprey: Run

class Side:
    startups: list[int]
    fps: list[int]
    builds: list[int]
    rasters: list[int]
    costs: list[int]

class AppBench:
    app: str
    flutter: Side
    osprey: Side
    pixels: str

def envOr(name, fallback):
    match env(name):
        case Success(value=value):
            return value
        case Error:
            return fallback

def number(text):
    match parseInt(trim(text)):
        case Success(value=value):
            return value
        case Error:
            return 0

def word(items, index):
    match listGet(items, index):
        case Success(value=value):
            return value
        case Error:
            return ""

def nth(items, index):
    match listGet(items, index):
        case Success(value=value):
            return value
        case Error:
            return 0

def output(program, arguments):
    match runArgv(program, arguments, "."):
        case Success(value=handle):
            return stdoutOf(handle)
        case Error(message=message):
            print(f"{program}: {message}")
            return ""

def stdoutOf(handle):
    match runStdout(handle):
        case Success(value=text):
            checked("free", runFree(handle))
            return text
        case Error:
            return ""

def checked(what: str, result: Result[int, str]):
    match result:
        case Success:
            return ()
        case Error(message=message):
            return print(f"{what}: {message}")

def forget(result: Result[int, str]):
    match result:
        case Success:
            return ()
        case Error:
            return ()

def ignore(_pid: int, _kind: int, _data: str):
    return ()

def command(config: Config, side, app: str, report: str):
    settings = f"/usr/bin/env BENCH_OUT={report} BENCH_IDLE_MS=2500 BENCH_SECONDS=5 BENCH_X={config.x} BENCH_Y={config.y}"
    flutter = f"{settings} target/bench/flutter-{app}.app/Contents/MacOS/bench"
    osprey = f"{settings} target/bench/osprey-{app} --title bench --fonts {config.fonts}"
    return flutter if side == "flutter" else osprey

def firstFrame(report, tries):
    match readFile(report):
        case Success(value=text):
            return startsWith(text, "first ") or (tries > 0 and waited(report, tries))
        case Error:
            return tries > 0 and waited(report, tries)

def waited(report, tries):
    sleep(2)
    return firstFrame(report, satSub(tries, 1))

def screenshot(shot):
    sleep(1000)
    bounds = words(output("target/bench/window", ["bench"]))
    top = satSub(satAdd(number(word(bounds, 1)), number(word(bounds, 3))), 852)
    region = f"-R{word(bounds, 0)},{top},393,852"
    match runArgv("/usr/sbin/screencapture", ["-x", region, shot], "."):
        case Success(value=handle):
            return checked(shot, runFree(handle))
        case Error(message=message):
            return print(f"{shot}: {message}")

def runOnce(config, side, app, shot):
    report = f"{envOr('PWD', '.')}/target/bench/{side}-{app}.txt"
    forget(removeFile(report))
    launched = nowUnixMillis()
    match spawnProcess(command(config, side, app, report), ignore):
        case Success(value=handle):
            seen = firstFrame(report, 15000)
            if shot and seen:
                screenshot(f"docs/benchmarks/{app}.{side}.png")
            if awaitProcess(handle) != 0:
                print(f"{app} {side} exited with an error")
            cleanupProcess(handle)
            return parse(report, launched)
        case Error(message=message):
            print(f"{app} {side}: {message}")
            return parse(report, launched)

def parse(report, launched) -> Run:
    rows = mapList(lines(textOf(report)), words)
    first = foldList(rows, 0, lambda found, row: number(word(row, 1)) if word(row, 0) == "first" else found)
    frames = filterList(rows, lambda row: word(row, 0) == "frame")
    stamps = mapList(frames, lambda row: number(word(row, 1)))
    builds = mapList(frames, lambda row: number(word(row, 2)))
    rasters = mapList(frames, lambda row: number(word(row, 3)))
    costs = mapList(frames, lambda row: satAdd(number(word(row, 2)), number(word(row, 3))))
    count = listLength(stamps)
    span = max(satSub(nth(stamps, satSub(count, 1)), nth(stamps, 0)), 1)
    fps = intDiv(satMul(satSub(count, 1), 1000000000), span)
    return Run(startup=satSub(intDiv(first, 1000000), launched), fps=fps, builds=builds, rasters=rasters, costs=costs)

def textOf(path):
    match readFile(path):
        case Success(value=text):
            return text
        case Error:
            return ""

def pairAt(config, app, index) -> Pair:
    flutter = runOnce(config, "flutter", app, index == 0)
    osprey = runOnce(config, "osprey", app, index == 0)
    print(f"{app} run {index}: startup {flutter.startup} / {osprey.startup} ms, {flutter.fps} / {osprey.fps} fps")
    return Pair(flutter=flutter, osprey=osprey)

def side(runs: list[Run]) -> Side:
    return Side(
        startups=mapList(runs, lambda run: run.startup),
        fps=mapList(runs, lambda run: run.fps),
        builds=foldList(runs, [], lambda all, run: listConcat(all, run.builds)),
        rasters=foldList(runs, [], lambda all, run: listConcat(all, run.rasters)),
        costs=foldList(runs, [], lambda all, run: listConcat(all, run.costs)),
    )

def score(app: str):
    osprey = f"docs/benchmarks/{app}.osprey.png"
    checked("glyphs", writeFile(f"{osprey}.glyphs", ""))
    verdict = output("target/ferroui-host/release/compare", [f"docs/benchmarks/{app}.flutter.png", osprey, f"docs/benchmarks/{app}.difference.png", "2", "0", "1.5"])
    checked("glyphs", removeFile(f"{osprey}.glyphs"))
    match indexOf(verdict, ": "):
        case Success(value=at):
            return trim(drop(verdict, satAdd(at, 2)))
        case Error:
            return "not scored"

def bench(config, app) -> AppBench:
    pairs = mapList(toList(range(0, config.runs)), lambda index: pairAt(config, app, index))
    flutter = side(mapList(pairs, lambda pair: pair.flutter))
    osprey = side(mapList(pairs, lambda pair: pair.osprey))
    return AppBench(app=app, flutter=flutter, osprey=osprey, pixels=score(app))

def percentile(values, part):
    count = listLength(values)
    return nth(listSort(values), min(intDiv(satMul(count, part), 100), satSub(count, 1)))

def pad2(value: int):
    match padStart(toString(value), 2, "0"):
        case Success(value=padded):
            return padded
        case Error:
            return toString(value)

def ms(ns):
    hundredths = intDiv(ns, 10000)
    return f"{intDiv(hundredths, 100)}.{pad2(hundredths % 100)}"

def spread(values):
    return f"{ms(percentile(values, 50))} / {ms(percentile(values, 99))}"

def startupRow(result: AppBench):
    flutter = result.flutter.startups
    osprey = result.osprey.startups
    ranges = f"{percentile(flutter, 0)}–{percentile(flutter, 100)} | {percentile(osprey, 0)}–{percentile(osprey, 100)}"
    return f"| {result.app} | {percentile(flutter, 50)} | {percentile(osprey, 50)} | {ranges} |"

def frameRow(app: str, name: str, numbers: Side):
    ceiling = intDiv(1000000000, max(percentile(numbers.costs, 50), 1))
    timings = f"{spread(numbers.builds)} | {spread(numbers.rasters)} | {spread(numbers.costs)}"
    return f"| {app} | {name} | {percentile(numbers.fps, 50)} | {ceiling} | {timings} |"

def frameRows(result: AppBench):
    return f"{frameRow(result.app, 'Flutter', result.flutter)}\n{frameRow(result.app, 'Osprey', result.osprey)}"

def shots(result: AppBench):
    app = result.app
    images = f"| ![{app} Flutter]({app}.flutter.png) | ![{app} Osprey]({app}.osprey.png) | ![{app} difference]({app}.difference.png) |"
    return f"### {app}: {result.pixels}\n\n| Flutter | Osprey | Difference |\n|---|---|---|\n{images}"

def sysctl(name):
    return trim(output("/usr/sbin/sysctl", ["-n", name]))

def machine(config: Config):
    model = sysctl("hw.model")
    chip = sysctl("machdep.cpu.brand_string")
    macos = trim(output("/usr/bin/sw_vers", ["-productVersion"]))
    flutter = trim(textOf("target/bench/flutter-version.txt"))
    load = word(words(sysctl("vm.loadavg")), 2)
    osprey = trim(textOf("scripts/osprey-version"))
    return f"{model} ({chip}), macOS {macos}, {flutter}, Osprey {osprey}, on {config.display}; 5-minute load average {load} at the start"

def method(config: Config, where: str):
    return [
        "# ⏱️ Startup and frame rate: stock Flutter and the Osprey port",
        "",
        "> Osprey Flutter is not affiliated with, endorsed or sponsored by Flutter or Google.",
        "",
        f"Written by `scripts/bench/bench.py` (Python-flavor Osprey) on {where}. Other work shares the machine, so read medians and minimums. Every number is over {config.runs} runs per side, the sides alternating; the first run of each starts cold.",
        "",
        "- 🧩 **Same app, same pixels.** Stock Flutter runs the unmodified upstream Dart as a macOS release build (Impeller, Metal); Osprey compiles its port of the same file and FerroUI's ProGPU host (wgpu, Metal) draws it. Both windows are 393×852 points at 2× on the same display, and neither takes focus. Stock Flutter's `defaultTargetPlatform` is fixed to Android, its only change, so it takes the Android look the port and the fidelity references draw; Roboto is bundled.",
        "- 🚀 **Startup** is from the moment the runner starts the process to the first frame rasterized (Flutter: `waitUntilFirstFrameRasterized`; Osprey: the first frame handed to the GPU).",
        "- 🎞️ **Frames:** for 5 s every frame rebuilds, lays out and repaints the whole tree. That is what the Osprey host does for each frame; stock Flutter is made to by marking every element and render object dirty. *Build* is building, layout and painting into a display list (Flutter's UI thread; the Osprey frame); *raster* is drawing that list with the GPU. Flutter's frames are paced by vsync, so its frames/s is the refresh rate; the Osprey host draws back to back, unpaced, so its frames/s swings with the presentation queue. *Ceiling* is 1000 / frame p50, the rate the per-frame work alone allows; Flutter builds and rasters on separate threads that overlap, so its real ceiling is up to 1000 / max(build, raster).",
    ]

def page(config, where, results):
    startup = ["", "## 🚀 Startup (ms to first frame)", "", "| App | Flutter median | Osprey median | Flutter min–max | Osprey min–max |", "|---|---:|---:|---:|---:|"]
    frames = ["", "## 🎞️ Frames (whole tree every frame)", "", "| App | Side | Frames/s | Ceiling | Build p50 / p99 (ms) | Raster p50 / p99 (ms) | Frame p50 / p99 (ms) |", "|---|---|---:|---:|---:|---:|---:|"]
    pixels = ["", "## 📸 The same pixels", "", "Each side's first frame, screenshotted from its window; *difference* is the comparer's map against Flutter's frame (CIEDE2000, tolerance 2, the fidelity gate's).", ""]
    sections = [method(config, where), startup, mapList(results, startupRow), frames, mapList(results, frameRows), pixels, [join(mapList(results, shots), "\n\n")]]
    return f"{join(foldList(sections, [], listConcat), chr10())}\n"

def chr10():
    return "\n"

def main():
    match attempt(lambda: benchAll()):
        case Success(value=summary):
            print(summary)
        case Error:
            print("bench: an arithmetic fault stopped the run")

def benchAll():
    config = Config(runs=number(envOr("BENCH_RUNS", "10")), x=envOr("BENCH_X", "160"), y=envOr("BENCH_Y", "120"),
                    fonts=trim(textOf("target/bench/fonts.txt")),
                    display=envOr("BENCH_DISPLAY", "the main display"))
    where = machine(config)
    results = mapList(["demo", "cards", "buttons"], lambda app: bench(config, app))
    checked("docs/benchmarks/README.md", writeFile("docs/benchmarks/README.md", page(config, where, results)))
    return f"wrote docs/benchmarks/README.md ({where})"
