import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import '../services/audio.dart';
import '../theme.dart';
import 'puzzle_list_screen.dart';

class DifficultyScreen extends StatelessWidget {
  const DifficultyScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Zorluk seç')),
    body: MenuBody(
      children: [
        for (final difficulty in Difficulty.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: const [
                  Color(0xFFD3F3DE),
                  Color(0xFFFFE6B3),
                  Color(0xFFEADDFB),
                ][difficulty.index],
              ),
              onPressed: () {
                AppAudio.instance.playClick();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PuzzleListScreen(difficulty: difficulty),
                  ),
                );
              },
              child: Column(
                children: [
                  Text(difficulty.label),
                  const SizedBox(height: 4),
                  Text(
                    difficulty.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
