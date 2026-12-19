// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be found in the LICENSES/ directory.
// osprey: namespace=fixture
// osprey: module=HelloFixture

import 'package:flutter/material.dart';

// [FLUTTER-APP-HELLO] `flutter create --empty`'s app, verbatim from
// packages/flutter_tools/templates/app/lib/main.dart.tmpl (Flutter 3.47.4).

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Hello World!'))),
    );
  }
}

/// The fixture: the app's root widget, as `main` hands it to `runApp`.
Widget buildHello() => const MainApp();
