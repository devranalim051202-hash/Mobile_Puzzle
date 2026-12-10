import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../services/firestore_personal_puzzles.dart';
import '../services/personal_images.dart';
import '../services/personal_puzzles.dart';
import '../services/progress.dart';
import '../services/puzzle_image.dart';
import '../theme.dart';
import 'create_puzzle_screen.dart';
import 'game_screen.dart';

class MyPuzzlesScreen extends StatefulWidget {
  const MyPuzzlesScreen({super.key});
  @override
  State<MyPuzzlesScreen> createState() => _MyPuzzlesScreenState();
}

class _MyPuzzlesScreenState extends State<MyPuzzlesScreen> {
  List<PersonalPuzzle> _puzzles = [];
  Map<String, bool> _available = {};
  final Map<String, PuzzleProgress> _progress = {};
  final Set<String> _deleting = {};
  String _dir = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final images = PersonalImageService.instance;
      final puzzles = await PersonalPuzzleStore.repository.list();
      final dir = await images.imagesDir();
      final available = <String, bool>{};
      await Future.wait(
        puzzles.map((p) async {
          available[p.id] = await images.exists(p.imageFile);
        }),
      );
      if (mounted) {
        setState(() {
          _puzzles = puzzles;
          _dir = dir;
          _available = available;
          _loading = false;
          _error = null;
        });
        // A progress read may wait for connectivity; cards need not wait for it.
        for (final puzzle in puzzles) {
          unawaited(_loadProgress(puzzle.id));
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Yapbozlar yüklenemedi.';
        });
      }
    }
  }

  Future<void> _loadProgress(String id) async {
    try {
      final progress = await ProgressStore.load(id);
      if (mounted) setState(() => _progress[id] = progress);
    } catch (_) {
      // Keep cards available when progress cannot be fetched.
    }
  }

  Future<void> _create() async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const CreatePuzzleScreen()));
    if (mounted && created == true) await _refresh();
  }

  Future<void> _delete(PersonalPuzzle puzzle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yapbozu sil?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting.add(puzzle.id));
    final messenger = ScaffoldMessenger.of(context);
    void failed(Object _) {
      if (messenger.mounted) {
        messenger.showSnackBar(const SnackBar(content: Text('Kaydedilemedi.')));
      }
    }

    try {
      final repository = PersonalPuzzleStore.repository;
      final write = repository.remove(puzzle.id);
      if (repository is FirestorePersonalPuzzleRepository) {
        unawaited(write.catchError(failed));
      } else {
        await write;
      }
      await PersonalImageService.instance.delete(puzzle.imageFile);
      unawaited(ProgressStore.reset(puzzle.id).catchError(failed));
      PuzzleImages.forget(puzzle.id);
      if (mounted) await _refresh();
    } catch (error) {
      failed(error);
    } finally {
      if (mounted) setState(() => _deleting.remove(puzzle.id));
    }
  }

  @override
  Widget build(BuildContext context) => WarmScaffold(
    title: 'Yapbozlarım',
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _create,
            icon: const Icon(Icons.add),
            label: const Text('Yeni yapboz'),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                  child: TextButton(onPressed: _refresh, child: Text(_error!)),
                )
              : _puzzles.isEmpty
              ? const Center(child: Text('Henüz kendi yapbozun yok.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [for (final p in _puzzles) _card(p)],
                ),
        ),
      ],
    ),
  );

  Widget _card(PersonalPuzzle p) {
    final available = _available[p.id] == true;
    final progress = _progress[p.id] ?? const PuzzleProgress();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: !available || _deleting.contains(p.id)
            ? null
            : () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => GameScreen(puzzle: p.toPuzzleInfo(_dir)),
                  ),
                );
                if (mounted) await _refresh();
              },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 88,
                height: 72,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: available
                      ? FutureBuilder<ui.Image>(
                          future: PuzzleImages.thumbnail(p.toPuzzleInfo(_dir)),
                          builder: (context, snapshot) => snapshot.hasData
                              ? RawImage(
                                  image: snapshot.data,
                                  fit: BoxFit.cover,
                                )
                              : const Icon(Icons.landscape_rounded),
                        )
                      : const Icon(Icons.image_not_supported_outlined),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text('${p.pieces} parça'),
                    if (!available) const Text('Bu cihazda görsel yok'),
                    if (progress.completed)
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        semanticLabel: 'Tamamlandı',
                      )
                    else
                      Text(
                        '%${(progress.placed.length / p.pieces * 100).clamp(0, 100).round()}',
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Yapbozu sil',
                onPressed: _deleting.contains(p.id) ? null : () => _delete(p),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
