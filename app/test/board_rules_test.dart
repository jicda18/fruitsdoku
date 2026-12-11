import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/board_rules.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/levels_repository.dart';

// Tablero 6×6 con 6 regiones rectangulares de 3 filas × 2 columnas: la región de
// (r, c) es c ~/ 2 en las filas 0-2 y 3 + c ~/ 2 en las filas 3-5.
const size = 6;
final board = [
  for (var r = 0; r < size; r++)
    for (var c = 0; c < size; c++) (r < 3 ? 0 : 3) + c ~/ 2,
];

List<CellMark> withAvocados(List<int> indices) {
  final cells = List.filled(size * size, CellMark.empty);
  for (final i in indices) {
    cells[i] = CellMark.avocado;
  }
  return cells;
}

int at(int row, int col) => row * size + col;

// Celdas con aguacate en la columna de la solución de cada fila.
List<CellMark> cellsFromSolution(Level level) {
  final cells = List.filled(level.size * level.size, CellMark.empty);
  for (var row = 0; row < level.size; row++) {
    cells[row * level.size + level.solution[row]] = CellMark.avocado;
  }
  return cells;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el ciclo de toque recorre los 3 estados', () {
    expect(nextMark(CellMark.empty), CellMark.cross);
    expect(nextMark(CellMark.cross), CellMark.avocado);
    expect(nextMark(CellMark.avocado), CellMark.empty);
  });

  group('conflicts', () {
    test('misma fila', () {
      // (0,0) región 0 y (0,4) región 2.
      expect(conflicts(board, withAvocados([at(0, 0), at(0, 4)]), size), {at(0, 0), at(0, 4)});
    });

    test('misma columna', () {
      // (0,0) región 0 y (4,0) región 3.
      expect(conflicts(board, withAvocados([at(0, 0), at(4, 0)]), size), {at(0, 0), at(4, 0)});
    });

    test('misma región', () {
      // (0,0) y (2,1): ambas en la región 0, sin fila, columna ni diagonal común.
      expect(conflicts(board, withAvocados([at(0, 0), at(2, 1)]), size), {at(0, 0), at(2, 1)});
    });

    test('diagonal', () {
      // (2,1) región 0 y (3,2) región 4.
      expect(conflicts(board, withAvocados([at(2, 1), at(3, 2)]), size), {at(2, 1), at(3, 2)});
    });

    test('sin conflicto', () {
      // (0,0) región 0 y (1,2) región 1: distintas filas, columnas y regiones, sin tocarse.
      expect(conflicts(board, withAvocados([at(0, 0), at(1, 2)]), size), isEmpty);
    });

    test('las X no cuentan', () {
      final cells = withAvocados([at(0, 0)]);
      cells[at(0, 1)] = CellMark.cross;
      cells[at(1, 1)] = CellMark.cross;
      expect(conflicts(board, cells, size), isEmpty);
    });
  });

  test('la solución de niveles reales de cada dificultad está resuelta', () async {
    final file = await LevelsRepository().load();
    for (final difficulty in Difficulty.values) {
      for (final level in [file.levels[difficulty]!.first, file.levels[difficulty]!.last]) {
        final cells = cellsFromSolution(level);
        expect(isSolved(level.board, cells, level.size), isTrue, reason: level.id);

        // Las X en las celdas restantes no cambian el resultado.
        final withCrosses = [
          for (final mark in cells) mark == CellMark.empty ? CellMark.cross : mark,
        ];
        expect(isSolved(level.board, withCrosses, level.size), isTrue, reason: level.id);
      }
    }
  });

  test('menos de N aguacates no está resuelto', () async {
    final level = (await LevelsRepository().load()).levels[Difficulty.easy]!.first;
    final cells = cellsFromSolution(level);
    cells[cells.indexOf(CellMark.avocado)] = CellMark.empty;
    expect(isSolved(level.board, cells, level.size), isFalse);
  });
}
