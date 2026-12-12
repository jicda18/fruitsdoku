import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/level.dart';
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/fruit_prefs_controller.dart';
import '../state/progress_controller.dart';
import '../theme/palette.dart';
import '../widgets/audio_toggles.dart';
import '../widgets/fruit_image.dart';
import '../widgets/fruit_picker.dart';
import '../widgets/theme_toggle.dart';
import 'game_screen.dart';
import 'level_list_screen.dart';
import 'stats_screen.dart';
import 'tutorial_screen.dart';

// Pantalla de inicio: cabecera con la fruta elegida y las cuatro dificultades con
// su progreso completados/total.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressController>();
    return Scaffold(
      // El nombre va en la cabecera; la barra lleva la ayuda, las estadísticas, la
      // fruta y los botones de efectos, música y tema.
      appBar: AppBar(
        actions: [
          IconButton(
            key: const ValueKey('help'),
            tooltip: 'Cómo se juega',
            icon: const Icon(Icons.help_outline),
            onPressed: () {
              context.read<AudioController>().play(Sfx.tap);
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TutorialScreen()),
              );
            },
          ),
          IconButton(
            key: const ValueKey('stats'),
            tooltip: 'Estadísticas',
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              context.read<AudioController>().play(Sfx.tap);
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
              );
            },
          ),
          const FruitPickerButton(),
          const SfxToggle(),
          const MusicToggle(),
          const ThemeToggle(),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            shrinkWrap: true,
            // Se suma el padding del sistema (barra de navegación de Android).
            padding:
                const EdgeInsets.fromLTRB(20, 0, 20, 24) +
                MediaQuery.paddingOf(context),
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
    final fruit = context.watch<FruitPrefsController>().fruit;
    final article = fruit.feminine ? 'Una' : 'Un';
    return Column(
      children: [
        const FruitImage(size: 96),
        const SizedBox(height: 8),
        Text(
          'Fruitsdoku',
          key: const ValueKey('home-title'),
          style: textTheme.displaySmall,
        ),
        Text(
          '$article ${fruit.singular} por fila, columna y región',
          style: textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// Tarjeta de una dificultad con su color, el contador completados/total y una barra.
class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({
    required this.difficulty,
    required this.completed,
    required this.total,
  });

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
        onTap: () {
          context.read<AudioController>().play(Sfx.tap);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LevelListScreen(difficulty: difficulty),
            ),
          );
        },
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
