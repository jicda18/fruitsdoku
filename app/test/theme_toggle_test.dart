import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/models/level.dart';
import 'package:fruitsdoku/main.dart';
import 'package:fruitsdoku/services/progress_store.dart';
import 'package:fruitsdoku/services/theme_store.dart';
import 'package:fruitsdoku/state/theme_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'support/fake_audio_engine.dart';

ThemeMode appThemeMode(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

Future<void> tapToggle(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('theme-toggle')));
  await tester.pumpAndSettle();
}

void main() {
  test('el ciclo rota system → light → dark → system', () {
    SharedPreferences.setMockInitialValues({});
    final controller = ThemeController(ThemeStore());
    expect(controller.preference, ThemePreference.system);
    controller.cycle();
    expect(controller.preference, ThemePreference.light);
    expect(controller.themeMode, ThemeMode.light);
    controller.cycle();
    expect(controller.preference, ThemePreference.dark);
    expect(controller.themeMode, ThemeMode.dark);
    controller.cycle();
    expect(controller.preference, ThemePreference.system);
    expect(controller.themeMode, ThemeMode.system);
  });

  test('un valor inválido en fruitsdoku.theme.v1 da system', () async {
    SharedPreferences.setMockInitialValues({ThemeStore.key: 'morado'});
    expect(await ThemeStore().load(), ThemePreference.system);
    SharedPreferences.setMockInitialValues({ThemeStore.key: 42});
    expect(await ThemeStore().load(), ThemePreference.system);
    SharedPreferences.setMockInitialValues({});
    expect(await ThemeStore().load(), ThemePreference.system);
  });

  test('la elección se guarda y se restaura', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ThemeController(ThemeStore())
      ..cycle()
      ..cycle();
    await controller.saved;
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ThemeStore.key), 'dark');

    final restored = ThemeController(ThemeStore());
    await restored.load();
    expect(restored.preference, ThemePreference.dark);
  });

  testWidgets('el botón de tema está en el inicio, la lista y el juego', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);
    expect(find.byKey(const ValueKey('theme-toggle')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('difficulty-easy')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('theme-toggle')), findsOneWidget);
    await tapToggle(tester);
    expect(appThemeMode(tester), ThemeMode.light);

    await tester.tap(find.byKey(ValueKey('level-${levels.levels[Difficulty.easy]!.first.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('theme-toggle')), findsOneWidget);
    await tapToggle(tester);
    expect(appThemeMode(tester), ThemeMode.dark);
  });

  testWidgets('el botón del inicio cambia el tema y se conserva al reabrir la app', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final levels = await pumpApp(tester);
    expect(appThemeMode(tester), ThemeMode.system);

    await tapToggle(tester);
    expect(appThemeMode(tester), ThemeMode.light);
    await tapToggle(tester);
    expect(appThemeMode(tester), ThemeMode.dark);

    // Nueva instancia de la app sobre el mismo almacenamiento.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      FruitsdokuApp(
        key: UniqueKey(),
        levelsRepository: PreloadedLevelsRepository(levels),
        progressStore: ProgressStore(),
        audioEngine: FakeAudioEngine(),
      ),
    );
    await tester.pumpAndSettle();
    expect(appThemeMode(tester), ThemeMode.dark);

    await tapToggle(tester);
    expect(appThemeMode(tester), ThemeMode.system);
  });
}
