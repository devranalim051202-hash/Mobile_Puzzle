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
  const PuzzleInfo(this.id, this.title, this.difficulty, this.cols, this.rows);

  final String id;
  final String title;
  final Difficulty difficulty;
  final int cols;
  final int rows;

  int get pieceCount => cols * rows;
  String get imageAsset => 'assets/images/$id.jpg';
}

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
