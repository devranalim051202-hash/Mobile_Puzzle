import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yapboz/models/catalog.dart';
import 'package:yapboz/puzzle/jigsaw.dart';
import 'package:yapboz/screens/game_screen.dart';

void main() {
  test('komşu parçaların kenarları birbirini tamamlar', () {
    final jigsaw = Jigsaw(8, 4, seed: 7);
    for (var i = 0; i < jigsaw.count; i++) {
      if (i % 8 < 7) expect(jigsaw.right(i), -jigsaw.left(i + 1));
      if (i + 8 < jigsaw.count) expect(jigsaw.bottom(i), -jigsaw.top(i + 8));
    }
    expect(jigsaw.top(0), 0);
    expect(jigsaw.left(0), 0);
    expect(jigsaw.right(31), 0);
    expect(jigsaw.bottom(31), 0);
  });

  test('parça sadece kendi yerine oturur', () {
    final jigsaw = Jigsaw(25, 20, seed: 1);
    expect(jigsaw.snaps(30, jigsaw.center(30), 0.3), isTrue);
    expect(jigsaw.snaps(30, jigsaw.center(31), 0.3), isFalse);
  });

  test('her zorlukta 5 yapboz ve doğru parça aralığı var', () {
    int count(Difficulty d, int Function(int, int) pick) =>
        puzzlesFor(d).map((p) => p.pieceCount).reduce(pick);
    int low(int a, int b) => a < b ? a : b;
    int high(int a, int b) => a > b ? a : b;
    for (final d in Difficulty.values) {
      expect(puzzlesFor(d), hasLength(5));
    }
    expect(count(Difficulty.easy, high), 32);
    expect(count(Difficulty.medium, low), 50);
    expect(count(Difficulty.medium, high), 200);
    expect(count(Difficulty.hard, low), 200);
    expect(count(Difficulty.hard, high), 500);
  });

  testWidgets('parça sürüklenip yerine bırakılınca oturur', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Dikey telefon ekranı.
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final puzzle = puzzleCatalog.first;
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: GameScreen(puzzle: puzzle)));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    expect(find.textContaining('0/32 parça'), findsOneWidget);

    final tray = find.byType(Draggable<int>).first;
    final piece = tester.widget<Draggable<int>>(tray).data!;
    final board = tester.renderObject<RenderBox>(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.size == Jigsaw.boardSize,
      ),
    );
    final jigsaw = Jigsaw(puzzle.cols, puzzle.rows, seed: 0);
    final target = board.localToGlobal(jigsaw.center(piece));
    final feedback =
        tester.widget<Draggable<int>>(tray).feedback as CustomPaint;
    // Parça parmağın üstünde durduğu için parmak biraz aşağıya bırakılır.
    final finger = target + Offset(0, feedback.size.height / 2 + 16);

    final gesture = await tester.startGesture(tester.getCenter(tray));
    await gesture.moveBy(const Offset(0, -40));
    await gesture.moveTo(finger);
    await gesture.up();
    await tester.pump();
    expect(find.textContaining('1/32 parça'), findsOneWidget);
  });
}
