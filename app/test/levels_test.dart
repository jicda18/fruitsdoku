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
}
