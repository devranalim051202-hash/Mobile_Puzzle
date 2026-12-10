import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';
import '../services/ai_suggestion.dart';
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
  final _title = TextEditingController(text: 'Yapbozum');
  String? _uneditedAiTitle;
  PuzzleSuggestion? _suggestion;
  bool _suggesting = false;
  bool _suggestionFailed = false;
  bool _piecesEdited = false;
  int _request = 0;
  int _pieces = 100;
  Uint8List? _image;
  bool _saving = false;
  String? _error;

  Future<void> _pick() async {
    try {
      final bytes = await PersonalImageService.instance.pickFromGallery();
      if (!mounted || bytes == null) return;
      final request = ++_request;
      setState(() {
        _image = bytes;
        _piecesEdited = false;
        _suggestion = null;
        _suggestionFailed = false;
        _suggesting = true;
      });
      unawaited(_suggest(bytes, request));
    } catch (_) {
      if (mounted) setState(() => _error = 'Görsel seçilemedi.');
    }
  }

  Future<void> _suggest(Uint8List bytes, int request) async {
    PuzzleSuggestion? suggestion;
    try {
      suggestion = await PuzzleSuggester.instance
          .suggest(bytes)
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      // An unavailable suggestion never prevents manual creation.
    }
    if (!mounted || request != _request) return;
    setState(() {
      _suggesting = false;
      _suggestion = suggestion;
      _suggestionFailed = suggestion == null;
      // Kaydedilirken gelen öneri, gönderilmiş alanları değiştirmesin.
      if (suggestion != null && !_saving) {
        if (!_piecesEdited) _pieces = suggestion.pieces;
        if (_title.text == 'Yapbozum' || _title.text == _uneditedAiTitle) {
          _title.text = suggestion.title;
          _uneditedAiTitle = suggestion.title;
        }
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving || _image == null || !_form.currentState!.validate()) return;
    final title = _title.text.trim();
    final pieces = _pieces;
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
          title: title,
          pieces: pieces,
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
            controller: _title,
            enabled: !_saving,
            decoration: const InputDecoration(labelText: 'Başlık'),
            onChanged: (_) => _uneditedAiTitle = null,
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
                : (values) => setState(() {
                    _pieces = values.single;
                    _piecesEdited = true;
                  }),
          ),
          if (_suggesting)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Text('Yapay zekâ öneri hazırlıyor…')),
                ],
              ),
            ),
          if (_suggestion case final suggestion?)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Yapay zekâ önerisi',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('${suggestion.title} · ${suggestion.pieces} parça'),
                      Text(suggestion.reason),
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() {
                                _title.text = suggestion.title;
                                _uneditedAiTitle = suggestion.title;
                                _pieces = suggestion.pieces;
                              }),
                        child: const Text('Öneriyi uygula'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_suggestionFailed)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text('Öneri alınamadı, kendin seçebilirsin.'),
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
