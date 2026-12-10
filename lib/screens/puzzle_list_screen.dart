import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import '../services/audio.dart';
import '../services/level_locks.dart';
import '../services/progress.dart';
import '../services/puzzle_image.dart';
import '../theme.dart';
import 'game_screen.dart';

const _completedAccent = Color(0xFF8FD6A4);
const _lockedIconColor = Color(0xFFFFD180);

enum _CardState { loading, completed, inProgress, open, locked }

/// Sıradaki yapbozun açılması için doğal Türkçe ipucu metni üretir.
String _unlockHint(PuzzleInfo previous) {
  const custom = <String, String>{
    'kapadokya': "Kapadokya'yı",
    'santorini': "Santorini'yi",
    'venedik': "Venedik'i",
    'paris': "Paris'i",
    'alpler': "İsviçre Alpleri'ni",
    'istanbul': "İstanbul'u",
    'roma': "Roma'yı",
    'londra': "Londra'yı",
    'fuji': "Fuji Dağı'nı",
    'prag': "Prag'ı",
    'newyork': "New York'u",
    'pamukkale': "Pamukkale'yi",
    'machupicchu': "Machu Picchu'yu",
    'norvec': "Norveç Fiyordu'nu",
    'dubai': "Dubai'yi",
  };
  final target = custom[previous.id] ?? '${previous.title} yapbozunu';
  return '$target bitir, açılsın';
}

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

  _CardState _stateOf(PuzzleInfo puzzle) {
    if (!_loaded) return _CardState.loading;
    final progress = _progress[puzzle.id] ?? const PuzzleProgress();
    if (progress.completed) return _CardState.completed;
    if (!LevelLocks.isUnlocked(puzzle, _progress)) return _CardState.locked;
    return progress.placed.isNotEmpty ? _CardState.inProgress : _CardState.open;
  }

  Future<void> _open(PuzzleInfo puzzle) async {
    if (!_loaded || !LevelLocks.isUnlocked(puzzle, _progress)) return;
    AppAudio.instance.playClick();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => GameScreen(puzzle: puzzle)));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final puzzles = puzzlesFor(widget.difficulty);
    final completedCount = puzzles
        .where((p) => _progress[p.id]?.completed ?? false)
        .length;

    return WarmScaffold(
      title: '${widget.difficulty.label} yapbozlar',
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 360;
          final horizontalPadding = constraints.maxWidth > 680
              ? (constraints.maxWidth - 640) / 2
              : 16.0;

          return ListView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              8,
              horizontalPadding,
              20,
            ),
            children: [
              _DifficultyProgressHeader(
                completed: completedCount,
                total: puzzles.length,
              ),
              const SizedBox(height: 10),
              for (final puzzle in puzzles) ...[
                Builder(
                  builder: (context) {
                    final state = _stateOf(puzzle);
                    final before = LevelLocks.previous(puzzle);
                    final isNextToUnlock =
                        state == _CardState.locked &&
                        before != null &&
                        LevelLocks.isUnlocked(before, _progress);
                    return _PuzzleCard(
                      key: ValueKey(puzzle.id),
                      puzzle: puzzle,
                      progress: _progress[puzzle.id] ?? const PuzzleProgress(),
                      state: state,
                      previous: before,
                      isNextToUnlock: isNextToUnlock,
                      compact: compact,
                      onOpen: () => _open(puzzle),
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DifficultyProgressHeader extends StatelessWidget {
  const _DifficultyProgressHeader({
    required this.completed,
    required this.total,
  });

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xB31B120C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x33FFB74D)),
      ),
      child: Row(
        children: [
          Icon(
            completed == total
                ? Icons.emoji_events_rounded
                : Icons.extension_rounded,
            size: 16,
            color: completed == total ? _completedAccent : amber,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '$completed / $total tamamlandı',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: const Color(0x26FFFFFF),
                color: completed == total ? _completedAccent : amber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PuzzleCard extends StatefulWidget {
  const _PuzzleCard({
    super.key,
    required this.puzzle,
    required this.progress,
    required this.state,
    required this.previous,
    required this.isNextToUnlock,
    required this.compact,
    required this.onOpen,
  });

  final PuzzleInfo puzzle;
  final PuzzleProgress progress;
  final _CardState state;
  final PuzzleInfo? previous;
  final bool isNextToUnlock;
  final bool compact;
  final VoidCallback onOpen;

  @override
  State<_PuzzleCard> createState() => _PuzzleCardState();
}

class _PuzzleCardState extends State<_PuzzleCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  bool _showTapHint = false;

  @override
  void didUpdateWidget(covariant _PuzzleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != _CardState.locked && _showTapHint) {
      _showTapHint = false;
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.state == _CardState.loading) return;
    if (widget.state == _CardState.locked) {
      HapticFeedback.lightImpact();
      setState(() => _showTapHint = true);
      _shake.forward(from: 0);
      return;
    }
    widget.onOpen();
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.state == _CardState.locked;
    final completed = widget.state == _CardState.completed;
    final inProgress = widget.state == _CardState.inProgress;
    final open = widget.state == _CardState.open;

    final placedCount = widget.progress.placed.length;
    final pieceCount = widget.puzzle.pieceCount;
    final ratio = pieceCount == 0
        ? 0.0
        : (placedCount / pieceCount).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();

    final baseCardColor = switch (widget.state) {
      _CardState.completed => const Color(0xCC1B241B),
      _CardState.inProgress => const Color(0xDD26190F),
      _CardState.open => const Color(0xD622160E),
      _CardState.locked => const Color(0xAD150E09),
      _CardState.loading => const Color(0xCC1F150E),
    };

    final baseBorderColor = switch (widget.state) {
      _CardState.completed => const Color(0x738FD6A4),
      _CardState.inProgress => const Color(0x99FFB74D),
      _CardState.open => const Color(0x4DFFB74D),
      _CardState.locked =>
        widget.isNextToUnlock
            ? const Color(0x52FFB74D)
            : const Color(0x24FFFFFF),
      _CardState.loading => const Color(0x24FFFFFF),
    };

    final showHint =
        locked &&
        widget.previous != null &&
        (widget.isNextToUnlock || _showTapHint);

    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final t = _shake.value;
        final dx = t < 0.78
            ? math.sin((t / 0.78) * math.pi * 4) * (1 - t / 0.78) * 9.0
            : 0.0;
        final pulse = _shake.isAnimating ? (1 - t) : 0.0;
        final borderColor = pulse > 0
            ? Color.lerp(baseBorderColor, amber, pulse)!
            : baseBorderColor;

        return Transform.translate(
          offset: Offset(dx, 0),
          child: Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: baseCardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: borderColor,
                width: inProgress || pulse > 0 ? 1.5 : 1.0,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _handleTap,
              splashColor: locked
                  ? const Color(0x22FFB74D)
                  : const Color(0x33FFB74D),
              child: Padding(
                padding: EdgeInsets.all(widget.compact ? 9 : 10),
                child: Row(
                  children: [
                    _PuzzleThumbnail(
                      puzzle: widget.puzzle,
                      locked: locked,
                      completed: completed,
                      highlight: pulse,
                      compact: widget.compact,
                    ),
                    SizedBox(width: widget.compact ? 10 : 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.puzzle.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: locked
                                            ? Colors.white70
                                            : Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _StatusBadge(
                                state: widget.state,
                                isNextToUnlock: widget.isNextToUnlock,
                                highlight: pulse,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  inProgress
                                      ? '$placedCount / $pieceCount parça'
                                      : '$pieceCount parça',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: locked
                                            ? Colors.white54
                                            : Colors.white70,
                                      ),
                                ),
                              ),
                              if (inProgress)
                                Text(
                                  '%$percent',
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                        color: amber,
                                        fontWeight: FontWeight.w700,
                                      ),
                                )
                              else if (open)
                                Text(
                                  '%0',
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(color: Colors.white54),
                                )
                              else if (widget.state == _CardState.loading)
                                Text(
                                  'Yükleniyor…',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: Colors.white54),
                                ),
                            ],
                          ),
                          if (inProgress) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 7,
                                backgroundColor: const Color(0x33FFB74D),
                                color: amber,
                              ),
                            ),
                          ] else if (completed) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Tekrar oynayabilirsin',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: const Color(0xCC8FD6A4),
                                  ),
                            ),
                          ] else if (open) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Oynamaya hazır',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: const Color(0xCCFFD180),
                                  ),
                            ),
                          ] else if (showHint) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Color.lerp(
                                  const Color(0x26FFB74D),
                                  const Color(0x4DFFB74D),
                                  pulse,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.lock_open_rounded,
                                    size: 14,
                                    color: _lockedIconColor,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      _unlockHint(widget.previous!),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: _lockedIconColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PuzzleThumbnail extends StatelessWidget {
  const _PuzzleThumbnail({
    required this.puzzle,
    required this.locked,
    required this.completed,
    required this.highlight,
    required this.compact,
  });

  final PuzzleInfo puzzle;
  final bool locked;
  final bool completed;
  final double highlight;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final width = compact ? 78.0 : 94.0;
    final height = compact ? 66.0 : 74.0;

    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<ui.Image>(
              future: PuzzleImages.thumbnail(puzzle),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const ColoredBox(
                    color: Color(0xFF4A3524),
                    child: Icon(
                      Icons.landscape_rounded,
                      color: Colors.white54,
                    ),
                  );
                }
                final image = RawImage(
                  image: snapshot.data,
                  fit: BoxFit.cover,
                );
                if (!locked) return image;
                return ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
                  child: image,
                );
              },
            ),
            if (locked) ...[
              const ColoredBox(color: Color(0x99120B06)),
              Center(
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xE026180F),
                    border: Border.all(
                      color: Color.lerp(
                        const Color(0x88FFB74D),
                        amber,
                        highlight,
                      )!,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    color: _lockedIconColor,
                    size: 22,
                  ),
                ),
              ),
            ] else if (completed) ...[
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0x66102012)],
                  ),
                ),
              ),
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xDD1A2A1C),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: _completedAccent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.state,
    required this.isNextToUnlock,
    required this.highlight,
  });

  final _CardState state;
  final bool isNextToUnlock;
  final double highlight;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case _CardState.completed:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0x2B8FD6A4),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x668FD6A4)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                size: 15,
                color: _completedAccent,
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
        );
      case _CardState.inProgress:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0x2EFFB74D),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x80FFB74D)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_arrow_rounded, size: 15, color: amber),
              SizedBox(width: 2),
              Text(
                'Devam et',
                style: TextStyle(
                  color: amber,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      case _CardState.open:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: amber,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.play_arrow_rounded,
                size: 15,
                color: Color(0xFF3A2200),
              ),
              SizedBox(width: 2),
              Text(
                'Başla',
                style: TextStyle(
                  color: Color(0xFF3A2200),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );
      case _CardState.locked:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Color.lerp(
              isNextToUnlock
                  ? const Color(0x26FFB74D)
                  : const Color(0x1FFFFFFF),
              const Color(0x40FFB74D),
              highlight,
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Color.lerp(
                isNextToUnlock
                    ? const Color(0x66FFB74D)
                    : const Color(0x2EFFFFFF),
                amber,
                highlight,
              )!,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_rounded,
                size: 13,
                color: isNextToUnlock ? _lockedIconColor : Colors.white60,
              ),
              const SizedBox(width: 4),
              Text(
                'Kilitli',
                style: TextStyle(
                  color: isNextToUnlock ? _lockedIconColor : Colors.white60,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      case _CardState.loading:
        return const SizedBox.shrink();
    }
  }
}
