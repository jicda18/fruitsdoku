import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../logic/board_rules.dart' as rules;
import '../logic/board_rules.dart' show CellMark;
import '../models/level.dart';
import 'progress_controller.dart';

// Estado de la partida en curso de un nivel. Si recibe un ProgressController,
// guarda el tablero y el tiempo tras cada cambio y marca el nivel como
// completado al ganar. El cronómetro lee la hora con `clock.now()`.
class GameController extends ChangeNotifier {
  GameController(
    this.level, {
    List<CellMark>? initialCells,
    Duration initialElapsed = Duration.zero,
    this.progress,
  }) : _cells = List.of(initialCells ?? _emptyCells(level)),
       _accumulated = initialElapsed,
       _hasGame = initialCells != null {
    _recompute();
  }

  final Level level;
  final ProgressController? progress;
  final List<CellMark> _cells;
  Set<int> _conflicts = {};
  bool _solved = false;

  // Tiempo acumulado en tramos ya cerrados y comienzo del tramo en marcha.
  Duration _accumulated;
  DateTime? _runningSince;

  // true si hay una partida que guardar: venía guardada o ya se tocó una celda.
  bool _hasGame;

  List<CellMark> get cells => List.unmodifiable(_cells);
  Set<int> get conflicts => _conflicts;

  // Aguacates en el tablero, estén o no en conflicto.
  int get avocadoCount => _cells.where((mark) => mark == CellMark.avocado).length;

  // Tiempo acumulado más el tramo en marcha.
  Duration get elapsed =>
      _runningSince == null ? _accumulated : _accumulated + clock.now().difference(_runningSince!);

  bool get running => _runningSince != null;

  // true en cuanto el nivel se resuelve; a partir de ahí no se aceptan toques.
  bool get solved => _solved;

  static List<CellMark> _emptyCells(Level level) =>
      List.filled(level.size * level.size, CellMark.empty);

  // Toque en una celda: avanza su marca en el ciclo.
  void tap(int index) {
    if (_solved) return;
    _cells[index] = rules.nextMark(_cells[index]);
    _hasGame = true;
    _recompute();
    if (rules.isSolved(level.board, _cells, level.size)) {
      // Al ganar el reloj se para y `elapsed` queda fijo para el diálogo.
      _accumulated = elapsed;
      _runningSince = null;
      _solved = true;
      progress?.markCompleted(level);
    } else {
      progress?.saveCells(level, _cells, elapsed);
    }
    notifyListeners();
  }

  // Vacía el tablero y pone el tiempo a cero, dejándolo corriendo si corría.
  void restart() {
    if (_solved) return;
    _cells.fillRange(0, _cells.length, CellMark.empty);
    _accumulated = Duration.zero;
    if (_runningSince != null) _runningSince = clock.now();
    _hasGame = true;
    _recompute();
    progress?.saveCells(level, _cells, elapsed);
    notifyListeners();
  }

  // Arranca el reloj. No hace nada si ya corre o si el nivel está resuelto.
  void resumeClock() {
    if (running || _solved) return;
    _runningSince = clock.now();
  }

  // Para el reloj, acumula el tramo y guarda el tiempo. Solo guarda si hay
  // partida: abrir un nivel y salir sin tocar nada no lo deja «en curso».
  void pauseClock() {
    if (_runningSince == null) return;
    _accumulated = elapsed;
    _runningSince = null;
    if (_hasGame && !_solved) {
      // Sin avisar a los oyentes: se llama al cerrar la pantalla y el tiempo no
      // cambia nada de lo que muestran las listas.
      progress?.saveCells(level, _cells, _accumulated, notify: false);
    }
  }

  void _recompute() {
    _conflicts = rules.conflicts(level.board, _cells, level.size);
  }
}
