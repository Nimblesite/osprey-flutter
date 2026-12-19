// [FLUTTER-RENDERER-FIDELITY] Stock Flutter draws each fixture with Flutter's own fonts and writes the frame.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/booklist.dart';
import '../lib/counter.dart';
import '../lib/divider.dart';
import '../lib/ellipsis.dart';
import '../lib/hello.dart';
// Unmodified upstream Flutter apps; demo.dart, cards.dart and buttons.dart are their Osprey ports.
import '../lib/upstream/card_examples.dart' as card_examples;
import '../lib/upstream/filled_button_sample.dart' as filled_button_sample;
import '../lib/upstream/flutter_create.dart' as flutter_create;

final double ratio = double.parse(Platform.environment['FIDELITY_RATIO']!);
final String fonts = Platform.environment['FIDELITY_FONTS']!;
final String frames = Platform.environment['FIDELITY_FRAMES']!;

/// Each fixture of `fixtures.txt` by name.
final Map<String, Widget Function()> fixtures = {
  'divider': buildDivider,
  'counter': buildCounter,
  'booklist': buildBookList,
  'ellipsis': buildEllipsis,
  'hello': buildHello,
  'demo': () => const flutter_create.MyApp(),
  'cards': () => const card_examples.CardExamplesApp(),
  'buttons': () => const filled_button_sample.FilledButtonApp(),
};

Future<void> loadFamily(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File('$fonts/$file').readAsBytes().then((bytes) => ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void frame(String name, Size size, Widget Function() build, int taps) {
  testWidgets(name, (tester) async {
    await tester.runAsync(() async {
      await loadFamily('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
      await loadFamily('MaterialIcons', ['MaterialIcons-Regular.otf']);
    });
    // The test binding draws shadows as black outlines unless told otherwise.
    debugDisableShadows = false;
    // A release build draws no DEBUG banner; the apps' own code stays verbatim.
    WidgetsApp.debugAllowBannerOverride = false;
    tester.view.physicalSize = size * ratio;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(textDirection: TextDirection.ltr, child: RepaintBoundary(key: key, child: build())),
    );
    await tester.pumpAndSettle();
    for (var tap = 0; tap < taps; tap++) {
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
    }
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: ratio);
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await File('$frames/$name.flutter.png').writeAsBytes(png.buffer.asUint8List());
      image.dispose();
    });
    debugDisableShadows = true;
  });
}

void main() {
  for (final line in File(Platform.environment['FIDELITY_FIXTURES']!).readAsLinesSync()) {
    final [name, width, height] = line.split(' ');
    // `<fixture>-<taps>` is `<fixture>` after `<taps>` taps on its `FloatingActionButton`.
    final [fixture, ...taps] = name.split('-');
    frame(name, Size(double.parse(width), double.parse(height)), fixtures[fixture]!, taps.isEmpty ? 0 : int.parse(taps.single));
  }
}
