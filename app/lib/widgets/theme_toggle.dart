import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/audio_engine.dart';
import '../services/theme_store.dart';
import '../state/audio_controller.dart';
import '../state/theme_controller.dart';

// Botón que rota el tema: sistema → claro → oscuro.
class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    final (icon, label) = switch (theme.preference) {
      ThemePreference.system => (Icons.brightness_auto, 'Tema: sistema'),
      ThemePreference.light => (Icons.light_mode, 'Tema: claro'),
      ThemePreference.dark => (Icons.dark_mode, 'Tema: oscuro'),
    };
    return IconButton(
      key: const ValueKey('theme-toggle'),
      tooltip: label,
      icon: Icon(icon),
      onPressed: () {
        context.read<AudioController>().play(Sfx.tap);
        theme.cycle();
      },
    );
  }
}
