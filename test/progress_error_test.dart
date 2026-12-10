import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yapboz/models/catalog.dart';
import 'package:yapboz/screens/game_screen.dart';
import 'package:yapboz/services/progress.dart';

class FailingProgressRepository implements ProgressRepository {
  final saves = <({Set<int> placed, int seconds})>[];

  @override
  Future<PuzzleProgress> load(String id) async => const PuzzleProgress();

  @override
  Future<void> save(String id, Set<int> placed, int seconds) async {
    saves.add((placed: {...placed}, seconds: seconds));
    throw StateError('Save failed');
  }

  @override
  Future<void> markCompleted(String id) async {}

  @override
  Future<void> reset(String id) async {}
}

void main() {
  tearDown(() => ProgressStore.repository = LocalProgressRepository());

  testWidgets('Hint save failure shows an error and retries the same save', (
    tester,
  ) async {
    final repository = FailingProgressRepository();
    ProgressStore.repository = repository;
    final puzzle = puzzleCatalog.first;
    // Resim gerçek zamanlı yüklenir; oyunun açılmasını bekle.
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: GameScreen(puzzle: puzzle)));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    expect(find.textContaining('0/32 parça'), findsOneWidget);
    await tester.tap(find.byTooltip('İpucu: bir parçayı yerleştir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('İlerleme kaydedilemedi.'), findsOneWidget);
    expect(repository.saves, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repository.saves, hasLength(2));
    expect(repository.saves.last.placed, repository.saves.first.placed);
    expect(repository.saves.last.seconds, repository.saves.first.seconds);
    expect(find.text('İlerleme kaydedilemedi.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
