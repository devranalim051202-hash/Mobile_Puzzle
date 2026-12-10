import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yapboz/screens/create_puzzle_screen.dart';
import 'package:yapboz/services/ai_suggestion.dart';
import 'package:yapboz/services/personal_images.dart';
import 'package:yapboz/services/personal_puzzles.dart';
import 'package:yapboz/theme.dart';

import 'fake_personal_images.dart';
import 'fake_suggester.dart';

void main() {
  const suggestion = PuzzleSuggestion(
    title: 'Peri Bacaları',
    pieces: 500,
    reason: 'Tekrarlanan kaya desenleri zorluğu artırır.',
  );
  late PuzzleSuggester oldSuggester;
  late PersonalImageService oldImages;
  late PersonalPuzzleRepository oldRepository;
  late FakePersonalImageService images;
  late Completer<PuzzleSuggestion?> pending;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    oldSuggester = PuzzleSuggester.instance;
    oldImages = PersonalImageService.instance;
    oldRepository = PersonalPuzzleStore.repository;
    images = FakePersonalImageService(
      await Directory.systemTemp.createTemp('ai_suggestion_'),
    );
    pending = Completer<PuzzleSuggestion?>();
    PuzzleSuggester.instance = FakePuzzleSuggester(completer: pending);
    PersonalImageService.instance = images;
    PersonalPuzzleStore.repository = LocalPersonalPuzzleRepository();
  });

  tearDown(() async {
    PuzzleSuggester.instance = oldSuggester;
    PersonalImageService.instance = oldImages;
    PersonalPuzzleStore.repository = oldRepository;
    await images.directory.delete(recursive: true);
  });

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const CreatePuzzleScreen()),
              ),
              child: const Text('Yeni yapboz'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Yeni yapboz'));
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Galeriden görsel seç'));
    await tester.tap(find.text('Galeriden görsel seç'));
    // Gerçek dosya okumasını, öneri zaman aşımını ilerletmeden bekle.
    final before = images.picks;
    for (var i = 0; i < 40 && images.picks == before; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  String title(WidgetTester tester) =>
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text;

  void expectPieces(WidgetTester tester, int pieces) {
    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      {pieces},
    );
  }

  // Completer setUp içinde, sahte saatin dışında kuruldu; cevabın ekrana
  // ulaşması için gerçek olay döngüsünü bir tur çalıştır.
  Future<void> answer(WidgetTester tester) async {
    pending.complete(suggestion);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }

  Future<void> choosePieces(WidgetTester tester, int pieces) async {
    await tester.ensureVisible(find.text('$pieces parça'));
    await tester.tap(find.text('$pieces parça'));
    await tester.pump();
  }

  Future<void> create(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Oluştur'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Oluştur'));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CreatePuzzleScreen), findsNothing);
    expect((await PersonalPuzzleStore.repository.list()).length, 1);
  }

  testWidgets('Suggestion visibly fills fields and shows its reason', (
    tester,
  ) async {
    await show(tester);
    await pick(tester);
    expect(find.text('Yapay zekâ öneri hazırlıyor…'), findsOneWidget);
    await answer(tester);
    expect(title(tester), suggestion.title);
    expect(find.text(suggestion.title), findsOneWidget);
    expectPieces(tester, 500);
    expect(find.text('Yapay zekâ önerisi'), findsOneWidget);
    expect(find.text('Peri Bacaları · 500 parça'), findsOneWidget);
    expect(find.text(suggestion.reason), findsOneWidget);
  });

  testWidgets('Edited title survives while suggested pieces apply', (
    tester,
  ) async {
    await show(tester);
    await pick(tester);
    await tester.enterText(find.byType(TextFormField), 'Tatilim');
    await answer(tester);
    expect(title(tester), 'Tatilim');
    expectPieces(tester, 500);
  });

  testWidgets('User piece choice survives the suggestion', (tester) async {
    await show(tester);
    await pick(tester);
    await choosePieces(tester, 32);
    await answer(tester);
    expectPieces(tester, 32);
    expect(title(tester), suggestion.title);
  });

  for (final failure in ['null', 'exception', 'timeout']) {
    testWidgets('$failure keeps manual fields and creation working', (
      tester,
    ) async {
      if (failure != 'timeout') {
        PuzzleSuggester.instance = FakePuzzleSuggester(
          exception: failure == 'exception' ? StateError('test') : null,
        );
      }
      await show(tester);
      await tester.enterText(find.byType(TextFormField), 'Tatilim');
      await choosePieces(tester, 32);
      await pick(tester);
      if (failure == 'timeout') {
        await tester.pump(const Duration(seconds: 21));
      }
      expect(
        find.text('Öneri alınamadı, kendin seçebilirsin.'),
        findsOneWidget,
      );
      expect(title(tester), 'Tatilim');
      expectPieces(tester, 32);
      await create(tester);
      final saved = (await PersonalPuzzleStore.repository.list()).single;
      expect(saved.title, 'Tatilim');
      expect(saved.pieces, 32);
      if (!pending.isCompleted) await answer(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Late answer for replaced image is ignored', (tester) async {
    await show(tester);
    await pick(tester);
    const replacement = PuzzleSuggestion(
      title: 'Yeni Görsel',
      pieces: 32,
      reason: 'Belirgin renkler.',
    );
    PuzzleSuggester.instance = FakePuzzleSuggester(result: replacement);
    await pick(tester);
    await answer(tester);
    expect(title(tester), replacement.title);
    expectPieces(tester, 32);
    expect(find.text(replacement.reason), findsOneWidget);
    expect(find.text(suggestion.reason), findsNothing);
  });

  testWidgets('Apply restores both suggestion fields', (tester) async {
    await show(tester);
    await pick(tester);
    await answer(tester);
    await tester.enterText(find.byType(TextFormField), 'Tatilim');
    await choosePieces(tester, 32);
    await tester.ensureVisible(find.text('Öneriyi uygula'));
    await tester.tap(find.text('Öneriyi uygula'));
    await tester.pump();
    expect(title(tester), suggestion.title);
    expectPieces(tester, 500);
  });

  testWidgets('New image replaces unedited AI title and resets piece choice', (
    tester,
  ) async {
    await show(tester);
    await pick(tester);
    await answer(tester);
    await choosePieces(tester, 32);
    PuzzleSuggester.instance = FakePuzzleSuggester(
      result: const PuzzleSuggestion(
        title: 'Deniz',
        pieces: 100,
        reason: 'Mavi alanlar.',
      ),
    );
    await pick(tester);
    expect(title(tester), 'Deniz');
    expectPieces(tester, 100);
  });

  testWidgets(
    'Creation works while waiting and disposed screen ignores answer',
    (tester) async {
      await show(tester);
      await pick(tester);
      await create(tester);
      await answer(tester);
      expect(tester.takeException(), isNull);
      final saved = (await PersonalPuzzleStore.repository.list()).single;
      expect(saved.title, 'Yapbozum');
      expect(saved.pieces, 100);
    },
  );
}
