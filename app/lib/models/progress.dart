import 'dart:convert';

import '../logic/board_rules.dart';
import '../logic/fingerprint.dart';
import 'level.dart';

// Progreso de un nivel.
class LevelProgress {
  const LevelProgress({
    required this.fp,
    this.completed = false,
    this.cells,
    this.elapsedMs = 0,
    this.bestMs,
    this.completedAt,
  });

  final String fp; // huella del board con el que se guardó
  final bool completed;
  final List<CellMark>? cells; // tablero en curso, o null si no hay partida
  final int elapsedMs; // tiempo de la partida en curso; 0 si no hay partida
  final int? bestMs; // mejor tiempo al completarlo, o null si no se conoce
  final int? completedAt; // primera vez que se completó (epoch en ms)

  LevelProgress copyWith({
    bool? completed,
    List<CellMark>? cells,
    int? elapsedMs,
    int? bestMs,
    int? completedAt,
    bool clearCells = false,
  }) => LevelProgress(
    fp: fp,
    completed: completed ?? this.completed,
    cells: clearCells ? null : (cells ?? this.cells),
    elapsedMs: elapsedMs ?? this.elapsedMs,
    bestMs: bestMs ?? this.bestMs,
    completedAt: completedAt ?? this.completedAt,
  );

  Map<String, Object?> toJson() => {
    'fp': fp,
    'completed': completed,
    'cells': cells?.map((mark) => mark.index).toList(),
    'elapsedMs': elapsedMs,
    'bestMs': ?bestMs,
    'completedAt': ?completedAt,
  };
}

// Progreso completo, guardado como JSON en una única clave.
class Progress {
  Progress([Map<String, LevelProgress>? levels]) : levels = levels ?? {};

  static const version = 1;

  final Map<String, LevelProgress> levels;

  String toJsonString() => jsonEncode({
    'version': version,
    'levels': {for (final entry in levels.entries) entry.key: entry.value.toJson()},
  });

  // Parsea el JSON guardado y descarta lo que no encaja con los niveles actuales.
  // Nunca lanza: ante cualquier problema devuelve el progreso vacío o sin esa entrada.
  static Progress fromJsonString(String? text, LevelsFile levelsFile) {
    if (text == null) return Progress();
    Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return Progress();
    }
    if (json is! Map<String, dynamic> ||
        json['version'] != version ||
        json['levels'] is! Map<String, dynamic>) {
      return Progress();
    }

    final result = <String, LevelProgress>{};
    for (final entry in (json['levels'] as Map<String, dynamic>).entries) {
      final level = levelsFile.byId(entry.key);
      final raw = entry.value;
      // Se descartan ids inexistentes y entradas cuya huella no coincide.
      if (level == null || raw is! Map<String, dynamic>) continue;
      final fp = raw['fp'];
      if (fp is! String || fp != boardFingerprint(level.board)) continue;
      result[entry.key] = LevelProgress(
        fp: fp,
        completed: raw['completed'] == true,
        cells: _parseCells(raw['cells'], level.size),
        elapsedMs: _parseElapsed(raw['elapsedMs']),
        bestMs: _parseOptional(raw['bestMs']),
        completedAt: _parseOptional(raw['completedAt']),
      );
    }
    return Progress(result);
  }

  // Un tiempo ausente, no entero o negativo vale 0.
  static int _parseElapsed(Object? raw) => raw is int && raw >= 0 ? raw : 0;

  // Un valor ausente, no entero o negativo es null.
  static int? _parseOptional(Object? raw) => raw is int && raw >= 0 ? raw : null;

  // Devuelve null si las celdas no existen o no tienen el formato esperado.
  static List<CellMark>? _parseCells(Object? raw, int size) {
    if (raw is! List || raw.length != size * size) return null;
    final cells = <CellMark>[];
    for (final item in raw) {
      if (item is! int || item < 0 || item >= CellMark.values.length) return null;
      cells.add(CellMark.values[item]);
    }
    return cells;
  }
}
