import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/timer_prefs_store.dart';

// Si el cronómetro de la partida se muestra u oculta. Guarda tras cada cambio.
class TimerPrefsController extends ChangeNotifier {
  TimerPrefsController(this.store, {bool initial = true}) : _visible = initial;

  final TimerPrefsStore store;
  bool _visible;

  // Escrituras encadenadas para que, con toques rápidos, gane la última.
  Future<void> _saving = Future.value();

  bool get visible => _visible;

  // Se completa cuando terminan las escrituras pendientes.
  Future<void> get saved => _saving;

  // Lee la preferencia guardada.
  Future<void> load() async {
    _visible = await store.loadVisible();
    notifyListeners();
  }

  // Alterna entre visible y oculto y guarda la elección.
  Future<void> toggle() {
    _visible = !_visible;
    notifyListeners();
    final visible = _visible;
    _saving = _saving.then((_) => store.saveVisible(visible));
    return _saving;
  }
}
