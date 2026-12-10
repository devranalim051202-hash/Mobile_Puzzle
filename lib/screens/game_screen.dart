import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/catalog.dart';
import '../puzzle/jigsaw.dart';
import '../puzzle/painters.dart';
import '../services/audio.dart';
import '../services/progress.dart';
import '../services/puzzle_image.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.puzzle});

  final PuzzleInfo puzzle;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  static const double _trayExtent = 112;

  late final Jigsaw _jigsaw = Jigsaw(
    widget.puzzle.cols,
    widget.puzzle.rows,
    seed: widget.puzzle.id.codeUnits.fold<int>(0, (a, b) => a * 31 + b),
  );
  final _boardKey = GlobalKey();
  final _viewportKey = GlobalKey();
  final _zoom = TransformationController();
  final _placed = <int>{};

  ui.Image? _image;
  List<int> _tray = [];
  Timer? _timer;
  int _seconds = 0;
  bool _active = true;
  bool _disposing = false;
  bool _edgesOnly = false;
  late bool _showGuide = widget.puzzle.difficulty == Difficulty.easy;

  /// Ekranda bir tahta biriminin boyu (yakınlaştırma hariç).
  double _fitScale = 1;

  bool get _finished => _placed.length == _jigsaw.count;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Future<void> _start() async {
    final image = await PuzzleImages.load(widget.puzzle);
    PuzzleProgress progress;
    try {
      progress = await ProgressStore.load(widget.puzzle.id);
    } catch (_) {
      // Kayıt okunamazsa oyun baştan açılır; ekran yükleniyorda kalmaz.
      progress = const PuzzleProgress();
    }
    if (!mounted) return;
    setState(() {
      _image = image;
      _placed
        ..clear()
        ..addAll(progress.placed.where((i) => i >= 0 && i < _jigsaw.count));
      _seconds = progress.seconds;
      _tray = [
        for (var i = 0; i < _jigsaw.count; i++)
          if (!_placed.contains(i)) i,
      ]..shuffle(Random());
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_active && !_finished) setState(() => _seconds++);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (!_active) _save();
  }

  Future<void> _save({bool showErrors = true}) async {
    if (_image == null || _finished) return;
    final repository = ProgressStore.repository;
    final id = widget.puzzle.id;
    final placed = {..._placed};
    final seconds = _seconds;
    await _writeProgress(
      () => repository.save(id, placed, seconds),
      showErrors: showErrors,
    );
  }

  Future<void> _writeProgress(
    Future<void> Function() write, {
    bool showErrors = true,
    Future<void> Function()? onSaved,
  }) async {
    try {
      await write();
    } catch (_) {
      if (!showErrors || !mounted || _disposing) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: const Text('İlerleme kaydedilemedi.'),
            action: SnackBarAction(
              label: 'Tekrar dene',
              onPressed: () {
                if (!mounted || _disposing) return;
                unawaited(_writeProgress(write, onSaved: onSaved));
              },
            ),
          ),
        );
      return;
    }
    if (mounted && !_disposing && onSaved != null) await onSaved();
  }

  @override
  void dispose() {
    _disposing = true;
    unawaited(_save(showErrors: false));
    _timer?.cancel();
    _zoom.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  double get _screenScale => _fitScale * _zoom.value.getMaxScaleOnAxis();

  /// Sürüklenen parçanın ekrandaki ölçeği; çok küçük parçalar büyütülür.
  double get _dragScale =>
      max(_screenScale, 40 / min(_jigsaw.cellWidth, _jigsaw.cellHeight));

  void _drop(DragTargetDetails<int> details) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final size = _jigsaw.pieceSize * _dragScale;
    final center = details.offset + Offset(size.width / 2, size.height / 2);
    // Yakınlaştırılmış tahtanın şeridin arkasında kalan kısmı sayılmaz.
    final viewport =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null ||
        !viewport.size.contains(viewport.globalToLocal(center))) {
      return;
    }
    final dropped = box.globalToLocal(center);
    if (_jigsaw.snaps(details.data, dropped, _screenScale)) {
      _place(details.data);
    }
  }

  void _place(int piece) {
    if (_placed.contains(piece)) return;
    setState(() {
      _placed.add(piece);
      _tray.remove(piece);
    });
    HapticFeedback.lightImpact();
    if (_finished) {
      _win();
    } else {
      AppAudio.instance.playSnap();
      _save();
    }
  }

  Future<void> _win() async {
    AppAudio.instance.playWin();
    final repository = ProgressStore.repository;
    final id = widget.puzzle.id;
    // Beklenmez: Firestore çevrimdışıyken yazma sunucuya ulaşınca biter,
    // ama yerel önbelleğe hemen yazılır. Tebrik penceresi bunu beklememeli.
    unawaited(
      // İki yazma birlikte başlar ki çevrimdışıyken sıfırlama da önbelleğe
      // hemen işlensin ("Tekrar oyna" eski parçaları görmesin).
      _writeProgress(
        () => Future.wait([repository.markCompleted(id), repository.reset(id)]),
      ),
    );
    await _showWinDialog();
  }

  Future<void> _showWinDialog() async {
    if (!mounted) return;
    final again = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Tebrikler! 🎉'),
        content: Text(
          '${widget.puzzle.title} yapbozunu $_time sürede tamamladın.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tekrar oyna'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Listeye dön'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (again == true) {
      _placed.clear();
      _zoom.value = Matrix4.identity();
      await _start();
    } else {
      Navigator.pop(context);
    }
  }

  String get _time =>
      '${(_seconds ~/ 60).toString().padLeft(2, '0')}:'
      '${(_seconds % 60).toString().padLeft(2, '0')}';

  void _showPreview() {
    showDialog<void>(
      context: context,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Dialog(
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: Jigsaw.boardSize.aspectRatio,
            child: RawImage(image: _image, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final visible = _edgesOnly ? _tray.where(_jigsaw.isEdge).toList() : _tray;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.puzzle.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Resme bak',
            icon: const Icon(Icons.image_outlined),
            onPressed: image == null ? null : _showPreview,
          ),
          IconButton(
            tooltip: 'Rehber resim',
            isSelected: _showGuide,
            icon: const Icon(Icons.visibility_off_outlined),
            selectedIcon: const Icon(Icons.visibility),
            onPressed: () => setState(() => _showGuide = !_showGuide),
          ),
          IconButton(
            tooltip: 'Sadece kenar parçaları',
            isSelected: _edgesOnly,
            icon: const Icon(Icons.crop_square),
            selectedIcon: const Icon(Icons.filter_frames),
            onPressed: () => setState(() => _edgesOnly = !_edgesOnly),
          ),
          IconButton(
            tooltip: 'İpucu: bir parçayı yerleştir',
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: visible.isEmpty ? null : () => _place(visible.first),
          ),
        ],
      ),
      body: image == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(child: _playArea(image, visible)),
    );
  }

  Widget _playArea(ui.Image image, List<int> visible) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > constraints.maxHeight;
        const header = 32.0;
        final area = Size(
          constraints.maxWidth - (wide ? _trayExtent : 0) - 16,
          constraints.maxHeight - (wide ? 0 : _trayExtent) - header - 16,
        );
        _fitScale = max(
          0.01,
          min(
            area.width / Jigsaw.boardSize.width,
            area.height / Jigsaw.boardSize.height,
          ),
        );

        final board = Column(
          children: [
            SizedBox(
              height: header,
              child: Center(
                child: Text(
                  '$_time   •   ${_placed.length}/${_jigsaw.count} parça',
                ),
              ),
            ),
            Expanded(
              key: _viewportKey,
              child: InteractiveViewer(
                transformationController: _zoom,
                maxScale: 8,
                child: Center(
                  child: SizedBox.fromSize(
                    size: Jigsaw.boardSize * _fitScale,
                    child: FittedBox(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          key: _boardKey,
                          size: Jigsaw.boardSize,
                          painter: BoardPainter(
                            image: image,
                            jigsaw: _jigsaw,
                            placed: _placed,
                            showGuide: _showGuide,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );

        // Hedef tüm ekran: parmak tahtanın biraz dışındayken de bırakılabilsin.
        return DragTarget<int>(
          onAcceptWithDetails: _drop,
          builder: (context, _, _) => Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(child: ClipRect(child: board)),
              SizedBox(
                width: wide ? _trayExtent : null,
                height: wide ? null : _trayExtent,
                child: _trayView(image, visible, wide),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _trayView(ui.Image image, List<int> pieces, bool wide) {
    final size = _jigsaw.pieceSize;
    final thumbScale = 88 / max(size.width, size.height);
    Widget piecePaint(int piece, double scale) => CustomPaint(
      size: size * scale,
      painter: PiecePainter(image, _jigsaw, piece),
    );

    return ColoredBox(
      color: const Color(0xFF1F150E),
      child: ListView.builder(
        scrollDirection: wide ? Axis.vertical : Axis.horizontal,
        padding: const EdgeInsets.all(8),
        itemCount: pieces.length,
        itemExtent: 100,
        itemBuilder: (context, index) {
          final piece = pieces[index];
          // Yakınlaştırma değişince sürükleme boyutu da güncellensin.
          return ListenableBuilder(
            key: ValueKey(piece),
            listenable: _zoom,
            builder: (context, _) {
              final feedbackSize = size * _dragScale;
              return Draggable<int>(
                data: piece,
                // Şeridi kaydırmak ile parçayı çekmek karışmasın.
                affinity: wide ? Axis.horizontal : Axis.vertical,
                maxSimultaneousDrags: 1,
                // Parça parmağın üstünde dursun, parmak altında kalmasın.
                dragAnchorStrategy: (_, _, _) =>
                    Offset(feedbackSize.width / 2, feedbackSize.height + 16),
                feedback: piecePaint(piece, _dragScale),
                childWhenDragging: const SizedBox(),
                child: ColoredBox(
                  color: Colors.transparent,
                  child: Center(child: piecePaint(piece, thumbScale)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
