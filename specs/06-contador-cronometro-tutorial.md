# SPEC 06 — Contador de aguacates, cronómetro y tutorial

> **Estado:** Implementado
> **Depende de:** SPEC 02, SPEC 03, SPEC 05
> **Fecha:** 2026-12-11
> **Objetivo:** Mostrar en la partida cuántos aguacates hay colocados frente al total y un cronómetro ocultable que se guarda con la partida, y añadir un tutorial de reglas en páginas deslizables accesible desde el inicio.

## Por qué existe esta spec

Hoy la pantalla de juego solo muestra el tablero. El jugador no sabe cuántos aguacates le faltan ni cuánto tarda. Además, las reglas solo aparecen en una línea del inicio («Un aguacate por fila, columna y región»), y la regla de la diagonal y el ciclo de toque no se explican en ningún sitio.

Las tres piezas son pequeñas y comparten la pantalla de juego, así que van juntas por decisión del usuario.

## Alcance

**Entra:**

- Una barra de información entre el AppBar y el tablero de la pantalla de juego, con el contador de aguacates a la izquierda y el cronómetro a la derecha.
- Contador «colocados / total»: cuenta todos los aguacates del tablero, estén o no en conflicto. El total es el tamaño del nivel.
- Cronómetro de partida: corre desde que se abre el nivel, se pausa al salir de la pantalla y con la app en segundo plano, y se para al ganar.
- El tiempo en curso se guarda con la partida y se reanuda al volver al nivel.
- «Reiniciar» pone el tiempo a 0:00.
- Tocar el cronómetro lo oculta o lo muestra. Oculto sigue contando. La preferencia se guarda en `fruitsdoku.timer.v1`.
- El diálogo de victoria muestra el tiempo final, esté el cronómetro oculto o no.
- Un tutorial en páginas deslizables con las 4 reglas, los controles, los conflictos y la victoria, con mini tableros de ejemplo de 5×5.
- Un botón de ayuda en el AppBar del inicio que abre el tutorial.
- Tests y actualización de `CLAUDE.md`.

**Fuera de alcance (para specs futuras):**

- Mejor tiempo por nivel, récords y estadísticas.
- Abrir el tutorial solo en el primer arranque.
- Un acceso al tutorial desde la pantalla de juego o la lista de niveles.
- Tutorial interactivo (un tablero que el jugador resuelve guiado).
- Consejos o técnicas de resolución en el tutorial.
- Pistas, deshacer y comprobar.
- Cambiar el generador, los niveles, las reglas, el ciclo de toque o el formato de `fruitsdoku.audio.v1` y `fruitsdoku.theme.v1`.

## Modelo de datos

### Progreso: tiempo en curso

Campo nuevo y opcional en cada entrada de `fruitsdoku.progress.v1`. La versión sigue siendo 1:

```dart
class LevelProgress {
  final String fp;
  final bool completed;
  final List<CellMark>? cells;
  final int elapsedMs; // tiempo de la partida en curso; 0 si no hay partida
}
```

```jsonc
// fruitsdoku.progress.v1
{
  "version": 1,
  "levels": {
    "easy-03": { "fp": "…", "completed": false, "cells": [0, 1, 2, …], "elapsedMs": 83000 }
  }
}
```

- Al cargar, si `elapsedMs` falta, no es un entero o es negativo, vale 0. Un progreso guardado antes de esta spec se carga igual que hoy.
- `markCompleted` borra `cells` y pone `elapsedMs` a 0. Un nivel completado se vuelve a abrir vacío y en 0:00.
- `restart` pone `elapsedMs` a 0.
- `saveCells` pasa a recibir también el tiempo: `saveCells(Level level, List<CellMark> cells, Duration elapsed)`.

### Cronómetro en `GameController`

```dart
class GameController extends ChangeNotifier {
  GameController(
    this.level, {
    List<CellMark>? initialCells,
    Duration initialElapsed = Duration.zero,
    this.progress,
  });

  int get avocadoCount; // aguacates en el tablero, con o sin conflicto
  Duration get elapsed; // tiempo acumulado más el tramo en marcha
  bool get running;

  void resumeClock();   // no hace nada si ya corre o si está resuelto
  void pauseClock();    // acumula el tramo y guarda el progreso si hay partida
}
```

- `pauseClock` solo guarda si hay partida: el nivel venía guardado o ya se tocó una celda. Abrir un nivel y salir sin tocar nada no lo deja «en curso» en la lista, y el tiempo de solo mirar se pierde.

