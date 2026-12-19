// osprey: flavor=dart
// [FLUTTER-APP-SEED] E2E suite for @osprey/material-color-utilities. This file is plain Dart against
// upstream's own API: `scripts/stock-flutter/material-color-oracle.sh` runs it, with upstream's import paths, on material_color_utilities
// 0.13.0 in the Dart VM to write expected_output.txt.

import 'package:material_color_utilities/cam16_lib.dart';
import 'package:material_color_utilities/color_utils_lib.dart';
import 'package:material_color_utilities/contrast_lib.dart';
import 'package:material_color_utilities/dislike_analyzer_lib.dart';
import 'package:material_color_utilities/dynamic_scheme_lib.dart';
import 'package:material_color_utilities/hct_lib.dart';
import 'package:material_color_utilities/hct_solver_lib.dart';
import 'package:material_color_utilities/material_dynamic_colors_lib.dart';
import 'package:material_color_utilities/math_utils_lib.dart';
import 'package:material_color_utilities/scheme_tonal_spot_lib.dart';
import 'package:material_color_utilities/tonal_palette_lib.dart';
import 'package:material_color_utilities/viewing_conditions_lib.dart';

/// Flutter's deep purple, blue, red, green and grey, the Material 3 baseline, a cyan, black and white.
const List<int> seeds = [
  0xFF673AB7, 0xFF2196F3, 0xFFF44336, 0xFF4CAF50, 0xFF9E9E9E, 0xFF6750A4, 0xFF00BCD4, 0xFF000000, 0xFFFFFFFF,
];

/// Every role of a scheme, as `DynamicScheme`'s getters read them.
List<int> rolesOf(DynamicScheme scheme) => [
    scheme.primaryPaletteKeyColor,
    scheme.secondaryPaletteKeyColor,
    scheme.tertiaryPaletteKeyColor,
    scheme.neutralPaletteKeyColor,
    scheme.neutralVariantPaletteKeyColor,
    scheme.background,
    scheme.onBackground,
    scheme.surface,
    scheme.surfaceDim,
    scheme.surfaceBright,
    scheme.surfaceContainerLowest,
    scheme.surfaceContainerLow,
    scheme.surfaceContainer,
    scheme.surfaceContainerHigh,
    scheme.surfaceContainerHighest,
    scheme.onSurface,
    scheme.surfaceVariant,
    scheme.onSurfaceVariant,
    scheme.inverseSurface,
    scheme.inverseOnSurface,
    scheme.outline,
    scheme.outlineVariant,
    scheme.shadow,
    scheme.scrim,
    scheme.surfaceTint,
    scheme.primary,
    scheme.onPrimary,
    scheme.primaryContainer,
    scheme.onPrimaryContainer,
    scheme.inversePrimary,
    scheme.secondary,
    scheme.onSecondary,
    scheme.secondaryContainer,
    scheme.onSecondaryContainer,
    scheme.tertiary,
    scheme.onTertiary,
    scheme.tertiaryContainer,
    scheme.onTertiaryContainer,
    scheme.error,
    scheme.onError,
    scheme.errorContainer,
    scheme.onErrorContainer,
    scheme.primaryFixed,
    scheme.primaryFixedDim,
    scheme.onPrimaryFixed,
    scheme.onPrimaryFixedVariant,
    scheme.secondaryFixed,
    scheme.secondaryFixedDim,
    scheme.onSecondaryFixed,
    scheme.onSecondaryFixedVariant,
    scheme.tertiaryFixed,
    scheme.tertiaryFixedDim,
    scheme.onTertiaryFixed,
    scheme.onTertiaryFixedVariant,
  ];

/// One line per seed, brightness and contrast level.
String schemeLine(int seed, bool dark, double level) {
  final scheme = schemeTonalSpot(sourceColorHct: Hct.fromInt(seed), isDark: dark, contrastLevel: level);
  return 'seed $seed dark $dark contrast $level ${words(rolesOf(scheme))}';
}

/// One line per hue: the solved color at each chroma and tone.
String solverLine(double hue) {
  final argbs = [
    for (final chroma in [0.0, 10.0, 50.0, 120.0])
      for (final tone in [0.0, 5.0, 30.0, 50.0, 70.0, 95.0, 100.0]) HctSolver.solveToInt(hue, chroma, tone),
  ];
  return 'hue $hue ${words(argbs)}';
}

/// [values] joined by spaces. `List<int>.join` is missing in the Dart flavor (osprey#733).
String words(List<int> values) => [for (final v in values) '$v'].join(' ');

