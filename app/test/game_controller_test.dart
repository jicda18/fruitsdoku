import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/board_rules.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/models/progress.dart';
import 'package:fruitsdoku/services/levels_repository.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:fruitsdoku/state/game_controller.dart';
import 'package:fruitsdoku/state/progress_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LevelsFile levelsFile;
  late Level level;

  setUpAll(() async {
    levelsFile = await LevelsRepository().load();
    level = levelsFile.levels[Difficulty.easy]!.first;
  });

  // Ejecuta `body` con un reloj que el test avanza a mano.
  void withFakeClock(void Function(void Function(Duration) advance) body) {
    var now = DateTime(2026, 12, 11, 10);
    withClock(Clock(() => now), () => body((d) => now = now.add(d)));
  }

  ProgressController newProgress() {
    SharedPreferences.setMockInitialValues({});
    return ProgressController(levelsFile: levelsFile, progress: Progress(), store: ProgressStore());
  }

  test('avocadoCount cuenta los aguacates, también los que están en conflicto', () {
    final game = GameController(level);
    expect(game.avocadoCount, 0);
    game.tap(0);
    expect(game.avocadoCount, 0); // X
    game.tap(0);
    expect(game.avocadoCount, 1);
    game.tap(1);
    game.tap(1);
    expect(game.avocadoCount, 2);
    expect(game.conflicts, isNotEmpty);
    game.tap(1);
    expect(game.avocadoCount, 1);
  });

  test('el reloj avanza mientras corre y no avanza en pausa', () {
    withFakeClock((advance) {
      final game = GameController(level);
      expect(game.running, isFalse);
      advance(const Duration(seconds: 5));
      expect(game.elapsed, Duration.zero);

      game.resumeClock();
      expect(game.running, isTrue);
      advance(const Duration(seconds: 3));
      expect(game.elapsed, const Duration(seconds: 3));

      game.pauseClock();
      expect(game.running, isFalse);
      advance(const Duration(seconds: 10));
      expect(game.elapsed, const Duration(seconds: 3));

      game.resumeClock();
      advance(const Duration(seconds: 2));
      expect(game.elapsed, const Duration(seconds: 5));
    });
  });

  test('resumeClock dos veces no reinicia el tramo', () {
    withFakeClock((advance) {
      final game = GameController(level)..resumeClock();
      advance(const Duration(seconds: 2));
      game.resumeClock();
      advance(const Duration(seconds: 2));
      expect(game.elapsed, const Duration(seconds: 4));
    });
  });

  test('se reanuda desde el tiempo inicial', () {
    withFakeClock((advance) {
      final game = GameController(level, initialElapsed: const Duration(seconds: 83))
        ..resumeClock();
      advance(const Duration(seconds: 7));
      expect(game.elapsed, const Duration(seconds: 90));
    });
  });

  test('reiniciar pone el tiempo a cero y lo deja corriendo', () {
    withFakeClock((advance) {
      final game = GameController(level)..resumeClock();
      game.tap(0);
      advance(const Duration(seconds: 30));
      game.restart();
      expect(game.elapsed, Duration.zero);
      expect(game.running, isTrue);
      advance(const Duration(seconds: 4));
      expect(game.elapsed, const Duration(seconds: 4));
    });
  });

  test('tap y pauseClock guardan el tiempo en el progreso', () {
    withFakeClock((advance) {
      final progress = newProgress();
      final game = GameController(level, progress: progress)..resumeClock();
      advance(const Duration(seconds: 6));
      game.tap(0);
      expect(progress.progress.levels[level.id]!.elapsedMs, 6000);
      advance(const Duration(seconds: 4));
      game.pauseClock();
      expect(progress.progress.levels[level.id]!.elapsedMs, 10000);
      expect(progress.initialElapsedFor(level), const Duration(seconds: 10));
    });
  });

  test('pauseClock sin partida no guarda nada', () {
    withFakeClock((advance) {
      final progress = newProgress();
      final game = GameController(level, progress: progress)..resumeClock();
      advance(const Duration(seconds: 6));
      game.pauseClock();
      expect(progress.progress.levels.containsKey(level.id), isFalse);
    });
  });

  test('pauseClock con una partida guardada conserva el tiempo', () {
    withFakeClock((advance) {
      final progress = newProgress();
      final cells = List.filled(level.size * level.size, CellMark.empty);
      progress.saveCells(level, cells, const Duration(seconds: 20));
      final game = GameController(
        level,
        initialCells: progress.initialCellsFor(level),
        initialElapsed: progress.initialElapsedFor(level),
        progress: progress,
      )..resumeClock();
      advance(const Duration(seconds: 5));
      game.pauseClock();
      expect(progress.progress.levels[level.id]!.elapsedMs, 25000);
    });
  });

  test('paint pone X solo en las celdas vacías', () {
    final game = GameController(level);
    game.tap(1); // X
    game.tap(2);
    game.tap(2); // aguacate
    var notifications = 0;
    game.addListener(() => notifications++);
    for (final index in [0, 1, 2]) {
      game.paint(index, erase: false);
    }
    expect(game.cells.take(3), [CellMark.cross, CellMark.cross, CellMark.avocado]);
    expect(notifications, 1);
  });

  test('paint con erase borra solo las X', () {
    final game = GameController(level);
    game.tap(1); // X
    game.tap(2);
    game.tap(2); // aguacate
    var notifications = 0;
    game.addListener(() => notifications++);
    for (final index in [0, 1, 2]) {
      game.paint(index, erase: true);
    }
    expect(game.cells.take(3), [CellMark.empty, CellMark.empty, CellMark.avocado]);
    expect(notifications, 1);
  });

  test('paint no hace nada si el nivel está resuelto', () {
    final game = GameController(level);
    for (var row = 0; row < level.size; row++) {
      final index = row * level.size + level.solution[row];
      game.tap(index);
      game.tap(index);
    }
    final before = game.cells;
    final empty = before.indexOf(CellMark.empty);
    game.paint(empty, erase: false);
    expect(game.cells, before);
  });

  test('endStroke guarda celdas y tiempo solo si el gesto cambió algo', () {
    withFakeClock((advance) {
      final progress = newProgress();
      final game = GameController(level, progress: progress)..resumeClock();
      game.paint(0, erase: true); // vacía: no cambia nada
      game.endStroke();
      expect(progress.progress.levels.containsKey(level.id), isFalse);

      advance(const Duration(seconds: 6));
      game.paint(0, erase: false);
      expect(progress.progress.levels.containsKey(level.id), isFalse);
      game.endStroke();
      expect(progress.progress.levels[level.id]!.elapsedMs, 6000);
      expect(progress.initialCellsFor(level)![0], CellMark.cross);
    });
  });

  test('pauseClock a mitad de un gesto guarda lo pintado', () {
    withFakeClock((advance) {
      final progress = newProgress();
      final game = GameController(level, progress: progress)..resumeClock();
      game.paint(0, erase: false);
      game.pauseClock();
      expect(progress.initialCellsFor(level)![0], CellMark.cross);
    });
  });

  test('ganar congela el tiempo y no se puede reanudar', () {
    withFakeClock((advance) {
      final progress = newProgress();
      final game = GameController(level, progress: progress)..resumeClock();
      advance(const Duration(seconds: 12));
      for (var row = 0; row < level.size; row++) {
        final index = row * level.size + level.solution[row];
        game.tap(index);
        game.tap(index);
      }
      expect(game.solved, isTrue);
      expect(game.running, isFalse);
      expect(game.elapsed, const Duration(seconds: 12));
      advance(const Duration(seconds: 30));
      game.resumeClock();
      expect(game.running, isFalse);
      expect(game.elapsed, const Duration(seconds: 12));
      expect(progress.progress.levels[level.id]!.elapsedMs, 0);
    });
  });
}
