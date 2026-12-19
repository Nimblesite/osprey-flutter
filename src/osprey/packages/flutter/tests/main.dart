// osprey: flavor=dart

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';

/// Verbatim Flutter Material & Widgets smoke test ([FLAVOR-DART-FLUTTER]).

class CounterApp extends StatelessWidget {
  final int count;
  const CounterApp({required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MaterialApp(
      title: 'Flutter Demo',
      theme: theme,
      home: Scaffold(
        appBar: AppBar(title: Text('Flutter Demo Home Page')),
        body: Center(
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text('Count: $count'),
                ),
              ),
              Card.filled(child: Text('Filled')),
              Card.outlined(child: Text('Outlined')),
              Divider(thickness: 2.0, indent: 8.0, endIndent: 8.0),
              ElevatedButton(onPressed: () {}, child: Text('Press')),
              TextButton(onPressed: null, child: Text('Disabled')),
              ListTile(title: Text('Item'), subtitle: Text('Sub')),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          tooltip: 'Increment',
          child: Icon(Icons.add),
        ),
      ),
    );
  }
}

/// A stateful app the tap journey drives through `runApp`.
class TapCounter extends StatefulWidget {
  const TapCounter({super.key});

  @override
  State<TapCounter> createState() => TapCounterState();
}

class TapCounterState extends State<TapCounter> {
  int taps = 0;
  bool armed = true;

  @override
  Widget build(BuildContext _context) {
    return MaterialApp(
      title: 'Taps',
      home: Scaffold(
        body: Column(
          children: [
            Text('taps=$taps armed=$armed'),
            ElevatedButton(
              onPressed: armed ? () { setState(() { taps = satAdd(taps, 1); }); } : null,
              child: Text('Tap'),
            ),
            TextButton(onPressed: () { setState(() { armed = !armed; }); }, child: Text('Arm')),
          ],
        ),
      ),
    );
  }
}

_countNodes(RenderNode node) {
  return foldList(node.children, 1, (acc, child) => satAdd(acc, _countNodes(child)));
}

/// The frame `runApp` last painted: its text runs, and where each box sits.
_frame() {
  final shapes = mapDrawOps(
    frameOps(),
    (x, y, w, h, _r, _c, _d) => 'box@$x,$y+$w,$h',
    (x, y, w, h, _r, _sw, _c, _d) => 'border@$x,$y+$w,$h',
    (_x, _y, _w, _h, _r, _e, _c, _d) => 'shadow',
    (_cx, _cy, _r, _c, _d) => 'disc',
    (run, _x, _y, _sz, _c, _d) => run.text,
  );
  return foldList(shapes, '', (acc, shape) => '$acc[$shape]');
}

/// One host event: the pointer lifts at `(x, y)` and the app's frame is drawn.
_tapAt(app, x, y) {
  setPointer(true, x, y);
  runApp(app);
  setPointer(false, 0.0, 0.0);
  return _frame();
}

main() {
  withEstimatedText(() {
    final app = CounterApp(count: 3);
    runApp(app);
    final mounted = runAppWithSize(app, const Size(800.0, 600.0));
    final ops = frameOps();
    final nodes = _countNodes(mounted.root);
    print('kind=${mounted.root.kind} size=${mounted.root.size.width}x${mounted.root.size.height} nodes=$nodes ops=${listLength(ops)}');
    const tapApp = TapCounter();
    setSurface(const Size(393.0, 852.0));
    runApp(tapApp);
    print(_frame());
    // Tap twice, disarm, tap the disabled button, re-arm, tap, then miss everything.
    final journey = [
      _tapAt(tapApp, 70.0, 40.0),
      _tapAt(tapApp, 70.0, 40.0),
      _tapAt(tapApp, 70.0, 75.0),
      _tapAt(tapApp, 70.0, 40.0),
      _tapAt(tapApp, 70.0, 75.0),
      _tapAt(tapApp, 70.0, 40.0),
      _tapAt(tapApp, 300.0, 700.0),
    ];
    print(foldList(journey, '', (acc, shown) => '$acc$shown\n'));
    // Text too long for its tile ends in an ellipsis where the rest fits; text that fits is left whole.
    for (final width in [393.0, 240.0, 120.0, 60.0]) {
      setSurface(Size(width, 200.0));
      runApp(const MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              ListTile(
                title: Text('A title that is far too long for one line of a tile', overflow: TextOverflow.ellipsis),
                subtitle: Text('Its subtitle is also too long to be shown whole', overflow: TextOverflow.ellipsis),
              ),
              ListTile(title: Text('Short', overflow: TextOverflow.ellipsis), subtitle: Text('Not cut: no overflow is asked for')),
            ],
          ),
        ),
      ));
      print('$width: ${_frame()}');
    }
    // Material 3 seeded theme, tonal/disabled FilledButton, OutlinedButton, and Card variants.
    final lightSeed = ColorScheme.fromSeed(seedColor: const Color(0xff6750a4));
    final darkSeed = ColorScheme.fromSeed(seedColor: const Color(0xff6750a4), brightness: Brightness.dark);
    print('seed light=${lightSeed.primary},${lightSeed.secondaryContainer},${lightSeed.outline} dark=${darkSeed.primary},${darkSeed.secondaryContainer},${darkSeed.outline}');
    setSurface(const Size(360.0, 640.0));
    runApp(MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xff6750a4)),
      home: Scaffold(
        appBar: AppBar(title: const Text('M3')),
        body: Column(
          spacing: 8.0,
          children: [
            Card.filled(child: const Text('Filled')),
            Card.outlined(child: const Text('Outlined')),
            FilledButton(onPressed: () {}, child: const Text('Primary')),
            FilledButton(tonal: true, onPressed: () {}, child: const Text('Tonal')),
            const FilledButton(tonal: true, onPressed: null, child: Text('Off')),
            OutlinedButton(onPressed: () {}, child: const Text('Outline')),
          ],
        ),
      ),
    ));
    print('m3: ${_frame()}');
    // TabController: upstream's index setter moves the previous index, and ignores the current index and one-tab controllers.
    final tabs = TabController(length: 3, vsync: Object());
    print('tabs ${tabs.length}: ${tabs.index}<-${tabs.previousIndex}');
    for (final next in [2, 2, 1, 0, 0, 2]) {
      tabs.index = next;
      print('tabs set $next: ${tabs.index}<-${tabs.previousIndex}');
    }
    final started = TabController(initialIndex: 1, length: 2, vsync: Object());
    started.index = 0;
    print('started at 1, set 0: ${started.index}<-${started.previousIndex}');
    final single = TabController(length: 1, vsync: Object());
    single.index = 0;
    print('one tab, set 0: ${single.index}<-${single.previousIndex}');
  });
}
