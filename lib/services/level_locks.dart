import '../models/catalog.dart';
import 'progress.dart';

/// Bölüm kilitleri: her zorlukta ilk yapboz açıktır, sonrakiler bir önceki
/// tamamlanınca açılır. Zorluklar birbirini etkilemez.
class LevelLocks {
  /// Kilidi açan yapboz; ilk yapboz için null.
  static PuzzleInfo? previous(PuzzleInfo puzzle) {
    final list = puzzlesFor(puzzle.difficulty);
    final index = list.indexWhere((p) => p.id == puzzle.id);
    return index > 0 ? list[index - 1] : null;
  }

  /// [progress] yapboz kimliğinden ilerlemeye giden tablodur.
  static bool isUnlocked(
    PuzzleInfo puzzle,
    Map<String, PuzzleProgress> progress,
  ) {
    // Bitirilmiş bir yapboz her zaman tekrar oynanabilir.
    if (progress[puzzle.id]?.completed ?? false) return true;
    final before = previous(puzzle);
    return before == null || (progress[before.id]?.completed ?? false);
  }
}
