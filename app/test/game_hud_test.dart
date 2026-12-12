import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart' show victoryDialogDelay;
import 'package:fruitsdoku/services/audio_engine.dart';
import 'package:fruitsdoku/services/timer_prefs_store.dart';
import 'package:fruitsdoku/state/progress_controller.dart';
import 'package:fruitsdoku/state/timer_prefs_controller.dart';
import 'package:provider/provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

Finder _cell(int index) => find.byKey(ValueKey('cell-$index'));
final _timer = find.byKey(const ValueKey('timer'));
final _timerText = find.byKey(const ValueKey('timer-text'));
final _count = find.byKey(const ValueKey('avocado-count'));

void main() {
  late FakeAudioEngine audio;
  late Level easy1;

  void setLifecycle(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  Future<void> openLevel(WidgetTester tester, Level level) async {
    await tester.tap(find.byKey(const ValueKey('difficulty-easy')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('level-${level.id}')));
    await tester.pumpAndSettle();
  }

  // Monta la app y abre el primer nivel fácil con el cronómetro en 0:00.
  Future<void> openEasy1(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    audio = FakeAudioEngine();
    final levels = await pumpApp(tester, audio: audio);
    easy1 = levels.levels[Difficulty.easy]!.first;
    await openLevel(tester, easy1);
    audio.clear();
  }

  Future<void> placeAvocado(WidgetTester tester, int index) async {
    await tester.tap(_cell(index));
    await tester.tap(_cell(index));
    await tester.pump();
  }

  String text(WidgetTester tester, Finder finder) => tester.widget<Text>(finder).data!;

  group('contador', () {
    testWidgets('pasa de 0/N a 1/N al colocar un aguacate y vuelve al vaciarlo', (tester) async {
      await openEasy1(tester);
      final n = easy1.size;
      expect(text(tester, _count), '0/$n');

      await tester.tap(_cell(0)); // X
      await tester.pump();
      expect(text(tester, _count), '0/$n');

      await tester.tap(_cell(0)); // aguacate
      await tester.pump();
      expect(text(tester, _count), '1/$n');

      await tester.tap(_cell(0)); // vacía
      await tester.pump();
      expect(text(tester, _count), '0/$n');
    });

    testWidgets('cuenta también los aguacates en conflicto', (tester) async {
      await openEasy1(tester);
      await placeAvocado(tester, 0);
      await placeAvocado(tester, easy1.size - 1); // misma fila
      expect(find.byKey(const ValueKey('conflict-0')), findsOneWidget);
      expect(text(tester, _count), '2/${easy1.size}');
    });
  });

  group('cronómetro', () {
    testWidgets('marca 0:00 al abrir y 0:03 tras 3 segundos', (tester) async {
      await openEasy1(tester);
      expect(text(tester, _timerText), '0:00');
      await tester.pump(const Duration(seconds: 3));
      expect(text(tester, _timerText), '0:03');
    });

    testWidgets('con la app en paused no avanza y con resumed continúa', (tester) async {
      await openEasy1(tester);
      addTearDown(() => setLifecycle(tester, AppLifecycleState.resumed));
      await tester.pump(const Duration(seconds: 3));

      setLifecycle(tester, AppLifecycleState.inactive);
      setLifecycle(tester, AppLifecycleState.hidden);
      setLifecycle(tester, AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 10));
      expect(text(tester, _timerText), '0:03');

      setLifecycle(tester, AppLifecycleState.hidden);
      setLifecycle(tester, AppLifecycleState.inactive);
      setLifecycle(tester, AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 2));
      expect(text(tester, _timerText), '0:05');
    });

    testWidgets('salir del nivel y volver a entrar reanuda el tiempo', (tester) async {
      await openEasy1(tester);
      await tester.tap(_cell(0)); // hay partida que guardar
      await tester.pump(const Duration(seconds: 3));
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Fuera del nivel el reloj no corre.
      await tester.pump(const Duration(seconds: 20));

      await tester.tap(find.byKey(ValueKey('level-${easy1.id}')));
      await tester.pumpAndSettle();
      // El reloj corre hasta que termina la animación de salida (≈ 1 s).
      final resumed = text(tester, _timerText);
      expect(resumed, anyOf('0:03', '0:04'));
      await tester.pump(const Duration(seconds: 2));
      expect(text(tester, _timerText), resumed == '0:03' ? '0:05' : '0:06');
    });

    testWidgets('abrir un nivel y salir sin tocar nada no lo deja en curso', (tester) async {
      await openEasy1(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pageBack();
      await tester.pumpAndSettle();
      final progress = tester.element(find.byType(Scaffold).first).read<ProgressController>();
      expect(progress.progress.levels.containsKey(easy1.id), isFalse);
    });

    testWidgets('reiniciar vuelve a 0:00', (tester) async {
      await openEasy1(tester);
      await tester.tap(_cell(0));
      await tester.pump(const Duration(seconds: 4));
      expect(text(tester, _timerText), '0:04');

      await tester.tap(find.byKey(const ValueKey('restart')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('restart-confirm')));
      await tester.pumpAndSettle();
      expect(text(tester, _timerText), '0:00');
      await tester.pump(const Duration(seconds: 2));
      expect(text(tester, _timerText), '0:02');
    });

    testWidgets('tocarlo lo oculta, suena tap y la preferencia se guarda', (tester) async {
      await openEasy1(tester);
      await tester.tap(_timer);
      await tester.pump();

      expect(_timerText, findsNothing);
      expect(find.byIcon(Icons.timer_off_outlined), findsOneWidget);
      expect(audio.sfx, [Sfx.tap]);
      final prefs = tester.element(_timer).read<TimerPrefsController>();
      await tester.runAsync(() => prefs.saved);
      expect((await SharedPreferences.getInstance()).getString(TimerPrefsStore.key), 'hidden');

      await tester.tap(_timer);
      await tester.pump();
      expect(_timerText, findsOneWidget);
      await tester.runAsync(() => prefs.saved);
      expect((await SharedPreferences.getInstance()).getString(TimerPrefsStore.key), 'shown');
    });

    testWidgets('oculto sigue contando', (tester) async {
      await openEasy1(tester);
      await tester.tap(_timer);
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(_timer);
      await tester.pump();
      expect(text(tester, _timerText), '0:05');
    });

    testWidgets('con la preferencia guardada en oculto, arranca oculto', (tester) async {
      await openEasy1(tester, prefs: {TimerPrefsStore.key: 'hidden'});
      expect(_timerText, findsNothing);
      expect(find.byIcon(Icons.timer_off_outlined), findsOneWidget);
    });
  });

  group('victoria', () {
    // Coloca la solución completa y deja que salga el diálogo.
    Future<void> winAfter(WidgetTester tester, Duration wait) async {
      await tester.pump(wait);
      for (var row = 0; row < easy1.size; row++) {
        await placeAvocado(tester, row * easy1.size + easy1.solution[row]);
      }
      await tester.pump(victoryDialogDelay);
      await tester.pumpAndSettle();
    }

    testWidgets('el diálogo muestra el tiempo final y el cronómetro se para', (tester) async {
      await openEasy1(tester);
      await winAfter(tester, const Duration(seconds: 5));
      expect(text(tester, find.byKey(const ValueKey('victory-time'))), 'Tiempo: 0:05');
      // Se para al ganar: pasa el tiempo y el diálogo sigue marcando lo mismo.
      await tester.pump(const Duration(seconds: 30));
      expect(text(tester, find.byKey(const ValueKey('victory-time'))), 'Tiempo: 0:05');
      expect(text(tester, _timerText), '0:05');
    });

    testWidgets('con el cronómetro oculto el diálogo también muestra el tiempo', (tester) async {
      await openEasy1(tester, prefs: {TimerPrefsStore.key: 'hidden'});
      await winAfter(tester, const Duration(seconds: 5));
      expect(_timerText, findsNothing);
      expect(text(tester, find.byKey(const ValueKey('victory-time'))), 'Tiempo: 0:05');
    });

    testWidgets('un nivel completado se vuelve a abrir vacío y en 0:00', (tester) async {
      await openEasy1(tester);
      await winAfter(tester, const Duration(seconds: 5));
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ValueKey('level-${easy1.id}')));
      await tester.pumpAndSettle();
      expect(text(tester, _count), '0/${easy1.size}');
      expect(text(tester, _timerText), '0:00');
    });
  });
}
