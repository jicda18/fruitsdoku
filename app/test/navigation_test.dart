import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/screens/level_list_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<void> openDifficulty(WidgetTester tester, Difficulty difficulty) async {
  final card = find.byKey(ValueKey('difficulty-${difficulty.name}'));
  await tester.ensureVisible(card);
  await tester.tap(card);
  await tester.pumpAndSettle();
}

Future<void> tapLevel(WidgetTester tester, String id) async {
  final tile = find.byKey(ValueKey('level-$id'));
  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Future<void> goBack(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

String countOf(WidgetTester tester, Difficulty difficulty) =>
    tester.widget<Text>(find.byKey(ValueKey('count-${difficulty.name}'))).data!;

void main() {
  testWidgets('con el progreso vacío ningún nivel está bloqueado y se puede abrir cualquiera', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);

    for (final difficulty in Difficulty.values) {
      final list = levels.levels[difficulty]!;
      expect(countOf(tester, difficulty), '0/${list.length}');
      await openDifficulty(tester, difficulty);
      expect(find.byKey(const ValueKey('status-locked')), findsNothing);

      // El nivel 2 se abre sin haber completado el 1.
      await tapLevel(tester, list[1].id);
      expect(find.byType(GameScreen), findsOneWidget);
      await goBack(tester);
      await goBack(tester);
    }
  });

  testWidgets('la última fila de niveles queda por encima de la barra del sistema', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);
    // Barra de navegación de Android de 48 píxeles lógicos.
    const barHeight = 48.0;
    tester.view.padding = FakeViewPadding(
      bottom: barHeight * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetPadding);

    await openDifficulty(tester, Difficulty.easy);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();

    final last = levels.levelsOf(Difficulty.easy, 6).last;
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(
      tester.getRect(find.byKey(ValueKey('level-${last.id}'))).bottom,
      lessThanOrEqualTo(screen.height - barHeight),
    );
  });

  testWidgets('tras completar el primer nivel de fácil, el inicio cuenta uno más', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);
    final easy1 = levels.levels[Difficulty.easy]![0];
    final easy2 = levels.levels[Difficulty.easy]![1];

    await openDifficulty(tester, Difficulty.easy);
    await tapLevel(tester, easy1.id);
    for (var row = 0; row < easy1.size; row++) {
      final index = row * easy1.size + easy1.solution[row];
      await tester.tap(find.byKey(ValueKey('cell-$index')));
      await tester.tap(find.byKey(ValueKey('cell-$index')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();

    // De vuelta en la lista: el primero completado y el segundo se puede abrir.
    expect(find.byType(LevelListScreen), findsOneWidget);
    // El contador es el del tamaño elegido y cambia con él.
    String sizeCount() =>
        tester.widget<Text>(find.byKey(const ValueKey('size-count'))).data!;
    int totalOf(int size) => levels.levelsOf(Difficulty.easy, size).length;
    expect(sizeCount(), 'Completados: 1/${totalOf(6)}');
    await tester.tap(find.byKey(const ValueKey('size-7')));
    await tester.pumpAndSettle();
    expect(sizeCount(), 'Completados: 0/${totalOf(7)}');
    await tester.tap(find.byKey(const ValueKey('size-6')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(ValueKey('level-${easy1.id}')),
        matching: find.byKey(const ValueKey('status-completed')),
      ),
      findsOneWidget,
    );
    await tapLevel(tester, easy2.id);
    expect(find.text('Nivel 2'), findsOneWidget);
    await goBack(tester);
    await goBack(tester);

    expect(countOf(tester, Difficulty.easy), '1/${levels.levels[Difficulty.easy]!.length}');
    expect(countOf(tester, Difficulty.medium), '0/${levels.levels[Difficulty.medium]!.length}');
  });
}
