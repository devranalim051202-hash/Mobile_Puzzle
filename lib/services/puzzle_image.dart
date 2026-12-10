import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/catalog.dart';

/// Yapboz resimlerini yükler. Resim dosyası henüz yoksa geçici bir manzara çizer.
class PuzzleImages {
  static const int width = 1600;
  static const int height = 1200;

  static final Map<String, Future<ui.Image>> _thumbnails = {};
  static String? _lastId;
  static Future<ui.Image>? _last;

  /// Oyun için tam boy resim.
  static Future<ui.Image> load(PuzzleInfo puzzle) {
    if (_lastId != puzzle.id) {
      _lastId = puzzle.id;
      _last = _load(puzzle, width);
    }
    return _last!;
  }

  /// Listede gösterilen küçük resim (az bellek kullanır).
  static Future<ui.Image> thumbnail(PuzzleInfo puzzle) =>
      _thumbnails.putIfAbsent(puzzle.id, () => _load(puzzle, 240));

  /// Silinen kişisel yapbozun önbellekteki resimlerini bırakır.
  static void forget(String id) {
    _thumbnails.remove(id);
    if (_lastId == id) {
      _lastId = null;
      _last = null;
    }
  }

  static Future<ui.Image> _load(PuzzleInfo puzzle, int targetWidth) async {
    try {
      final path = puzzle.imagePath;
      final bytes = path != null
          ? await File(path).readAsBytes()
          : (await rootBundle.load(puzzle.imageAsset)).buffer.asUint8List();
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: targetWidth,
      );
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return _placeholder(puzzle, targetWidth);
    }
  }

  static Future<ui.Image> _placeholder(PuzzleInfo puzzle, int targetWidth) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(targetWidth / width);
    final w = width.toDouble();
    final h = height.toDouble();
    final random = Random(
      puzzle.id.codeUnits.fold<int>(0, (a, b) => a * 31 + b),
    );
    final hue = random.nextDouble() * 360;
    Color shade(double offset, double s, double l) =>
        HSLColor.fromAHSL(1, (hue + offset) % 360, s, l).toColor();

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
          shade(0, 0.7, 0.45),
          shade(60, 0.8, 0.8),
        ]),
    );
    canvas.drawCircle(
      Offset(w * (0.2 + random.nextDouble() * 0.6), h * 0.28),
      h * 0.11,
      Paint()..color = shade(90, 0.9, 0.85),
    );
    for (var layer = 0; layer < 4; layer++) {
      final base = h * (0.5 + layer * 0.13);
      final path = Path()
        ..moveTo(0, h)
        ..lineTo(0, base);
      for (var x = 1; x <= 8; x++) {
        path.lineTo(w * x / 8, base + (random.nextDouble() - 0.5) * h * 0.22);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = shade(140 + layer * 35, 0.45, 0.55 - layer * 0.1),
      );
    }
    for (var i = 0; i < 140; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * w, random.nextDouble() * h),
        4 + random.nextDouble() * 14,
        Paint()..color = shade(random.nextDouble() * 360, 0.8, 0.7),
      );
    }

    final title = TextPainter(
      text: TextSpan(
        text: puzzle.title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 130,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w);
    title.paint(canvas, Offset((w - title.width) / 2, h * 0.45));

    return recorder.endRecording().toImage(
      targetWidth,
      targetWidth * height ~/ width,
    );
  }
}
