import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/stats.dart';
import '../logic/time_format.dart';
import '../models/level.dart';
import '../state/progress_controller.dart';
import '../theme/palette.dart';
import '../widgets/brand_app_bar.dart';
import '../widgets/data_section.dart';
import 'game_screen.dart' show difficultyLabels;

String _time(int? ms) => ms == null ? '—' : formatElapsed(Duration(milliseconds: ms));

// Estadísticas: resumen global, una tarjeta por dificultad con sus tamaños,
// los récords por tamaño y la exportación del progreso.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressController>();
    final stats = computeStats(progress.levelsFile, progress.progress);
    final textTheme = Theme.of(context).textTheme;
    final bestSizes = stats.bestBySize.keys.toList()..sort();

    return Scaffold(
      appBar: const BrandAppBar(subtitle: 'Estadísticas'),
      body: SingleChildScrollView(
        // Se suma el padding del sistema (barra de navegación de Android).
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24) + MediaQuery.paddingOf(context),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Summary(label: 'Niveles completados', value: '${stats.completed}', id: 'completed'),
                _Summary(label: 'En curso', value: '${stats.inProgress}', id: 'in-progress'),
                _Summary(label: 'Tiempo total', value: _time(stats.totalMs), id: 'total-time'),
                const SizedBox(height: 16),
                for (final difficulty in Difficulty.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _DifficultyStats(
                      difficulty: difficulty,
                      sizes: stats.byDifficulty[difficulty]!,
                    ),
                  ),
                if (bestSizes.isNotEmpty) ...[
                  Text('Más rápido por tamaño', style: textTheme.titleLarge),
                  for (final size in bestSizes)
                    _Summary(
                      label: '$size×$size',
                      value: _time(stats.bestBySize[size]),
                      id: 'best-$size',
                    ),
                ],
                const SizedBox(height: 24),
                const DataSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value, required this.id});

  final String label;
  final String value;
  final String id;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: textTheme.bodyLarge)),
          Text(value, key: ValueKey('stats-$id'), style: textTheme.titleLarge),
        ],
      ),
    );
  }
}

class _DifficultyStats extends StatelessWidget {
  const _DifficultyStats({required this.difficulty, required this.sizes});

  final Difficulty difficulty;
  final List<SizeStats> sizes;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final header = textTheme.labelLarge!.copyWith(color: Colors.white70);
    final body = textTheme.bodyLarge!.copyWith(color: Colors.white);

    Widget cell(String text, TextStyle style, {Key? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(text, key: key, style: style, textAlign: TextAlign.center),
    );

    return Material(
      color: difficultyColors[difficulty],
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              difficultyLabels[difficulty]!,
              style: textTheme.headlineSmall!.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 6),
            Table(
              children: [
                TableRow(
                  children: [
                    cell('Tamaño', header),
                    cell('Hechos', header),
                    cell('Mejor', header),
                    cell('Media', header),
                  ],
                ),
                for (final s in sizes)
                  TableRow(
                    children: [
                      cell('${s.size}×${s.size}', body),
                      cell(
                        '${s.completed}/${s.total}',
                        body,
                        key: ValueKey('stats-${difficulty.name}-${s.size}-count'),
                      ),
                      cell(_time(s.bestMs), body, key: ValueKey('stats-${difficulty.name}-${s.size}-best')),
                      cell(
                        _time(s.averageMs),
                        body,
                        key: ValueKey('stats-${difficulty.name}-${s.size}-average'),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
