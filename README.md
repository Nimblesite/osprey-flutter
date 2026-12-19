<p align="center">
  <a href="https://www.ospreylang.dev/"><img src="https://github.com/Nimblesite/osprey/raw/main/src/toolchain/website/src/assets/images/logo.png" alt="Osprey logo" height="96"></a>
  &nbsp;&nbsp;&nbsp;
  <a href="https://flutter.dev/"><picture><source media="(prefers-color-scheme: dark)" srcset="https://docs.flutter.dev/logo_dark.png"><img src="https://docs.flutter.dev/logo.png" alt="Flutter logo" height="96"></picture></a>
</p>

<p align="center">
  <img src="docs/assets/readme-hero.svg" alt="Osprey Flutter: Flutter's framework in Osprey's Dart flavor, compiled natively and checked by Flutter's own tests" width="100%">
</p>

<p align="center">
  <a href="https://www.ospreylang.dev/docs/flavors/"><b>Osprey flavors</b></a> ·
  <a href="docs/specs/flutter.md">Spec</a> ·
  <a href="docs/plans/flutter.md">Plan</a> ·
  <a href="scripts/known-failures.txt">Known failures</a> ·
  <a href="https://github.com/Nimblesite/osprey">Osprey language</a>
  <br><sub><i>An independent project by Nimblesite, not affiliated with or endorsed by Google or the Flutter project.</i></sub>
</p>

<h2>What this is</h2>

<p><b>Flutter apps, compiled by Osprey.</b> Osprey reads Dart 3 as one of its <a href="https://www.ospreylang.dev/docs/flavors/">flavors</a>. This repository ports Flutter's framework layers to that flavor and runs Flutter code with no Dart VM and no Flutter engine: <code>foundation</code>, <code>gestures</code>, <code>painting</code>, <code>rendering</code>, <code>widgets</code> and <code>material</code>. Frames are drawn by <a href="https://github.com/wieslawsoltes/FerroUI">FerroUI</a>'s ProGPU renderer and scored against stock Flutter's: <code>make _fidelity</code> passes a fixture when at least 99.5% of its pixels are within ΔE 2 and the ink of every glyph is within half a logical pixel (<a href="docs/specs/flutter.md">[FLUTTER-RENDERER]</a>). This is early work: the port covers a foundational subset, and <a href="scripts/known-failures.txt">every check that still fails</a> is listed with the issue that tracks it.</p>

<table>
  <tr>
    <td width="33%" valign="top"><b>🧩 Flutter's own API</b><br>Widget names, constructors and signatures follow Flutter. Where the language cannot match yet, the plan says why.</td>
    <td width="33%" valign="top"><b>✅ Upstream tests</b><br>Unmodified Flutter suites and Bookstore's own test, under both of Osprey's memory managers.</td>
    <td width="33%" valign="top"><b>📜 Upstream bytes kept</b><br>Vendored files are verified against their pinned upstream source, with every licence.</td>
  </tr>
</table>

<h2>What lives here</h2>

<table>
  <tr><th>Path</th><th>What it is</th></tr>
  <tr><td><a href="src/osprey/packages/flutter">packages/flutter</a></td><td><code>@osprey/flutter</code>: Flutter's framework layers in Dart-flavor Osprey</td></tr>
  <tr><td><a href="src/osprey/packages/flutter_test">packages/flutter_test</a></td><td><code>@osprey/flutter-test</code>: finders, matchers and <code>WidgetTester</code>, plus Flutter's own Material and widget suites</td></tr>
  <tr><td><a href="src/osprey/packages/go_router">go_router</a>, <a href="src/osprey/packages/url_launcher">url_launcher</a>, <a href="src/osprey/packages/window_size">window_size</a></td><td>Ports of <a href="https://github.com/flutter/packages">flutter/packages</a> and <a href="https://github.com/google/flutter-desktop-embedding">flutter-desktop-embedding</a></td></tr>
  <tr><td><a href="src/osprey/packages/material_color_utilities">material_color_utilities</a></td><td>The HCT colour space and tonal-spot scheme behind <code>ColorScheme.fromSeed</code>, ported from <a href="https://github.com/material-foundation/material-color-utilities">material-color-utilities</a></td></tr>
  <tr><td><code>collection</code>, <code>logging</code>, <code>meta</code>, <code>adaptive_*</code>, the platform interfaces</td><td>Upstream Dart packages, unchanged, each with its licence</td></tr>
  <tr><td><a href="src/osprey/examples">examples</a></td><td>Counter, calculator, stopwatch and to-do apps, and the unchanged <a href="https://github.com/flutter/samples/tree/main/navigation_and_routing">Bookstore</a> sample</td></tr>
</table>

<h2>Build and test</h2>

