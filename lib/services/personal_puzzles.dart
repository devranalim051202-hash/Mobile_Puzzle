import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/catalog.dart';

/// Kullanıcının kendi görselinden oluşturduğu yapbozun kaydı.
/// Görsel dosyası telefonda kalır (ücretsiz Firebase planı); kayıtta yalnızca
/// dosyanın adı tutulur.
class PersonalPuzzle {
  const PersonalPuzzle({
    required this.id,
    required this.title,
    required this.pieces,
    required this.imageFile,
    required this.createdAt,
  });

  final String id;
  final String title;

  /// 32, 100 ya da 500 (bkz. personalPieceCounts).
  final int pieces;

  /// Uygulama klasöründeki görsel dosyasının adı, ör. `kisisel_123.jpg`.
  final String imageFile;
  final DateTime createdAt;

  /// [imagesDir] kişisel görsellerin bulunduğu klasördür.
  PuzzleInfo toPuzzleInfo(String imagesDir) => PuzzleInfo.personal(
    id: id,
    title: title,
    pieces: pieces,
    imagePath: '$imagesDir/$imageFile',
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'pieces': pieces,
    'imageFile': imageFile,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  /// Yalnızca düz dosya adı; klasör ayracı ya da '..' kabul edilmez.
  static final _safeFileName = RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9_.-]{0,99}$');
  static const _maxEpochMs = 8640000000000000;

  /// Bozuk ya da eksik kayıt için null döner.
  static PersonalPuzzle? fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final title = json['title'];
    final pieces = json['pieces'];
    final imageFile = json['imageFile'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        title is! String ||
        pieces is! int ||
        !personalPieceCounts.containsKey(pieces) ||
        imageFile is! String ||
        !_safeFileName.hasMatch(imageFile)) {
      return null;
    }
    return PersonalPuzzle(
      id: id,
      title: title,
      pieces: pieces,
      imageFile: imageFile,
      createdAt: createdAt is int && createdAt.abs() < _maxEpochMs
          ? DateTime.fromMillisecondsSinceEpoch(createdAt)
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Kişisel yapboz kayıtlarının saklandığı yer: telefon ya da Firestore.
abstract class PersonalPuzzleRepository {
  /// En yeni önce.
  Future<List<PersonalPuzzle>> list();
  Future<void> add(PersonalPuzzle puzzle);
  Future<void> remove(String id);
}

/// Telefonda saklar. Giriş yapılmamışken ve testlerde kullanılır.
class LocalPersonalPuzzleRepository implements PersonalPuzzleRepository {
  static const _key = 'personal_puzzles';

  Future<List<PersonalPuzzle>> _read(SharedPreferences prefs) async => [
    for (final raw in prefs.getStringList(_key) ?? const <String>[])
      ?_decode(raw),
  ];

  static PersonalPuzzle? _decode(String raw) {
    try {
      return PersonalPuzzle.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(SharedPreferences prefs, List<PersonalPuzzle> all) =>
      prefs.setStringList(_key, [for (final p in all) jsonEncode(p.toJson())]);

  @override
  Future<List<PersonalPuzzle>> list() async {
    final all = await _read(await SharedPreferences.getInstance());
    return all..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> add(PersonalPuzzle puzzle) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await _read(prefs)
      ..removeWhere((p) => p.id == puzzle.id)
      ..add(puzzle);
    await _write(prefs, all);
  }

  @override
  Future<void> remove(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await _write(prefs, (await _read(prefs))..removeWhere((p) => p.id == id));
  }
}

/// Ekranların kullandığı giriş noktası. Oturum açılınca [repository]
/// kullanıcının bulut kaydına çevrilir (bkz. AuthGate).
class PersonalPuzzleStore {
  static PersonalPuzzleRepository repository = LocalPersonalPuzzleRepository();
}
