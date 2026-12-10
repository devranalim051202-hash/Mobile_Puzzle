import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

abstract class PersonalImageService {
  static PersonalImageService instance = DevicePersonalImageService();

  Future<Uint8List?> pickFromGallery();
  Future<String> imagesDir();
  Future<String> save(String id, Uint8List bytes);
  Future<void> delete(String fileName);
  Future<bool> exists(String fileName);
}

class DevicePersonalImageService implements PersonalImageService {
  @override
  Future<Uint8List?> pickFromGallery() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    return image?.readAsBytes();
  }

  @override
  Future<String> imagesDir() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory('${documents.path}/kisisel');
    await directory.create(recursive: true);
    return directory.path;
  }

  Future<File> _file(String name) async {
    if (name.contains('/') || name.contains('\\') || name == '..') {
      throw ArgumentError.value(name, 'fileName');
    }
    return File('${await imagesDir()}/$name');
  }

  @override
  Future<String> save(String id, Uint8List bytes) async {
    final name = '${id.startsWith('kisisel_') ? id : 'kisisel_$id'}.jpg';
    await (await _file(name)).writeAsBytes(bytes, flush: true);
    return name;
  }

  @override
  Future<void> delete(String fileName) async {
    final file = await _file(fileName);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<bool> exists(String fileName) async =>
      (await _file(fileName)).exists();
}
