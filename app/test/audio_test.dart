import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/services/audio_engine.dart';
import 'package:fruitsdoku/services/audio_prefs_store.dart';
import 'package:fruitsdoku/state/audio_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_audio_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioPrefs.fromJsonString', () {
    for (final (name, raw) in [
      ('ausente', null),
      ('no es JSON', '{sfx: no'),
      ('no es un objeto', '[true, false]'),
      ('campos no booleanos', '{"sfx": "no", "music": 0}'),
      ('objeto vacío', '{}'),
    ]) {
      test('valor $name → los dos activos', () {
        expect(AudioPrefs.fromJsonString(raw), const AudioPrefs(sfx: true, music: true));
      });
    }

    test('un campo válido se respeta y el que falta vale true', () {
      expect(AudioPrefs.fromJsonString('{"sfx": false}'), const AudioPrefs(sfx: false));
      expect(AudioPrefs.fromJsonString('{"music": false}'), const AudioPrefs(music: false));
    });
  });

  group('AudioPrefsStore', () {
    test('clave ausente → los dos activos', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await AudioPrefsStore().load(), const AudioPrefs());
    });

    test('clave inválida o de otro tipo → los dos activos', () async {
      SharedPreferences.setMockInitialValues({AudioPrefsStore.key: 'basura'});
      expect(await AudioPrefsStore().load(), const AudioPrefs());
      SharedPreferences.setMockInitialValues({AudioPrefsStore.key: 42});
      expect(await AudioPrefsStore().load(), const AudioPrefs());
    });

    test('guarda y restaura', () async {
      SharedPreferences.setMockInitialValues({});
      await AudioPrefsStore().save(const AudioPrefs(sfx: false, music: true));
      expect(await AudioPrefsStore().load(), const AudioPrefs(sfx: false, music: true));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AudioPrefsStore.key), '{"sfx":false,"music":true}');
    });
  });

  group('AudioController', () {
    late FakeAudioEngine engine;

    Future<AudioController> loaded() async {
      engine = FakeAudioEngine();
      final audio = AudioController(engine, AudioPrefsStore());
      await audio.load();
      return audio;
    }

    test('la primera vez los dos están activos', () async {
      SharedPreferences.setMockInitialValues({});
      final audio = await loaded();
      expect(audio.sfxOn, isTrue);
      expect(audio.musicOn, isTrue);
    });

    test('los cambios se guardan y se restauran', () async {
      SharedPreferences.setMockInitialValues({});
      final audio = await loaded();
      await audio.toggleSfx();
      await audio.toggleMusic();
      expect(audio.sfxOn, isFalse);
      expect(audio.musicOn, isFalse);

      final again = await loaded();
      expect(again.sfxOn, isFalse);
      expect(again.musicOn, isFalse);
    });

    test('con los efectos desactivados, play no llama al motor', () async {
      SharedPreferences.setMockInitialValues({
        AudioPrefsStore.key: '{"sfx": false, "music": true}',
      });
      final audio = await loaded();
      engine.clear();
      audio.play(Sfx.place, haptic: Haptic.light);
      audio.play(Sfx.victory, haptic: Haptic.heavy);
      expect(engine.calls, isEmpty);
    });

    test('con los efectos activos, play pide el efecto y la vibración', () async {
      SharedPreferences.setMockInitialValues({});
      final audio = await loaded();
      engine.clear();
      audio.play(Sfx.conflict, haptic: Haptic.medium);
      expect(engine.sfx, [Sfx.conflict]);
      expect(engine.haptics, [Haptic.medium]);
    });

    test('activar los efectos suena tap; desactivarlos, nada', () async {
      SharedPreferences.setMockInitialValues({});
      final audio = await loaded();
      engine.clear();
      await audio.toggleSfx();
      expect(engine.sfx, isEmpty);
      await audio.toggleSfx();
      expect(engine.sfx, [Sfx.tap]);
    });
  });
}
