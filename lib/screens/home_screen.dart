import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/audio.dart';
import 'difficulty_screen.dart';
import 'settings_screen.dart';

/// Giriş ekranı: tam ekran görsel, ortada Oyna, sağ üstte ayarlar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  void _open(BuildContext context, Widget screen) {
    AppAudio.instance.playClick();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: const Color(0xFF3A2A1D),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/ui/home.webp', fit: BoxFit.cover),
          SafeArea(
            child: Stack(
              children: [
                Align(
                  alignment: const Alignment(0, -0.76),
                  child: Text(
                    'Yapboz',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      shadows: const [
                        Shadow(blurRadius: 16, color: Colors.black87),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB74D),
                      foregroundColor: const Color(0xFF3A2200),
                      minimumSize: const Size(220, 72),
                      shape: const StadiumBorder(),
                      elevation: 10,
                      textStyle: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => _open(context, const DifficultyScreen()),
                    icon: const Icon(Icons.play_arrow_rounded, size: 34),
                    label: const Text('Oyna'),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    tooltip: 'Ayarlar',
                    iconSize: 30,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _open(context, const SettingsScreen()),
                    icon: const Icon(Icons.settings_rounded),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
