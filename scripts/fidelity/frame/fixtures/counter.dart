// osprey: namespace=fixture
// osprey: module=CounterFixture

import 'package:flutter/material.dart';

/// [FLUTTER-RENDERER-FIDELITY] The counter page of `flutter create`: an app bar, two lines of text and a
/// floating action button, in the default Material 3 theme.
Widget buildCounter() => MaterialApp(
  debugShowCheckedModeBanner: false,
  home: Scaffold(
    appBar: AppBar(title: const Text('Flutter Demo Home Page')),
    body: const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [Text('You have pushed the button this many times:'), Text('0')],
      ),
    ),
    floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add)),
  ),
);
