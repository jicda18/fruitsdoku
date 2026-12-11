import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/screens/level_list_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<void> openDifficulty(WidgetTester tester, Difficulty difficulty) async {
  await tester.tap(find.byKey(ValueKey('difficulty-${difficulty.name}')));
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
  testWidgets('con el progreso vacío solo el nivel 1 de cada dificultad se puede abrir', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);

    for (final difficulty in Difficulty.values) {
      expect(countOf(tester, difficulty), '0/30');
      await openDifficulty(tester, difficulty);
      final list = levels.levels[difficulty]!;

      // El nivel 2 (bloqueado) no abre nada.
      await tapLevel(tester, list[1].id);
      expect(find.byType(GameScreen), findsNothing);

      // El nivel 1 sí se abre.
      await tapLevel(tester, list[0].id);
      expect(find.byType(GameScreen), findsOneWidget);
      await goBack(tester);
      await goBack(tester);
    }
  });

  testWidgets('tras completar easy-01, easy-02 pasa a disponible y el inicio muestra 1/30', (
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

    // De vuelta en la lista: easy-01 completado y easy-02 se puede abrir.
    expect(find.byType(LevelListScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(ValueKey('level-${easy1.id}')),
        matching: find.byKey(const ValueKey('status-completed')),
      ),
      findsOneWidget,
    );
    await tapLevel(tester, easy2.id);
    expect(find.text('Fácil · Nivel 2'), findsOneWidget);
    await goBack(tester);
    await goBack(tester);

    expect(countOf(tester, Difficulty.easy), '1/30');
    expect(countOf(tester, Difficulty.medium), '0/30');
  });
}
