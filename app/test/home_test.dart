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

    expect(find.text('Fruitsdoku'), findsOneWidget);
    expect(find.text('3/30'), findsOneWidget);
    expect(barOf(tester, Difficulty.easy), closeTo(3 / 30, 1e-9));
    expect(barOf(tester, Difficulty.medium), 0);
    expect(barOf(tester, Difficulty.hard), 0);
  });
}

