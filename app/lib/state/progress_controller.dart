import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../logic/board_rules.dart';
import '../logic/fingerprint.dart';
import '../logic/progress_transfer.dart';
import '../logic/unlock.dart' as unlock;
import '../logic/unlock.dart' show LevelStatus;
import '../models/level.dart';
import '../models/progress.dart';
import '../services/progress_store.dart';

// Progreso global: qué niveles están completados o en curso. Guarda en el
// store tras cada cambio.
class ProgressController extends ChangeNotifier {
  ProgressController({
    required this.levelsFile,
    required this.progress,
    required this.store,
  });

  // Carga el progreso guardado para los niveles dados.
  static Future<ProgressController> load(
    LevelsFile levelsFile,
    ProgressStore store,
  ) async => ProgressController(
    levelsFile: levelsFile,
    progress: await store.load(levelsFile),
    store: store,
  );

  final LevelsFile levelsFile;
  final Progress progress;
  final ProgressStore store;

  LevelStatus statusOf(Level level) =>
      unlock.levelStatus(level, levelsFile, progress);

  int completedCount(Difficulty difficulty) =>
      unlock.completedCount(difficulty, levelsFile, progress);

  // Tablero con el que se abre un nivel: el guardado si está en curso, o null
  // (vacío) si no hay partida o el nivel ya está completado.
  List<CellMark>? initialCellsFor(Level level) {
    final entry = progress.levels[level.id];
    if (entry == null || entry.completed) return null;
    return entry.cells;
  }

  // Siguiente nivel de la misma dificultad y tamaño, o null si es el último.
  Level? nextOf(Level level) {
    final list = levelsFile.levelsOf(level.difficulty, level.size);
    return level.index + 1 < list.length ? list[level.index + 1] : null;
  }

  // Tiempo con el que se abre un nivel: el guardado si está en curso, o cero.
  Duration initialElapsedFor(Level level) {
    final entry = progress.levels[level.id];
    if (entry == null || entry.completed) return Duration.zero;
    return Duration(milliseconds: entry.elapsedMs);
  }

  // Guarda el tablero y el tiempo en curso de un nivel.
  // Con `notify` falso no avisa a los oyentes: sirve para guardar al cerrar la
  // pantalla de juego, cuando el árbol de widgets está bloqueado.
  void saveCells(
    Level level,
    List<CellMark> cells,
    Duration elapsed, {
    bool notify = true,
  }) {
    progress.levels[level.id] = _entry(level)
        .copyWith(cells: List.of(cells), elapsedMs: elapsed.inMilliseconds);
    _persist(notify: notify);
  }

  // Marca el nivel como completado, borra su partida en curso y su tiempo y
  // guarda el récord y la fecha de la primera vez. Devuelve true si el tiempo
  // mejora un récord que ya existía.
  bool markCompleted(Level level, {required Duration elapsed}) {
    final entry = _entry(level);
    final previous = entry.bestMs;
    final time = elapsed.inMilliseconds;
    final isRecord = previous != null && time < previous;
    progress.levels[level.id] = entry.copyWith(
      completed: true,
      clearCells: true,
      elapsedMs: 0,
      bestMs: previous == null || isRecord ? time : previous,
      completedAt: entry.completedAt ?? clock.now().millisecondsSinceEpoch,
    );
    _persist();
    return isRecord;
  }

  // Fusiona un progreso importado con el actual y lo guarda.
  void importProgress(Progress imported) {
    final merged = mergeProgress(progress, imported).progress;
    progress.levels
      ..clear()
      ..addAll(merged.levels);
    _persist();
  }

  LevelProgress _entry(Level level) =>
      progress.levels[level.id] ??
      LevelProgress(fp: boardFingerprint(level.board));

  void _persist({bool notify = true}) {
    if (notify) notifyListeners();
    unawaited(store.save(progress));
  }
}
