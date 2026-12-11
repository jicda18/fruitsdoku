import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/levels_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el asset real tiene 30 niveles por dificultad con ids e índices en orden', () async {
    final file = await LevelsRepository().load();
    for (final difficulty in Difficulty.values) {
      final list = file.levels[difficulty]!;
      expect(list, hasLength(30));
      for (var i = 0; i < list.length; i++) {
        final level = list[i];
        expect(level.id, '${difficulty.name}-${(i + 1).toString().padLeft(2, '0')}');
        expect(level.index, i);
        expect(level.difficulty, difficulty);
        expect(level.board, hasLength(level.size * level.size));
      }
    }
  });

  test('un JSON con version 2 produce un error', () {
    expect(
      () => LevelsFile.fromJson({'version': 2, 'seed': 1, 'levels': {}}),
      throwsA(isA<LevelsFormatException>()),
    );
  });

  // Archivo mínimo con un nivel 6×6 en cada dificultad; `extra` se añade al de easy.
  Map<String, dynamic> fileWith(Map<String, dynamic> extra) {
    Map<String, dynamic> level(String id) => {
          'id': id,
          'size': 6,
          'board': List<int>.generate(36, (i) => i ~/ 6),
          'solution': [0, 2, 4, 1, 3, 5],
          'steps': 6,
        };
    return {
      'version': 1,
      'seed': 1,
      'levels': {
        'easy': [
          {...level('easy-01'), ...extra},
        ],
        'medium': [level('medium-01')],
        'hard': [level('hard-01')],
      },
    };
  }

  test('un nivel con score lo conserva', () {
    final file = LevelsFile.fromJson(fileWith({'score': 17}));
    expect(file.levels[Difficulty.easy]!.single.score, 17);
  });

  test('un nivel sin score da null', () {
    final file = LevelsFile.fromJson(fileWith({}));
    expect(file.levels[Difficulty.easy]!.single.score, isNull);
  });

  test('un score que no es entero produce un error', () {
    expect(
      () => LevelsFile.fromJson(fileWith({'score': 'x'})),
      throwsA(isA<LevelsFormatException>()),
    );
  });
}
