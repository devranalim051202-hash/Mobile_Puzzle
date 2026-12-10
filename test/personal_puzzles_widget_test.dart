import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yapboz/screens/create_puzzle_screen.dart';
import 'package:yapboz/screens/difficulty_screen.dart';
import 'package:yapboz/screens/game_screen.dart';
import 'package:yapboz/screens/my_puzzles_screen.dart';
import 'package:yapboz/services/ai_suggestion.dart';
import 'package:yapboz/services/personal_images.dart';
import 'package:yapboz/services/personal_puzzles.dart';
import 'package:yapboz/services/progress.dart';
import 'package:yapboz/services/puzzle_image.dart';
import 'package:yapboz/theme.dart';

import 'fake_personal_images.dart';
import 'fake_suggester.dart';

void main() {
  late PersonalImageService oldImages;
  late PersonalPuzzleRepository oldRepository;
  late ProgressRepository oldProgress;
  late FakePersonalImageService images;
  late PuzzleSuggester oldSuggester;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    oldSuggester = PuzzleSuggester.instance;
    PuzzleSuggester.instance = FakePuzzleSuggester();
    oldImages = PersonalImageService.instance;
    oldRepository = PersonalPuzzleStore.repository;
    oldProgress = ProgressStore.repository;
    images = FakePersonalImageService(
      await Directory.systemTemp.createTemp('personal_puzzles_'),
    );
    PersonalImageService.instance = images;
    PersonalPuzzleStore.repository = LocalPersonalPuzzleRepository();
    ProgressStore.repository = LocalProgressRepository();
  });
  tearDown(() async {
    PuzzleSuggester.instance = oldSuggester;
    for (final p in await PersonalPuzzleStore.repository.list()) {
      PuzzleImages.forget(p.id);
    }
    PersonalImageService.instance = oldImages;
    PersonalPuzzleStore.repository = oldRepository;
    ProgressStore.repository = oldProgress;
    // Windows, çözülmekte olan resim dosyasını kısa süre kilitli tutabilir.
    try {
      await images.directory.delete(recursive: true);
    } on FileSystemException {
      // Geçici klasör; silinemezse sorun değil.
    }
  });

  /// Dosya işlemleri gerçek zamanda biter; her adımı bekleyip ekranı günceller.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
    }
  }

  Future<void> show(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(MaterialApp(theme: appTheme, home: screen));
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.tap(find.text('Galeriden görsel seç'));
    });
    await settle(tester);
  }

  Future<void> seed({bool file = true}) async {
    if (file) await images.save('personal', (await images.pickFromGallery())!);
    await PersonalPuzzleStore.repository.add(
      PersonalPuzzle(
        id: 'personal',
        title: 'Fotoğrafım',
        pieces: 32,
        imageFile: 'personal.jpg',
        createdAt: DateTime.now(),
      ),
    );
  }

  testWidgets('Difficulty links to personal puzzles', (tester) async {
    await show(tester, const DifficultyScreen());
    expect(find.text('Yapbozlarım'), findsOneWidget);
    await tester.tap(find.text('Yapbozlarım'));
    await settle(tester);
    expect(find.byType(MyPuzzlesScreen), findsOneWidget);
    expect(find.text('Henüz kendi yapbozun yok.'), findsOneWidget);
  });

  testWidgets('Pick, title, 32 pieces and create adds a card', (tester) async {
    await show(tester, const MyPuzzlesScreen());
    await tester.tap(find.text('Yeni yapboz'));
    await settle(tester);
    await pick(tester);
    await tester.enterText(find.byType(TextFormField), '  Tatilim  ');
    await tester.ensureVisible(find.text('32 parça'));
    await tester.tap(find.text('32 parça'));
    await tester.ensureVisible(find.text('Oluştur'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Oluştur'));
    });
    await settle(tester);
    expect(find.byType(CreatePuzzleScreen), findsNothing);
    expect(find.text('Tatilim'), findsOneWidget);
    expect(find.text('32 parça'), findsOneWidget);
    final p = (await PersonalPuzzleStore.repository.list()).single;
    expect(p.pieces, 32);
    expect(await tester.runAsync(() => images.exists(p.imageFile)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelled picker keeps create disabled', (tester) async {
    images.cancel = true;
    await show(tester, const CreatePuzzleScreen());
    await pick(tester);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Oluştur'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('Delete requires confirmation and removes card, file, progress', (
    tester,
  ) async {
    await tester.runAsync(() => seed());
    await ProgressStore.save('personal', {1, 2}, 10);
    await show(tester, const MyPuzzlesScreen());
    await tester.tap(find.byTooltip('Yapbozu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('Fotoğrafım'), findsOneWidget);
    await tester.tap(find.byTooltip('Yapbozu sil'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Sil'));
    });
    await settle(tester);
    expect(find.text('Fotoğrafım'), findsNothing);
    expect(await tester.runAsync(() => images.exists('personal.jpg')), isFalse);
    expect(await PersonalPuzzleStore.repository.list(), isEmpty);
    expect((await ProgressStore.load('personal')).placed, isEmpty);
  });

  testWidgets('Missing local image is not playable', (tester) async {
    await seed(file: false);
    await show(tester, const MyPuzzlesScreen());
    expect(find.text('Bu cihazda görsel yok'), findsOneWidget);
    await tester.tap(find.text('Fotoğrafım'));
    await tester.pump();
    expect(find.byType(GameScreen), findsNothing);
  });

  testWidgets('Personal game opens and progress refreshes on return', (
    tester,
  ) async {
    await tester.runAsync(() => seed());
    await ProgressStore.save('personal', {1, 2}, 10);
    await show(tester, const MyPuzzlesScreen());
    expect(find.text('%6'), findsOneWidget);
    await tester.runAsync(() async {
      await PuzzleImages.load(
        (await PersonalPuzzleStore.repository.list()).single.toPuzzleInfo(
          images.directory.path,
        ),
      );
    });
    await tester.tap(find.text('Fotoğrafım'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsOneWidget);
    await ProgressStore.markCompleted('personal');
    await tester.pageBack();
    await settle(tester);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('Invalid title and save failure remain editable', (tester) async {
    await show(tester, const CreatePuzzleScreen());
    await pick(tester);
    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.ensureVisible(find.text('Oluştur'));
    await tester.tap(find.text('Oluştur'));
    await tester.pump();
    expect(find.text('Başlık 1–60 karakter olmalı.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Tatil');
    images.failSave = true;
    await tester.ensureVisible(find.text('Oluştur'));
    await tester.tap(find.text('Oluştur'));
    await settle(tester);
    expect(find.text('Kaydedilemedi.'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Oluştur'))
          .onPressed,
      isNotNull,
    );
  });
}
