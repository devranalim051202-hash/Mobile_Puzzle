import 'dart:async';
import 'dart:typed_data';

import 'package:yapboz/services/ai_suggestion.dart';

class FakePuzzleSuggester implements PuzzleSuggester {
  FakePuzzleSuggester({this.result, this.exception, this.completer});

  final PuzzleSuggestion? result;
  final Object? exception;
  final Completer<PuzzleSuggestion?>? completer;
  final List<Uint8List> requests = [];

  @override
  Future<PuzzleSuggestion?> suggest(Uint8List jpegBytes) async {
    requests.add(jpegBytes);
    if (exception case final error?) throw error;
    return completer != null ? completer!.future : result;
  }
}
