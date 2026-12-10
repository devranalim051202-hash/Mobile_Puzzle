/// Oyundaki zorluk seviyeleri ve yapboz listesi.
enum Difficulty {
  easy('Kolay', '32 parça'),
  medium('Orta', '50 - 200 parça'),
  hard('Zor', '200 - 500 parça');

  const Difficulty(this.label, this.description);
  final String label;
  final String description;
}

class PuzzleInfo {
  const PuzzleInfo(
    this.id,
    this.title,
    this.difficulty,
    this.cols,
    this.rows, {
    this.imagePath,
  });

  /// Kullanıcının kendi görselinden oluşturulan yapboz.
  /// [pieces] 32, 100 ya da 500 olmalıdır (bkz. [personalPieceCounts]).
  factory PuzzleInfo.personal({
    required String id,
    required String title,
    required int pieces,
    required String imagePath,
  }) {
    final grid = personalPieceCounts[pieces];
    if (grid == null) throw ArgumentError.value(pieces, 'pieces');
    return PuzzleInfo(
      id,
      title,
      grid.difficulty,
      grid.cols,
      grid.rows,
      imagePath: imagePath,
    );
  }

  final String id;
  final String title;
  final Difficulty difficulty;
  final int cols;
  final int rows;

  int get pieceCount => cols * rows;
  String get imageAsset => 'assets/images/$id.jpg';

  /// Kişisel yapbozlarda görselin telefondaki yolu; hazır yapbozlarda null.
  final String? imagePath;
  bool get isPersonal => imagePath != null;
}

/// Kişisel yapbozların parça seçenekleri (rapor 3.5): parça sayısı -> ızgara.
const Map<int, ({Difficulty difficulty, int cols, int rows})>
personalPieceCounts = {
  32: (difficulty: Difficulty.easy, cols: 8, rows: 4),
  100: (difficulty: Difficulty.medium, cols: 10, rows: 10),
  500: (difficulty: Difficulty.hard, cols: 25, rows: 20),
};

/// Parça sayısını değiştirmek için sütun x satır değerlerini değiştirmek yeterli.
const List<PuzzleInfo> puzzleCatalog = [
  PuzzleInfo('kapadokya', 'Kapadokya', Difficulty.easy, 8, 4),
  PuzzleInfo('santorini', 'Santorini', Difficulty.easy, 8, 4),
  PuzzleInfo('venedik', 'Venedik', Difficulty.easy, 8, 4),
  PuzzleInfo('paris', 'Paris', Difficulty.easy, 8, 4),
  PuzzleInfo('alpler', 'İsviçre Alpleri', Difficulty.easy, 8, 4),
  PuzzleInfo('istanbul', 'İstanbul', Difficulty.medium, 10, 5),
  PuzzleInfo('roma', 'Roma', Difficulty.medium, 10, 8),
  PuzzleInfo('londra', 'Londra', Difficulty.medium, 12, 10),
  PuzzleInfo('fuji', 'Fuji Dağı', Difficulty.medium, 16, 10),
  PuzzleInfo('prag', 'Prag', Difficulty.medium, 20, 10),
  PuzzleInfo('newyork', 'New York', Difficulty.hard, 20, 10),
  PuzzleInfo('pamukkale', 'Pamukkale', Difficulty.hard, 20, 15),
  PuzzleInfo('machupicchu', 'Machu Picchu', Difficulty.hard, 20, 20),
  PuzzleInfo('norvec', 'Norveç Fiyordu', Difficulty.hard, 25, 20),
  PuzzleInfo('dubai', 'Dubai', Difficulty.hard, 25, 20),
];

List<PuzzleInfo> puzzlesFor(Difficulty difficulty) =>
    puzzleCatalog.where((p) => p.difficulty == difficulty).toList();
