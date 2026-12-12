import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/fruit.dart';
import '../services/app_icon_service.dart';
import '../services/fruit_prefs_store.dart';

// Fruta elegida: la ficha del tablero y la marca. Guarda tras cada cambio.
class FruitPrefsController extends ChangeNotifier {
  FruitPrefsController(this.store, {Fruit initial = Fruit.avocado, this.icons})
    : _fruit = initial;

  final FruitPrefsStore store;
  final AppIconService? icons; // icono de la app; null en algunos tests
  Fruit _fruit;

  // Escrituras encadenadas para que, con toques rápidos, gane la última.
  Future<void> _saving = Future.value();

  Fruit get fruit => _fruit;

  // Se completa cuando terminan las escrituras pendientes.
  Future<void> get saved => _saving;

  // Lee la preferencia guardada.
  Future<void> load() async {
    _fruit = await store.load();
    notifyListeners();
    // Por si el icono quedó desfasado (la app se cerró antes de cambiarlo).
    unawaited(icons?.setIcon(_fruit));
  }

  Future<void> select(Fruit fruit) {
    if (fruit == _fruit) return _saving;
    _fruit = fruit;
    notifyListeners();
    _saving = _saving.then((_) => store.save(fruit));
    unawaited(icons?.setIcon(fruit));
    return _saving;
  }
}
