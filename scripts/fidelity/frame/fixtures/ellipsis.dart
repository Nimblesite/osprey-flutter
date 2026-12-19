// osprey: namespace=fixture
// osprey: module=EllipsisFixture

import 'package:flutter/material.dart';

/// [FLUTTER-RENDERER-TEXT] Tiles whose text is too long for the tile and ends in an ellipsis, over one that fits.
Widget buildEllipsis() => MaterialApp(
  debugShowCheckedModeBanner: false,
  home: Scaffold(
    body: ListView(
      children: [
        _clipped('The Left Hand of Darkness, with a new introduction', 'Ursula K. Le Guin, Ace Books, New York, nineteen sixty-nine'),
        _clipped('Too Like the Lightning: Terra Ignota, the first book', 'Ada Palmer'),
        ListTile(title: Text('Kindred', overflow: TextOverflow.ellipsis), subtitle: Text('Octavia E. Butler')),
      ],
    ),
  ),
);

/// A tile whose `title` and `subtitle` are each too long for their line.
ListTile _clipped(String title, String subtitle) => ListTile(
  title: Text(title, overflow: TextOverflow.ellipsis),
  subtitle: Text(subtitle, overflow: TextOverflow.ellipsis),
);
