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
