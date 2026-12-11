import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));

void main() {
  late Level level;

  Future<void> openLevel(WidgetTester tester) async {
    level = (await loadRealLevels(tester)).levels[Difficulty.easy]!.first;
    await tester.pumpWidget(MaterialApp(home: GameScreen(level: level)));
    await tester.pumpAndSettle();
  }

  testWidgets('tocar una celda 3 veces la devuelve a vacía', (tester) async {
    await openLevel(tester);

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
    await openLevel(tester);
    final last = level.size - 1;

    for (final index in [0, last]) {
      await tester.tap(cell(index));
      await tester.tap(cell(index));
    }
    await tester.pump();
    expect(find.byKey(const ValueKey('conflict-0')), findsOneWidget);
    expect(find.byKey(ValueKey('conflict-$last')), findsOneWidget);

    // Tercer toque: vuelve a vacía y desaparece el conflicto.
    await tester.tap(cell(last));
    await tester.pump();
    expect(find.byKey(const ValueKey('conflict-0')), findsNothing);
  });

  testWidgets('reiniciar vacía el tablero', (tester) async {
    await openLevel(tester);
    await tester.tap(cell(0));
    await tester.tap(cell(1));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('restart')));
    await tester.pump();
    expect(find.byKey(const ValueKey('cross-0')), findsNothing);
    expect(find.byKey(const ValueKey('cross-1')), findsNothing);
  });
}
