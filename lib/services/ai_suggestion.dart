import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/catalog.dart';

/// Yapay zekânın bir görsel için önerdiği başlık ve parça sayısı.
class PuzzleSuggestion {
  const PuzzleSuggestion({
    required this.title,
    required this.pieces,
    required this.reason,
  });

  final String title;

  /// Her zaman [personalPieceCounts] anahtarlarından biri.
  final int pieces;

  /// Zorluk seçiminin kısa gerekçesi.
  final String reason;

  /// Modelin JSON cevabını çözer; eksik ya da geçersizse null döner.
  static PuzzleSuggestion? parse(String? text) {
    if (text == null) return null;
    // Model bazen JSON'u ```json ... ``` bloğuna sarar.
    final body = text
        .trim()
        .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '');
    final Object? data;
    try {
      data = jsonDecode(body);
    } on FormatException {
      return null;
    }
    if (data is! Map) return null;
    final title = data['title'];
    final difficulty = data['difficulty'];
    final reason = data['reason'];
    if (title is! String || reason is! String) return null;
    final pieces = switch (difficulty is String
        ? difficulty.trim().toLowerCase()
        : null) {
      'kolay' => 32,
      'orta' => 100,
      'zor' => 500,
      _ => null,
    };
    final cleanTitle = title.trim();
    final cleanReason = reason.trim();
    if (pieces == null || cleanTitle.isEmpty || cleanReason.isEmpty) {
      return null;
    }
    return PuzzleSuggestion(
      title: _clip(cleanTitle, 60),
      pieces: pieces,
      reason: _clip(cleanReason, 200),
    );
  }

  /// En fazla [max] kod birimi; emoji gibi çiftleri ortadan bölmez.
  static String _clip(String s, int max) {
    if (s.length <= max) return s;
    var end = max;
    final last = s.codeUnitAt(end - 1);
    if (last >= 0xD800 && last <= 0xDBFF) end--;
    return s.substring(0, end).trimRight();
  }
}

/// Görselden yapboz önerisi üreten servis. Testlerde sahtesiyle değiştirilir.
abstract class PuzzleSuggester {
  static PuzzleSuggester instance = GeminiPuzzleSuggester();

  /// Öneri üretilemezse hata fırlatır ya da null döner; ekran elle seçime düşer.
  Future<PuzzleSuggestion?> suggest(Uint8List jpegBytes);
}

/// Firebase AI Logic üzerinden Gemini Developer API (ücretsiz katman).
class GeminiPuzzleSuggester implements PuzzleSuggester {
  static const model = 'gemini-3.8-flash';
  static const timeout = Duration(seconds: 20);
  static const maxBytes = 7 * 1024 * 1024;

  static const _prompt =
      'Bu fotoğraf bir yapboza dönüştürülecek. Türkçe cevap ver.\n'
      'title: fotoğrafı anlatan kısa bir başlık (en fazla 4 kelime).\n'
      'difficulty: "kolay" (32 parça), "orta" (100 parça) ya da "zor" '
      '(500 parça). Belirgin renkler, net nesneler ve çok farklı bölgeler '
      'kolaylaştırır; geniş tek renkli alanlar (gökyüzü, deniz, duvar), '
      'tekrar eden desenler ve çok küçük ayrıntılar zorlaştırır.\n'
      'reason: zorluğun gerekçesi, fotoğraftaki somut öğelere dayanan '
      'tek cümle.';

  /// Galeri PNG ya da WebP de verebilir; baştaki imzaya bakar.
  static String mimeTypeOf(Uint8List bytes) {
    bool starts(List<int> sig, [int at = 0]) =>
        bytes.length >= at + sig.length &&
        [for (var i = 0; i < sig.length; i++) bytes[at + i]].join(',') ==
            sig.join(',');
    if (starts([0x89, 0x50, 0x4E, 0x47])) return 'image/png';
    if (starts([0x52, 0x49, 0x46, 0x46]) &&
        starts([0x57, 0x45, 0x42, 0x50], 8)) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  GenerativeModel? _model;

  GenerativeModel get _gemini =>
      _model ??= FirebaseAI.googleAI().generativeModel(
        model: model,
        generationConfig: GenerationConfig(
          temperature: 0.4,
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'title': Schema.string(),
              'difficulty': Schema.enumString(
                enumValues: ['kolay', 'orta', 'zor'],
              ),
              'reason': Schema.string(),
            },
            propertyOrdering: ['title', 'difficulty', 'reason'],
          ),
        ),
      );

  @override
  Future<PuzzleSuggestion?> suggest(Uint8List jpegBytes) async {
    // Satır içi veri sınırının (~20 MB, base64 ile büyür) çok altında kal;
    // daha büyük görselde öneri yerine elle seçime düşülür.
    if (jpegBytes.length > maxBytes) return null;
    final response = await _gemini
        .generateContent([
          Content.multi([
            TextPart(_prompt),
            InlineDataPart(mimeTypeOf(jpegBytes), jpegBytes),
          ]),
        ])
        .timeout(timeout);
    return PuzzleSuggestion.parse(response.text);
  }
}