<p>Osprey builds use the released compiler at <code>scripts/osprey-version</code>, checked against its SHA-256. You need <code>git-lfs</code>, <code>python3</code>, <code>node</code> and <a href="https://docs.astral.sh/uv/">uv</a>, on macOS (Apple silicon) or Linux (x64).</p>

<table>
  <tr><th>Command</th><th>What it does</th></tr>
  <tr><td><code>make _setup</code></td><td>Fetches the compiler</td></tr>
  <tr><td><code>make _test</code></td><td>Every suite under GC (with coverage) and ARC, Bookstore's test, the upstream Flutter suites and every project's check, against the known-failures ledger</td></tr>
  <tr><td><code>make _coverage</code></td><td>Gate merged line coverage against <code>scripts/coverage-thresholds.json</code></td></tr>
  <tr><td><code>make _lint</code></td><td>Vendored files against upstream, package licences, links, Python, shell, Ruby, workflows and duplication</td></tr>
  <tr><td><code>make _fidelity</code></td><td>Draw all ten fixtures (including <code>flutter create</code>, <code>Card</code> variants and <code>FilledButton</code>) with Osprey on FerroUI's ProGPU and score them against <code>make _stock-flutter-fidelity</code>'s reference frames: pixel CIEDE2000 (&ge;99.5% within &Delta;E 2) and glyph ink (&le;0.5 logical px)</td></tr>
  <tr><td><code>make counter-macos</code>, <code>calculator-macos</code>, <code>stopwatch-macos</code>, <code>todo-macos</code>, <code>demo-macos</code>, <code>cards-macos</code>, <code>buttons-macos</code></td><td>Launch the Osprey examples and ported Flutter samples natively on macOS using FerroUI's ProGPU Metal host</td></tr>
  <tr><td><code>make counter-ios</code>, <code>calculator-ios</code>, <code>stopwatch-ios</code>, <code>todo-ios</code>, <code>demo-ios</code>, <code>cards-ios</code>, <code>buttons-ios</code></td><td>Launch the Osprey examples and ported Flutter samples on the iOS Simulator using FerroUI's ProGPU Metal host</td></tr>
  <tr><td><code>make _help</code></td><td>Every target</td></tr>
</table>

> ⚠️ **Every Make target runs Osprey, except the three <code>_stock-flutter-*</code> ones.** Those run Google's real Flutter SDK, quarantined in [scripts/stock-flutter/](scripts/stock-flutter/), only to draw and test the reference the port is compared against. Nothing they run is Osprey Flutter.

<p>GitHub CI runs in three cached phases: Phase 1 builds/caches the verified toolchain and FerroUI ProGPU host and runs static analysis and lints; Phase 2 runs golden suites with coverage, upstream suites, Stock Flutter reference suites and the FerroUI ProGPU fidelity gate in parallel; Phase 3 gates merged line coverage against <code>scripts/coverage-thresholds.json</code>. A check in the ledger must still fail; once it passes, CI stays red until its line is deleted, so the list only shrinks.</p>

<h2>Where this came from</h2>

<p>The <a href="https://github.com/Nimblesite/osprey">Osprey repository</a> maintains the Dart parser, lowering and compiler tests.</p>

<h2>Licences</h2>

<p>Code we wrote is MIT, © NIMBLESITE PTY LTD, Australia (<a href="LICENSE">LICENSE</a>). Ported and vendored code stays under its own licence, which governs it and is not replaced by ours:</p>

<ul>
  <li>Flutter's framework and tests: BSD-3-Clause, © 2014 The Flutter Authors (<a href="src/osprey/packages/flutter/LICENSES/Flutter-BSD-3-Clause.txt">licence</a>, <a href="src/osprey/packages/flutter/LICENSES/Flutter-PATENT_GRANT.txt">patent grant</a>, <a href="src/osprey/packages/flutter/AUTHORS">authors</a>, <a href="src/osprey/packages/flutter/NOTICE.md">notice</a>). Every ported file keeps Flutter's copyright line and states that it was modified.</li>
  <li><code>go_router</code>, <code>url_launcher</code>, <code>window_size</code>, <code>material_color_utilities</code>, the Bookstore sample and every vendored Dart package: the <code>LICENSE</code>, <code>AUTHORS</code> and <code>NOTICE.md</code> in its own folder.</li>
</ul>

<p>Flutter and the Flutter logo are trademarks of Google LLC, used here only to name the framework this repository ports. Neither this repository nor NIMBLESITE PTY LTD is affiliated with, endorsed by or sponsored by Google LLC or the Flutter project. As BSD-3-Clause requires, neither the names of Google LLC or the Flutter Authors nor the names of any contributors are used to endorse or promote this project. The software is provided "as is", without warranty of any kind.</p>
