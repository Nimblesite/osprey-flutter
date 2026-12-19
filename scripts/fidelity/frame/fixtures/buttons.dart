// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.
// osprey: namespace=fixture
// osprey: module=ButtonsFixture
// [FLUTTER-APP-BUTTONS] examples/api/lib/material/filled_button/filled_button.0.dart (Flutter 3.47.4), verbatim.

import 'package:flutter/material.dart';

/// Flutter code sample for [FilledButton].

void main() {
  runApp(const FilledButtonApp());
}

class FilledButtonApp extends StatelessWidget {
  const FilledButtonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xff6750a4)),
      home: Scaffold(
        appBar: AppBar(title: const Text('FilledButton Sample')),
        body: Center(
          child: Row(
            mainAxisSize: .min,
            children: <Widget>[
              Column(
                children: <Widget>[
                  const SizedBox(height: 30),
                  const Text('Filled'),
                  const SizedBox(height: 15),
                  FilledButton(onPressed: () {}, child: const Text('Enabled')),
                  const SizedBox(height: 30),
                  const FilledButton(onPressed: null, child: Text('Disabled')),
                ],
              ),
              const SizedBox(width: 30),
              Column(
                children: <Widget>[
                  const SizedBox(height: 30),
                  const Text('Filled tonal'),
                  const SizedBox(height: 15),
                  // osprey#752: upstream writes `FilledButton.tonal(`.
                  FilledButton(
                    tonal: true,
                    onPressed: () {},
                    child: const Text('Enabled'),
                  ),
                  const SizedBox(height: 30),
                  // osprey#752: upstream writes `const FilledButton.tonal(`.
                  const FilledButton(
                    tonal: true,
                    onPressed: null,
                    child: Text('Disabled'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The fixture: the app's root widget, as `main` hands it to `runApp`.
Widget buildButtons() => const FilledButtonApp();
