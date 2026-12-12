import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/level.dart';
import '../services/size_prefs_store.dart';

// Último tamaño de tablero elegido en cada dificultad. Guarda tras cada cambio.
class SizePrefsController extends ChangeNotifier {
  SizePrefsController(this.store);

  final SizePrefsStore store;
  Map<Difficulty, int> _sizes = {};

  // Escrituras encadenadas para que, con toques rápidos, gane la última.
  Future<void> _saving = Future.value();

  // Se completa cuando terminan las escrituras pendientes.
  Future<void> get saved => _saving;

  // Lee la preferencia guardada.
  Future<void> load() async {
    _sizes = await store.load();
    notifyListeners();
  }

  // Tamaño con el que se abre una dificultad entre los disponibles (de menor a
  // mayor): el guardado si sigue existiendo y, si no, el más pequeño.
  int sizeFor(Difficulty difficulty, List<int> available) {
    final size = _sizes[difficulty];
    if (size != null && available.contains(size)) return size;
    return available.firstOrNull ?? 0;
  }

  // Guarda el tamaño elegido en una dificultad.
  Future<void> select(Difficulty difficulty, int size) {
    _sizes[difficulty] = size;
    notifyListeners();
    final sizes = Map.of(_sizes);
    _saving = _saving.then((_) => store.save(sizes));
    return _saving;
  }
}
