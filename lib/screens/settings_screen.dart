import 'package:material_ui/material_ui.dart';

import '../services/audio.dart';
import '../theme.dart';
import 'auth_gate.dart';
import 'credits_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final audio = AppAudio.instance;
    return WarmScaffold(
      title: 'Ayarlar',
      body: ListenableBuilder(
        listenable: audio,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section(
              'Müzik',
              audio.musicOn,
              audio.musicVolume,
              audio.setMusicOn,
              audio.setMusicVolume,
            ),
            const SizedBox(height: 16),
            _section(
              'Ses efektleri',
              audio.sfxOn,
              audio.sfxVolume,
              audio.setSfxOn,
              audio.setSfxVolume,
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Fotoğraf kaynakları'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CreditsScreen(),
                  ),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Çıkış yap'),
                onTap: () async {
                  await AuthScope.of(context).signOut();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(
    String title,
    bool enabled,
    double volume,
    ValueChanged<bool> onToggle,
    ValueChanged<double> onVolume,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(title),
            value: enabled,
            onChanged: onToggle,
          ),
          Text('Ses düzeyi: %${(volume * 100).round()}'),
          Slider(
            value: volume,
            label: '%${(volume * 100).round()}',
            semanticFormatterCallback: (value) =>
                '$title yüzde ${(value * 100).round()}',
            onChanged: enabled ? onVolume : null,
          ),
        ],
      ),
    ),
  );
}
