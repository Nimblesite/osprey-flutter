# Osprey Flutter builds from this checkout alone, with released tools only: the compiler at scripts/osprey-version.
# App launchers are public; tooling targets start with `_`.
SHELL = bash
.DEFAULT_GOAL = _help
_COMPILER = $(shell scripts/osprey-compiler.sh)
FLUTTER_UPSTREAM ?= ../flutter-upstream
_FLUTTER_TEST_REVISION = d3dd271dd42ddc96885bbb1a085665a12dd3a290
_MACOS_EXAMPLES = counter-macos calculator-macos stopwatch-macos todo-macos
_IOS_EXAMPLES = counter-ios calculator-ios stopwatch-ios todo-ios
_MACOS_APPS = demo-macos cards-macos buttons-macos
_IOS_APPS = demo-ios cards-ios buttons-ios

.PHONY: $(_MACOS_EXAMPLES) $(_IOS_EXAMPLES) $(_MACOS_APPS) $(_IOS_APPS) _help _setup _lint _host _test _coverage _ci _fidelity _bench _clean \
	_upstream-suites _stock-flutter-fidelity _stock-flutter-adaptive _stock-flutter-bookstore _stock-flutter-bench

# ⚠️ Every target here runs Osprey, except the `_stock-flutter-*` ones at the end: those run Google's real
# Flutter SDK, quarantined in scripts/stock-flutter/, to draw the reference Osprey is compared against [STOCK-FLUTTER-QUARANTINE].

## counter-macos: Run Counter on macOS with FerroUI's ProGPU renderer.
counter-macos:
## calculator-macos: Run Calculator on macOS with FerroUI's ProGPU renderer.
calculator-macos:
## stopwatch-macos: Run Stopwatch on macOS with FerroUI's ProGPU renderer.
stopwatch-macos:
## todo-macos: Run To-Do on macOS with FerroUI's ProGPU renderer.
todo-macos:
$(_MACOS_EXAMPLES): %-macos: _setup
	OSPREY_FLUTTER_APP=src/osprey/examples/flutter_$* OSPREY_MACOS_TITLE="Flutter $* (FerroUI ProGPU)" bash scripts/desktop/flutter-macos.sh

## demo-macos: Run flutter create's counter app on macOS with FerroUI's ProGPU renderer.
demo-macos:
## cards-macos: Run Flutter's Card variants sample on macOS with FerroUI's ProGPU renderer.
cards-macos:
## buttons-macos: Run Flutter's FilledButton sample on macOS with FerroUI's ProGPU renderer.
buttons-macos:
$(_MACOS_APPS): %-macos: _setup
	OSPREY_FLUTTER_APP=scripts/fidelity/live/$* OSPREY_MACOS_TITLE="Flutter $* (FerroUI ProGPU)" bash scripts/desktop/flutter-macos.sh

## counter-ios: Run Counter on the iOS Simulator with FerroUI's ProGPU renderer.
counter-ios:
## calculator-ios: Run Calculator on the iOS Simulator with FerroUI's ProGPU renderer.
calculator-ios:
## stopwatch-ios: Run Stopwatch on the iOS Simulator with FerroUI's ProGPU renderer.
stopwatch-ios:
## todo-ios: Run To-Do on the iOS Simulator with FerroUI's ProGPU renderer.
todo-ios:
$(_IOS_EXAMPLES): %-ios: _setup
	OSPREY_FLUTTER_APP=src/osprey/examples/flutter_$* OSPREY_IOS_TITLE="Flutter $*" bash scripts/mobile/flutter-ios.sh

## demo-ios: Run flutter create's counter app on the iOS Simulator with FerroUI's ProGPU renderer.
demo-ios:
## cards-ios: Run Flutter's Card variants sample on the iOS Simulator with FerroUI's ProGPU renderer.
cards-ios:
## buttons-ios: Run Flutter's FilledButton sample on the iOS Simulator with FerroUI's ProGPU renderer.
buttons-ios:
$(_IOS_APPS): %-ios: _setup
	OSPREY_FLUTTER_APP=scripts/fidelity/live/$* OSPREY_IOS_TITLE="Flutter $*" bash scripts/mobile/flutter-ios.sh

## _help: List the targets.
_help:
	@grep -hE '^## ' Makefile | sed 's/^## //'

## _setup: Fetch the released compiler. Needs git-lfs, python3, node and uv.
_setup:
	git -c core.hooksPath=/dev/null lfs pull
	$(_COMPILER) --version

## _lint: Vendored upstream files, links, shell, Python, workflows and duplication.
_lint: _setup
	scripts/lint.sh

## _host: Fetch pinned FerroUI, lint the Rust ProGPU host with clippy, and run its unit tests.
_host:
	scripts/ferroui.sh >/dev/null
	(cd src/toolchain/hosts/ferroui && cargo clippy --release --all-targets -- -D warnings && cargo test --release --lib)

## _test: Suites under GC (with coverage) and ARC and project checks, against scripts/known-failures.txt. ONLY="go_router" narrows it.
_test: _setup
	python3 scripts/test.py --compiler $(_COMPILER) $(if $(ONLY),--only $(ONLY),--coverage-dir target/coverage)

## _coverage: Gate merged line coverage recorded by `_test` against scripts/coverage-thresholds.json.
_coverage:
	python3 scripts/coverage.py

## _ci: Run lint, FerroUI host checks, the Osprey test matrix with coverage, and the coverage ratchet gate locally.
_ci: _lint _host _test _coverage

## _fidelity: Draw each fixture with Osprey+FerroUI ProGPU and score it against _stock-flutter-fidelity's frames (CIEDE2000).
_fidelity: _setup
	scripts/fidelity/run.sh

## _bench: Time startup and frames of the Osprey ports against _stock-flutter-bench's builds (docs/benchmarks); BENCH_X, BENCH_Y place the windows.
_bench: _setup
	bash scripts/bench/build.sh
	"$(_COMPILER)" scripts/bench/bench.py --run

## _clean: Delete everything the build writes.
_clean:
	rm -rf target

## _upstream-suites: Compile an unmodified Flutter suite with its relative helpers against the pinned Flutter (SUITE=material/divider_test.dart).
_upstream-suites: _setup
	bash scripts/tests/flutter-upstream-suites.sh "$(_COMPILER)" "$(SUITE)" "$(FLUTTER_UPSTREAM)" "$(_FLUTTER_TEST_REVISION)"

## _stock-flutter-fidelity: ⚠️ STOCK FLUTTER SDK, NOT OSPREY: draw the reference frames _fidelity scores against.
_stock-flutter-fidelity:
	bash scripts/stock-flutter/fidelity.sh

## _stock-flutter-adaptive: ⚠️ STOCK FLUTTER SDK, NOT OSPREY: Bookstore's adaptive widget suites, the reference.
_stock-flutter-adaptive:
	bash scripts/stock-flutter/adaptive.sh "$(FLUTTER_UPSTREAM)" "$(_FLUTTER_TEST_REVISION)"

## _stock-flutter-bookstore: ⚠️ STOCK FLUTTER SDK, NOT OSPREY: Bookstore's tests, the reference. DEVICE=<id> for the journey.
_stock-flutter-bookstore:
	bash scripts/stock-flutter/bookstore.sh "$(DEVICE)"

## _stock-flutter-bench: ⚠️ STOCK FLUTTER SDK, NOT OSPREY: build the reference apps _bench times.
_stock-flutter-bench:
	bash scripts/stock-flutter/bench.sh
