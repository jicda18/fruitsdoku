import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/main.dart';
import 'package:fruitsdoku/models/fruit.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/services/levels_repository.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

// Repositorio que no termina nunca de cargar, para ver la pantalla de carga.
class _PendingLevelsRepository extends LevelsRepository {
  final _never = Completer<LevelsFile>();

  @override
  Future<LevelsFile> load() => _never.future;
}

Future<void> pumpLoading(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    FruitsdokuApp(
      levelsRepository: _PendingLevelsRepository(),
      progressStore: ProgressStore(),
      audioEngine: FakeAudioEngine(),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('el inicio lleva el nombre bajo el aguacate; la lista y el juego, en la barra', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);
    // En el inicio la barra no lleva marca: el nombre va en la cabecera.
    expect(find.byKey(const ValueKey('brand-title')), findsNothing);
    expect(find.byKey(const ValueKey('home-title')), findsOneWidget);
    expect(find.text('Fruitsdoku'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('difficulty-easy')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('brand-title')), findsOneWidget);
    expect(find.text('Fácil'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('level-${levels.levels[Difficulty.easy]!.first.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('brand-title')), findsOneWidget);
    expect(find.text('Fácil'), findsOneWidget);
    expect(find.text('Nivel 1'), findsOneWidget);
  });

  testWidgets('la pantalla de carga muestra el aguacate saltando', (tester) async {
    await pumpLoading(tester);
    expect(find.byKey(const ValueKey('loading-avocado')), findsOneWidget);
    expect(find.text('Cargando…'), findsOneWidget);
    final before = tester.getRect(find.byKey(const ValueKey('loading-avocado'))).top;
    await tester.pump(const Duration(milliseconds: 300));
    final after = tester.getRect(find.byKey(const ValueKey('loading-avocado'))).top;
    expect(after, lessThan(before));
    // Desmontar para parar la animación en bucle.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('la carga muestra la fruta guardada desde el primer fotograma', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      FruitsdokuApp(
        levelsRepository: _PendingLevelsRepository(),
        progressStore: ProgressStore(),
        audioEngine: FakeAudioEngine(),
        initialFruit: Fruit.mango,
      ),
    );
    final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect((picture.bytesLoader as SvgAssetLoader).assetName, Fruit.mango.asset);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('con reducir movimiento, el aguacate de carga está quieto', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpLoading(tester);
    expect(find.byKey(const ValueKey('loading-avocado')), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
