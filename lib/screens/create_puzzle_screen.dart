import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import '../services/firestore_personal_puzzles.dart';
import '../services/personal_images.dart';
import '../services/personal_puzzles.dart';
import '../theme.dart';

class CreatePuzzleScreen extends StatefulWidget {
  const CreatePuzzleScreen({super.key});

  @override
  State<CreatePuzzleScreen> createState() => _CreatePuzzleScreenState();
}

class _CreatePuzzleScreenState extends State<CreatePuzzleScreen> {
  final _form = GlobalKey<FormState>();
  String _title = 'Yapbozum';
  int _pieces = 100;
  Uint8List? _image;
  bool _saving = false;
  String? _error;

  Future<void> _pick() async {
    try {
      final bytes = await PersonalImageService.instance.pickFromGallery();
      if (mounted && bytes != null) setState(() => _image = bytes);
    } catch (_) {
      if (mounted) setState(() => _error = 'Görsel seçilemedi.');
    }
  }

  Future<void> _create() async {
    if (_saving || _image == null || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = PersonalPuzzleStore.repository;
    final messenger = ScaffoldMessenger.of(context);
    final images = PersonalImageService.instance;
    String? file;
    // Kayıt yazılamazsa görsel dosyası telefonda sahipsiz kalmasın.
    void discardImage() {
      final saved = file;
      if (saved != null) unawaited(images.delete(saved).catchError((_) {}));
    }

    try {
      final now = DateTime.now();
      final id = 'kisisel_${now.millisecondsSinceEpoch}';
      file = await images.save(id, _image!);
      final write = repository.add(
        PersonalPuzzle(
          id: id,
          title: _title.trim(),
          pieces: _pieces,
          imageFile: file,
          createdAt: now,
        ),
      );
      if (repository is FirestorePersonalPuzzleRepository) {
        unawaited(
          write.catchError((Object _) {
            discardImage();
            if (messenger.mounted) {
              messenger.showSnackBar(
                const SnackBar(content: Text('Kaydedilemedi.')),
              );
            }
          }),
        );
      } else {
        await write;
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      discardImage();
      if (mounted) {
        setState(() {
          _error = 'Kaydedilemedi.';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => WarmScaffold(
    title: 'Yeni yapboz',
    body: Form(
      key: _form,
      child: MenuBody(
        children: [
          OutlinedButton.icon(
            onPressed: _saving ? null : _pick,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Galeriden görsel seç'),
          ),
          if (_image != null) ...[
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.memory(_image!, fit: BoxFit.cover, cacheWidth: 1024),
            ),
          ],
          const SizedBox(height: 16),
          TextFormField(
            initialValue: _title,
            enabled: !_saving,
            decoration: const InputDecoration(labelText: 'Başlık'),
            onChanged: (value) => _title = value,
            validator: (value) {
              final length = (value ?? '').trim().length;
              return length < 1 || length > 60
                  ? 'Başlık 1–60 karakter olmalı.'
                  : null;
            },
          ),
          const SizedBox(height: 16),
          SegmentedButton<int>(
            segments: [
              for (final count in personalPieceCounts.keys)
                ButtonSegment(value: count, label: Text('$count parça')),
            ],
            selected: {_pieces},
            showSelectedIcon: false,
            onSelectionChanged: _saving
                ? null
                : (values) => setState(() => _pieces = values.single),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _image == null || _saving ? null : _create,
            child: Text(_saving ? 'Kaydediliyor…' : 'Oluştur'),
          ),
        ],
      ),
    ),
  );
}
