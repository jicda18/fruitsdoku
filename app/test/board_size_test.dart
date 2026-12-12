import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/fruit_prefs_store.dart';
import 'package:fruitsdoku/state/fruit_prefs_controller.dart';
import 'package:fruitsdoku/state/game_controller.dart';
import 'package:fruitsdoku/theme/app_theme.dart';
import 'package:fruitsdoku/theme/palette.dart';
import 'package:fruitsdoku/widgets/board_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('un tablero de 12×12 se dibuja sin desbordarse en 360 px de ancho', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const size = 12;
    final level = Level(
      id: '12x12',
      difficulty: Difficulty.superHard,
      index: 0,
      size: size,
      board: List<int>.generate(size * size, (i) => i ~/ size),
      solution: List<int>.generate(size, (i) => i),
      steps: size,
    );
    final game = GameController(level);
    addTearDown(game.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: game),
              ChangeNotifierProvider(create: (_) => FruitPrefsController(FruitPrefsStore())),
            ],
            child: const Center(child: BoardView()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final board = tester.getSize(find.byType(BoardView));
    expect(board.width, lessThanOrEqualTo(360));
    expect(find.byKey(const ValueKey('cell-143')), findsOneWidget);
    // Las celdas siguen siendo tocables (unos 28 px).
    expect(tester.getSize(find.byKey(const ValueKey('cell-0'))).width, greaterThan(24));
  });

  test('cada tema tiene 12 colores de región distintos', () {
    for (final colors in [regionColorsLight, regionColorsDark]) {
      expect(colors, hasLength(12));
      expect(colors.toSet(), hasLength(12));
    }
  });
}
