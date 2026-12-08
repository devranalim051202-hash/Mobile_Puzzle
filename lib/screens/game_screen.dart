import 'package:flutter/material.dart';

import '../models/catalog.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.puzzle});

  final PuzzleInfo puzzle;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(puzzle.title)));
}
