import 'package:confetti/confetti.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:fruitsdoku/state/progress_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));

// Abre un nivel desde la pantalla actual.
Future<void> openLevel(WidgetTester tester, Level level) async {
  final context = tester.element(find.byType(Scaffold).last);
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GameScreen(level: level)));
  await tester.pumpAndSettle();
}

// Vuelve atrás desde la pantalla de juego.
Future<void> goBack(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

// Toca una celda las veces necesarias para dejarla con un aguacate desde vacía.
Future<void> placeAvocado(WidgetTester tester, int index) async {
  await tester.tap(cell(index));
  await tester.tap(cell(index));
  await tester.pump();
}

Future<void> placeSolution(WidgetTester tester, Level level) async {
  for (var row = 0; row < level.size; row++) {
    await placeAvocado(tester, row * level.size + level.solution[row]);
  }
  // El diálogo de victoria llega tras el retardo de la celebración.
  await tester.pump(victoryDialogDelay);
  await tester.pumpAndSettle();
}

ProgressController progressOf(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).first).read<ProgressController>();

void main() {
  late LevelsFile levels;
  late Level easy1;

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    levels = await pumpApp(tester);
    easy1 = levels.levels[Difficulty.easy]!.first;
  }

  testWidgets('tocar una celda 3 veces la devuelve a vacía', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);

    await tester.tap(cell(0));
    await tester.pump();
    expect(find.byKey(const ValueKey('cross-0')), findsOneWidget);

    await tester.tap(cell(0));
    await tester.pump();
    expect(find.byKey(const ValueKey('cross-0')), findsNothing);
    expect(find.byKey(const ValueKey('avocado-0')), findsOneWidget);

    await tester.tap(cell(0));
    await tester.pump();
    expect(find.byKey(const ValueKey('cross-0')), findsNothing);
    expect(find.byKey(const ValueKey('avocado-0')), findsNothing);
  });

  testWidgets('dos aguacates en la misma fila salen en conflicto y quitar uno lo resuelve', (
    tester,
  ) async {
    await start(tester);
    await openLevel(tester, easy1);
    final last = easy1.size - 1;

    await placeAvocado(tester, 0);
    await placeAvocado(tester, last);
    expect(find.byKey(const ValueKey('conflict-0')), findsOneWidget);
    expect(find.byKey(ValueKey('conflict-$last')), findsOneWidget);

    // Tercer toque: vuelve a vacía y desaparece el conflicto.
    await tester.tap(cell(last));
    await tester.pump();
    expect(find.byKey(const ValueKey('conflict-0')), findsNothing);
  });

  testWidgets('el conflicto muestra la X de esquina y desaparece al resolverlo', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    final last = easy1.size - 1;

    await placeAvocado(tester, 0);
    expect(find.byKey(const ValueKey('conflict-badge-0')), findsNothing);
    await placeAvocado(tester, last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('conflict-badge-0')), findsOneWidget);
    expect(find.byKey(ValueKey('conflict-badge-$last')), findsOneWidget);

    await tester.tap(cell(last));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('conflict-badge-0')), findsNothing);
    expect(find.byKey(ValueKey('conflict-badge-$last')), findsNothing);
  });

  testWidgets('con reducir movimiento, colocar y entrar en conflicto no deja animaciones', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await start(tester);
    await openLevel(tester, easy1);

    await placeAvocado(tester, 0);
    expect(tester.hasRunningAnimations, isFalse);
    await placeAvocado(tester, easy1.size - 1);
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.byKey(const ValueKey('conflict-badge-0')), findsOneWidget);
  });

  testWidgets('colocar la solución del primer nivel fácil muestra el diálogo y lo marca como completado', (
    tester,
  ) async {
    await start(tester);
    await openLevel(tester, easy1);
    await placeSolution(tester, easy1);

    expect(find.text('¡Nivel completado!'), findsOneWidget);
    expect(find.text('Siguiente'), findsOneWidget);
    expect(progressOf(tester).progress.levels[easy1.id]!.completed, isTrue);
    expect(progressOf(tester).progress.levels[easy1.id]!.cells, isNull);
  });

  testWidgets('con reducir movimiento, el diálogo de victoria sale en el acto y sin confeti', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await start(tester);
    await openLevel(tester, easy1);

    for (var row = 0; row < easy1.size; row++) {
      await placeAvocado(tester, row * easy1.size + easy1.solution[row]);
    }
    // Sin esperar el retardo: basta con dejar que se monte la ruta del diálogo.
    await tester.pump();
    await tester.pump();
    expect(find.text('¡Nivel completado!'), findsOneWidget);
    expect(find.byType(ConfettiWidget), findsNothing);
  });

  testWidgets('sin reducir movimiento, el diálogo espera a la celebración y hay confeti', (
    tester,
  ) async {
    await start(tester);
    await openLevel(tester, easy1);

    for (var row = 0; row < easy1.size; row++) {
      await placeAvocado(tester, row * easy1.size + easy1.solution[row]);
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('¡Nivel completado!'), findsNothing);
    // Ráfaga central y dos cañones en las esquinas.
    expect(find.byType(ConfettiWidget), findsNWidgets(3));

    await tester.pump(victoryDialogDelay);
    await tester.pumpAndSettle();
    expect(find.text('¡Nivel completado!'), findsOneWidget);
  });

  testWidgets('«Siguiente» abre el siguiente nivel de la misma dificultad', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    await placeSolution(tester, easy1);

    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Nivel 2'), findsOneWidget);
  });

  testWidgets('el AppBar muestra la dificultad y el nivel va encima del tablero', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);

    final subtitle = tester.widget<Text>(find.byKey(const ValueKey('brand-subtitle')));
    expect(subtitle.data, 'Fácil');
    expect(
      tester.getRect(find.byKey(const ValueKey('level-title'))).bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(const ValueKey('cell-0'))).top),
    );
  });

  testWidgets('en el último nivel de una dificultad el diálogo no muestra «Siguiente»', (
    tester,
  ) async {
    await start(tester);
    final lastHard = levels.levels[Difficulty.hard]!.last;
    await openLevel(tester, lastHard);
    await placeSolution(tester, lastHard);

    expect(find.text('¡Nivel completado!'), findsOneWidget);
    expect(find.text('Siguiente'), findsNothing);

    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsNothing);
  });

  testWidgets('salir a medias y volver restaura las X y los aguacates', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    await tester.tap(cell(0));
    await placeAvocado(tester, 2);
    await goBack(tester);

    await openLevel(tester, easy1);
    expect(find.byKey(const ValueKey('cross-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('avocado-2')), findsOneWidget);
  });

  testWidgets('el progreso sobrevive a cerrar y abrir la app', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    await placeSolution(tester, easy1);
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(cell(0));
    await tester.pumpAndSettle();

    // Nueva instancia de la app sobre el mismo almacenamiento.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      FruitsdokuApp(
        key: UniqueKey(),
        levelsRepository: PreloadedLevelsRepository(levels),
        progressStore: ProgressStore(),
        audioEngine: FakeAudioEngine(),
      ),
    );
    await tester.pumpAndSettle();

    final progress = progressOf(tester).progress;
    expect(progress.levels[easy1.id]!.completed, isTrue);
    final easy2 = levels.levels[Difficulty.easy]![1];
    await openLevel(tester, easy2);
    expect(find.byKey(const ValueKey('cross-0')), findsOneWidget);
  });

  testWidgets('reiniciar vacía el tablero y el estado vacío persiste', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    await tester.tap(cell(0));
    await tester.tap(cell(1));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('restart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('restart-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cross-0')), findsNothing);
    expect(find.byKey(const ValueKey('cross-1')), findsNothing);

    await goBack(tester);
    await openLevel(tester, easy1);
    expect(find.byKey(const ValueKey('cross-0')), findsNothing);
    expect(find.byKey(const ValueKey('cross-1')), findsNothing);
  });

  testWidgets('cancelar el reinicio conserva las marcas', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    await tester.tap(cell(0));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('restart')));
    await tester.pumpAndSettle();
    expect(find.text('¿Reiniciar nivel?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('restart-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cross-0')), findsOneWidget);
  });

  testWidgets('reiniciar un tablero vacío no pide confirmación', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    await tester.tap(find.byKey(const ValueKey('restart')));
    await tester.pumpAndSettle();
    expect(find.text('¿Reiniciar nivel?'), findsNothing);
  });

  testWidgets('reabrir un nivel completado empieza con el tablero vacío', (tester) async {
    await start(tester);
    await openLevel(tester, easy1);
    await placeSolution(tester, easy1);
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();

    await openLevel(tester, easy1);
    expect(find.byKey(ValueKey('avocado-${easy1.solution[0]}')), findsNothing);
    expect(progressOf(tester).progress.levels[easy1.id]!.completed, isTrue);
  });
}
