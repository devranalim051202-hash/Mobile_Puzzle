import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yapboz/main.dart';
import 'package:yapboz/models/catalog.dart';
import 'package:yapboz/screens/difficulty_screen.dart';
import 'package:yapboz/screens/game_screen.dart';
import 'package:yapboz/screens/home_screen.dart';
import 'package:yapboz/screens/puzzle_list_screen.dart';
import 'package:yapboz/screens/settings_screen.dart';
import 'package:yapboz/services/audio.dart';

/// Oyun ekranındaki yükleniyor animasyonu ve canlı cihaz kare döngüsü nedeniyle
/// pumpAndSettle yerine belirli aralıklarla pump ederek hedef widget'ı bekler.
Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final end = DateTime.now().add(timeout);
  await tester.pump();
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      break;
    }
    await tester.pump(const Duration(seconds: 1));
  }
}

Future<void> _pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Finder _cardForPuzzle(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(Card));

Future<void> _startApp(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  await _pumpUntilFound(tester, find.text('Oyna'));
  await _pumpTransition(tester);
}

Future<void> _openEasyList(WidgetTester tester) async {
  await _startApp(tester);

  await tester.ensureVisible(find.text('Oyna'));
  await tester.tap(find.text('Oyna'));
  await _pumpUntilFound(tester, find.byType(DifficultyScreen));
  await _pumpTransition(tester);

  await tester.ensureVisible(find.text('Kolay'));
  await tester.tap(find.text('Kolay'));
  await _pumpUntilFound(tester, find.byType(PuzzleListScreen));
  await _pumpTransition(tester);

  expect(find.byType(PuzzleListScreen), findsOneWidget);
}

Future<void> _placePiecesWithHint(WidgetTester tester, int count) async {
  final hintButton = find.byTooltip('İpucu: bir parçayı yerleştir');
  for (var i = 0; i < count; i++) {
    expect(hintButton, findsOneWidget);
    await tester.tap(hintButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await AppAudio.instance.init();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await AppAudio.instance.setMusicOn(true);
    await AppAudio.instance.setSfxOn(true);
  });

  testWidgets(
    'Senaryo 1 – Zorluk seçimi: Kolay, Orta ve Zor listelerinde 5 yapboz görünür',
    (tester) async {
      await _startApp(tester);

      await tester.ensureVisible(find.text('Oyna'));
      await tester.tap(find.text('Oyna'));
      await _pumpUntilFound(tester, find.byType(DifficultyScreen));
      await _pumpTransition(tester);

      for (final difficulty in Difficulty.values) {
        await tester.ensureVisible(find.text(difficulty.label));
        await tester.tap(find.text(difficulty.label));
        await _pumpUntilFound(
          tester,
          find.text('${difficulty.label} yapbozlar'),
        );
        await _pumpTransition(tester);

        expect(find.byType(PuzzleListScreen), findsOneWidget);
        expect(find.text('${difficulty.label} yapbozlar'), findsOneWidget);

        final puzzles = puzzlesFor(difficulty);
        expect(puzzles, hasLength(5));

        for (final puzzle in puzzles) {
          await tester.scrollUntilVisible(
            find.text(puzzle.title),
            150,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(puzzle.title), findsOneWidget);
        }

        await tester.pageBack();
        await _pumpUntilFound(tester, find.byType(DifficultyScreen));
        await _pumpTransition(tester);
      }
    },
  );

  testWidgets(
    'Senaryo 2 – Yapboza başlama: Kolay > Kapadokya açılır, süre ve 0/32 parça görünür',
    (tester) async {
      await _openEasyList(tester);

      await tester.tap(find.text('Kapadokya'));
      await _pumpUntilFound(tester, find.textContaining('0/32 parça'));

      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.textContaining('0/32 parça'), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'\d{2}:\d{2}\s+•\s+0/32 parça')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Senaryo 3 – İlerlemeyi kaydetme: ipucu ile parça yerleştirilip çıkınca listede yüzde güncellenir',
    (tester) async {
      await _openEasyList(tester);

      final kapadokyaCard = _cardForPuzzle('Kapadokya');
      await _pumpUntilFound(
        tester,
        find.descendant(of: kapadokyaCard, matching: find.text('%0')),
      );
      expect(
        find.descendant(of: kapadokyaCard, matching: find.text('%0')),
        findsOneWidget,
      );

      await tester.tap(find.text('Kapadokya'));
      await _pumpUntilFound(tester, find.textContaining('0/32 parça'));

      await _placePiecesWithHint(tester, 3);
      expect(find.textContaining('3/32 parça'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pageBack();
      await _pumpUntilFound(
        tester,
        find.descendant(of: kapadokyaCard, matching: find.text('%9')),
      );

      expect(find.byType(PuzzleListScreen), findsOneWidget);
      expect(
        find.descendant(of: kapadokyaCard, matching: find.text('%9')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: kapadokyaCard, matching: find.text('%0')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Senaryo 4 – Devam etme: aynı yapboz tekrar açılınca yerleştirilen parça sayısı korunur',
    (tester) async {
      await _openEasyList(tester);

      await tester.tap(find.text('Kapadokya'));
      await _pumpUntilFound(tester, find.textContaining('0/32 parça'));

      await _placePiecesWithHint(tester, 3);
      expect(find.textContaining('3/32 parça'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pageBack();

      final kapadokyaCard = _cardForPuzzle('Kapadokya');
      await _pumpUntilFound(
        tester,
        find.descendant(of: kapadokyaCard, matching: find.text('%9')),
      );
      await _pumpTransition(tester);
      expect(find.byType(GameScreen), findsNothing);

      await tester.tap(kapadokyaCard);
      await _pumpUntilFound(tester, find.textContaining('/32 parça'));

      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.textContaining('3/32 parça'), findsOneWidget);
      expect(find.textContaining('0/32 parça'), findsNothing);
    },
  );

  testWidgets(
    'Senaryo 5 – Ayarlar: müzik kapatılıp geri dönülünce tekrar açıldığında kapalı kalır',
    (tester) async {
      await _startApp(tester);

      await tester.tap(find.byTooltip('Ayarlar'));
      await _pumpUntilFound(tester, find.byType(SettingsScreen));
      await _pumpTransition(tester);

      expect(find.text('Müzik'), findsOneWidget);
      expect(
        tester.widget<Switch>(find.byType(Switch).first).value,
        isTrue,
      );

      await tester.tap(find.byType(Switch).first);
      await _pumpTransition(tester);

      expect(
        tester.widget<Switch>(find.byType(Switch).first).value,
        isFalse,
      );
      expect(AppAudio.instance.musicOn, isFalse);

      await tester.pageBack();
      await _pumpUntilFound(tester, find.byType(HomeScreen));
      await _pumpTransition(tester);
      expect(find.text('Oyna'), findsOneWidget);

      await tester.tap(find.byTooltip('Ayarlar'));
      await _pumpUntilFound(tester, find.byType(SettingsScreen));
      await _pumpTransition(tester);

      expect(
        tester.widget<Switch>(find.byType(Switch).first).value,
        isFalse,
      );
      expect(
        tester.widget<Slider>(find.byType(Slider).first).onChanged,
        isNull,
      );
    },
  );
}
