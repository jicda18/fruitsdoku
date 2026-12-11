import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../services/theme_store.dart';

// Preferencia de tema activa. Guarda en el store tras cada cambio.
class ThemeController extends ChangeNotifier {
  ThemeController(this.store, {ThemePreference initial = ThemePreference.system})
    : _preference = initial;

  final ThemeStore store;
  ThemePreference _preference;

  // Escrituras encadenadas para que, con toques rápidos, gane la última.
  Future<void> _saving = Future.value();

  ThemePreference get preference => _preference;

  // Se completa cuando terminan las escrituras pendientes.
  Future<void> get saved => _saving;

  ThemeMode get themeMode => switch (_preference) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };

  // Lee la preferencia guardada.
  Future<void> load() async {
    _preference = await store.load();
    notifyListeners();
  }

  // Rota system → light → dark → system y guarda la elección.
  void cycle() {
    final values = ThemePreference.values;
    _preference = values[(_preference.index + 1) % values.length];
    notifyListeners();
    final preference = _preference;
    _saving = _saving.then((_) => store.save(preference));
    unawaited(_saving);
  }
}
