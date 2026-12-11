import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/services/audio_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine audio;
  late LevelsFile levels;

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    audio = FakeAudioEngine();
    levels = await pumpApp(tester, audio: audio);
    audio.clear();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('tocar una tarjeta de dificultad suena tap', (tester) async {
    await start(tester);
    await tapKey(tester, 'difficulty-easy');
    expect(audio.sfx, [Sfx.tap]);
  });

  testWidgets('tocar cualquier ficha, aunque no sea la primera, suena tap y abre el nivel', (tester) async {
    await start(tester);
    await tapKey(tester, 'difficulty-easy');
    audio.clear();
    final easy2 = levels.levels[Difficulty.easy]![1];
    await tapKey(tester, 'level-${easy2.id}');
    expect(audio.sfx, [Sfx.tap]);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('tocar una ficha y reiniciar suenan tap', (tester) async {
    await start(tester);
    await tapKey(tester, 'difficulty-easy');
    audio.clear();
    final easy1 = levels.levels[Difficulty.easy]!.first;
    await tapKey(tester, 'level-${easy1.id}');
    expect(audio.sfx, [Sfx.tap]);
    audio.clear();
    await tapKey(tester, 'restart');
    expect(audio.sfx, [Sfx.tap]);
  });

  testWidgets('los botones de música y tema suenan tap; el de efectos solo al activarlos', (
    tester,
  ) async {
    await start(tester);
    await tapKey(tester, 'theme-toggle');
    expect(audio.sfx, [Sfx.tap]);
    audio.clear();
    await tapKey(tester, 'music-toggle');
    expect(audio.sfx, [Sfx.tap]);
    audio.clear();
    await tapKey(tester, 'sfx-toggle');
    expect(audio.sfx, isEmpty);
    await tapKey(tester, 'sfx-toggle');
    expect(audio.sfx, [Sfx.tap]);
  });

  testWidgets('los botones del diálogo de victoria suenan tap', (tester) async {
    await start(tester);
    final easy1 = levels.levels[Difficulty.easy]!.first;
    await tapKey(tester, 'difficulty-easy');
    await tapKey(tester, 'level-${easy1.id}');
    for (var row = 0; row < easy1.size; row++) {
      final index = row * easy1.size + easy1.solution[row];
      await tester.tap(find.byKey(ValueKey('cell-$index')));
      await tester.tap(find.byKey(ValueKey('cell-$index')));
      await tester.pump();
    }
    await tester.pump(victoryDialogDelay);
    await tester.pumpAndSettle();
    audio.clear();
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(audio.sfx, [Sfx.tap]);

    // Gana el segundo nivel fácil y vuelve con «Volver».
    final easy2 = levels.levels[Difficulty.easy]![1];
    for (var row = 0; row < easy2.size; row++) {
      final index = row * easy2.size + easy2.solution[row];
      await tester.tap(find.byKey(ValueKey('cell-$index')));
      await tester.tap(find.byKey(ValueKey('cell-$index')));
      await tester.pump();
    }
    await tester.pump(victoryDialogDelay);
    await tester.pumpAndSettle();
    audio.clear();
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(audio.sfx, [Sfx.tap]);
  });
}
