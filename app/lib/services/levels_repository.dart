import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/level.dart';

// Decodifica un JSON; va aparte para poder ejecutarlo con `compute`.
Object? _decode(String text) => jsonDecode(text);

// Carga los niveles desde los assets copiados por `pnpm sync-levels`: uno por
// dificultad, leídos en paralelo y decodificados fuera del hilo de la interfaz.
class LevelsRepository {
  LevelsRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static String assetPath(Difficulty difficulty) =>
      'assets/levels/${difficulty.name}.json';

  final AssetBundle _bundle;

  Future<LevelsFile> load() async {
    final decoded = await Future.wait([
      for (final difficulty in Difficulty.values)
        _bundle
            .loadString(assetPath(difficulty))
            .then((text) => compute(_decode, text)),
    ]);
    return LevelsFile.fromJsons({
      for (var i = 0; i < Difficulty.values.length; i++)
        Difficulty.values[i]: decoded[i],
    });
  }
}
