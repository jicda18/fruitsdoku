import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/board_rules.dart';
import 'package:fruitsdoku/logic/fingerprint.dart';
import 'package:fruitsdoku/logic/unlock.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/models/progress.dart';
import 'package:fruitsdoku/services/levels_repository.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:fruitsdoku/state/progress_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LevelsFile levelsFile;
  late Level easy1;
  late Level easy2;

  setUpAll(() async {
    levelsFile = await LevelsRepository().load();
    easy1 = levelsFile.levels[Difficulty.easy]![0];
    easy2 = levelsFile.levels[Difficulty.easy]![1];
  });

  test('la huella de un board fijo da un valor conocido', () {
    // Valor calculado de forma independiente con FNV-1a en Node.
    expect(boardFingerprint([0, 0, 1, 1, 0, 1, 2, 2, 2]), 'c1aa87ba');
  });

  test('ida y vuelta de la serialización', () {
    final cells = List.filled(easy2.size * easy2.size, CellMark.empty)
      ..[0] = CellMark.cross
      ..[1] = CellMark.avocado;
    final progress = Progress({
      easy1.id: LevelProgress(fp: boardFingerprint(easy1.board), completed: true),
      easy2.id: LevelProgress(fp: boardFingerprint(easy2.board), cells: cells),
    });
    final back = Progress.fromJsonString(progress.toJsonString(), levelsFile);
    expect(back.levels[easy1.id]!.completed, isTrue);
    expect(back.levels[easy1.id]!.cells, isNull);
    expect(back.levels[easy2.id]!.completed, isFalse);
    expect(back.levels[easy2.id]!.cells, cells);
  });

  test('una entrada con fp distinto se descarta al cargar', () {
    final progress = Progress({
      easy1.id: const LevelProgress(fp: '00000000', completed: true),
      easy2.id: LevelProgress(fp: boardFingerprint(easy2.board), completed: true),
    });
    final back = Progress.fromJsonString(progress.toJsonString(), levelsFile);
    expect(back.levels.containsKey(easy1.id), isFalse);
    expect(back.levels[easy2.id]!.completed, isTrue);
  });

  test('una entrada con id inexistente se descarta al cargar', () {
    final progress = Progress({
      'easy-99': const LevelProgress(fp: 'abcdef01', completed: true),
    });
    expect(Progress.fromJsonString(progress.toJsonString(), levelsFile).levels, isEmpty);
  });

  test('cells con longitud distinta de size² quedan como null', () {
    final progress = Progress({
      easy1.id: LevelProgress(
        fp: boardFingerprint(easy1.board),
        cells: const [CellMark.avocado],
      ),
    });
    final back = Progress.fromJsonString(progress.toJsonString(), levelsFile);
    expect(back.levels[easy1.id]!.cells, isNull);
  });

  group('tiempo en curso (elapsedMs)', () {
    String jsonWith(Object? elapsed, {bool omit = false}) {
      final cells = List.filled(easy1.size * easy1.size, 0)..[0] = 1;
      final entry = <String, Object?>{
        'fp': boardFingerprint(easy1.board),
        'completed': false,
        'cells': cells,
        if (!omit) 'elapsedMs': elapsed,
      };
      return jsonEncode({
        'version': 1,
        'levels': {
          easy1.id: entry,
          easy2.id: {'fp': boardFingerprint(easy2.board), 'completed': true, 'cells': null},
        },
      });
    }

    test('un progreso sin elapsedMs carga con 0 y sin perder nada', () {
      final back = Progress.fromJsonString(jsonWith(null, omit: true), levelsFile);
      expect(back.levels[easy1.id]!.elapsedMs, 0);
      expect(back.levels[easy1.id]!.cells![0], CellMark.cross);
      expect(back.levels[easy2.id]!.completed, isTrue);
    });

    test('elapsedMs negativo, no entero o de otro tipo carga con 0', () {
      for (final bad in [-5, 'x', 1.5, null]) {
        final back = Progress.fromJsonString(jsonWith(bad), levelsFile);
        expect(back.levels[easy1.id]!.elapsedMs, 0, reason: 'valor $bad');
        expect(back.levels[easy1.id]!.cells, isNotNull);
      }
    });

    test('el tiempo se guarda y se restaura', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ProgressStore();
      final controller = ProgressController(
        levelsFile: levelsFile,
        progress: Progress(),
        store: store,
      );
      final cells = List.filled(easy1.size * easy1.size, CellMark.empty);
      controller.saveCells(easy1, cells, const Duration(milliseconds: 83000));
      await Future<void>.delayed(Duration.zero);
      final back = await ProgressController.load(levelsFile, store);
      expect(back.progress.levels[easy1.id]!.elapsedMs, 83000);
      expect(back.initialElapsedFor(easy1), const Duration(milliseconds: 83000));
    });

    test('completar el nivel borra el tiempo', () {
      SharedPreferences.setMockInitialValues({});
      final controller = ProgressController(
        levelsFile: levelsFile,
        progress: Progress(),
        store: ProgressStore(),
      );
      final cells = List.filled(easy1.size * easy1.size, CellMark.empty);
      controller.saveCells(easy1, cells, const Duration(seconds: 42));
      controller.markCompleted(easy1, elapsed: Duration.zero);
      expect(controller.progress.levels[easy1.id]!.elapsedMs, 0);
      expect(controller.initialElapsedFor(easy1), Duration.zero);
    });
  });

  group('ProgressStore', () {
    test('un valor corrupto da el progreso vacío sin excepción', () async {
      SharedPreferences.setMockInitialValues({ProgressStore.key: '{no es json'});
      expect((await ProgressStore().load(levelsFile)).levels, isEmpty);
    });

    test('otra versión da el progreso vacío', () async {
      SharedPreferences.setMockInitialValues({
        ProgressStore.key: '{"version": 2, "levels": {}}',
      });
      expect((await ProgressStore().load(levelsFile)).levels, isEmpty);
    });

    test('sin clave da el progreso vacío', () async {
      SharedPreferences.setMockInitialValues({});
      expect((await ProgressStore().load(levelsFile)).levels, isEmpty);
    });

    test('guardar y cargar conserva el progreso', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ProgressStore();
      await store.save(Progress({
        easy1.id: LevelProgress(fp: boardFingerprint(easy1.board), completed: true),
      }));
      expect((await store.load(levelsFile)).levels[easy1.id]!.completed, isTrue);
    });
  });

  group('récords', () {
    ProgressController controller() {
      SharedPreferences.setMockInitialValues({});
      return ProgressController(levelsFile: levelsFile, progress: Progress(), store: ProgressStore());
    }

    test('el primer tiempo no es récord y solo uno mejor lo sustituye', () {
      final progress = controller();
      expect(progress.markCompleted(easy1, elapsed: const Duration(seconds: 30)), isFalse);
      final first = progress.progress.levels[easy1.id]!.completedAt;
      expect(first, isNotNull);

      expect(progress.markCompleted(easy1, elapsed: const Duration(seconds: 40)), isFalse);
      expect(progress.progress.levels[easy1.id]!.bestMs, 30000);

      expect(progress.markCompleted(easy1, elapsed: const Duration(seconds: 20)), isTrue);
      expect(progress.progress.levels[easy1.id]!.bestMs, 20000);
      expect(progress.progress.levels[easy1.id]!.completedAt, first);
    });

    test('récord y fecha se guardan y los valores inválidos se leen como nulos', () {
      final fp = boardFingerprint(easy1.board);
      final back = Progress.fromJsonString(
        Progress({
          easy1.id: LevelProgress(fp: fp, completed: true, bestMs: 1234, completedAt: 99),
        }).toJsonString(),
        levelsFile,
      );
      expect(back.levels[easy1.id]!.bestMs, 1234);
      expect(back.levels[easy1.id]!.completedAt, 99);

      final bad = Progress.fromJsonString(
        jsonEncode({
          'version': 1,
          'levels': {
            easy1.id: {'fp': fp, 'completed': true, 'bestMs': -1, 'completedAt': 'ayer'},
          },
        }),
        levelsFile,
      );
      expect(bad.levels[easy1.id]!.bestMs, isNull);
      expect(bad.levels[easy1.id]!.completedAt, isNull);
    });
  });

  group('estado de los niveles', () {
    test('con el progreso vacío ningún nivel está bloqueado', () {
      final progress = Progress();
      for (final difficulty in Difficulty.values) {
        for (final level in levelsFile.levels[difficulty]!) {
          expect(levelStatus(level, levelsFile, progress), LevelStatus.available);
        }
      }
    });

    test('completar un nivel solo cambia su estado', () {
      final progress = Progress({
        easy1.id: LevelProgress(fp: boardFingerprint(easy1.board), completed: true),
      });
      expect(levelStatus(easy1, levelsFile, progress), LevelStatus.completed);
      expect(levelStatus(easy2, levelsFile, progress), LevelStatus.available);
      final easy3 = levelsFile.levels[Difficulty.easy]![2];
      expect(levelStatus(easy3, levelsFile, progress), LevelStatus.available);
      expect(completedCount(Difficulty.easy, levelsFile, progress), 1);
      expect(completedCount(Difficulty.medium, levelsFile, progress), 0);
    });

    test('un nivel con cells guardadas está en curso', () {
      final progress = Progress({
        easy1.id: LevelProgress(
          fp: boardFingerprint(easy1.board),
          cells: List.filled(easy1.size * easy1.size, CellMark.empty),
        ),
      });
      expect(levelStatus(easy1, levelsFile, progress), LevelStatus.inProgress);
    });
  });
}
