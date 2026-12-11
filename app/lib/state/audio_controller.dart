import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../services/audio_engine.dart';
import '../services/audio_prefs_store.dart';

// Preferencias de audio activas y punto único desde el que la app pide
// efectos, música y vibración. Guarda en el store tras cada cambio. Pausa la
// música cuando la app pasa a segundo plano y la reanuda al volver.
class AudioController extends ChangeNotifier with WidgetsBindingObserver {
  // `needsUnlock` (por defecto, en Web) hace esperar al primer toque para
  // arrancar la música, porque el navegador bloquea el audio hasta entonces.
  AudioController(this.engine, this.store, {bool? needsUnlock})
    : _unlocked = !(needsUnlock ?? kIsWeb) {
    WidgetsBinding.instance.addObserver(this);
  }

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

  // false hasta el primer toque cuando el audio necesita desbloqueo.
  bool _unlocked;

  bool get sfxOn => _prefs.sfx;
  bool get musicOn => _prefs.music;

  // Se completa cuando terminan las escrituras pendientes.
  Future<void> get saved => _saving;

  // Lee las preferencias guardadas, empieza a precargar los audios (sin
  // esperar a que terminen) y arranca la música si está activa.
  Future<void> load() async {
    _prefs = await store.load();
    notifyListeners();
    unawaited(engine.setMusicVolume(musicVolume));
    unawaited(engine.preload());
    if (musicOn && _unlocked) unawaited(engine.startMusic());
  }

  Future<void> toggleSfx() async {
    _update(_prefs.copyWith(sfx: !_prefs.sfx));
    // Al activarlos suena un toque; al desactivarlos, nada.
    if (sfxOn) unawaited(engine.playSfx(Sfx.tap));
    await _saving;
  }

  Future<void> toggleMusic() async {
    _update(_prefs.copyWith(music: !_prefs.music));
    if (!musicOn) {
      unawaited(engine.pauseMusic());
    } else if (_unlocked) {
      unawaited(engine.startMusic());
    }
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

  // Primer toque del usuario: en Web desbloquea el audio y arranca la música
  // si está activa. Las llamadas siguientes no hacen nada.
  void unlock() {
    if (_unlocked) return;
    _unlocked = true;
    if (musicOn) unawaited(engine.startMusic());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        unawaited(engine.pauseMusic());
      case AppLifecycleState.resumed:
        if (musicOn && _unlocked) unawaited(engine.startMusic());
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
