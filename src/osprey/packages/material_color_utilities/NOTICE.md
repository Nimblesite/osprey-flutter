# @osprey/material-color-utilities: licensing and upstream acknowledgement

This package ports part of [material_color_utilities](https://github.com/material-foundation/material-color-utilities/tree/main/dart) 0.13.0, the version Flutter 3.47.4 pins, to Osprey's Dart flavor. material_color_utilities is Apache-2.0 licensed, Copyright 2021 Google LLC. Its copyright, conditions and disclaimer are retained in [LICENSES/material_color_utilities-Apache-2.0.txt](LICENSES/material_color_utilities-Apache-2.0.txt). `lib/` is upstream's `dart/lib` at commit `5d4397af` (the 0.13.0 release), unchanged; `scripts/packages/verify-vendored-upstreams.mjs` checks it byte for byte. Every file in `src/` is an upstream file, keeps its header and states that it was modified (Apache-2.0 §4(b)).

The Osprey implementation is licensed under MIT, Copyright (c) 2026 NIMBLESITE PTY LTD, Australia; see [LICENSE](LICENSE). This does not replace or claim ownership of Google LLC's rights. The cumulative expression is `MIT AND Apache-2.0`. Reproduce this notice with source and binary distributions containing that material. Upstream project names provide acknowledgement and imply no endorsement.

## What was ported, and how it differs

The 16 files `ColorScheme.fromSeed`'s tonal-spot scheme reads, from `MathUtils` to `MaterialDynamicColors`, are upstream's own source. Every one of the 54 roles, every tone rule and every contrast curve is kept, as are the fidelity, monochrome and contrast-level paths, `ToneDeltaPair`, key colors and `TonalPalette.fromList`. Each change is marked in the file with its issue. `tests/main.dart` is plain Dart against upstream's API: `scripts/stock-flutter/material-color-oracle.sh` runs it on upstream 0.13.0 in the Dart VM and writes `tests/expected_output.txt`, and the Osprey build prints those lines byte for byte (9 seeds × light and dark × 5 contrast levels × 54 roles, 392 `HctSolver.solveToInt` requests, and `Hct`, `Cam16`, `TonalPalette`, `Contrast`, `DislikeAnalyzer`, `ColorUtils`, `MathUtils` and `ViewingConditions` spot checks). The suite reads objects through an explicit `toString()` ([osprey#741](https://github.com/Nimblesite/osprey/issues/741)).

What the released Osprey compiler needs written differently:

| Upstream | Here | Why |
| --- | --- | --- |
| `lib/<dir>/<name>.dart` | `src/<name>_lib.dart`, one flat folder | [osprey#723](https://github.com/Nimblesite/osprey/issues/723): a class named like its file's module does not name a type across libraries |
| `import 'dart:math' as math;`, `math.max(...)` | `import 'dart:math';`, `max(...)` | [osprey#724](https://github.com/Nimblesite/osprey/issues/724) |
| `log`, `pi`, `n.isEven` from `dart:math` / `int` | `log` and `pi` defined in `math_utils_lib.dart` (`log` calls the flavor's `ln`); `n % 2 == 0` | [osprey#729](https://github.com/Nimblesite/osprey/issues/729) |
| `x.round()`, `x.floor()`, `x.ceil()` as `int`; `i.toDouble()`; `pow(...).toDouble()` | `roundToInt`, `floorToInt`, `ceilToInt` in `math_utils_lib.dart`; `toFloat(i)`; `pow(...)`, already a `double` | [osprey#710](https://github.com/Nimblesite/osprey/issues/710) |
| Untyped `static const` tables (`_srgbToXyz`, `_criticalPlanes`, …) | the same tables with their `List<double>` / `List<List<double>>` type written | [osprey#710](https://github.com/Nimblesite/osprey/issues/710) |
| `0`, `100`, `2` and so on where Dart reads a `double` | `0.0`, `100.0`, `2.0` | [osprey#725](https://github.com/Nimblesite/osprey/issues/725) |
| `signum(x) * pow(...)` | `toFloat(signum(x)) * pow(...)` | [osprey#731](https://github.com/Nimblesite/osprey/issues/731) |
| `final nInitialTone = nearer.tone(scheme);` | `final double nInitialTone = …` (and `fInitialTone`) | [osprey#732](https://github.com/Nimblesite/osprey/issues/732) |
| `whitePoint ??= …` | `whitePoint = whitePoint ?? …` | [osprey#727](https://github.com/Nimblesite/osprey/issues/727) |
| `Hct`'s `late` fields set in a constructor body, and its `hue`/`chroma`/`tone` setters | final fields set by a factory and a private generative constructor; no setters | [osprey#704](https://github.com/Nimblesite/osprey/issues/704) |
| Instance-field caches: `Cam16._viewedArray`, `DynamicColor._hctCache`, `KeyColor._chromaCache` | none; each answer is computed when asked | [osprey#728](https://github.com/Nimblesite/osprey/issues/728) |
| `TonalPalette.fromList` filling its cache in a `for` loop | a map comprehension | [osprey#733](https://github.com/Nimblesite/osprey/issues/733), [osprey#726](https://github.com/Nimblesite/osprey/issues/726), [osprey#730](https://github.com/Nimblesite/osprey/issues/730) |
| `ListEquality().equals(asList, other.asList)` from `package:collection` | `asList == other.asList`: Osprey compares lists by value | `package:collection` has no Osprey build ([FLAVOR-DART-FLUTTER-PORT-MATRIX]) |
| `DynamicColor.fromPalette(...)`, a factory forwarding closures | `DynamicColor(...)`, whose unnamed constructor takes `fromPalette`'s defaults | [osprey#721](https://github.com/Nimblesite/osprey/issues/721) |
| `class SchemeTonalSpot extends DynamicScheme` | the function `schemeTonalSpot(...)` returning that `DynamicScheme` | [osprey#706](https://github.com/Nimblesite/osprey/issues/706), [osprey#736](https://github.com/Nimblesite/osprey/issues/736) |
| Five tone closures that reach `Contrast` (`onPrimaryContainer`, `secondaryContainer`, `onSecondaryContainer`, `tertiaryContainer`, `onTertiaryContainer`) | the same bodies inside `attempt`, read back by `_withoutArith` | [osprey#740](https://github.com/Nimblesite/osprey/issues/740) |
| `material_dynamic_colors.dart` reaching `TonalPalette.getHct` through other imports | `import 'tonal_palette_lib.dart';` | [osprey#734](https://github.com/Nimblesite/osprey/issues/734) |

Faults Dart never raises here: Osprey checks arithmetic and list indexing. `ColorScheme.fromSeed` handles `ArithFault` with `attempt` and falls back to the Material 3 baseline. The `DartThrow` that list indexing performs reaches each host, which handles it ([osprey#747](https://github.com/Nimblesite/osprey/issues/747): a Dart `catch` does not discharge it).

Upstream leaves many members without `///` comments, and `--check` reports the compiler's own list-index messages and unused lambda parameters ([osprey#744](https://github.com/Nimblesite/osprey/issues/744), [osprey#745](https://github.com/Nimblesite/osprey/issues/745), [osprey#746](https://github.com/Nimblesite/osprey/issues/746)), so this package's `--check` lines are in `scripts/known-failures.txt`.
