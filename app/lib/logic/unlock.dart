import '../models/level.dart';
import '../models/progress.dart';

// Estado de un nivel en la lista.
enum LevelStatus { locked, available, inProgress, completed }

// El nivel 0 de cada dificultad siempre está disponible; el nivel i > 0 lo está
// si el i - 1 de la misma dificultad está completado.
bool isUnlocked(Level level, LevelsFile levelsFile, Progress progress) {
  if (level.index == 0) return true;
  final previous = levelsFile.levels[level.difficulty]![level.index - 1];
  return progress.levels[previous.id]?.completed ?? false;
}

LevelStatus levelStatus(Level level, LevelsFile levelsFile, Progress progress) {
  final entry = progress.levels[level.id];
  if (entry?.completed ?? false) return LevelStatus.completed;
  if (!isUnlocked(level, levelsFile, progress)) return LevelStatus.locked;
  if (entry?.cells != null) return LevelStatus.inProgress;
  return LevelStatus.available;
}

// Número de niveles completados de una dificultad.
int completedCount(Difficulty difficulty, LevelsFile levelsFile, Progress progress) =>
    levelsFile.levels[difficulty]!
        .where((level) => progress.levels[level.id]?.completed ?? false)
        .length;
