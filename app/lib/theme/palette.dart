import 'package:material_ui/material_ui.dart';

import '../models/level.dart';

// Paleta de regiones para el tema claro: colores frutales de saturación media,
// uno por id de región (N ≤ 12).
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
  Color(0xFFB3B0F0), // ciruela
  Color(0xFFD99AA8), // granada
];

// Paleta de regiones para el tema oscuro: los mismos tonos con luminosidad
// media y más saturación, para que se distingan entre sí y destaquen sobre el
// fondo oscuro sin deslumbrar.
const regionColorsDark = <Color>[
  Color(0xFFC8605A), // fresa
  Color(0xFFCFA93A), // plátano
  Color(0xFF4FA878), // menta
  Color(0xFF5588CC), // arándano claro
  Color(0xFF956BC6), // uva
  Color(0xFFD9844A), // melocotón
  Color(0xFF8DB03C), // lima
  Color(0xFF3AA8AE), // turquesa
  Color(0xFFAA8A62), // nuez
  Color(0xFFC86AA0), // pitaya
  Color(0xFF7873C8), // ciruela
  Color(0xFFA85C70), // granada
];

// Color de cada dificultad.
const difficultyColors = <Difficulty, Color>{
  Difficulty.easy: Color(0xFF5B9A2E), // verde
  Difficulty.medium: Color(0xFFF08A24), // naranja
  Difficulty.hard: Color(0xFFE0444F), // rojo fresa
  Difficulty.superHard: Color(0xFF7B4FB8), // morado
};

// Fondo crema del tema claro y marrón casi negro del oscuro.
const backgroundLight = Color(0xFFFFF8EC);
const backgroundDark = Color(0xFF1E1B16);

// Verde de marca, semilla del esquema de color.
const brandGreen = Color(0xFF5B8C2A);

// Rojo de los conflictos según el brillo del tema.
Color conflictColor(Brightness brightness) => brightness == Brightness.dark
    ? const Color(0xFFFF6B6B)
    : const Color(0xFFE53935);

// Paleta de regiones según el brillo del tema.
List<Color> regionColorsFor(Brightness brightness) =>
    brightness == Brightness.dark ? regionColorsDark : regionColorsLight;
