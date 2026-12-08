import 'package:material_ui/material_ui.dart';

import '../services/audio.dart';
import '../theme.dart';
import 'difficulty_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  void _open(BuildContext context, Widget screen) {
    AppAudio.instance.playClick();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: MenuBody(
      children: [
        Icon(
          Icons.extension_rounded,
          size: 88,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 20),
        Text(
          'Yapboz',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displayMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Parçaları birleştir, dünyayı keşfet!',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        FilledButton.icon(
          onPressed: () => _open(context, const DifficultyScreen()),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Oyna'),
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: () => _open(context, const SettingsScreen()),
          icon: const Icon(Icons.settings_rounded),
          label: const Text('Ayarlar'),
        ),
      ],
    ),
  );
}