/// [x] in thousandths, so doubles print alike in Dart and Osprey. `round()` returns a double in the
/// Dart flavor (osprey#710); `scripts/stock-flutter/material-color-oracle.sh` defines `roundToInt` as `x.round()` for the Dart VM.
String milli(double x) => '${roundToInt(x * 1000.0)}';

/// Hct, Cam16, palettes, contrast, dislike, colour utilities and viewing conditions. Objects print
/// through an explicit `toString()`: interpolating one prints nothing in the Dart flavor (osprey#741).
List<String> others() => [
  for (final seed in seeds) 'hct $seed ${Hct.fromInt(seed).toString()} ${milli(Hct.fromInt(seed).hue)} ${milli(Hct.fromInt(seed).chroma)}',
  for (final seed in seeds)
    'cam16 $seed ${milli(Cam16.fromInt(seed).j)} ${milli(Cam16.fromInt(seed).jstar)} ${milli(Cam16.fromInt(seed).astar)} '
        '${Cam16.fromInt(seed).toInt()} ${milli(Cam16.fromInt(seed).distance(Cam16.fromInt(0xFF6750A4)))}',
  'palette ${words(TonalPalette.of(270.0, 36.0).asList)}',
  'key ${TonalPalette.of(270.0, 36.0).keyColor.toString()} ${TonalPalette.of(120.0, 80.0).keyColor.toString()} ${TonalPalette.of(30.0, 2.0).keyColor.toString()}',
  'list ${TonalPalette.fromList(TonalPalette.of(200.0, 40.0).asList).get(50)} ${TonalPalette.fromList(TonalPalette.of(200.0, 40.0).asList).get(55)}',
  'equal ${TonalPalette.of(1.0, 2.0) == TonalPalette.of(1.0, 2.0)} ${TonalPalette.of(1.0, 2.0) == TonalPalette.of(1.0, 3.0)}',
  'contrast ${milli(Contrast.ratioOfTones(0.0, 100.0))} ${milli(Contrast.lighter(tone: 40.0, ratio: 4.5))} '
      '${milli(Contrast.darker(tone: 60.0, ratio: 4.5))} ${milli(Contrast.lighter(tone: 90.0, ratio: 21.0))} '
      '${milli(Contrast.darkerUnsafe(tone: 10.0, ratio: 21.0))} ${milli(Contrast.lighterUnsafe(tone: 95.0, ratio: 7.0))}',
  'dislike ${DislikeAnalyzer.isDisliked(Hct.from(100.0, 30.0, 40.0))} ${DislikeAnalyzer.fixIfDisliked(Hct.from(100.0, 30.0, 40.0)).toString()}',
  'lstar ${milli(ColorUtils.lstarFromArgb(0xFF6750A4))} ${ColorUtils.argbFromLstar(50.0)} ${ColorUtils.argbFromLinrgb([20.0, 40.0, 60.0])} '
      '${ColorUtils.argbFromXyz(30.0, 40.0, 50.0)} ${milli(ColorUtils.xyzFromArgb(0xFF2196F3)[2])}',
  'math ${MathUtils.signum(-2.0)} ${milli(MathUtils.lerp(10.0, 20.0, 0.25))} ${milli(MathUtils.sanitizeDegreesDouble(-30.0))} '
      '${MathUtils.sanitizeDegreesInt(-30)} ${milli(MathUtils.differenceDegrees(10.0, 350.0))} ${milli(MathUtils.rotationDirection(10.0, 350.0))}',
  'viewed ${Hct.fromInt(0xFF6750A4).inViewingConditions(ViewingConditions.make(backgroundLstar: 20.0)).toString()}',
];

/// The report, line by line.
List<String> report() => [
  for (final seed in seeds)
    for (final dark in [false, true])
      for (final level in [-1.0, -0.5, 0.0, 0.5, 1.0]) schemeLine(seed, dark, level),
  for (final hue in [0.0, 30.0, 60.0, 90.0, 120.0, 150.0, 180.0, 210.0, 240.0, 270.0, 300.0, 330.0, 359.9, 420.0])
    solverLine(hue),
  ...others(),
];

// The harness is the one Osprey-only part: `attempt` discharges the `Arith` a double's `abs()`
// performs, which `try` does not (osprey#729). `scripts/stock-flutter/material-color-oracle.sh` swaps in a plain Dart `main`.
void main() {
  final lines = switch (attempt(() => report())) {
    Success(value: final shown) => shown,
    _ => ['fault'],
  };
  for (final line in lines) {
    print(line);
  }
}
