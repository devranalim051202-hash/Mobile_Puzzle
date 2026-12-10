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

  Widget _buildImageSection(BuildContext context) {
    if (_image == null) {
      return Material(
        color: const Color(0xCC1F150E),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _saving ? null : _pick,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x66FFB74D), width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x24FFB74D),
                    border: Border.all(color: const Color(0x55FFB74D)),
                  ),
                  child: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 32,
                    color: amber,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Yapboz için bir fotoğraf seç',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: amber,
                    backgroundColor: const Color(0x1FFFB74D),
                    side: const BorderSide(color: Color(0x88FFB74D)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _saving ? null : _pick,
                  icon: const Icon(Icons.photo_library_outlined, size: 20),
                  label: const Text('Galeriden görsel seç'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x73FFB74D), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.memory(_image!, fit: BoxFit.cover, cacheWidth: 1024),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: amber,
            backgroundColor: const Color(0xCC1F150E),
            side: const BorderSide(color: Color(0x66FFB74D)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: _saving ? null : _pick,
          icon: const Icon(Icons.photo_library_outlined, size: 20),
          label: const Text('Galeriden görsel seç'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(16);
    return WarmScaffold(
      title: 'Yeni yapboz',
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildImageSection(context),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _title,
                    enabled: !_saving,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Başlık',
                      labelStyle: const TextStyle(color: Colors.white70),
                      floatingLabelStyle: const TextStyle(color: amber),
                      prefixIcon: const Icon(
                        Icons.title_rounded,
                        color: amber,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: const Color(0xCC1F150E),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: borderRadius,
                        borderSide: const BorderSide(color: Color(0x40FFFFFF)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: borderRadius,
                        borderSide: const BorderSide(color: amber, width: 1.5),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: borderRadius,
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: borderRadius,
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.error,
                          width: 1.5,
                        ),
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: borderRadius,
                        borderSide: const BorderSide(color: Color(0x26FFFFFF)),
                      ),
                    ),
                    onChanged: (_) => _uneditedAiTitle = null,
                    validator: (value) {
                      final length = (value ?? '').trim().length;
                      return length < 1 || length > 60
                          ? 'Başlık 1–60 karakter olmalı.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Parça sayısı',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    style: SegmentedButton.styleFrom(
                      backgroundColor: const Color(0xCC1F150E),
                      foregroundColor: Colors.white70,
                      selectedBackgroundColor: amber,
                      selectedForegroundColor: const Color(0xFF3A2200),
                      side: const BorderSide(color: Color(0x55FFB74D)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x22FFB74D),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0x59FFB74D)),
                        ),
                        child: const Row(
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: amber,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Yapay zekâ öneri hazırlıyor…',
                                style: TextStyle(
                                  color: Color(0xFFFFE0B2),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_suggestion case final suggestion?)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0x36FFB74D), Color(0xD924170E)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xB3FFB74D),
                            width: 1.5,
                          ),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0x33FFB74D),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.auto_awesome,
                                    color: amber,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Yapay zekâ önerisi',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: amber,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${suggestion.title} · ${suggestion.pieces} parça',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              suggestion.reason,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: const Color(0xEBFFF3E0),
                                    height: 1.45,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: amber,
                                  backgroundColor: const Color(0x22FFB74D),
                                  side: const BorderSide(
                                    color: Color(0x99FFB74D),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                        _title.text = suggestion.title;
                                        _uneditedAiTitle = suggestion.title;
                                        _pieces = suggestion.pieces;
                                      }),
                                icon: const Icon(
                                  Icons.auto_fix_high_rounded,
                                  size: 18,
                                ),
                                label: const Text('Öneriyi uygula'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_suggestionFailed)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xB31F150E),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0x3BFFFFFF)),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: Color(0xCCFFD180),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Öneri alınamadı, kendin seçebilirsin.',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x29FF5252),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0x66FF5252)),
                        ),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: amber,
                      foregroundColor: const Color(0xFF3A2200),
                      disabledBackgroundColor: const Color(0x38FFB74D),
                      disabledForegroundColor: Colors.white38,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _image == null || _saving ? null : _create,
                    child: Text(_saving ? 'Kaydediliyor…' : 'Oluştur'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
