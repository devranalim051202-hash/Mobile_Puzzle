import 'package:shared_preferences/shared_preferences.dart';

class PuzzleProgress {
  const PuzzleProgress({
    this.placed = const {},
    this.seconds = 0,
    this.completed = false,
  });

  /// Doğru yerine oturmuş parçaların numaraları.
  final Set<int> placed;
  final int seconds;

  /// En az bir kez bitirildiyse true.
  final bool completed;
}

/// Kaldığın yerden devam edebilmek için ilerlemeyi telefonda saklar.
class ProgressStore {
  static Future<PuzzleProgress> load(String id) async {
    final prefs = await SharedPreferences.getInstance();
    return PuzzleProgress(
      placed: (prefs.getStringList('placed_$id') ?? []).map(int.parse).toSet(),
      seconds: prefs.getInt('seconds_$id') ?? 0,
      completed: prefs.getBool('completed_$id') ?? false,
    );
  }

  static Future<void> save(String id, Set<int> placed, int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('placed_$id', [for (final i in placed) '$i']);
    await prefs.setInt('seconds_$id', seconds);
  }

  static Future<void> markCompleted(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completed_$id', true);
  }

  static Future<void> reset(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('placed_$id');
    await prefs.remove('seconds_$id');
  }
}
