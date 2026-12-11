import 'package:flutter/foundation.dart';

import '../logic/board_rules.dart' as rules;
import '../logic/board_rules.dart' show CellMark;
import '../models/level.dart';
import 'progress_controller.dart';

// Estado de la partida en curso de un nivel. Si recibe un ProgressController,
// guarda el tablero tras cada cambio y marca el nivel como completado al ganar.
class GameController extends ChangeNotifier {
  GameController(this.level, {List<CellMark>? initialCells, this.progress})
    : _cells = List.of(initialCells ?? _emptyCells(level)) {
    _recompute();
  }

  final Level level;
  final ProgressController? progress;
  final List<CellMark> _cells;
  Set<int> _conflicts = {};
  bool _solved = false;

  List<CellMark> get cells => List.unmodifiable(_cells);
  Set<int> get conflicts => _conflicts;

  // true en cuanto el nivel se resuelve; a partir de ahí no se aceptan toques.
  bool get solved => _solved;

  static List<CellMark> _emptyCells(Level level) =>
      List.filled(level.size * level.size, CellMark.empty);

  // Toque en una celda: avanza su marca en el ciclo.
  void tap(int index) {
    if (_solved) return;
    _cells[index] = rules.nextMark(_cells[index]);
    _recompute();
    if (rules.isSolved(level.board, _cells, level.size)) {
      _solved = true;
      progress?.markCompleted(level);
    } else {
      progress?.saveCells(level, _cells, Duration.zero);
    }
    notifyListeners();
  }

  // Vacía el tablero.
  void restart() {
    if (_solved) return;
    _cells.fillRange(0, _cells.length, CellMark.empty);
    _recompute();
    progress?.saveCells(level, _cells, Duration.zero);
    notifyListeners();
  }

  void _recompute() {
    _conflicts = rules.conflicts(level.board, _cells, level.size);
  }
}
