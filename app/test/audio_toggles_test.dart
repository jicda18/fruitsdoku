import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

const _sfxToggle = ValueKey('sfx-toggle');
const _musicToggle = ValueKey('music-toggle');

void main() {
  testWidgets('los botones de efectos y música están en el inicio, la lista y el juego', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);
    expect(find.byKey(_sfxToggle), findsOneWidget);
    expect(find.byKey(_musicToggle), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('difficulty-easy')));
    await tester.pumpAndSettle();
    expect(find.byKey(_sfxToggle), findsOneWidget);
    expect(find.byKey(_musicToggle), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('level-${levels.levels[Difficulty.easy]!.first.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(_sfxToggle), findsOneWidget);
    expect(find.byKey(_musicToggle), findsOneWidget);
  });

  testWidgets('el orden es efectos, música y tema', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester);
    final sfx = tester.getCenter(find.byKey(_sfxToggle)).dx;
    final music = tester.getCenter(find.byKey(_musicToggle)).dx;
    final theme = tester.getCenter(find.byKey(const ValueKey('theme-toggle'))).dx;
    expect(sfx < music && music < theme, isTrue);
  });

  testWidgets('desactivar la música la pausa y activarla la arranca', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final audio = FakeAudioEngine();
    await pumpApp(tester, audio: audio);
    expect(find.byIcon(Icons.music_note), findsOneWidget);
    audio.clear();

    await tester.tap(find.byKey(_musicToggle));
    await tester.pumpAndSettle();
    expect(audio.calls, contains('pauseMusic'));
    expect(audio.musicPlaying, isFalse);
    expect(find.byIcon(Icons.music_off), findsOneWidget);
    expect(find.byTooltip('Música: no'), findsOneWidget);

    audio.clear();
    await tester.tap(find.byKey(_musicToggle));
    await tester.pumpAndSettle();
    expect(audio.calls, contains('startMusic'));
    expect(audio.musicPlaying, isTrue);
    expect(find.byTooltip('Música: sí'), findsOneWidget);
  });

  testWidgets('el botón de efectos cambia de icono y se conserva al reabrir la app', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester);
    expect(find.byIcon(Icons.volume_up), findsOneWidget);
    await tester.tap(find.byKey(_sfxToggle));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.volume_off), findsOneWidget);
    expect(find.byTooltip('Efectos: no'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester);
    expect(find.byIcon(Icons.volume_off), findsOneWidget);
  });
}
