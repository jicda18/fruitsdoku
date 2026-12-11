import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Efectos de sonido. El nombre coincide con el archivo assets/audio/<nombre>.wav.
enum Sfx { cross, place, clear, conflict, victory, tap, locked }

// Intensidad de la vibración.
enum Haptic { light, medium, heavy }

// Reproduce los efectos, la música y la vibración. Los widget tests usan una
// implementación falsa, porque no pueden reproducir audio.
abstract class AudioEngine {
  // Carga los efectos y la música.
  Future<void> preload();
  Future<void> playSfx(Sfx sfx);
  // En bucle; no hace nada si ya suena.
  Future<void> startMusic();
  Future<void> pauseMusic();
  // De 0 a 1.
  Future<void> setMusicVolume(double v);
  Future<void> haptic(Haptic kind);
}

// Implementación real con audioplayers y HapticFeedback. Captura todos los
// errores (archivo ausente, plugin ausente, autoplay bloqueado): en el peor
// caso no suena nada y el juego sigue.
class AudioplayersEngine implements AudioEngine {
  final Map<Sfx, AudioPlayer> _sfx = {};
  AudioPlayer? _music;
  double _musicVolume = 1;
  Future<void>? _ready;

  @override
  Future<void> preload() => _ready ??= _guard(_load);

  Future<void> _load() async {
    for (final sfx in Sfx.values) {
      await _guard(() async {
        final player = AudioPlayer();
        _sfx[sfx] = player;
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource('audio/${sfx.name}.wav'));
      });
    }
    await _guard(() async {
      final music = AudioPlayer();
      _music = music;
      await music.setReleaseMode(ReleaseMode.loop);
      await music.setVolume(_musicVolume);
      await music.setSource(AssetSource('audio/music.m4a'));
    });
  }

  @override
  Future<void> playSfx(Sfx sfx) => _guard(() async {
    await preload();
    final player = _sfx[sfx];
    if (player == null) return;
    // Si el mismo efecto ya sonaba, vuelve a empezar.
    await player.stop();
    await player.resume();
  });

  @override
  Future<void> startMusic() => _guard(() async {
    await preload();
    final music = _music;
    if (music == null || music.state == PlayerState.playing) return;
    await music.resume();
  });

  @override
  Future<void> pauseMusic() => _guard(() async {
    final music = _music;
    if (music == null || music.state != PlayerState.playing) return;
    await music.pause();
  });

  @override
  Future<void> setMusicVolume(double v) => _guard(() async {
    _musicVolume = v.clamp(0, 1);
    await _music?.setVolume(_musicVolume);
  });

  @override
  Future<void> haptic(Haptic kind) => _guard(() async {
    // En Web no hay vibración.
    if (kIsWeb) return;
    await switch (kind) {
      Haptic.light => HapticFeedback.lightImpact(),
      Haptic.medium => HapticFeedback.mediumImpact(),
      Haptic.heavy => HapticFeedback.heavyImpact(),
    };
  });

  // Ejecuta `action` y se traga cualquier error: un fallo de audio nunca rompe
  // el juego.
  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      debugPrint('Audio: $error');
    }
  }
}

// Registra los créditos de los audios en la pantalla de licencias.
void registerAudioCredits() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Audios de Fruitsdoku',
    ], await rootBundle.loadString('assets/audio/CREDITS.txt'));
  });
}
