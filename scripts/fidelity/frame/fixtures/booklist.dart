// osprey: namespace=fixture
// osprey: module=BookListFixture

import 'package:flutter/material.dart';

/// [FLUTTER-RENDERER-FIDELITY] The tree Bookstore's `BookList` builds for the sample's library: a list of
/// two-line tiles, each a book's title over its author.
Widget buildBookList() => MaterialApp(
  debugShowCheckedModeBanner: false,
  home: Scaffold(
    body: ListView(
      children: [
        _book('Left Hand of Darkness', 'Ursula K. Le Guin'),
        _book('Too Like the Lightning', 'Ada Palmer'),
        _book('Kindred', 'Octavia E. Butler'),
        _book('The Lathe of Heaven', 'Ursula K. Le Guin'),
      ],
    ),
  ),
);

/// One book of the library: its title over its author.
ListTile _book(String title, String author) => ListTile(title: Text(title), subtitle: Text(author), onTap: () {});
