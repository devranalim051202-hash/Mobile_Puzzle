import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const _wood = Color(0xFF2A1C12);
const amber = Color(0xFFFFB74D);

/// Giriş görseliyle uyumlu koyu ve sıcak tema.
final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: amber,
        brightness: Brightness.dark,
      ).copyWith(
        primary: amber,
        onPrimary: const Color(0xFF3A2200),
        surface: _wood,
      ),
  scaffoldBackgroundColor: _wood,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    foregroundColor: Colors.white,
    elevation: 0,
    scrolledUnderElevation: 0,
    systemOverlayStyle: SystemUiOverlayStyle.light,
  ),
  cardTheme: CardThemeData(
    color: const Color(0xCC1F150E),
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 64),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
    ),
  ),
);

/// Menü ekranlarının arka planı: giriş görseli, okunabilsin diye karartılmış.
class WarmBackdrop extends StatelessWidget {
  const WarmBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset('assets/ui/home.webp', fit: BoxFit.cover),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xCC1A110A), Color(0xE61A110A)],
          ),
        ),
      ),
      child,
    ],
  );
}

/// Başlıklı, giriş görselini arka plan alan menü ekranı.
class WarmScaffold extends StatelessWidget {
  const WarmScaffold({super.key, required this.title, required this.body});
  final String title;
  final Widget body;
  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(title: Text(title)),
    body: WarmBackdrop(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: kToolbarHeight),
          child: body,
        ),
      ),
    ),
  );
}

/// Küçük ekranlarda menüler kaydırılabilir.
class MenuBody extends StatelessWidget {
  const MenuBody({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
