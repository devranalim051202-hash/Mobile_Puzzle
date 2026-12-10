import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import '../services/audio.dart';
import '../services/level_locks.dart';
import '../services/progress.dart';
import '../services/puzzle_image.dart';
import '../theme.dart';
import 'game_screen.dart';

class PuzzleListScreen extends StatefulWidget {
  const PuzzleListScreen({super.key, required this.difficulty});
  final Difficulty difficulty;
  @override
  State<PuzzleListScreen> createState() => _PuzzleListScreenState();
}

class _PuzzleListScreenState extends State<PuzzleListScreen> {
  Map<String, PuzzleProgress> _progress = {};
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final entries = await Future.wait(
      puzzlesFor(widget.difficulty).map((p) async {
        try {
          return MapEntry(p.id, await ProgressStore.load(p.id));
        } catch (_) {
          return MapEntry(p.id, const PuzzleProgress());
        }
      }),
    );
    if (mounted) setState(() => _progress = Map.fromEntries(entries));
  }

  bool get _loaded => _progress.isNotEmpty;

  bool _unlocked(PuzzleInfo puzzle) =>
      _loaded && LevelLocks.isUnlocked(puzzle, _progress);

  Future<void> _open(PuzzleInfo puzzle) async {
    if (!_loaded) return;
    if (!_unlocked(puzzle)) {
      final before = LevelLocks.previous(puzzle)!;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Önce ${before.title} yapbozunu bitir.')),
        );
      return;
    }
    AppAudio.instance.playClick();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => GameScreen(puzzle: puzzle)));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => WarmScaffold(
    title: '${widget.difficulty.label} yapbozlar',
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final puzzle in puzzlesFor(widget.difficulty))
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _open(puzzle),
              child: Opacity(
                // Kilitli yapbozlar soluk görünür; asıl tasarım ayrı görevde.
                opacity: !_loaded || _unlocked(puzzle) ? 1 : 0.5,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 88,
                        height: 72,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: FutureBuilder<ui.Image>(
                            future: PuzzleImages.thumbnail(puzzle),
                            builder: (context, snapshot) => snapshot.hasData
                                ? RawImage(
                                    image: snapshot.data,
                                    fit: BoxFit.cover,
                                  )
                                : const ColoredBox(
                                    color: Color(0xFF4A3524),
                                    child: Icon(Icons.landscape_rounded),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              puzzle.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text('${puzzle.pieceCount} parça'),
                            if (_progress[puzzle.id]?.completed ?? false)
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                semanticLabel: 'Tamamlandı',
                              )
                            else if (_loaded && !_unlocked(puzzle))
                              const Row(
                                children: [
                                  Icon(Icons.lock_rounded, size: 18),
                                  SizedBox(width: 4),
                                  Text('Kilitli'),
                                ],
                              )
                            else
                              Text(
                                _progress.containsKey(puzzle.id)
                                    ? '%${((_progress[puzzle.id]!.placed.length / puzzle.pieceCount) * 100).clamp(0, 100).round()}'
                                    : 'Yükleniyor…',
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
