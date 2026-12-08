import 'dart:math';
import 'dart:ui';

/// Yapbozun geometrisi: parçaların girinti ve çıkıntıları.
///
/// Tahta her zaman 1200 x 900 birimdir; ekrana sığdırılarak çizilir.
class Jigsaw {
  Jigsaw(this.cols, this.rows, {required int seed}) {
    final random = Random(seed);
    int sign() => random.nextBool() ? 1 : -1;
    _horizontal = List.generate((rows - 1) * cols, (_) => sign());
    _vertical = List.generate(rows * (cols - 1), (_) => sign());
  }

  static const Size boardSize = Size(1200, 900);

  final int cols;
  final int rows;

  /// Üst üste iki parça arasındaki kenarlar (+1: üstteki parçada çıkıntı).
  late final List<int> _horizontal;

  /// Yan yana iki parça arasındaki kenarlar (+1: soldaki parçada çıkıntı).
  late final List<int> _vertical;

  int get count => cols * rows;
  double get cellWidth => boardSize.width / cols;
  double get cellHeight => boardSize.height / rows;
  double get _unit => min(cellWidth, cellHeight);

  /// Çıkıntıların hücre dışına taşabileceği pay.
  double get margin => _unit * 0.25;

  /// Tepsideki ve tahtadaki parçanın kapladığı alan (pay dahil).
  Size get pieceSize => Size(cellWidth + margin * 2, cellHeight + margin * 2);

  Offset center(int piece) => Offset(
    (piece % cols + 0.5) * cellWidth,
    (piece ~/ cols + 0.5) * cellHeight,
  );

  /// Parçanın (pay dahil) tahtadaki sol üst köşesi.
  Offset origin(int piece) =>
      center(piece) - Offset(pieceSize.width / 2, pieceSize.height / 2);

  bool isEdge(int piece) {
    final col = piece % cols;
    final row = piece ~/ cols;
    return col == 0 || row == 0 || col == cols - 1 || row == rows - 1;
  }

  /// Kenar yönü: 1 dışarı çıkıntı, -1 içeri girinti, 0 düz.
  int top(int piece) => piece < cols ? 0 : -_horizontal[piece - cols];
  int bottom(int piece) => piece ~/ cols == rows - 1 ? 0 : _horizontal[piece];
  int left(int piece) =>
      piece % cols == 0 ? 0 : -_vertical[_verticalIndex(piece) - 1];
  int right(int piece) =>
      piece % cols == cols - 1 ? 0 : _vertical[_verticalIndex(piece)];

  int _verticalIndex(int piece) => (piece ~/ cols) * (cols - 1) + piece % cols;

  /// Parçanın dış çizgisi, [origin] noktasına göre.
  Path path(int piece) => _paths[piece] ??= _buildPath(piece);

  final Map<int, Path> _paths = {};

  Path _buildPath(int piece) {
    final a = Offset(margin, margin);
    final b = a + Offset(cellWidth, 0);
    final c = a + Offset(cellWidth, cellHeight);
    final d = a + Offset(0, cellHeight);
    final path = Path()..moveTo(a.dx, a.dy);
    _side(path, a, b, top(piece));
    _side(path, b, c, right(piece));
    _side(path, c, d, bottom(piece));
    _side(path, d, a, left(piece));
    return path..close();
  }

  void _side(Path path, Offset from, Offset to, int sign) {
    if (sign == 0) {
      path.lineTo(to.dx, to.dy);
      return;
    }
    final along = to - from;
    final length = along.distance;
    // Saat yönünde çizerken dışarıyı gösteren birim vektör.
    final out = Offset(along.dy / length, -along.dx / length);
    Offset p(double t, double depth) =>
        from + along * t + out * (depth * _unit * sign);
    void cubic(Offset c1, Offset c2, Offset end) =>
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);

    final neck = p(0.36, 0);
    path.lineTo(neck.dx, neck.dy);
    cubic(p(0.44, 0), p(0.30, 0.23), p(0.50, 0.23));
    cubic(p(0.70, 0.23), p(0.56, 0), p(0.64, 0));
    path.lineTo(to.dx, to.dy);
  }

  /// Bırakılan parça doğru yerine oturacak kadar yakın mı?
  /// [screenScale]: tahtanın bir biriminin ekranda kaç piksel olduğu.
  bool snaps(int piece, Offset dropped, double screenScale) {
    // Küçük parçalarda parmak payı bırak, ama komşu hücreye taşırma.
    final tolerance = min(max(_unit * 0.45, 18 / screenScale), _unit * 0.75);
    return (dropped - center(piece)).distance <= tolerance;
  }
}
