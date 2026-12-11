import 'package:shared_preferences/shared_preferences.dart';

// Lee y escribe si el cronómetro está visible, en una clave aparte del progreso,
// del tema y del audio.
class TimerPrefsStore {
  static const key = 'fruitsdoku.timer.v1';

  // Si la clave no existe o tiene un valor desconocido, devuelve true.
  Future<bool> loadVisible() async {
    final prefs = await SharedPreferences.getInstance();
    Object? value;
    try {
      value = prefs.get(key);
    } on Object {
      value = null;
    }
    return value != 'hidden';
  }

  Future<void> saveVisible(bool visible) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, visible ? 'shown' : 'hidden');
  }
}
