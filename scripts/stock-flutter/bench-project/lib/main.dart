// [FLUTTER-BENCH] Stock Flutter runs one unmodified upstream app (`--dart-define=APP=...`, copied into
// lib/upstream by scripts/stock-flutter/bench.sh) and reports, in the line format scripts/bench/bench.py reads from BENCH_OUT:
// `first <ns since epoch>` when its first frame is rasterized, then after BENCH_IDLE_MS (the screenshot)
// `frame <raster finish ns> <build ns> <raster ns>` for every frame of BENCH_SECONDS in which the whole tree is
// rebuilt, laid out and repainted, which is the work the Osprey host does for each of its frames.
import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'upstream/card_examples.dart' as card_examples;
import 'upstream/filled_button_sample.dart' as filled_button_sample;
import 'upstream/flutter_create.dart' as flutter_create;

const String app = String.fromEnvironment('APP');
final Map<String, String> env = Platform.environment;
final IOSink out = File(env['BENCH_OUT']!).openWrite();
final List<FrameTiming> timings = [];
bool measuring = false;

/// The upstream app's own `main` passes this widget to `runApp`.
Widget upstreamApp() => switch (app) {
  'demo' => const flutter_create.MyApp(),
  'cards' => const card_examples.CardExamplesApp(),
  'buttons' => const filled_button_sample.FilledButtonApp(),
  _ => throw ArgumentError.value(app, 'APP'),
};

void main() {
  runApp(upstreamApp());
  unawaited(WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) => firstFrame()));
}

void firstFrame() {
  out.writeln('first ${DateTime.now().microsecondsSinceEpoch * 1000}');
  // Flushed now: run.py screenshots the window once it sees this line.
  unawaited(out.flush());
  Timer(Duration(milliseconds: int.parse(env['BENCH_IDLE_MS']!)), measure);
}

void measure() {
  SchedulerBinding.instance.addTimingsCallback(timings.addAll);
  measuring = true;
  SchedulerBinding.instance.scheduleFrameCallback(dirtyAll);
  Timer(Duration(seconds: int.parse(env['BENCH_SECONDS']!)), finish);
}

/// Marks every element for rebuild and every render object for layout and paint, then asks for the next frame.
void dirtyAll(Duration _) {
  if (!measuring) return;
  void build(Element element) {
    element.markNeedsBuild();
    element.visitChildren(build);
  }
  void layout(RenderObject object) {
    object
      ..markNeedsLayout()
      ..markNeedsPaint();
    object.visitChildren(layout);
  }
  WidgetsBinding.instance.rootElement!.visitChildren(build);
  RendererBinding.instance.renderViews.forEach((view) => view.visitChildren(layout));
  SchedulerBinding.instance.scheduleFrameCallback(dirtyAll);
}

/// Stops dirtying, waits for the engine's batched timings, writes them and exits.
void finish() {
  measuring = false;
  Timer(const Duration(milliseconds: 1500), () async {
    // The last frame ran after measuring stopped: nothing was dirtied in it.
    for (final t in timings.take(timings.length - 1)) {
      final finished = t.timestampInMicroseconds(FramePhase.rasterFinish) * 1000;
      out.writeln('frame $finished ${t.buildDuration.inMicroseconds * 1000} ${t.rasterDuration.inMicroseconds * 1000}');
    }
    await out.flush();
    exit(0);
  });
}
