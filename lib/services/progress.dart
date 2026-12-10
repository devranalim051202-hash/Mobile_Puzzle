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

/// Yapboz ilerlemesinin saklandığı yer: telefon ya da kullanıcının bulut kaydı.
abstract class ProgressRepository {
  Future<PuzzleProgress> load(String id);
  Future<void> save(String id, Set<int> placed, int seconds);
  Future<void> markCompleted(String id);

  /// Yarım kalan ilerlemeyi siler; tamamlandı bilgisi korunur.
  Future<void> reset(String id);
}

/// Telefonda saklar. Giriş yapılmamışken ve testlerde kullanılır.
class LocalProgressRepository implements ProgressRepository {
  @override
  Future<PuzzleProgress> load(String id) async {
    final prefs = await SharedPreferences.getInstance();
    return PuzzleProgress(
      placed: (prefs.getStringList('placed_$id') ?? []).map(int.parse).toSet(),
      seconds: prefs.getInt('seconds_$id') ?? 0,
      completed: prefs.getBool('completed_$id') ?? false,
    );
  }

  @override
  Future<void> save(String id, Set<int> placed, int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('placed_$id', [for (final i in placed) '$i']);
    await prefs.setInt('seconds_$id', seconds);
  }

  @override
  Future<void> markCompleted(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completed_$id', true);
  }

  @override
  Future<void> reset(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('placed_$id');
    await prefs.remove('seconds_$id');
  }
}

/// Ekranların kullandığı giriş noktası. Oturum açılınca [repository]
/// kullanıcının bulut kaydına çevrilir (bkz. AuthGate).
class ProgressStore {
  static ProgressRepository repository = LocalProgressRepository();

  static Future<PuzzleProgress> load(String id) => repository.load(id);
  static Future<void> save(String id, Set<int> placed, int seconds) =>
      repository.save(id, placed, seconds);
  static Future<void> markCompleted(String id) => repository.markCompleted(id);
  static Future<void> reset(String id) => repository.reset(id);
}
