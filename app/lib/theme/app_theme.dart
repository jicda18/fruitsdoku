import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

// Familias de fuente incluidas como assets (ver pubspec.yaml).
const titleFontFamily = 'Baloo2';
const bodyFontFamily = 'Nunito';

ThemeData buildLightTheme() => _buildTheme(Brightness.light);

ThemeData buildDarkTheme() => _buildTheme(Brightness.dark);

ThemeData _buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brandGreen,
    brightness: brightness,
    surface: dark ? backgroundDark : backgroundLight,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: bodyFontFamily);
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: _textTheme(base.textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: base.textTheme.titleLarge!.copyWith(
        fontFamily: titleFontFamily,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: bodyFontFamily, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontFamily: bodyFontFamily, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

// Títulos (display, headline, title) en Baloo 2; cuerpo y etiquetas en Nunito.
TextTheme _textTheme(TextTheme base) {
  TextStyle title(TextStyle? s, FontWeight weight) =>
      s!.copyWith(fontFamily: titleFontFamily, fontWeight: weight);
  TextStyle body(TextStyle? s) => s!.copyWith(fontFamily: bodyFontFamily);
  return base.copyWith(
    displayLarge: title(base.displayLarge, FontWeight.w800),
    displayMedium: title(base.displayMedium, FontWeight.w800),
    displaySmall: title(base.displaySmall, FontWeight.w800),
    headlineLarge: title(base.headlineLarge, FontWeight.w800),
    headlineMedium: title(base.headlineMedium, FontWeight.w800),
    headlineSmall: title(base.headlineSmall, FontWeight.w800),
    titleLarge: title(base.titleLarge, FontWeight.w800),
    titleMedium: title(base.titleMedium, FontWeight.w600),
    titleSmall: title(base.titleSmall, FontWeight.w600),
    bodyLarge: body(base.bodyLarge),
    bodyMedium: body(base.bodyMedium),
    bodySmall: body(base.bodySmall),
    labelLarge: body(base.labelLarge),
    labelMedium: body(base.labelMedium),
    labelSmall: body(base.labelSmall),
  );
}

// Registra las licencias OFL de las fuentes para que salgan en la página de
// licencias de la app.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Baloo 2', 'assets/fonts/OFL-Baloo2.txt'),
      ('Nunito', 'assets/fonts/OFL-Nunito.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString(file));
    }
  });
}
