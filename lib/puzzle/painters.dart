import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'jigsaw.dart';

/// Resmi tahta boyutuna ortadan kırparak çizer.
void _drawImage(Canvas canvas, ui.Image image, Rect target, [Paint? paint]) {
  final input = Size(image.width.toDouble(), image.height.toDouble());
  final fitted = applyBoxFit(BoxFit.cover, input, target.size);
  canvas.drawImageRect(
    image,
    Alignment.center.inscribe(fitted.source, Offset.zero & input),
    target,
    paint ?? (Paint()..filterQuality = FilterQuality.medium),
  );
}

void _drawPiece(
  Canvas canvas,
  ui.Image image,
  Jigsaw jigsaw,
  int piece,
  double outlineWidth,
) {
  final path = jigsaw.path(piece);
  final origin = jigsaw.origin(piece);
  canvas.save();
  canvas.clipPath(path);
  _drawImage(canvas, image, -origin & Jigsaw.boardSize);
  canvas.restore();
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineWidth
      ..color = Colors.white.withValues(alpha: 0.8),
  );
}

/// Tek bir parça (tepside ve sürüklerken).
class PiecePainter extends CustomPainter {
  PiecePainter(this.image, this.jigsaw, this.piece);

  final ui.Image image;
  final Jigsaw jigsaw;
  final int piece;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / jigsaw.pieceSize.width;
    canvas.scale(scale);
    _drawPiece(canvas, image, jigsaw, piece, 1.2 / scale);
  }

  @override
  bool shouldRepaint(PiecePainter old) =>
      old.piece != piece || old.image != image || old.jigsaw != jigsaw;
}

/// Tahta: soluk rehber resim, boş yuvalar ve yerine oturan parçalar.
class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.image,
    required this.jigsaw,
    required this.placed,
    required this.showGuide,
  }) : placedCount = placed.length;

  final ui.Image image;
  final Jigsaw jigsaw;
  final Set<int> placed;
  final bool showGuide;
  final int placedCount;

  @override
  void paint(Canvas canvas, Size size) {
    final board = Offset.zero & Jigsaw.boardSize;
    canvas.drawRect(board, Paint()..color = const Color(0xFF4A3524));
    if (showGuide) {
      _drawImage(
        canvas,
        image,
        board,
        Paint()..color = const Color(0x5C000000),
      );
    }
    final slot = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x40FFFFFF);
    for (var piece = 0; piece < jigsaw.count; piece++) {
      final origin = jigsaw.origin(piece);
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      if (placed.contains(piece)) {
        _drawPiece(canvas, image, jigsaw, piece, 1);
      } else {
        canvas.drawPath(jigsaw.path(piece), slot);
      }
      canvas.restore();
    }
  }

  // placed kümesi yerinde değiştiği için eleman sayısı karşılaştırılır.
  // Böylece sayaç her saniye ilerlerken tahta yeniden çizilmez.
  @override
  bool shouldRepaint(BoardPainter old) =>
      old.placedCount != placedCount ||
      old.showGuide != showGuide ||
      old.image != image;
}
