import 'package:material_ui/material_ui.dart';

import '../models/photo_credits.dart';

/// Fotoğrafçı adları ve lisanslar.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Fotoğraf kaynakları')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Fotoğraflar Wikimedia Commons sitesinden alınmıştır. '
            'Küçültülmüş ve oyun için kırpılmıştır.',
          ),
          const SizedBox(height: 12),
          for (final credit in photoCredits)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      credit.place,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text('${credit.author} · ${credit.license}'),
                    const SizedBox(height: 4),
                    SelectableText(
                      '${credit.source}\n${credit.licenseUrl}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
