import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppAudio extends ChangeNotifier with WidgetsBindingObserver {
  AppAudio._();
  static final AppAudio instance = AppAudio._();

  bool musicOn = true;
  bool sfxOn = true;
  double musicVolume = 0.5;
  double sfxVolume = 0.8;

  AudioPlayer? _music;
  AudioPlayer? _effects;
  SharedPreferences? _prefs;
  Future<void>? _initializing;
  Future<void> _queue = Future.value();
  bool _ready = false;
  bool _foreground = true;
  bool _userTapped = false;
  bool _musicLoaded = false;

  Future<void> init() => _initializing ??= _init();
  Future<void> _init() async {
    // Efekt sesleri arka plan müziğini susturmasın.
    await _safe(() async {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
    });
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    await _safe(() async {
      _prefs = await SharedPreferences.getInstance();
      musicOn = _prefs!.getBool('musicOn') ?? true;
      sfxOn = _prefs!.getBool('sfxOn') ?? true;
      musicVolume = _volume(_prefs!.getDouble('musicVolume') ?? 0.5);
      sfxVolume = _volume(_prefs!.getDouble('sfxVolume') ?? 0.8);
    });
    _ready = true;
    notifyListeners();
    unawaited(_syncMusic());
  }

  double _volume(double value) => value.isFinite ? value.clamp(0.0, 1.0) : 0.0;

  // Eklenti ve platform hataları oyunu durdurmamalı.
  Future<void> _safe(Future<void> Function() action) {
    final done = Completer<void>();
    runZonedGuarded(
      () async {
        try {
          await action();
        } catch (_) {
          /* Sessizce devam et. */
        } finally {
          if (!done.isCompleted) done.complete();
        }
      },
      (error, stack) {
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  Future<void> _syncMusic() {
    _queue = _queue.then(
      (_) => _safe(() async {
        if (!_ready) return;
        if (!musicOn || !_foreground || (kIsWeb && !_userTapped)) {
          await _music?.pause();
          return;
        }
        final player = _music ??= (AudioPlayer()..positionUpdater = null);
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(musicVolume);
        if (!_musicLoaded) {
          await player.setSource(AssetSource('sounds/music.wav'));
          _musicLoaded = true;
        }
        // Yükleme sırasında uygulama arka plana geçmiş olabilir.
        if (musicOn && _foreground) await player.resume();
      }),
    );
    return _queue;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    unawaited(_syncMusic());
    if (!_foreground) {
      unawaited(
        _safe(() async {
          await _effects?.stop();
        }),
      );
    }
  }

  Future<void> setMusicOn(bool value) async {
    _userTapped = true;
    musicOn = value;
    notifyListeners();
    await _safe(() async {
      await _prefs?.setBool('musicOn', value);
    });
    await _syncMusic();
  }

  Future<void> setSfxOn(bool value) async {
    _userTapped = true;
    sfxOn = value;
    notifyListeners();
    await _safe(() async {
      await _prefs?.setBool('sfxOn', value);
      if (!value) await _effects?.stop();
    });
    await _syncMusic();
  }

  Future<void> setMusicVolume(double value) async {
    _userTapped = true;
    musicVolume = _volume(value);
    notifyListeners();
    await _safe(() async {
      await _prefs?.setDouble('musicVolume', musicVolume);
    });
    await _syncMusic();
  }

  Future<void> setSfxVolume(double value) async {
    _userTapped = true;
    sfxVolume = _volume(value);
    notifyListeners();
    await _safe(() async {
      await _prefs?.setDouble('sfxVolume', sfxVolume);
      await _effects?.setVolume(sfxVolume);
    });
    await _syncMusic();
  }

  void playClick() {
    _userTapped = true;
    _play('click');
  }

  void playSnap() => _play('snap');
  void playWin() => _play('win');
  void _play(String name) {
    if (!_ready) return;
    unawaited(_syncMusic());
    if (!sfxOn || !_foreground) return;
    unawaited(
      _safe(() async {
        final player = _effects ??= (AudioPlayer()..positionUpdater = null);
        await player.play(AssetSource('sounds/$name.wav'), volume: sfxVolume);
      }),
    );
  }
}
