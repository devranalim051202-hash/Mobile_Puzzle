import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yapboz/services/ai_suggestion.dart';

void main() {
  test('parses a valid answer and maps difficulty to pieces', () {
    for (final (level, pieces) in [
      ('kolay', 32),
      ('orta', 100),
      ('zor', 500),
    ]) {
      final s = PuzzleSuggestion.parse(
        '{"title":" Deniz Feneri ","difficulty":"$level","reason":"Gökyüzü geniş."}',
      );
      expect(s?.title, 'Deniz Feneri');
      expect(s?.pieces, pieces);
      expect(s?.reason, 'Gökyüzü geniş.');
    }
  });

  test('rejects broken or incomplete answers', () {
    for (final text in [
      null,
      '',
      'merhaba',
      '[]',
      '{"title":"A","difficulty":"çok zor","reason":"x"}',
      '{"title":"   ","difficulty":"orta","reason":"x"}',
      '{"title":"A","difficulty":"orta"}',
      '{"title":3,"difficulty":"orta","reason":"x"}',
    ]) {
      expect(PuzzleSuggestion.parse(text), isNull, reason: '$text');
    }
  });

  test('accepts fenced JSON and loose difficulty case', () {
    final s = PuzzleSuggestion.parse(
      '```json\n{"title":"Kule","difficulty":" Zor ","reason":"Ayrıntılı."}\n```',
    );
    expect(s?.pieces, 500);
    expect(s?.title, 'Kule');
  });

  test('does not split an emoji when clipping', () {
    final s = PuzzleSuggestion.parse(
      '{"title":"${'a' * 59}😀b","difficulty":"orta","reason":"x"}',
    )!;
    expect(s.title, 'a' * 59);
  });

  test('clips long title and reason', () {
    final s = PuzzleSuggestion.parse(
      '{"title":"${'a' * 80}","difficulty":"zor","reason":"${'b' * 300}"}',
    )!;
    expect(s.title.length, 60);
    expect(s.reason.length, 200);
  });

  test('detects image type from bytes', () {
    expect(
      GeminiPuzzleSuggester.mimeTypeOf(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0]),
      ),
      'image/png',
    );
    expect(
      GeminiPuzzleSuggester.mimeTypeOf(
        Uint8List.fromList('RIFF\x00\x00\x00\x00WEBP'.codeUnits),
      ),
      'image/webp',
    );
    expect(
      GeminiPuzzleSuggester.mimeTypeOf(Uint8List.fromList([0xFF, 0xD8, 0xFF])),
      'image/jpeg',
    );
  });
}
