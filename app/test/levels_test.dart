import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/fingerprint.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/levels_repository.dart';

// Tablero de n×n con la región igual a la fila.
List<int> _rows(int n) => List<int>.generate(n * n, (i) => i ~/ n);

// Un archivo version 2 con un nivel 6×6; `extra` sobrescribe campos del nivel y
// `root` los de la raíz.
Map<String, dynamic> _file(
  Difficulty difficulty, {
  String id = 'aaaaaaaa',
  Map<String, dynamic> extra = const {},
  Map<String, dynamic> root = const {},
}) => {
  'version': 2,
  'difficulty': difficulty.name,
  'seeds': [
    {'seed': 1, 'size': 6},
  ],
  'levels': [
    {
      'id': id,
      'size': 6,
      'board': _rows(6).join(','),
      'solution': '0,2,4,1,3,5',
      'steps': 6,
      ...extra,
    },
  ],
  ...root,
};

// Los cuatro archivos; `easy` se puede sustituir.
Map<Difficulty, Object?> _files({Object? easy}) => {
  Difficulty.easy: easy ?? _file(Difficulty.easy, id: 'e0000001'),
  Difficulty.medium: _file(Difficulty.medium, id: 'e0000002'),
  Difficulty.hard: _file(Difficulty.hard, id: 'e0000003'),
  Difficulty.superHard: _file(Difficulty.superHard, id: 'e0000004'),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('los assets reales tienen niveles de todas las dificultades, con índices en orden', () async {
    final file = await LevelsRepository().load();
    for (final difficulty in Difficulty.values) {
      final list = file.levels[difficulty]!;
      expect(list.length, greaterThanOrEqualTo(50), reason: difficulty.name);
      for (var i = 0; i < list.length; i++) {
        final level = list[i];
        expect(level.id, boardFingerprint(level.board));
        expect(file.levelsOf(difficulty, level.size)[level.index], same(level));
        expect(level.difficulty, difficulty);
        expect(level.size, inInclusiveRange(6, 12));
        expect(level.board, hasLength(level.size * level.size));
      }
    }
  });

  test('un archivo version 2 se parsea con sus cuatro dificultades', () {
    final file = LevelsFile.fromJsons(_files());
    for (final difficulty in Difficulty.values) {
      expect(file.levels[difficulty], hasLength(1));
    }
    final level = file.levels[Difficulty.easy]!.single;
    expect(level.id, 'e0000001');
    expect(level.board, _rows(6));
    expect(level.solution, [0, 2, 4, 1, 3, 5]);
    expect(file.byId('e0000004')!.difficulty, Difficulty.superHard);
    expect(file.byId('nada'), isNull);
  });

  test('un archivo con version 1 produce un error', () {
    expect(
      () => LevelsFile.fromJsons(_files(easy: _file(Difficulty.easy, root: {'version': 1}))),
      throwsA(isA<LevelsFormatException>()),
    );
  });

  test('un difficulty que no coincide con el del archivo produce un error', () {
    expect(
      () => LevelsFile.fromJsons(_files(easy: _file(Difficulty.medium))),
      throwsA(isA<LevelsFormatException>()),
    );
  });

  test('un board de longitud incorrecta produce un error', () {
    expect(
      () => LevelsFile.fromJsons(
        _files(easy: _file(Difficulty.easy, extra: {'board': '0,0,1'})),
      ),
      throwsA(isA<LevelsFormatException>()),
    );
  });

  test('ids repetidos producen un error', () {
    final files = _files();
    files[Difficulty.medium] = _file(Difficulty.medium, id: 'e0000001');
    expect(() => LevelsFile.fromJsons(files), throwsA(isA<LevelsFormatException>()));
  });

  test('un nivel con score lo conserva', () {
    final file = LevelsFile.fromJsons(
      _files(easy: _file(Difficulty.easy, id: 'e0000001', extra: {'score': 17})),
    );
    expect(file.levels[Difficulty.easy]!.single.score, 17);
  });

  test('un nivel sin score da null', () {
    expect(LevelsFile.fromJsons(_files()).levels[Difficulty.easy]!.single.score, isNull);
  });

  test('un score que no es entero produce un error', () {
    expect(
      () => LevelsFile.fromJsons(
        _files(easy: _file(Difficulty.easy, id: 'e0000001', extra: {'score': 'x'})),
      ),
      throwsA(isA<LevelsFormatException>()),
    );
  });

  // Valores calculados con BoardFingerprint de TypeScript (src/common/Fingerprint.ts).
  test('boardFingerprint coincide con BoardFingerprint de TypeScript', () {
    expect(boardFingerprint(_rows(6)), '40674bab');
    expect(boardFingerprint(_rows(12)), 'b55932ef');
    expect(boardFingerprint(List<int>.filled(49, 0)), '2d2bf2af');
  });
}
