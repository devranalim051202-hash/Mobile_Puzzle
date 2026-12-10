import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yapboz/main.dart';
import 'package:yapboz/screens/login_screen.dart';
import 'package:yapboz/services/auth.dart';

import 'fake_auth.dart';

void main() {
  late FakeAuthService auth;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthService();
  });
  tearDown(() => auth.dispose());

  Future<void> enterCredentials(
    WidgetTester tester, {
    String email = 'oyuncu@example.com',
    String password = '123456',
  }) async {
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  Future<void> registerMode(WidgetTester tester) async {
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
  }

  testWidgets('Oturum yokken giriş ekranı gösterilir', (tester) async {
    await tester.pumpWidget(MyApp(auth: auth));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('Geçerli giriş ana ekranı açar', (tester) async {
    await tester.pumpWidget(MyApp(auth: auth));
    await enterCredentials(tester);
    await submit(tester);
    expect(find.text('Oyna'), findsOneWidget);
    expect(auth.calls.single, (
      method: 'signIn',
      email: 'oyuncu@example.com',
      password: '123456',
    ));
  });

  testWidgets('Hatalı giriş mesaj gösterir ve tekrar denenebilir', (
    tester,
  ) async {
    auth.nextError = const AuthException('E-posta ya da şifre hatalı.');
    await tester.pumpWidget(MyApp(auth: auth));
    await enterCredentials(tester);
    await submit(tester);
    expect(find.text('E-posta ya da şifre hatalı.'), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Oyna'), findsNothing);
    await submit(tester);
    expect(find.text('Oyna'), findsOneWidget);
  });

  testWidgets('Geçersiz alanlar servise gönderilmez', (tester) async {
    await tester.pumpWidget(MyApp(auth: auth));
    await enterCredentials(tester, email: 'hatalı', password: '123');
    await submit(tester);
    expect(find.text('Geçerli bir e-posta gir.'), findsOneWidget);
    expect(find.text('Şifre en az 6 karakter olmalı.'), findsOneWidget);
    expect(auth.calls, isEmpty);
    await enterCredentials(tester, email: '', password: '');
    await submit(tester);
    expect(find.text('Geçerli bir e-posta gir.'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('Kayıtta şifreler aynı olmalı', (tester) async {
    await tester.pumpWidget(MyApp(auth: auth));
    await registerMode(tester);
    await enterCredentials(tester);
    await tester.enterText(find.byType(TextFormField).at(2), '654321');
    await submit(tester);
    expect(find.text('Şifreler aynı değil.'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('Başarılı kayıt ana ekranı açar', (tester) async {
    await tester.pumpWidget(MyApp(auth: auth));
    await registerMode(tester);
    await enterCredentials(tester);
    await tester.enterText(find.byType(TextFormField).at(2), '123456');
    await submit(tester);
    expect(find.text('Oyna'), findsOneWidget);
    expect(auth.calls.single.method, 'register');
  });

  testWidgets('Ayarlardan çıkış giriş ekranına döner', (tester) async {
    await auth.signIn('oyuncu@example.com', '123456');
    await tester.pumpWidget(MyApp(auth: auth));
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Çıkış yap'));
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(auth.calls.last.method, 'signOut');
    expect(auth.currentUser, isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Oyna'), findsNothing);
    expect(
      Navigator.of(tester.element(find.byType(LoginScreen))).canPop(),
      isFalse,
    );
  });

  testWidgets('İstek sürerken düğme devre dışı kalır', (tester) async {
    final pending = Completer<void>();
    auth.requestDelay = pending.future;
    await tester.pumpWidget(MyApp(auth: auth));
    await enterCredentials(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(auth.calls, hasLength(1));
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Oyna'), findsOneWidget);
  });
}
