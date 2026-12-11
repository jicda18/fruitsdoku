import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/level.dart';

// Carga los niveles desde el asset copiado por `pnpm sync-levels`.
class LevelsRepository {
  LevelsRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/levels.json';

  final AssetBundle _bundle;

  Future<LevelsFile> load() async {
    final text = await _bundle.loadString(assetPath);
    return LevelsFile.fromJson(jsonDecode(text));
  }
}
