import '../models/level.dart';
import '../models/progress.dart';

// Estado de un nivel en la lista. Todos los niveles están disponibles desde el
// principio: no hay desbloqueo.
enum LevelStatus { available, inProgress, completed }

LevelStatus levelStatus(Level level, LevelsFile levelsFile, Progress progress) {
  final entry = progress.levels[level.id];
  if (entry?.completed ?? false) return LevelStatus.completed;
  if (entry?.cells != null) return LevelStatus.inProgress;
  return LevelStatus.available;
}

// Número de niveles completados de una dificultad.
int completedCount(
  Difficulty difficulty,
  LevelsFile levelsFile,
  Progress progress,
) => levelsFile.levels[difficulty]!
    .where((level) => progress.levels[level.id]?.completed ?? false)
    .length;
