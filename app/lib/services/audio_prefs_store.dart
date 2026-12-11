import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

// Preferencias de audio: efectos (con la vibración) y música.
class AudioPrefs {
  const AudioPrefs({this.sfx = true, this.music = true});

  final bool sfx;
  final bool music;

  AudioPrefs copyWith({bool? sfx, bool? music}) =>
      AudioPrefs(sfx: sfx ?? this.sfx, music: music ?? this.music);

  Map<String, Object> toJson() => {'sfx': sfx, 'music': music};

  // Un valor ausente, que no es JSON válido o sin un campo booleano deja ese
  // campo a true. Nunca lanza.
  static AudioPrefs fromJsonString(String? raw) {
    Object? decoded;
    try {
      decoded = raw == null ? null : jsonDecode(raw);
    } on Object {
      decoded = null;
    }
    final map = decoded is Map ? decoded : const {};
    final sfx = map['sfx'];
    final music = map['music'];
    return AudioPrefs(sfx: sfx is bool ? sfx : true, music: music is bool ? music : true);
  }

  @override
  bool operator ==(Object other) =>
      other is AudioPrefs && other.sfx == sfx && other.music == music;

  @override
  int get hashCode => Object.hash(sfx, music);
}

// Lee y escribe las preferencias de audio en shared_preferences, en una clave
// aparte del progreso y del tema.
class AudioPrefsStore {
  static const key = 'fruitsdoku.audio.v1';

  Future<AudioPrefs> load() async {
    final prefs = await SharedPreferences.getInstance();
    Object? value;
    try {
      value = prefs.get(key);
    } on Object {
      value = null;
    }
    return AudioPrefs.fromJsonString(value is String ? value : null);
  }

  Future<void> save(AudioPrefs audio) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(audio.toJson()));
  }
}