- La hora se lee con `clock.now()` del paquete `clock`, que `testWidgets` controla con su reloj falso. Se añade `clock` a las dependencias directas.
- `tap` guarda el tiempo junto con las celdas. Al ganar, el reloj se para y `elapsed` queda fijo para el diálogo.
- `restart` pone el tiempo a cero y lo deja corriendo.
- `GameScreen` llama a `resumeClock()` al abrirse y a `pauseClock()` al cerrarse (`dispose`), con `paused` o `hidden` del ciclo de vida, y lo reanuda con `resumed`.
- No se guarda cada segundo: solo en cada toque, al reiniciar y al pausar.

### Preferencia del cronómetro

```dart
// lib/services/timer_prefs_store.dart
// fruitsdoku.timer.v1 → "shown" | "hidden"
class TimerPrefsStore {
  static const key = 'fruitsdoku.timer.v1';
  Future<bool> loadVisible(); // ausente o desconocido → true
  Future<void> saveVisible(bool visible);
}

// lib/state/timer_prefs_controller.dart
class TimerPrefsController extends ChangeNotifier {
  bool get visible;
  Future<void> toggle(); // guarda tras cada cambio
}
```

- Mismo patrón que `ThemeStore`: una cadena en una clave aparte.
- `FruitsdokuApp` recibe un `TimerPrefsStore? timerPrefsStore` opcional, igual que `themeStore`.
- No hay clave para el tutorial, porque nunca se abre solo.

### Formato del tiempo

```dart
// lib/logic/time_format.dart
String formatElapsed(Duration d); // "0:07", "12:34", "1:02:03"
```

- Menos de una hora: `m:ss`. Desde una hora: `h:mm:ss`. Los segundos se truncan.

### Barra de información (`lib/widgets/game_hud.dart`)

- Contador: el aguacate (`assets/avocado.svg`) y el texto `«colocados»/«total»`, key `avocado-count`. Si hay más aguacates que el total se muestra tal cual (por ejemplo `9/8`).
- Cronómetro visible: icono `timer` y el tiempo, key `timer`, tooltip «Ocultar cronómetro».
- Cronómetro oculto: solo el icono `timer_off`, misma key, tooltip «Mostrar cronómetro».
- Tocar el cronómetro llama a `TimerPrefsController.toggle()` y suena `Sfx.tap`.
- Mientras está visible, un `Timer.periodic` de 1 s redibuja solo el texto del tiempo. Oculto o resuelto, no hay `Timer.periodic`. Se cancela en `dispose`.

### Diálogo de victoria

- Debajo del título, el texto «Tiempo: m:ss», key `victory-time`, con el `elapsed` final.

### Tutorial

```dart
// lib/screens/tutorial_screen.dart
class TutorialScreen extends StatefulWidget { /* PageView + puntos + botones */ }

// lib/tutorial/tutorial_pages.dart
class TutorialPage {
  final String title;
  final String body;
  final List<int> board;       // 5×5, ids de región 0..4
  final List<CellMark> cells;  // marcas del ejemplo
}
const tutorialPages = <TutorialPage>[ /* 5 páginas */ ];
```

| #   | Título                         | Contenido                                                                                                                                                  | Ejemplo                                                           |
| --- | ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------- |
| 1   | Un aguacate por fila y columna | Cada fila y cada columna tiene exactamente un aguacate.                                                                                                    | Tablero con algunos aguacates bien colocados.                     |
| 2   | Uno por región                 | Cada región de color tiene exactamente un aguacate.                                                                                                        | El mismo tablero, con un aguacate en cada región.                 |
| 3   | Sin tocarse en diagonal        | Dos aguacates nunca se tocan, tampoco en diagonal.                                                                                                         | Dos aguacates en diagonal, en conflicto (rojo y aguacate triste). |
| 4   | Cómo se marca                  | Un toque pone una X, otro un aguacate y otro la vacía. La X sirve para descartar.                                                                          | Celdas con X y aguacates.                                         |
| 5   | Conflictos y victoria          | Los aguacates que rompen una regla se ven en rojo. Se gana con todos los aguacates sin conflictos. El contador y el cronómetro ayudan a seguir la partida. | La solución completa del tablero de ejemplo.                      |

