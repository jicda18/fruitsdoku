import 'package:flutter_test/flutter_test.dart';
import 'package:fruitsdoku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (name, theme) in [('claro', buildLightTheme()), ('oscuro', buildDarkTheme())]) {
    test('tema $name: títulos en Baloo 2 y cuerpo en Nunito', () {
      expect(theme.textTheme.titleLarge!.fontFamily, titleFontFamily);
      expect(theme.textTheme.headlineMedium!.fontFamily, titleFontFamily);
      expect(theme.textTheme.bodyMedium!.fontFamily, bodyFontFamily);
      expect(theme.textTheme.labelLarge!.fontFamily, bodyFontFamily);
    });
  }

  test('los temas tienen el brillo correcto', () {
    expect(buildLightTheme().brightness, Brightness.light);
    expect(buildDarkTheme().brightness, Brightness.dark);
  });
}
