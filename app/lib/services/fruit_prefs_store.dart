import 'package:shared_preferences/shared_preferences.dart';

import '../models/fruit.dart';

// Lee y escribe la fruta elegida, en una clave aparte del resto de preferencias.
class FruitPrefsStore {
  static const key = 'fruitsdoku.fruit.v1';

  // Si la clave no existe o tiene un valor desconocido, devuelve el aguacate.
  Future<Fruit> load() async {
    final prefs = await SharedPreferences.getInstance();
    Object? value;
    try {
      value = prefs.get(key);
    } on Object {
      value = null;
    }
    return Fruit.values.asNameMap()[value] ?? Fruit.avocado;
  }

  Future<void> save(Fruit fruit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, fruit.name);
  }
}
