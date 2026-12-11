// Reglas del tablero: ciclo de marcas, conflictos y victoria.

// Marca de una celda; se serializa por su índice (0, 1, 2).
enum CellMark { empty, cross, avocado }

// Ciclo de toque: vacía → X → aguacate → vacía.
CellMark nextMark(CellMark mark) => switch (mark) {
  CellMark.empty => CellMark.cross,
  CellMark.cross => CellMark.avocado,
  CellMark.avocado => CellMark.empty,
};

// Devuelve los índices de los aguacates en conflicto: comparten fila, columna
// o región con otro aguacate, o lo tocan en diagonal. Las X no cuentan.
Set<int> conflicts(List<int> board, List<CellMark> cells, int size) {
  final avocados = <int>[
    for (var i = 0; i < cells.length; i++)
      if (cells[i] == CellMark.avocado) i,
  ];
  final result = <int>{};
  for (var a = 0; a < avocados.length; a++) {
    for (var b = a + 1; b < avocados.length; b++) {
      final i = avocados[a];
      final j = avocados[b];
      final rowI = i ~/ size, colI = i % size;
      final rowJ = j ~/ size, colJ = j % size;
      final clash = rowI == rowJ ||
          colI == colJ ||
          board[i] == board[j] ||
          ((rowI - rowJ).abs() == 1 && (colI - colJ).abs() == 1);
      if (clash) {
        result
          ..add(i)
          ..add(j);
      }
    }
  }
  return result;
}

// El nivel está resuelto si hay exactamente `size` aguacates sin conflictos.
bool isSolved(List<int> board, List<CellMark> cells, int size) {
  final count = cells.where((mark) => mark == CellMark.avocado).length;
  return count == size && conflicts(board, cells, size).isEmpty;
}
