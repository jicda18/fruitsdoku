import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:fruitsdoku/services/size_prefs_store.dart';
import 'package:fruitsdoku/state/progress_controller.dart';
import 'package:fruitsdoku/state/size_prefs_controller.dart';
import 'package:provider/provider.dart';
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
    expect(find.text('Nivel $total'), findsOneWidget);
  });

  testWidgets('empieza en el tamaño más pequeño y recuerda el último de cada dificultad', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);

    bool selected(int size) =>
        tester.widget<ChoiceChip>(find.byKey(ValueKey('size-$size'))).selected;
    Finder tile(Difficulty difficulty, int size) =>
        find.byKey(ValueKey('level-${levels.levelsOf(difficulty, size).first.id}'));
    Future<void> open(Difficulty difficulty) async {
      final card = find.byKey(ValueKey('difficulty-${difficulty.name}'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
    }

    await open(Difficulty.easy);
    expect(selected(6), isTrue);
    expect(tile(Difficulty.easy, 6), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('size-8')));
    await tester.pumpAndSettle();
    expect(tile(Difficulty.easy, 8), findsOneWidget);
    expect(tile(Difficulty.easy, 6), findsNothing);
    final sizePrefs = tester.element(find.byType(GridView)).read<SizePrefsController>();
    await tester.runAsync(() => sizePrefs.saved);
    expect(
      (await SharedPreferences.getInstance()).getString(SizePrefsStore.key),
      '{"easy":8}',
    );

    // Al volver a entrar sigue en 8; otra dificultad empieza en el más pequeño.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await open(Difficulty.easy);
    expect(selected(8), isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await open(Difficulty.medium);
    expect(selected(6), isTrue);
  });

  test('un tamaño guardado inválido o que ya no existe da el más pequeño', () async {
    for (final saved in ['no es json', '[8]', '{"easy":"8"}', '{"easy":5}']) {
      SharedPreferences.setMockInitialValues({SizePrefsStore.key: saved});
      final prefs = SizePrefsController(SizePrefsStore());
      await prefs.load();
      expect(prefs.sizeFor(Difficulty.easy, [6, 7, 8]), 6, reason: saved);
    }
  });

  testWidgets('el botón flotante lleva al primer nivel sin completar; solo sale con scroll', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final file = LevelsFile(
      levels: {
        Difficulty.easy: _levels(Difficulty.easy, 250),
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
    final button = find.byKey(const ValueKey('go-to-pending'));

    // Con tres niveles no hay nada que desplazar.
    await tester.ensureVisible(find.byKey(const ValueKey('difficulty-medium')));
    await tester.tap(find.byKey(const ValueKey('difficulty-medium')));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('difficulty-easy')));
    await tester.tap(find.byKey(const ValueKey('difficulty-easy')));
    await tester.pumpAndSettle();
    // Se completan los 100 primeros.
    final progress = tester.element(find.byType(GridView)).read<ProgressController>();
    for (final level in file.levels[Difficulty.easy]!.take(100)) {
      progress.markCompleted(level, elapsed: Duration.zero);
    }
    await tester.pumpAndSettle();
    final target = find.byKey(const ValueKey('level-easy-100'));
    expect(target, findsNothing);

    // Desde arriba baja hasta él, y desde el final vuelve a subir.
    final position = tester.state<ScrollableState>(find.byType(Scrollable).last).position;
    for (final from in [0.0, position.maxScrollExtent]) {
      position.jumpTo(from);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      final grid = tester.getRect(find.byType(GridView));
      expect(tester.getRect(target).top, closeTo(grid.top + 16, 0.5));
    }

    // Sin niveles pendientes el botón desaparece.
    for (final level in file.levels[Difficulty.easy]!) {
      progress.markCompleted(level, elapsed: Duration.zero);
    }
    await tester.pumpAndSettle();
    expect(button, findsNothing);
  });
}
