import 'dart:convert';
import 'dart:math' as math;

import '../models/level.dart';
import '../models/progress.dart';

// Texto con el que se lleva el progreso de un dispositivo a otro (SPEC 09):
// un prefijo reconocible y un JSON en base64url.
const transferPrefix = 'FRUITSDOKU1:';

String encodeTransfer(Progress progress) {
  final json = jsonEncode({
    'app': 'fruitsdoku',
    'version': 1,
    'progress': jsonDecode(progress.toJsonString()),
  });
  return '$transferPrefix${base64Url.encode(utf8.encode(json))}';
}

// Devuelve null si el texto no es un progreso válido. Las entradas de niveles
// desconocidos o con otra huella se descartan, como al cargar.
Progress? decodeTransfer(String text, LevelsFile levelsFile) {
  // Al pegar desde un correo o un chat pueden colarse espacios y saltos.
  final clean = text.replaceAll(RegExp(r'\s'), '');
  if (!clean.startsWith(transferPrefix)) return null;
  try {
    final data = base64Url.normalize(clean.substring(transferPrefix.length));
    final json = jsonDecode(utf8.decode(base64Url.decode(data)));
    if (json is! Map<String, dynamic> || json['app'] != 'fruitsdoku' || json['version'] != 1) {
      return null;
    }
    final progress = json['progress'];
    if (progress is! Map<String, dynamic> ||
        progress['version'] != Progress.version ||
        progress['levels'] is! Map<String, dynamic>) {
      return null;
    }
    return Progress.fromJsonString(jsonEncode(progress), levelsFile);
  } on FormatException {
    return null;
  }
}

// Fusiona nivel a nivel sin perder nada: completado gana a en curso y, entre
// dos completados, se quedan el mejor tiempo y la primera fecha. En los demás
// empates gana lo local. `changed` es el número de niveles que cambian.
({Progress progress, int changed}) mergeProgress(Progress local, Progress imported) {
  final result = Map<String, LevelProgress>.of(local.levels);
  var changed = 0;
  for (final MapEntry(key: id, value: other) in imported.levels.entries) {
    final mine = local.levels[id];
    final merged = mine == null ? other : _mergeLevel(mine, other);
    if (mine == null || jsonEncode(merged.toJson()) != jsonEncode(mine.toJson())) {
      result[id] = merged;
      changed++;
    }
  }
  return (progress: Progress(result), changed: changed);
}

LevelProgress _mergeLevel(LevelProgress local, LevelProgress imported) {
  if (!imported.completed) return local;
  if (!local.completed) return imported;
  return local.copyWith(
    bestMs: _min(local.bestMs, imported.bestMs),
    completedAt: _min(local.completedAt, imported.completedAt),
  );
}

int? _min(int? a, int? b) => a == null || b == null ? a ?? b : math.min(a, b);
