// osprey: namespace=fixture
// osprey: module=DividerFixture

import 'package:flutter/material.dart';

/// [FLUTTER-RENDERER-FIDELITY] A Material divider on a black square: rectangles only, so every pixel must match.
Widget buildDivider() => const ColoredBox(
  color: Color(0xff000000),
  child: Center(
    child: Divider(
      height: 16.0,
      thickness: 4.0,
      indent: 3.0,
      endIndent: 5.0,
      color: Colors.red,
    ),
  ),
);
