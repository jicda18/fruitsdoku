import 'package:fruitsdoku/services/audio_engine.dart';

// Motor de audio falso: no suena nada y anota cada llamada en una lista.
class FakeAudioEngine implements AudioEngine {
  // Cada llamada, como 'playSfx:cross', 'haptic:medium' o 'setMusicVolume:0.35'.
  final List<String> calls = [];

  bool musicPlaying = false;
  double musicVolume = 1;

  // Efectos y vibraciones pedidos, en orden.
  List<Sfx> get sfx => [
    for (final c in calls)
      if (c.startsWith('playSfx:')) Sfx.values.byName(c.substring(8)),
  ];
  List<Haptic> get haptics => [
    for (final c in calls)
      if (c.startsWith('haptic:')) Haptic.values.byName(c.substring(7)),
  ];

  void clear() => calls.clear();

  @override
  Future<void> preload() async => calls.add('preload');

  @override
  Future<void> playSfx(Sfx sfx) async => calls.add('playSfx:${sfx.name}');

  @override
  Future<void> startMusic() async {
    calls.add('startMusic');
    musicPlaying = true;
  }

  @override
  Future<void> pauseMusic() async {
    calls.add('pauseMusic');
    musicPlaying = false;
  }

  @override
  Future<void> setMusicVolume(double v) async {
    calls.add('setMusicVolume:$v');
    musicVolume = v;
  }

  @override
  Future<void> haptic(Haptic kind) async => calls.add('haptic:${kind.name}');
}
