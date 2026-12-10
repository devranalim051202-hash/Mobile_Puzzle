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

const _completedAccent = Color(0xFF8FD6A4);
const _warningTint = Color(0xFFE6A57E);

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
        backgroundColor: const Color(0xFF261A12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0x4DFFB74D)),
        ),
        title: const Text('Yapbozu sil?'),
        content: Text(
          '"${puzzle.title}" yapbozu ve kayıtlı ilerlemesi silinecek.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFFF8A80),
            ),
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
    body: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        final horizontalPadding = constraints.maxWidth > 680
            ? (constraints.maxWidth - 640) / 2
            : 16.0;

        return Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                12,
                horizontalPadding,
                8,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: amber,
                    foregroundColor: const Color(0xFF3A2200),
                    elevation: 6,
                    minimumSize: const Size(double.infinity, 56),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: _create,
                  icon: const Icon(Icons.add_photo_alternate_rounded, size: 24),
                  label: const Text('Yeni yapboz'),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _buildError(horizontalPadding)
                  : _puzzles.isEmpty
                  ? _buildEmpty(horizontalPadding)
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        8,
                        horizontalPadding,
                        24,
                      ),
                      children: [
                        for (final p in _puzzles) _card(p, compact: compact),
                      ],
                    ),
            ),
          ],
        );
      },
    ),
  );

  Widget _buildError(double horizontalPadding) => Center(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xCC1F150E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x40FFFFFF)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 36, color: amber),
            const SizedBox(height: 12),
            TextButton(onPressed: _refresh, child: Text(_error!)),
          ],
        ),
      ),
    ),
  );

  Widget _buildEmpty(double horizontalPadding) => Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 16,
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          color: const Color(0xCC1F150E),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x4DFFB74D)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x24FFB74D),
                border: Border.all(color: const Color(0x66FFB74D), width: 1.5),
              ),
              child: const Icon(
                Icons.auto_awesome_mosaic_rounded,
                size: 34,
                color: amber,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Henüz kendi yapbozun yok.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Galerinden sevdiğin bir fotoğrafı seçerek hemen kendine özel bir yapboz oluşturabilirsin.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _card(PersonalPuzzle p, {required bool compact}) {
    final available = _available[p.id] == true;
    final deleting = _deleting.contains(p.id);
    final progress = _progress[p.id] ?? const PuzzleProgress();
    final completed = progress.completed;
    final ratio = p.pieces == 0
        ? 0.0
        : (progress.placed.length / p.pieces).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();
    final inProgress = available && !completed && progress.placed.isNotEmpty;

    final cardColor = !available
        ? const Color(0x9E160E09)
        : completed
        ? const Color(0xCC1B241B)
        : inProgress
        ? const Color(0xDD26190F)
        : const Color(0xD622160E);

    final borderColor = !available
        ? const Color(0x26FFFFFF)
        : completed
        ? const Color(0x738FD6A4)
        : inProgress
        ? const Color(0x99FFB74D)
        : const Color(0x4DFFB74D);

    final thumbWidth = compact ? 76.0 : 92.0;
    final thumbHeight = compact ? 66.0 : 74.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: borderColor,
          width: inProgress ? 1.5 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: !available || deleting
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
          padding: EdgeInsets.fromLTRB(
            compact ? 10 : 12,
            compact ? 10 : 12,
            4,
            compact ? 10 : 12,
          ),
          child: Row(
            children: [
              Opacity(
                opacity: available ? 1.0 : 0.55,
                child: SizedBox(
                  width: thumbWidth,
                  height: thumbHeight,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (available)
                          FutureBuilder<ui.Image>(
                            future: PuzzleImages.thumbnail(
                              p.toPuzzleInfo(_dir),
                            ),
                            builder: (context, snapshot) => snapshot.hasData
                                ? RawImage(
                                    image: snapshot.data,
                                    fit: BoxFit.cover,
                                  )
                                : const ColoredBox(
                                    color: Color(0xFF4A3524),
                                    child: Icon(
                                      Icons.landscape_rounded,
                                      color: Colors.white54,
                                    ),
                                  ),
                          )
                        else
                          const ColoredBox(
                            color: Color(0xFF281C14),
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: Colors.white38,
                              size: 28,
                            ),
                          ),
                        if (completed && available)
                          Positioned(
                            right: 5,
                            bottom: 5,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Color(0xDD1A2A1C),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: _completedAccent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: compact ? 10 : 12),
              Expanded(
                child: Opacity(
                  opacity: available ? 1.0 : 0.65,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: available ? Colors.white : Colors.white70,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${p.pieces} parça',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: available
                                        ? Colors.white70
                                        : Colors.white54,
                                  ),
                            ),
                          ),
                          if (completed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x2B8FD6A4),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0x668FD6A4),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: _completedAccent,
                                    size: 14,
                                    semanticLabel: 'Tamamlandı',
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Tamamlandı',
                                    style: TextStyle(
                                      color: _completedAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (available)
                            Text(
                              '%$percent',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: inProgress ? amber : Colors.white54,
                                    fontWeight: inProgress
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                            ),
                        ],
                      ),
                      if (!available) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x26E6A57E),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0x4DE6A57E)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 13,
                                color: _warningTint,
                              ),
                              SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Bu cihazda görsel yok',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _warningTint,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (inProgress) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: const Color(0x33FFB74D),
                            color: amber,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Yapbozu sil',
                color: Colors.white60,
                onPressed: deleting ? null : () => _delete(p),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
