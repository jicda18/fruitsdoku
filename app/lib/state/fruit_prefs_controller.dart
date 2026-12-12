import 'package:flutter/foundation.dart';

import '../models/fruit.dart';
import '../services/fruit_prefs_store.dart';

// Fruta de la ficha del tablero. Guarda tras cada cambio.
class FruitPrefsController extends ChangeNotifier {
  FruitPrefsController(this.store, {Fruit initial = Fruit.avocado}) : _fruit = initial;

  final FruitPrefsStore store;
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
  }

  Future<void> select(Fruit fruit) {
    if (fruit == _fruit) return _saving;
    _fruit = fruit;
    notifyListeners();
    _saving = _saving.then((_) => store.save(fruit));
    return _saving;
  }
}
