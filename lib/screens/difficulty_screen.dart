import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import '../services/audio.dart';
import '../theme.dart';
import 'puzzle_list_screen.dart';
import 'my_puzzles_screen.dart';

class DifficultyScreen extends StatelessWidget {
  const DifficultyScreen({super.key});
  @override
  Widget build(BuildContext context) => WarmScaffold(
    title: 'Zorluk seç',
    body: MenuBody(
      children: [
        for (final difficulty in Difficulty.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const [
                  Color(0xFF8FD6A4),
                  Color(0xFFFFB74D),
                  Color(0xFFC9B2F0),
                ][difficulty.index],
                foregroundColor: const Color(0xFF2A1C12),
                elevation: 6,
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
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Yapbozlarım'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MyPuzzlesScreen()),
          ),
        ),
      ],
    ),
  );
}