- Los mini tableros reutilizan `BoardView(enabled: false)` dentro de un `ChangeNotifierProvider` con un `GameController` de un `Level` construido en código (id `tutorial`, sin `progress`). Así los conflictos se calculan con las mismas reglas que el juego.
- El tablero de ejemplo de 5×5 se escribe a mano y tiene solución. No pasa por `ValidateBoard` (que exige N ≥ 6) porque solo es una ilustración.
- La pantalla usa `BrandAppBar` con el subtítulo «Cómo se juega».
- Botones: «Saltar» (vuelve al inicio), «Siguiente» y, en la última página, «¡A jugar!» (vuelve al inicio). Todos suenan `Sfx.tap`. Keys: `tutorial-skip`, `tutorial-next`, `tutorial-done`.
- Puntos de página bajo el contenido. Con «reducir movimiento», «Siguiente» salta de página sin animación.
- En el inicio: un `IconButton` con icono `help_outline`, key `help`, tooltip «Cómo se juega», antes de los botones de efectos, música y tema. Suena `Sfx.tap`.

### Estructura de archivos

```text
app/
  pubspec.yaml                          # + clock
  lib/logic/time_format.dart            # formatElapsed
  lib/models/progress.dart              # + elapsedMs
  lib/state/progress_controller.dart    # saveCells con tiempo
  lib/state/game_controller.dart        # avocadoCount, elapsed, resumeClock, pauseClock
  lib/services/timer_prefs_store.dart
  lib/state/timer_prefs_controller.dart
  lib/widgets/game_hud.dart             # contador y cronómetro
  lib/screens/game_screen.dart          # barra, ciclo de vida, tiempo en la victoria
  lib/screens/home_screen.dart          # botón de ayuda
  lib/screens/tutorial_screen.dart
  lib/tutorial/tutorial_pages.dart
  test/time_format_test.dart
  test/game_hud_test.dart
  test/tutorial_test.dart
```

- Los comentarios nuevos van en español.

## Plan de implementación

1. **Formato del tiempo.**
   - Crear `lib/logic/time_format.dart` con `formatElapsed`.
   - Tests en `test/time_format_test.dart`: 0 s → `0:00`, 7 s → `0:07`, 754 s → `12:34`, 3723 s → `1:02:03`, 59,9 s → `0:59`.
2. **Tiempo en el progreso.**
   - Añadir `elapsedMs` a `LevelProgress`, a `toJson` y a `fromJsonString`, con 0 por defecto.
   - Cambiar `saveCells` para recibir el tiempo. `markCompleted` lo pone a 0.
   - Tests en `progress_test.dart`: un JSON sin `elapsedMs` carga con 0; uno con `-5` o `"x"` carga con 0; el valor se guarda y se restaura; completar lo borra.
3. **Cronómetro en `GameController`.**
   - Añadir `clock` a `pubspec.yaml`, `initialElapsed`, `avocadoCount`, `elapsed`, `running`, `resumeClock` y `pauseClock`.
   - `tap`, `restart` y `pauseClock` guardan el tiempo. Ganar para el reloj.
   - `ProgressController` expone `initialElapsedFor(level)`.
   - Tests con `withClock` o `fakeAsync`: avanza mientras corre, no avanza en pausa, se reanuda desde el valor inicial, reiniciar lo pone a cero y ganar lo congela.
4. **Preferencia del cronómetro.**
   - Crear `TimerPrefsStore` y `TimerPrefsController`, registrarlos en `main.dart` y aceptar `timerPrefsStore` en `FruitsdokuApp`.
   - Tests: clave ausente o desconocida → visible; el cambio se guarda y se restaura.
5. **Barra de información.**
   - Crear `game_hud.dart` con el contador y el cronómetro, y colocarla en `GameScreen` sobre el tablero.
   - `GameScreen` llama a `resumeClock` al abrirse, a `pauseClock` en `dispose` y según el ciclo de vida (`WidgetsBindingObserver`).
   - Adaptar los tests existentes de la pantalla de juego si el `Timer.periodic` lo exige.
   - Tests en `game_hud_test.dart`: el contador pasa de `0/N` a `1/N` al poner un aguacate y vuelve al vaciarlo; cuenta los aguacates en conflicto; el cronómetro marca `0:03` tras `pump(3 s)`; tocarlo lo oculta, suena `tap` y la preferencia se guarda; oculto sigue contando; salir y volver al nivel reanuda el tiempo; reiniciar vuelve a `0:00`; con `paused` no avanza.
