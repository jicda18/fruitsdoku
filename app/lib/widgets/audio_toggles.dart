import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/audio_engine.dart';
import '../state/audio_controller.dart';

// Botón que activa o desactiva los efectos de sonido (y la vibración). Al
// activarlos suena un toque; al desactivarlos, nada (lo hace toggleSfx).
class SfxToggle extends StatelessWidget {
  const SfxToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioController>();
    return IconButton(
      key: const ValueKey('sfx-toggle'),
      tooltip: audio.sfxOn ? 'Efectos: sí' : 'Efectos: no',
      icon: Icon(audio.sfxOn ? Icons.volume_up : Icons.volume_off),
      onPressed: audio.toggleSfx,
    );
  }
}

// Botón que activa o desactiva la música de fondo.
class MusicToggle extends StatelessWidget {
  const MusicToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioController>();
    return IconButton(
      key: const ValueKey('music-toggle'),
      tooltip: audio.musicOn ? 'Música: sí' : 'Música: no',
      icon: Icon(audio.musicOn ? Icons.music_note : Icons.music_off),
      onPressed: () {
        audio.play(Sfx.tap);
        audio.toggleMusic();
      },
    );
  }
}
