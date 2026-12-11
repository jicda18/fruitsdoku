import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/services/audio_prefs_store.dart';
import 'package:fruitsdoku/state/audio_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

const _musicOff = {AudioPrefsStore.key: '{"sfx": true, "music": false}'};

void main() {
  void setLifecycle(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  testWidgets('la música arranca tras la carga si está activa', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final audio = FakeAudioEngine();
    await pumpApp(tester, audio: audio);
    expect(audio.musicPlaying, isTrue);
  });

  testWidgets('con la música desactivada no arranca tras la carga', (tester) async {
    SharedPreferences.setMockInitialValues(_musicOff);
    final audio = FakeAudioEngine();
    await pumpApp(tester, audio: audio);
    expect(audio.calls, isNot(contains('startMusic')));
  });

  testWidgets('con musicOn, paused pausa la música y resumed la reanuda', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final audio = FakeAudioEngine();
    await pumpApp(tester, audio: audio);
    addTearDown(() => setLifecycle(tester, AppLifecycleState.resumed));

    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.hidden);
    setLifecycle(tester, AppLifecycleState.paused);
    expect(audio.musicPlaying, isFalse);

    setLifecycle(tester, AppLifecycleState.hidden);
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.resumed);
    expect(audio.musicPlaying, isTrue);
  });

  testWidgets('con musicOn falso, resumed no reanuda la música', (tester) async {
    SharedPreferences.setMockInitialValues(_musicOff);
    final audio = FakeAudioEngine();
    await pumpApp(tester, audio: audio);
    addTearDown(() => setLifecycle(tester, AppLifecycleState.resumed));

    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.hidden);
    setLifecycle(tester, AppLifecycleState.paused);
    expect(audio.musicPlaying, isFalse);
    setLifecycle(tester, AppLifecycleState.hidden);
    setLifecycle(tester, AppLifecycleState.inactive);
    setLifecycle(tester, AppLifecycleState.resumed);
    expect(audio.calls, isNot(contains('startMusic')));
    expect(audio.musicPlaying, isFalse);
  });

  group('desbloqueo en Web', () {
    testWidgets('la música espera al primer toque y arranca con unlock', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final engine = FakeAudioEngine();
      final audio = AudioController(engine, AudioPrefsStore(), needsUnlock: true);
      addTearDown(audio.dispose);
      await tester.runAsync(audio.load);
      expect(engine.calls, isNot(contains('startMusic')));

      // Antes del desbloqueo, volver al primer plano tampoco la arranca.
      setLifecycle(tester, AppLifecycleState.inactive);
      setLifecycle(tester, AppLifecycleState.resumed);
      expect(engine.calls, isNot(contains('startMusic')));

      audio.unlock();
      expect(engine.musicPlaying, isTrue);
      engine.clear();
      audio.unlock();
      expect(engine.calls, isEmpty);
    });

    testWidgets('con la música desactivada, unlock no la arranca', (tester) async {
      SharedPreferences.setMockInitialValues(_musicOff);
      final engine = FakeAudioEngine();
      final audio = AudioController(engine, AudioPrefsStore(), needsUnlock: true);
      addTearDown(audio.dispose);
      await tester.runAsync(audio.load);
      audio.unlock();
      expect(engine.calls, isNot(contains('startMusic')));
    });
  });
}
