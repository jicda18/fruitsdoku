import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/level.dart';

// Lee y escribe el último tamaño de tablero elegido en cada dificultad, en una
// clave aparte del resto de preferencias.
class SizePrefsStore {
  static const key = 'fruitsdoku.size.v1';

  // Si la clave no existe o el JSON no es válido, devuelve un mapa vacío; las
  // entradas que no son enteros se descartan.
  Future<Map<Difficulty, int>> load() async {
    final prefs = await SharedPreferences.getInstance();
    Object? json;
    try {
      json = jsonDecode(prefs.getString(key) ?? '{}');
    } on Object {
      json = null;
    }
    if (json is! Map<String, dynamic>) return {};
    return {
      for (final difficulty in Difficulty.values)
        if (json[difficulty.name] case final int size) difficulty: size,
    };
  }

  Future<void> save(Map<Difficulty, int> sizes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode({
        for (final entry in sizes.entries) entry.key.name: entry.value,
      }),
    );
  }
}
