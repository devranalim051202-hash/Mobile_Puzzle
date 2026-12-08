import 'package:flutter/foundation.dart';

/// Ses ayarları ve ses çalma. Şimdilik sadece arayüz; çalma kısmı eklenecek.
class AppAudio extends ChangeNotifier {
  AppAudio._();
  static final AppAudio instance = AppAudio._();

  bool musicOn = true;
  bool sfxOn = true;
  double musicVolume = 0.5;
  double sfxVolume = 0.8;

  Future<void> init() async {}
  Future<void> setMusicOn(bool value) async {}
  Future<void> setSfxOn(bool value) async {}
  Future<void> setMusicVolume(double value) async {}
  Future<void> setSfxVolume(double value) async {}

  void playClick() {}
  void playSnap() {}
  void playWin() {}
}
