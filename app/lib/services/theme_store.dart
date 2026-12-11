import 'package:shared_preferences/shared_preferences.dart';

// Preferencia de tema elegida por el usuario.
enum ThemePreference { system, light, dark }

// Lee y escribe la preferencia de tema en shared_preferences, en una clave
// aparte del progreso.
class ThemeStore {
  static const key = 'fruitsdoku.theme.v1';

  // Si la clave no existe o tiene un valor desconocido, devuelve system.
  Future<ThemePreference> load() async {
    final prefs = await SharedPreferences.getInstance();
    Object? value;
    try {
      value = prefs.get(key);
    } on Object {
      value = null;
    }
    return ThemePreference.values.firstWhere(
      (p) => p.name == value,
      orElse: () => ThemePreference.system,
    );
  }

  Future<void> save(ThemePreference preference) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, preference.name);
  }
}