6. **Tiempo en la victoria.**
   - Añadir `victory-time` al diálogo.
   - Test: ganar tras `pump(5 s)` muestra «Tiempo: 0:05», también con el cronómetro oculto.
7. **Tutorial.**
   - Crear `tutorial_pages.dart` con el tablero de 5×5 y las 5 páginas, y `tutorial_screen.dart`.
   - Añadir el botón `help` al AppBar del inicio.
   - Tests en `tutorial_test.dart`: el botón abre el tutorial; «Siguiente» recorre las 5 páginas; la última muestra «¡A jugar!» y vuelve al inicio; «Saltar» vuelve al inicio; los botones suenan `tap`; la página 3 tiene celdas en conflicto; las marcas de la página 5 cumplen `isSolved`.
8. **Plataformas y documentación.**
   - Ejecutar `flutter analyze`, `flutter test`, `flutter build apk` y `flutter build web`.
   - Revisar a mano en Android y Chrome.
   - Añadir a `CLAUDE.md`: la barra de información, `elapsedMs` en el progreso, la clave `fruitsdoku.timer.v1`, `formatElapsed` y el tutorial.

## Criterios de aceptación

- [x] `flutter analyze` en `app/` no da errores ni avisos.
- [x] `flutter test` en `app/` pasa todos los tests.
- [x] `flutter build apk` y `flutter build web` terminan con éxito.
- [x] `formatElapsed` da `0:07`, `12:34` y `1:02:03` para 7, 754 y 3723 s (hay un test).
- [x] Un progreso guardado sin `elapsedMs` se carga sin perder niveles completados ni partidas en curso (hay un test).
- [x] `elapsedMs` ausente, negativo o no entero se carga como 0 (hay un test).
- [x] El contador `avocado-count` muestra `colocados/total` y cuenta también los aguacates en conflicto (hay un widget test).
- [x] El cronómetro avanza mientras la pantalla de juego está abierta y no avanza con la app en `paused` (hay un test).
- [x] Salir del nivel y volver a entrar reanuda el tiempo donde estaba (hay un widget test).
- [ ] Cerrar la app (o recargar la pestaña en Web) y volver al nivel reanuda el tiempo guardado en el último toque o pausa.
- [x] «Reiniciar» pone el cronómetro a `0:00` (hay un widget test).
- [x] Al ganar, el cronómetro se para y el diálogo muestra «Tiempo: …» con el tiempo final, también con el cronómetro oculto (hay un widget test).
- [x] Un nivel completado se vuelve a abrir vacío y en `0:00`.
- [x] Tocar el cronómetro lo oculta y lo muestra, suena `tap`, y oculto sigue contando (hay un widget test).
- [x] La preferencia `fruitsdoku.timer.v1` se conserva al cerrar la app; ausente o desconocida, el cronómetro es visible (hay un test).
- [x] El botón `help` del inicio abre el tutorial (hay un widget test).
- [x] El tutorial tiene 5 páginas; «Siguiente» las recorre y «¡A jugar!» y «Saltar» vuelven al inicio (hay un widget test).
- [x] La página 3 muestra aguacates en conflicto y las marcas de la página 5 cumplen `isSolved` (hay un test).
- [x] Con «reducir movimiento», «Siguiente» cambia de página sin animación.
- [ ] En Android y Chrome, la barra de información cabe sin desbordarse en el tablero de 10×10 en un móvil de 360 px de ancho (comprobación humana).
- [ ] En Android, el cronómetro se pausa al pasar la app a segundo plano y se reanuda al volver (comprobación humana).
- [x] `src/`, `levels/`, `app/assets/levels.json`, `lib/logic/board_rules.dart` y las claves `fruitsdoku.audio.v1` y `fruitsdoku.theme.v1` no cambian.
- [x] Los comentarios del código nuevo están en español.
- [x] `CLAUDE.md` documenta la barra de información, `elapsedMs`, `fruitsdoku.timer.v1` y el tutorial.

## Decisiones

