import 'package:shared_preferences/shared_preferences.dart';

import '../models/level.dart';
import '../models/progress.dart';

// Lee y escribe el progreso en shared_preferences (localStorage en Web).
class ProgressStore {
  static const key = 'fruitsdoku.progress.v1';

  Future<Progress> load(LevelsFile levelsFile) async {
    final prefs = await SharedPreferences.getInstance();
    String? text;
    try {
      text = prefs.getString(key);
    } on Object {
      // Un valor de otro tipo en la clave cuenta como corrupto.
      text = null;
    }
    return Progress.fromJsonString(text, levelsFile);
  }

  Future<void> save(Progress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, progress.toJsonString());
  }
}
