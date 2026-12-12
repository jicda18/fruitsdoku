import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/logic/board_rules.dart';
import 'package:fruitsdoku/models/fruit.dart';
import 'package:fruitsdoku/services/audio_engine.dart';
import 'package:fruitsdoku/tutorial/tutorial_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

final _help = find.byKey(const ValueKey('help'));
final _next = find.byKey(const ValueKey('tutorial-next'));
final _skip = find.byKey(const ValueKey('tutorial-skip'));
final _done = find.byKey(const ValueKey('tutorial-done'));
final _title = find.byKey(const ValueKey('tutorial-title'));
final _home = find.byKey(const ValueKey('home-title'));

void main() {
  final tutorialPages = tutorialPagesFor(Fruit.avocado);

  group('páginas', () {
    test('hay 5 páginas con un tablero de 5×5', () {
      expect(tutorialPages, hasLength(5));
      for (final page in tutorialPages) {
        expect(page.board, hasLength(25));
        expect(page.cells, hasLength(25));
        expect(page.board.toSet(), {0, 1, 2, 3, 4});
      }
    });

    test('la solución de ejemplo cumple las reglas', () {
      final solution = [
        for (var row = 0; row < 5; row++) row * 5 + tutorialLevel.solution[row],
      ];
      final cells = [
        for (var i = 0; i < 25; i++) solution.contains(i) ? CellMark.avocado : CellMark.empty,
      ];
      expect(isSolved(tutorialBoard, cells, 5), isTrue);
    });

    test('las marcas de la página 5 cumplen isSolved', () {
      final page = tutorialPages[4];
      expect(isSolved(page.board, page.cells, 5), isTrue);
    });

    test('la página 3 tiene aguacates en conflicto y las páginas 1, 2 y 4 no', () {
      Set<int> conflictsOf(int page) =>
          conflicts(tutorialPages[page].board, tutorialPages[page].cells, 5);
      expect(conflictsOf(2), isNotEmpty);
      expect(conflictsOf(0), isEmpty);
      expect(conflictsOf(1), isEmpty);
      expect(conflictsOf(3), isEmpty);
    });
  });

  group('pantalla', () {
    late FakeAudioEngine audio;

    Future<void> openTutorial(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      audio = FakeAudioEngine();
      await pumpApp(tester, audio: audio);
      audio.clear();
      await tester.tap(_help);
      await tester.pumpAndSettle();
    }

    testWidgets('el botón de ayuda abre el tutorial y suena tap', (tester) async {
      await openTutorial(tester);
      expect(find.text('Cómo se juega'), findsWidgets);
      expect(find.text(tutorialPages[0].title), findsOneWidget);
      expect(audio.sfx, [Sfx.tap]);
    });

    testWidgets('«Siguiente» recorre las 5 páginas y «¡A jugar!» vuelve al inicio', (tester) async {
      await openTutorial(tester);
      for (var i = 0; i < tutorialPages.length; i++) {
        expect(find.text(tutorialPages[i].title), findsOneWidget, reason: 'página ${i + 1}');
        if (i < tutorialPages.length - 1) {
          expect(_next, findsOneWidget);
          expect(_done, findsNothing);
          await tester.tap(_next);
          await tester.pumpAndSettle();
        }
      }
      expect(_next, findsNothing);
      expect(_skip, findsNothing);
      expect(_done, findsOneWidget);

      await tester.tap(_done);
      await tester.pumpAndSettle();
      expect(_title, findsNothing);
      expect(_home, findsOneWidget);
    });

    testWidgets('«Saltar» vuelve al inicio', (tester) async {
      await openTutorial(tester);
      await tester.tap(_skip);
      await tester.pumpAndSettle();
      expect(_title, findsNothing);
      expect(_home, findsOneWidget);
    });

    testWidgets('los botones suenan tap', (tester) async {
      await openTutorial(tester);
      audio.clear();
      await tester.tap(_next);
      await tester.pumpAndSettle();
      expect(audio.sfx, [Sfx.tap]);
      await tester.tap(_skip);
      await tester.pumpAndSettle();
      expect(audio.sfx, [Sfx.tap, Sfx.tap]);
    });

    testWidgets('deslizar cambia de página', (tester) async {
      await openTutorial(tester);
      await tester.drag(find.byKey(const ValueKey('tutorial-pages')), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text(tutorialPages[1].title), findsOneWidget);
    });

    testWidgets('la página 4 explica el gesto y deslizar sobre su ejemplo no pinta', (
      tester,
    ) async {
      await openTutorial(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(_next);
        await tester.pumpAndSettle();
      }
      expect(tutorialPages[3].body, contains('Desliza'));
      expect(find.text(tutorialPages[3].body), findsOneWidget);
      // La celda 3 está vacía en el ejemplo: el gesto cambia de página.
      await tester.drag(find.byKey(const ValueKey('cell-3')), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text(tutorialPages[4].title), findsOneWidget);
      await tester.drag(find.byKey(const ValueKey('cell-3')), const Offset(400, 0));
      await tester.pumpAndSettle();
      expect(find.text(tutorialPages[3].title), findsOneWidget);
      expect(find.byKey(const ValueKey('cross-3')), findsNothing);
      expect(find.byKey(const ValueKey('cross-4')), findsNothing);
    });

    testWidgets('la página 3 dibuja los aguacates en conflicto', (tester) async {
      await openTutorial(tester);
      for (var i = 0; i < 2; i++) {
        await tester.tap(_next);
        await tester.pumpAndSettle();
      }
      expect(find.text(tutorialPages[2].title), findsOneWidget);
      expect(find.byKey(const ValueKey('conflict-8')), findsOneWidget);
      expect(find.byKey(const ValueKey('conflict-12')), findsOneWidget);
      expect(find.byKey(const ValueKey('avocado-8')), findsOneWidget);
    });

    testWidgets('los mini tableros no aceptan toques', (tester) async {
      await openTutorial(tester);
      await tester.tap(find.byKey(const ValueKey('cell-0')));
      await tester.pump();
      expect(find.byKey(const ValueKey('cross-0')), findsNothing);
      expect(find.byKey(const ValueKey('avocado-0')), findsNothing);
    });

    testWidgets('con reducir movimiento, «Siguiente» cambia de página sin animación', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openTutorial(tester);

      await tester.tap(_next);
      await tester.pump();
      // Sin animación, tras un solo fotograma la página anterior ya no está
      // (con animación seguiría a medio deslizar).
      expect(find.text(tutorialPages[1].title), findsOneWidget);
      expect(find.text(tutorialPages[0].title), findsNothing);
    });
  });
}