- **Sí:** una sola spec para contador, cronómetro y tutorial. Decisión del usuario.
- **No:** partirla en dos o tres specs. Se propuso y se descartó.
- **Sí:** el contador cuenta todos los aguacates, también los que están en conflicto. Es simple y predecible: nunca baja al poner un aguacate.
- **No:** contar solo los aguacates sin conflicto. El número bajaría al poner uno, lo que confunde.
- **Sí:** solo el tiempo de la partida, sin récords. Decisión del usuario.
- **No:** mejor tiempo por nivel. Puede ir en otra spec.
- **Sí:** el cronómetro corre desde que se abre el nivel. Decisión del usuario.
- **No:** arrancar con el primer toque.
- **Sí:** `elapsedMs` como campo opcional de `fruitsdoku.progress.v1`, sin subir la versión. Es compatible hacia atrás y no borra el progreso de nadie.
- **No:** `progress.v2` con migración, ni una clave aparte para los tiempos. Más código sin ganancia.
- **Sí:** «Reiniciar» pone el tiempo a 0:00. Reiniciar es empezar de nuevo.
- **Sí:** `pauseClock` guarda solo si hay partida. Evita que abrir un nivel y salir lo marque «en curso» (decisión tomada durante la implementación).
- **Sí:** guardar el tiempo solo en cada toque, al reiniciar y al pausar. Guardar cada segundo escribiría en `shared_preferences` sin parar. Si la app muere sin pasar por `paused`, se pierden como mucho los segundos desde el último toque.
- **Sí:** el cronómetro se puede ocultar tocándolo. Decisión del usuario: no añade botones a un AppBar que ya tiene cuatro.
- **Sí:** oculto sigue contando y el tiempo sale en la victoria. Ocultarlo quita presión, no la medida.
- **Sí:** la preferencia en `fruitsdoku.timer.v1`, una clave aparte. Decisión del usuario (claves separadas).
- **No:** una clave para «tutorial visto». No hace falta porque el tutorial nunca se abre solo.
- **Sí:** `clock.now()` del paquete `clock` en lugar de `DateTime.now()` o `Stopwatch`. `testWidgets` controla ese reloj, así los tests del cronómetro son deterministas.
- **Sí:** un `Timer.periodic` de 1 s que solo existe con el cronómetro visible y la partida sin resolver. Oculto no hay nada que redibujar.
- **Sí:** tutorial en páginas deslizables con mini tableros. Decisión del usuario.
- **No:** una página única con scroll, ni un tutorial interactivo. El interactivo exige un guion y validar cada paso; puede ir en otra spec.
- **Sí:** acceso solo con un botón en el inicio. Decisión del usuario.
- **No:** abrirlo solo en el primer arranque, ni un botón en la pantalla de juego.
- **Sí:** contenido: las 4 reglas, los controles, los conflictos y la victoria. Decisión del usuario.
- **No:** consejos de resolución en el tutorial.
- **Sí:** reutilizar `BoardView` con un `GameController` de un `Level` construido en código. Los ejemplos se ven igual que el juego y los conflictos salen de las mismas reglas, sin refactorizar `BoardView`.
- **Sí:** mini tableros de 5×5. Caben en una página junto al texto y bastan para ilustrar cada regla.

## Riesgos

| Riesgo                                                                                               | Mitigación                                                                                                                       |
| ---------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| El `Timer.periodic` deja temporizadores pendientes o alarga `pumpAndSettle` en los tests existentes. | Se cancela en `dispose` y no existe con el cronómetro oculto o la partida resuelta. El paso 5 adapta los tests que lo necesiten. |
| La app muere sin pasar por `paused` y se pierde el tiempo desde el último guardado.                  | Se guarda en cada toque. La pérdida queda acotada a unos segundos y es aceptable para un tiempo sin récords.                     |
| El tiempo sigue contando durante una llamada o con la pantalla bloqueada.                            | El ciclo de vida `paused` / `hidden` pausa el reloj. La comprobación humana en Android lo valida.                                |
| La barra de información quita alto al tablero en pantallas bajas.                                    | Una sola fila compacta. El tablero ya se ajusta al espacio con `LayoutBuilder`.                                                  |
| `BoardView` cambia en el futuro y rompe los ejemplos del tutorial.                                   | Los tests del tutorial comprueban que los ejemplos se dibujan y que los conflictos y la solución son los esperados.              |

## Qué **no** entra en esta spec

- Mejor tiempo, récords y estadísticas.
- Abrir el tutorial solo la primera vez, o desde la partida o la lista de niveles.
- Tutorial interactivo y consejos de resolución.
- Pistas, deshacer y comprobar.
- Cambios en el generador, los niveles, las reglas, el ciclo de toque o las claves de audio y tema.

Cada una de estas cosas, si llega, va en su propia spec.
