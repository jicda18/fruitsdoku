import 'package:material_ui/material_ui.dart';

import '../models/level.dart';

// Paleta de regiones para el tema claro: colores frutales de saturación media,
// uno por id de región (N ≤ 10).
const regionColorsLight = <Color>[
  Color(0xFFF7A8A0), // fresa
  Color(0xFFFFD877), // plátano
  Color(0xFFA6DDB4), // menta
  Color(0xFF9EC8F2), // arándano claro
  Color(0xFFD3B0EA), // uva
  Color(0xFFFFBC85), // melocotón
  Color(0xFFC5E383), // lima
  Color(0xFF8FDCE0), // turquesa
  Color(0xFFE3C9A8), // nuez
  Color(0xFFF3B6D6), // pitaya
];

// Paleta de regiones para el tema oscuro: los mismos tonos, más oscuros y
// apagados para no deslumbrar sobre el fondo oscuro.
const regionColorsDark = <Color>[
  Color(0xFF8C4A45), // fresa
  Color(0xFF8A7330), // plátano
  Color(0xFF3F7A55), // menta
  Color(0xFF3E6690), // arándano claro
  Color(0xFF6E4F8C), // uva
  Color(0xFF94603A), // melocotón
  Color(0xFF61782F), // lima
  Color(0xFF2F7A7E), // turquesa
  Color(0xFF7A6248), // nuez
  Color(0xFF8C4F70), // pitaya
];

// Color de cada dificultad.
const difficultyColors = <Difficulty, Color>{
  Difficulty.easy: Color(0xFF5B9A2E), // verde
  Difficulty.medium: Color(0xFFF08A24), // naranja
  Difficulty.hard: Color(0xFFE0444F), // rojo fresa
};

// Fondo crema del tema claro y marrón casi negro del oscuro.
const backgroundLight = Color(0xFFFFF8EC);
const backgroundDark = Color(0xFF1E1B16);

// Verde de marca, semilla del esquema de color.
const brandGreen = Color(0xFF5B8C2A);

// Rojo de los conflictos según el brillo del tema.
Color conflictColor(Brightness brightness) =>
    brightness == Brightness.dark ? const Color(0xFFFF6B6B) : const Color(0xFFE53935);

// Paleta de regiones según el brillo del tema.
List<Color> regionColorsFor(Brightness brightness) =>
    brightness == Brightness.dark ? regionColorsDark : regionColorsLight;
