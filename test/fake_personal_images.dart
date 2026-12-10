import 'dart:io';
import 'dart:typed_data';

import 'package:yapboz/services/personal_images.dart';

class FakePersonalImageService implements PersonalImageService {
  FakePersonalImageService(this.directory);
  final Directory directory;
  bool cancel = false;
  bool failSave = false;

  @override
  Future<Uint8List?> pickFromGallery() async =>
      cancel ? null : File('assets/images/kapadokya.jpg').readAsBytes();
  @override
  Future<String> imagesDir() async => directory.path;
  @override
  Future<String> save(String id, Uint8List bytes) async {
    if (failSave) throw const FileSystemException('test');
    final name = '$id.jpg';
    await File('${directory.path}/$name').writeAsBytes(bytes);
    return name;
  }

  @override
  Future<bool> exists(String fileName) =>
      File('${directory.path}/$fileName').exists();
  @override
  Future<void> delete(String fileName) async {
    final file = File('${directory.path}/$fileName');
    if (await file.exists()) await file.delete();
  }
}
