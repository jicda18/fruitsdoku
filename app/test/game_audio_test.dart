import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/services/audio_engine.dart';
import 'package:fruitsdoku/services/audio_prefs_store.dart';
import 'package:fruitsdoku/state/audio_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

Finder _cell(int index) => find.byKey(ValueKey('cell-$index'));

Future<void> _tapCell(WidgetTester tester, int index) async {
  await tester.tap(_cell(index));
  await tester.pump();
}

void main() {
  late FakeAudioEngine audio;
  late Level easy1;

  // Monta la app con el motor falso y abre el primer nivel fácil desde el inicio.
  Future<void> openEasy1(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    audio = FakeAudioEngine();
    final levels = await pumpApp(tester, audio: audio);
    easy1 = levels.levels[Difficulty.easy]!.first;
    await tester.tap(find.byKey(const ValueKey('difficulty-easy')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('level-${easy1.id}')));
    await tester.pumpAndSettle();
    audio.clear();
  }

  testWidgets('el ciclo vacío → X → aguacate → vacío suena cross, place y clear', (tester) async {
    await openEasy1(tester);
    await _tapCell(tester, 0);
    await _tapCell(tester, 0);
    await _tapCell(tester, 0);
    expect(audio.sfx, [Sfx.cross, Sfx.place, Sfx.clear]);
    expect(audio.haptics, [Haptic.light]);
  });

  testWidgets('dos aguacates en la misma fila suenan conflict con vibración medium', (
    tester,
  ) async {
    await openEasy1(tester);
    final last = easy1.size - 1;
    await _tapCell(tester, 0);
    await _tapCell(tester, 0);
    audio.clear();
    await _tapCell(tester, last);
    await _tapCell(tester, last);
    expect(audio.sfx, [Sfx.cross, Sfx.conflict]);
    expect(audio.haptics, [Haptic.medium]);
  });

  testWidgets('reiniciar no suena como un toque de celda', (tester) async {
    await openEasy1(tester);
    await _tapCell(tester, 0);
    audio.clear();
    await tester.tap(find.byKey(const ValueKey('restart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('restart-confirm')));
    await tester.pumpAndSettle();
    expect(audio.sfx, isNot(contains(Sfx.clear)));
  });

  testWidgets('con los efectos desactivados no suena ningún efecto ni hay vibración', (
    tester,
  ) async {
    await openEasy1(tester, prefs: {AudioPrefsStore.key: '{"sfx": false, "music": true}'});
    final last = easy1.size - 1;
    for (final index in [0, 0, last, last, last, 0]) {
      await _tapCell(tester, index);
    }
    // Resolver el nivel tampoco suena ni vibra.
    for (var row = 0; row < easy1.size; row++) {
      final index = row * easy1.size + easy1.solution[row];
      await _tapCell(tester, index);
      await _tapCell(tester, index);
    }
    await tester.pump(victoryDialogDelay);
    await tester.pumpAndSettle();
    expect(find.text('¡Nivel completado!'), findsOneWidget);
    expect(audio.sfx, isEmpty);
    expect(audio.haptics, isEmpty);
  });

  testWidgets('al ganar suena victory con vibración heavy y la música baja y vuelve', (
    tester,
  ) async {
    await openEasy1(tester);
    expect(audio.musicVolume, AudioController.musicVolume);
    final cells = [
      for (var row = 0; row < easy1.size; row++) row * easy1.size + easy1.solution[row],
    ];
    for (final index in cells.take(cells.length - 1)) {
      await _tapCell(tester, index);
      await _tapCell(tester, index);
    }
    audio.clear();
    await _tapCell(tester, cells.last);
    await _tapCell(tester, cells.last);
    // La celda que gana no suena place: suena la fanfarria.
    expect(audio.sfx, [Sfx.cross, Sfx.victory]);
    expect(audio.haptics, [Haptic.heavy]);
    expect(audio.musicVolume, AudioController.duckedVolume);

    await tester.pump(AudioController.duckDuration - const Duration(milliseconds: 100));
    expect(audio.musicVolume, AudioController.duckedVolume);
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.musicVolume, AudioController.musicVolume);
    await tester.pumpAndSettle();
  });
}
