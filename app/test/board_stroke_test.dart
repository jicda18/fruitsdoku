import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/services/audio_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

Finder _cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder _cross(int index) => find.byKey(ValueKey('cross-$index'));
Finder _avocado(int index) => find.byKey(ValueKey('avocado-$index'));

void main() {
  late FakeAudioEngine audio;
  late Level easy1;
  late int size;

  Future<void> openLevel(WidgetTester tester) async {
    final context = tester.element(find.byType(Scaffold).last);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GameScreen(level: easy1)));
    await tester.pumpAndSettle();
  }

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    audio = FakeAudioEngine();
    final levels = await pumpApp(tester, audio: audio);
    easy1 = levels.levels[Difficulty.easy]!.first;
    size = easy1.size;
    await openLevel(tester);
    audio.clear();
  }

  Offset center(WidgetTester tester, int index) => tester.getCenter(_cell(index));

  Future<void> tapCell(WidgetTester tester, int index, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(_cell(index));
      await tester.pump();
    }
  }

  // Arrastra pasando por los centros de `path`, con un evento por celda.
  Future<void> drag(
    WidgetTester tester,
    List<int> path, {
    PointerDeviceKind kind = PointerDeviceKind.touch,
  }) async {
    final gesture = await tester.startGesture(center(tester, path.first), kind: kind);
    for (final index in path.skip(1)) {
      await gesture.moveTo(center(tester, index));
    }
    await gesture.up();
    await tester.pump();
  }

  List<int> row(int r) => [for (var c = 0; c < size; c++) r * size + c];
  List<int> column(int c) => [for (var r = 0; r < size; r++) r * size + c];

  // Celdas con X y con aguacate que hay en pantalla.
  Set<int> crosses() => {
    for (var i = 0; i < size * size; i++)
      if (_cross(i).evaluate().isNotEmpty) i,
  };
  Set<int> avocados() => {
    for (var i = 0; i < size * size; i++)
      if (_avocado(i).evaluate().isNotEmpty) i,
  };

  testWidgets('deslizar por una fila vacía pone X en todas sus celdas', (tester) async {
    await start(tester);
    await drag(tester, row(1));
    expect(crosses(), row(1).toSet());
  });

  testWidgets('deslizar por una columna pone X en todas sus celdas', (tester) async {
    await start(tester);
    await drag(tester, column(2));
    expect(crosses(), column(2).toSet());
  });

  testWidgets('con el ratón funciona igual', (tester) async {
    await start(tester);
    await drag(tester, row(0), kind: PointerDeviceKind.mouse);
    expect(crosses(), row(0).toSet());
  });

  testWidgets('un solo evento de un extremo a otro no deja huecos', (tester) async {
    await start(tester);
    await drag(tester, [0, size - 1]);
    expect(crosses(), row(0).toSet());
  });

  testWidgets('un salto en diagonal marca las celdas que cruza', (tester) async {
    await start(tester);
    // De (0,0) a (1,3): el segmento pasa por (0,0), (0,1), (1,2) y (1,3).
    await drag(tester, [0, size + 3]);
    expect(crosses(), {0, 1, size + 2, size + 3});
  });

  testWidgets('un gesto que empieza en una X borra y no pone ninguna', (tester) async {
    await start(tester);
    for (final index in [0, 1, 3]) {
      await tapCell(tester, index);
    }
    await drag(tester, row(0));
    expect(crosses(), isEmpty);
    expect(avocados(), isEmpty);
  });

  testWidgets('ningún arrastre cambia un aguacate', (tester) async {
    await start(tester);
    await tapCell(tester, 2, 2); // aguacate en la fila 0
    await drag(tester, row(0)); // empieza en una vacía
    expect(avocados(), {2});
    expect(crosses(), row(0).toSet()..remove(2));
    await drag(tester, row(0)); // empieza en una X
    expect(avocados(), {2});
    expect(crosses(), isEmpty);
    await drag(tester, [2, 0]); // empieza en el aguacate
    expect(avocados(), {2});
  });

  testWidgets('empezar sobre un aguacate pone X en las vacías', (tester) async {
    await start(tester);
    await tapCell(tester, 0, 2);
    await tapCell(tester, 2); // X que se queda
    await drag(tester, row(0));
    expect(avocados(), {0});
    expect(crosses(), row(0).toSet()..remove(0));
  });

  testWidgets('salir del tablero y volver sigue el gesto', (tester) async {
    await start(tester);
    final above = Offset(0, -center(tester, 0).dy / 2);
    final gesture = await tester.startGesture(center(tester, 0));
    await gesture.moveTo(center(tester, 2));
    await gesture.moveTo(center(tester, 2) + above);
    await gesture.moveTo(center(tester, 4) + above);
    await gesture.moveTo(center(tester, 4));
    await gesture.up();
    await tester.pump();
    expect(crosses(), {0, 1, 2, 4});
  });

  testWidgets('salir de la celda inicial fuera del tablero y volver no es un toque', (
    tester,
  ) async {
    await start(tester);
    final gesture = await tester.startGesture(center(tester, 0));
    await gesture.moveTo(Offset(center(tester, 0).dx, center(tester, 0).dy / 2));
    await gesture.moveTo(center(tester, 0));
    await gesture.up();
    await tester.pump();
    expect(crosses(), isEmpty);
  });

  testWidgets('el segundo puntero se ignora hasta que se levanta el primero', (tester) async {
    await start(tester);
    final first = await tester.startGesture(center(tester, 0), pointer: 1);
    final second = await tester.startGesture(center(tester, size), pointer: 2);
    await second.moveTo(center(tester, 2 * size - 1));
    await second.up();
    await first.moveTo(center(tester, 2));
    await first.up();
    await tester.pump();
    expect(crosses(), {0, 1, 2});

    await drag(tester, [2 * size, 2 * size + 1]);
    expect(crosses(), {0, 1, 2, 2 * size, 2 * size + 1});
  });

  testWidgets('un gesto cancelado conserva lo pintado', (tester) async {
    await start(tester);
    final gesture = await tester.startGesture(center(tester, 0));
    await gesture.moveTo(center(tester, 2));
    await gesture.cancel();
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openLevel(tester);
    expect(crosses(), {0, 1, 2});
  });

  testWidgets('un toque con un movimiento pequeño sigue el ciclo de toque', (tester) async {
    await start(tester);
    final shake = Offset(tester.getSize(_cell(0)).width * 0.4, 0);
    Future<void> shakyTap() async {
      final gesture = await tester.startGesture(center(tester, 0));
      await gesture.moveBy(shake);
      await gesture.moveBy(-shake * 2);
      await gesture.up();
      await tester.pump();
    }

    await shakyTap();
    expect(crosses(), {0});
    await shakyTap();
    expect(crosses(), isEmpty);
    expect(avocados(), {0});
    await shakyTap();
    expect(crosses(), isEmpty);
    expect(avocados(), isEmpty);
  });

  testWidgets('cada celda cambiada suena una vez y no vibra', (tester) async {
    await start(tester);
    // Ida y vuelta: las celdas ya marcadas no vuelven a sonar.
    await drag(tester, [...row(0), 0]);
    expect(audio.sfx, List.filled(size, Sfx.cross));
    expect(audio.haptics, isEmpty);

    audio.clear();
    await drag(tester, [...row(0), 0]);
    expect(audio.sfx, List.filled(size, Sfx.clear));
    expect(audio.haptics, isEmpty);
  });

  testWidgets('salir del nivel y volver a entrar muestra las mismas X', (tester) async {
    await start(tester);
    await drag(tester, row(1));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openLevel(tester);
    expect(crosses(), row(1).toSet());
  });

  testWidgets('tras ganar el tablero no responde a toques ni arrastres', (tester) async {
    await start(tester);
    final solution = [for (var r = 0; r < size; r++) r * size + easy1.solution[r]];
    for (final index in solution) {
      await tapCell(tester, index, 2);
    }
    audio.clear();
    final before = crosses();
    final empty = [
      for (var i = 0; i < size; i++)
        if (!solution.contains(i)) i,
    ];
    await drag(tester, empty);
    await tapCell(tester, empty.first);
    expect(crosses(), before);
    expect(audio.sfx, isEmpty);
    await tester.pump(victoryDialogDelay);
    await tester.pumpAndSettle();
    expect(find.text('¡Nivel completado!'), findsOneWidget);
  });
}
