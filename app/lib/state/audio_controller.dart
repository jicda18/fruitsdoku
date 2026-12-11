import 'dart:async';

import 'package:flutter/widgets.dart';

import '../services/audio_engine.dart';
import '../services/audio_prefs_store.dart';

// Preferencias de audio activas y punto único desde el que la app pide
// efectos, música y vibración. Guarda en el store tras cada cambio.
class AudioController extends ChangeNotifier with WidgetsBindingObserver {
  AudioController(this.engine, this.store);

  static const musicVolume = 0.35;
  static const duckedVolume = 0.1;
  static const duckDuration = Duration(milliseconds: 2500);

  final AudioEngine engine;
  final AudioPrefsStore store;

  AudioPrefs _prefs = const AudioPrefs();

  // Escrituras encadenadas para que, con toques rápidos, gane la última.
  Future<void> _saving = Future.value();

  // Devuelve la música a su volumen tras la fanfarria de victoria.
  Timer? _duckTimer;

  bool get sfxOn => _prefs.sfx;
  bool get musicOn => _prefs.music;

  // Se completa cuando terminan las escrituras pendientes.
  Future<void> get saved => _saving;

  // Lee las preferencias guardadas y empieza a precargar los audios, sin
  // esperar a que terminen.
  Future<void> load() async {
    _prefs = await store.load();
    notifyListeners();
    unawaited(engine.setMusicVolume(musicVolume));
    unawaited(engine.preload());
  }

  Future<void> toggleSfx() async {
    _update(_prefs.copyWith(sfx: !_prefs.sfx));
    // Al activarlos suena un toque; al desactivarlos, nada.
    if (sfxOn) unawaited(engine.playSfx(Sfx.tap));
    await _saving;
  }

  Future<void> toggleMusic() async {
    _update(_prefs.copyWith(music: !_prefs.music));
    unawaited(musicOn ? engine.startMusic() : engine.pauseMusic());
    await _saving;
  }

  // Reproduce un efecto (y su vibración, si la hay). No hace nada si los
  // efectos están desactivados.
  void play(Sfx sfx, {Haptic? haptic}) {
    if (!sfxOn) return;
    unawaited(engine.playSfx(sfx));
    if (haptic != null) unawaited(engine.haptic(haptic));
  }

  // Baja la música mientras suena la fanfarria y la sube tras duckDuration.
  // Sin efectos no hay fanfarria, así que no hace nada.
  void duckForVictory() {
    if (!sfxOn) return;
    _duckTimer?.cancel();
    unawaited(engine.setMusicVolume(duckedVolume));
    _duckTimer = Timer(duckDuration, () {
      _duckTimer = null;
      unawaited(engine.setMusicVolume(musicVolume));
    });
  }

  @override
  void dispose() {
    _duckTimer?.cancel();
    super.dispose();
  }

  void _update(AudioPrefs prefs) {
    _prefs = prefs;
    notifyListeners();
    _saving = _saving.then((_) => store.save(prefs));
    unawaited(_saving);
  }
}
