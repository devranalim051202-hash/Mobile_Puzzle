import 'package:flutter_test/flutter_test.dart';
import 'package:yapboz/models/catalog.dart';
import 'package:yapboz/services/level_locks.dart';
import 'package:yapboz/services/progress.dart';

void main() {
  const done = PuzzleProgress(completed: true);

  test('yeni kurulumda her zorlukta yalnızca ilk yapboz açık', () {
    for (final difficulty in Difficulty.values) {
      final list = puzzlesFor(difficulty);
      expect(LevelLocks.isUnlocked(list.first, {}), isTrue);
      for (final puzzle in list.skip(1)) {
        expect(LevelLocks.isUnlocked(puzzle, {}), isFalse, reason: puzzle.id);
      }
    }
  });

  test('bir yapboz bitince yalnızca sıradaki açılır', () {
    final list = puzzlesFor(Difficulty.easy);
    final progress = {list[0].id: done};
    expect(LevelLocks.isUnlocked(list[1], progress), isTrue);
    expect(LevelLocks.isUnlocked(list[2], progress), isFalse);
  });

  test('yarım kalan yapboz sıradakini açmaz', () {
    final list = puzzlesFor(Difficulty.easy);
    final progress = {
      list[0].id: const PuzzleProgress(placed: {1, 2, 3}),
    };
    expect(LevelLocks.isUnlocked(list[1], progress), isFalse);
  });

  test('zorlukların ilerlemesi birbirinden bağımsız', () {
    final easy = puzzlesFor(Difficulty.easy);
    final medium = puzzlesFor(Difficulty.medium);
    final progress = {for (final p in easy) p.id: done};
    expect(LevelLocks.isUnlocked(medium[1], progress), isFalse);
  });

  test('bitirilmiş yapboz tekrar oynanabilir', () {
    final list = puzzlesFor(Difficulty.hard);
    expect(LevelLocks.isUnlocked(list[3], {list[3].id: done}), isTrue);
  });

  test('önceki yapboz doğru bulunur', () {
    final list = puzzlesFor(Difficulty.medium);
    expect(LevelLocks.previous(list.first), isNull);
    expect(LevelLocks.previous(list[2])?.id, list[1].id);
  });
}
