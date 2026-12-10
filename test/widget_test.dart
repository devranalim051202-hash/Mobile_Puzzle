import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yapboz/main.dart';
import 'package:yapboz/models/catalog.dart';
import 'package:yapboz/screens/game_screen.dart';
import 'package:yapboz/screens/puzzle_list_screen.dart';
import 'package:yapboz/services/audio.dart';
import 'package:yapboz/services/progress.dart';

import 'fake_auth.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppAudio.instance.musicOn = true;
    AppAudio.instance.sfxOn = true;
  });

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    for (final difficulty in Difficulty.values) {
      testWidgets('Navigation ${difficulty.label} at $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = FakeAuthService(signedIn: true);
        addTearDown(auth.dispose);
        await tester.pumpWidget(MyApp(auth: auth));
        await tester.ensureVisible(find.text('Oyna'));
        await tester.tap(find.text('Oyna'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(difficulty.label));
        await tester.tap(find.text(difficulty.label));
        await tester.pumpAndSettle();
        expect(find.byType(PuzzleListScreen), findsOneWidget);
        expect(find.text('${difficulty.label} yapbozlar'), findsOneWidget);
        final puzzles = puzzlesFor(difficulty);
        for (final puzzle in puzzles) {
          await tester.scrollUntilVisible(find.text(puzzle.title), 100);
          expect(find.text(puzzle.title), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Settings at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = FakeAuthService(signedIn: true);
      addTearDown(auth.dispose);
      await tester.pumpWidget(MyApp(auth: auth));
      await tester.tap(find.byTooltip('Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.text('Müzik'), findsOneWidget);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(AppAudio.instance.musicOn, isFalse);
      expect(
        tester.widget<Slider>(find.byType(Slider).first).onChanged,
        isNull,
      );
      await tester.ensureVisible(find.text('Ses efektleri'));
      expect(find.text('Ses efektleri'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Progress refreshes after returning from game', (tester) async {
    await ProgressStore.save(
      'kapadokya',
      Set.of(List.generate(13, (i) => i)),
      10,
    );
    final auth = FakeAuthService(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(MyApp(auth: auth));
    await tester.tap(find.text('Oyna'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kolay'));
    await tester.pumpAndSettle();
    expect(find.text('%41'), findsOneWidget);
    await tester.tap(find.text('Kapadokya'));
    // Oyun ekranındaki yükleniyor animasyonu durmadığı için süre ile ilerlet.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsOneWidget);
    await ProgressStore.markCompleted('kapadokya');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('%41'), findsNothing);
  });
}
