import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/fingerprint.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/levels_repository.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

double barOf(WidgetTester tester, Difficulty difficulty) => tester
    .widget<LinearProgressIndicator>(find.byKey(ValueKey('progress-${difficulty.name}')))
    .value!;

void main() {
  testWidgets('el inicio muestra la cabecera y la barra coincide con los completados', (
    tester,
  ) async {
    // Progreso guardado con los 3 primeros niveles de fácil completados.
    final levels = (await tester.runAsync(() => LevelsRepository().load()))!;
    final completed = {
      for (final level in levels.levels[Difficulty.easy]!.take(3))
        level.id: {'fp': boardFingerprint(level.board), 'completed': true, 'cells': null},
    };
    SharedPreferences.setMockInitialValues({
      ProgressStore.key: jsonEncode({'version': 1, 'levels': completed}),
    });
    await pumpApp(tester);

    final total = levels.levels[Difficulty.easy]!.length;
    expect(find.text('Fruitsdoku'), findsOneWidget);
    expect(find.text('3/$total'), findsOneWidget);
    expect(barOf(tester, Difficulty.easy), closeTo(3 / total, 1e-9));
    expect(barOf(tester, Difficulty.medium), 0);
    expect(barOf(tester, Difficulty.hard), 0);
    expect(barOf(tester, Difficulty.superHard), 0);
  });

  testWidgets('el inicio muestra las cuatro tarjetas con completados/total', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);

    for (final entry in {
      Difficulty.easy: 'Fácil',
      Difficulty.medium: 'Medio',
      Difficulty.hard: 'Difícil',
      Difficulty.superHard: 'Súper difícil',
    }.entries) {
      final card = find.byKey(ValueKey('difficulty-${entry.key.name}'));
      await tester.ensureVisible(card);
      expect(find.descendant(of: card, matching: find.text(entry.value)), findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text('0/${levels.levels[entry.key]!.length}'),
        ),
        findsOneWidget,
      );
    }
  });
}

