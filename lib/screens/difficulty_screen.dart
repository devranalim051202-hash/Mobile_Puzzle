import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import '../services/audio.dart';
import '../theme.dart';
import 'my_puzzles_screen.dart';
import 'puzzle_list_screen.dart';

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
        const SizedBox(height: 4),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xD921150E),
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 68),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            side: const BorderSide(color: Color(0x99FFB74D), width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          onPressed: () {
            AppAudio.instance.playClick();
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const MyPuzzlesScreen()),
            );
          },
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x2EFFB74D),
                  border: Border.all(color: const Color(0x66FFB74D)),
                ),
                child: const Icon(
                  Icons.photo_library_outlined,
                  color: amber,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Yapbozlarım',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Kendi fotoğraflarından yapboz',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: amber, size: 26),
            ],
          ),
        ),
      ],
    ),
  );
}
