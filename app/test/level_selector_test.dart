import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

// Niveles sintéticos 6×6 (el tablero no importa para el selector).
List<Level> _levels(Difficulty difficulty, int count) => [
  for (var i = 0; i < count; i++)
    Level(
      id: '${difficulty.name}-$i',
      difficulty: difficulty,
      index: i,
      size: 6,
      board: List<int>.generate(36, (j) => j ~/ 6),
      solution: const [0, 2, 4, 1, 3, 5],
      steps: 6,
    ),
];

void main() {
  testWidgets('el selector lista todos los niveles, ninguno bloqueado, y se abre cualquiera', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const total = 250;
    final file = LevelsFile(
      levels: {
        Difficulty.easy: _levels(Difficulty.easy, total),
        Difficulty.medium: _levels(Difficulty.medium, 3),
        Difficulty.hard: _levels(Difficulty.hard, 3),
        Difficulty.superHard: _levels(Difficulty.superHard, 3),
      },
    );
    await tester.pumpWidget(
      FruitsdokuApp(
        levelsRepository: PreloadedLevelsRepository(file),
        progressStore: ProgressStore(),
        audioEngine: FakeAudioEngine(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0/$total'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('difficulty-easy')));
    await tester.pumpAndSettle();

    // Todas las fichas se alcanzan desplazando, y ninguna está bloqueada.
    final last = find.byKey(ValueKey('level-easy-${total - 1}'));
    await tester.scrollUntilVisible(last, 300, scrollable: find.byType(Scrollable).first);
    expect(last, findsOneWidget);
    expect(find.byKey(const ValueKey('status-locked')), findsNothing);

    // El último nivel se abre sin haber completado los anteriores.
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Fácil · Nivel $total'), findsOneWidget);
  });
}
