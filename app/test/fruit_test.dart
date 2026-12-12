import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/fruit.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/screens/game_screen.dart';
import 'package:fruitsdoku/services/fruit_prefs_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

// Asset que dibuja el SvgPicture bajo `finder` (o que es él).
String assetOf(WidgetTester tester, Finder finder) {
  final picture = tester.widget<SvgPicture>(
    find.descendant(of: finder, matching: find.byType(SvgPicture), matchRoot: true),
  );
  return (picture.bytesLoader as SvgAssetLoader).assetName;
}

Future<void> openEasy1(WidgetTester tester, LevelsFile levels) async {
  final context = tester.element(find.byType(Scaffold).last);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => GameScreen(level: levels.levels[Difficulty.easy]!.first),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cada fruta tiene sus dos dibujos', (tester) async {
    expect(Fruit.values, hasLength(16));
    await tester.runAsync(() async {
      for (final fruit in Fruit.values) {
        for (final asset in [fruit.asset, fruit.sadAsset]) {
          expect(await rootBundle.loadString(asset), contains('<svg'), reason: asset);
        }
      }
    });
  });

  testWidgets('la fruta es la marca y los textos concuerdan', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('fruit-picker')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('fruit-pineapple')));
    await tester.tap(find.byKey(const ValueKey('fruit-pineapple')));
    await tester.pumpAndSettle();

    expect(find.text('Una piña por fila, columna y región'), findsOneWidget);
    expect(find.byType(SvgPicture), findsNWidgets(2)); // encabezado y botón
    for (final element in find.byType(SvgPicture).evaluate()) {
      final loader = (element.widget as SvgPicture).bytesLoader as SvgAssetLoader;
      expect(loader.assetName, Fruit.pineapple.asset);
    }

    await tester.tap(find.byKey(const ValueKey('help')));
    await tester.pumpAndSettle();
    expect(find.text('Una piña por fila y columna'), findsOneWidget);
    // El AppBar y el dibujo del tablero de ejemplo.
    expect(assetOf(tester, find.byKey(const ValueKey('avocado-1'))), Fruit.pineapple.asset);
    expect(assetOf(tester, find.byType(AppBar).last), Fruit.pineapple.asset);
  });

  testWidgets('el selector con 16 frutas cabe en un móvil de 360 px', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('fruit-picker')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('fruit-pear')));
    await tester.tap(find.byKey(const ValueKey('fruit-pear')));
    await tester.pumpAndSettle();
    expect(find.text('Una pera por fila, columna y región'), findsOneWidget);
  });

  test('un valor desconocido o de otro tipo es aguacate', () async {
    for (final value in <Object>['guayaba', 3]) {
      SharedPreferences.setMockInitialValues({FruitPrefsStore.key: value});
      expect(await FruitPrefsStore().load(), Fruit.avocado);
    }
  });

  testWidgets('la fruta elegida se ve en el tablero y se guarda', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('fruit-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fruit-lemon')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fruit-lemon')), findsNothing);
    expect((await SharedPreferences.getInstance()).getString(FruitPrefsStore.key), 'lemon');

    await openEasy1(tester, levels);
    await tester.tap(find.byKey(const ValueKey('cell-0')));
    await tester.tap(find.byKey(const ValueKey('cell-0')));
    await tester.pumpAndSettle();
    expect(assetOf(tester, find.byKey(const ValueKey('avocado-0'))), Fruit.lemon.asset);
    expect(assetOf(tester, find.byKey(const ValueKey('avocado-count-icon'))), Fruit.lemon.asset);

    // En conflicto, la versión triste.
    await tester.tap(find.byKey(const ValueKey('cell-1')));
    await tester.tap(find.byKey(const ValueKey('cell-1')));
    await tester.pumpAndSettle();
    expect(assetOf(tester, find.byKey(const ValueKey('avocado-0'))), Fruit.lemon.sadAsset);
  });

  testWidgets('la fruta guardada se usa al abrir la app', (tester) async {
    SharedPreferences.setMockInitialValues({FruitPrefsStore.key: 'grape'});
    final levels = await pumpApp(tester);
    await openEasy1(tester, levels);
    expect(assetOf(tester, find.byKey(const ValueKey('avocado-count-icon'))), Fruit.grape.asset);
  });
}
