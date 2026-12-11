import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/level.dart';
import '../services/theme_store.dart';
import '../state/progress_controller.dart';
import '../state/theme_controller.dart';
import '../theme/palette.dart';
import 'game_screen.dart';
import 'level_list_screen.dart';

// Pantalla de inicio: cabecera con el aguacate y las 3 dificultades con su
// progreso x/30.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressController>();
    return Scaffold(
      // El título va en la cabecera; el AppBar solo lleva el botón de tema.
      appBar: AppBar(actions: const [_ThemeToggle()]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              const _Header(),
              const SizedBox(height: 24),
              for (final difficulty in Difficulty.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _DifficultyCard(
                    difficulty: difficulty,
                    completed: progress.completedCount(difficulty),
                    total: progress.levelsFile.levels[difficulty]!.length,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        SvgPicture.asset('assets/avocado.svg', width: 96, height: 96),
        const SizedBox(height: 8),
        Text('Fruitsdoku', style: textTheme.displaySmall),
        Text(
          'Un aguacate por fila, columna y región',
          style: textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// Tarjeta de una dificultad con su color, el contador x/30 y una barra.
class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({required this.difficulty, required this.completed, required this.total});

  final Difficulty difficulty;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const onColor = Colors.white;
    return Material(
      color: difficultyColors[difficulty],
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('difficulty-${difficulty.name}'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => LevelListScreen(difficulty: difficulty)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      difficultyLabels[difficulty]!,
                      style: textTheme.headlineSmall!.copyWith(color: onColor),
                    ),
                  ),
                  Text(
                    '$completed/$total',
                    key: ValueKey('count-${difficulty.name}'),
                    style: textTheme.titleLarge!.copyWith(color: onColor),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  key: ValueKey('progress-${difficulty.name}'),
                  value: total == 0 ? 0 : completed / total,
                  minHeight: 10,
                  color: onColor,
                  backgroundColor: onColor.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Botón que rota el tema: sistema → claro → oscuro.
class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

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
      onPressed: theme.cycle,
    );
  }
}
