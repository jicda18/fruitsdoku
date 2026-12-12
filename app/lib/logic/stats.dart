import 'dart:math' as math;

import '../models/level.dart';
import '../models/progress.dart';
import 'unlock.dart';

// Cifras de los niveles de una dificultad y un tamaño.
class SizeStats {
  const SizeStats({
    required this.size,
    required this.completed,
    required this.total,
    this.bestMs,
    this.averageMs,
  });

  final int size;
  final int completed;
  final int total;
  final int? bestMs; // null si ningún nivel tiene récord guardado
  final int? averageMs; // media de los récords, truncada
}

class Stats {
  const Stats({
    required this.completed,
    required this.inProgress,
    required this.totalMs,
    required this.byDifficulty,
    required this.bestBySize,
  });

  final int completed;
  final int inProgress;
  final int totalMs; // suma de los récords
  final Map<Difficulty, List<SizeStats>> byDifficulty;
  final Map<int, int> bestBySize; // mejor récord de cada tamaño, de cualquier dificultad
}

// Calcula las estadísticas. Los niveles completados sin récord (guardados antes
// de registrar tiempos) cuentan como completados, pero no para los tiempos.
Stats computeStats(LevelsFile levelsFile, Progress progress) {
  var completed = 0;
  var inProgress = 0;
  var totalMs = 0;
  final byDifficulty = <Difficulty, List<SizeStats>>{};
  final bestBySize = <int, int>{};

  for (final difficulty in Difficulty.values) {
    byDifficulty[difficulty] = [
      for (final size in levelsFile.sizesOf(difficulty))
        () {
          final levels = levelsFile.levelsOf(difficulty, size);
          var done = 0;
          final times = <int>[];
          for (final level in levels) {
            switch (levelStatus(level, levelsFile, progress)) {
              case LevelStatus.completed:
                done++;
                final best = progress.levels[level.id]!.bestMs;
                if (best != null) times.add(best);
              case LevelStatus.inProgress:
                inProgress++;
              case LevelStatus.available:
                break;
            }
          }
          completed += done;
          int? best;
          int? average;
          if (times.isNotEmpty) {
            final sum = times.reduce((a, b) => a + b);
            totalMs += sum;
            best = times.reduce(math.min);
            average = sum ~/ times.length;
            bestBySize[size] = math.min(best, bestBySize[size] ?? best);
          }
          return SizeStats(
            size: size,
            completed: done,
            total: levels.length,
            bestMs: best,
            averageMs: average,
          );
        }(),
    ];
  }

  return Stats(
    completed: completed,
    inProgress: inProgress,
    totalMs: totalMs,
    byDifficulty: byDifficulty,
    bestBySize: bestBySize,
  );
}
