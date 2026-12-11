import 'package:flutter/foundation.dart';

import '../logic/board_rules.dart' as rules;
import '../logic/board_rules.dart' show CellMark;
import '../models/level.dart';

// Estado de la partida en curso de un nivel.
class GameController extends ChangeNotifier {
  GameController(this.level, {List<CellMark>? initialCells})
    : _cells = List.of(initialCells ?? _emptyCells(level)) {
    _recompute();
  }

  final Level level;
  final List<CellMark> _cells;
  Set<int> _conflicts = {};

  List<CellMark> get cells => List.unmodifiable(_cells);
  Set<int> get conflicts => _conflicts;

  static List<CellMark> _emptyCells(Level level) =>
      List.filled(level.size * level.size, CellMark.empty);

  // Toque en una celda: avanza su marca en el ciclo.
  void tap(int index) {
    _cells[index] = rules.nextMark(_cells[index]);
    _recompute();
    notifyListeners();
  }

  // Vacía el tablero.
  void restart() {
    _cells.fillRange(0, _cells.length, CellMark.empty);
    _recompute();
    notifyListeners();
  }

  void _recompute() {
    _conflicts = rules.conflicts(level.board, _cells, level.size);
  }
}
