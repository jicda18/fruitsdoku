# SPEC 08 — Marcar y borrar X deslizando el dedo

> **Estado:** Implementado
> **Depende de:** SPEC 02, SPEC 05, SPEC 06
> **Fecha:** 2026-12-12
> **Objetivo:** Poner o borrar X en varias casillas deslizando el dedo (o el ratón) por el tablero, para descartar filas, columnas y alrededores con un solo gesto.

## Por qué existe esta spec

Hoy cada X cuesta un toque. Descartar una fila de un tablero de 12×12 son 11 toques, y rodear un aguacate son hasta 8 más. En los tableros grandes, marcar X es la mayor parte del trabajo.

## Alcance

**Entra:**

- Deslizar por el tablero pone X en las casillas vacías por las que pasa.
- Si el gesto empieza en una X, deslizar borra las X por las que pasa.
- Los aguacates nunca cambian al deslizar. Un gesto que empieza sobre un aguacate pone X en las vacías.
- Funciona con el dedo en Android e iOS y con el ratón o el tacto en Web.
- Cada casilla que cambia suena igual que un toque (`Sfx.cross` o `Sfx.clear`), sin vibración.
- La página 4 del tutorial explica el gesto.
- Tests y actualización de `CLAUDE.md`.

**Fuera de alcance (para specs futuras):**

- Rellenar con X de forma automática la fila, la columna, la región o las vecinas de un aguacate.
- Deshacer y rehacer.
- Poner o quitar aguacates deslizando.
- Zoom o desplazamiento del tablero.
- Cambiar el ciclo de toque, las reglas, los efectos de sonido o el formato de `fruitsdoku.progress.v1`.

## Modelo de datos

No hay datos persistentes nuevos. El progreso guardado usa el formato de SPEC 06.

### `GameController`

```dart
class GameController extends ChangeNotifier {
  // Pone X en una casilla vacía (erase: false) o quita una X (erase: true).
  // Cualquier otra marca se queda igual y no avisa a los oyentes.
  void paint(int index, {required bool erase});

  // Guarda celdas y tiempo si el gesto cambió algo.
  void endStroke();
}
```

- `paint` no hace nada si el nivel está resuelto.
- Cada cambio de `paint` avisa a los oyentes por separado. Así `GameScreen` reproduce el sonido de esa casilla con la lógica que ya tiene.
- `paint` cuenta como partida empezada, igual que un toque. Si la app pasa a `paused` en mitad de un gesto, `pauseClock` guarda lo pintado.
- `paint` nunca resuelve el nivel, porque no toca aguacates.

### Gesto (`lib/widgets/board_view.dart`)

- Un solo detector de puntero en el tablero sustituye al `GestureDetector` de cada casilla y decide entre toque y arrastre.
- **Toque:** el puntero se levanta sin haber salido de la casilla inicial. Llama a `tap`, como hoy, aunque el dedo haya temblado dentro de la casilla.
- **Arrastre:** el puntero entra en una segunda casilla. En ese momento se pinta también la casilla inicial.
- El modo se fija con la marca de la casilla inicial y no cambia durante el gesto:

| Casilla inicial | Modo                        |
| --------------- | --------------------------- |
| Vacía           | Pone X en las vacías        |
| X               | Borra las X                 |
| Aguacate        | Pone X en las vacías        |

- Entre dos eventos seguidos del puntero se pintan todas las casillas que cruza el segmento, para que un gesto rápido no deje huecos.
- El hueco entre casillas se reparte entre las dos vecinas. No hay zonas muertas.
- Fuera del tablero no se pinta nada. Si el puntero vuelve a entrar, el gesto sigue.
- Solo cuenta el primer puntero. Los demás se ignoran hasta que se levanta.
- Al levantar o cancelar el puntero se llama a `endStroke`. Lo pintado se queda.
- Con `enabled: false` (partida ganada y tutorial) el tablero no responde a toques ni arrastres.
- Cada casilla conserva su key `cell-N` y su acción de toque para los lectores de pantalla (`Semantics`).

### Tutorial

Texto de la página 4 («Cómo se marca») en `lib/tutorial/tutorial_pages.dart`:

> Un toque pone una X, otro un aguacate y otro vacía la celda. La X sirve para descartar. Desliza para poner varias X, o empieza en una X para borrarlas.

El ejemplo de la página no cambia.

### Archivos

```text
app/
  lib/state/game_controller.dart     # paint, endStroke
  lib/widgets/board_view.dart        # toque y arrastre
  lib/tutorial/tutorial_pages.dart   # texto de la página 4
  test/game_controller_test.dart
  test/board_stroke_test.dart        # nuevo
  test/tutorial_test.dart
CLAUDE.md
```

- Los comentarios nuevos van en español.

## Plan de implementación

1. **Pintar en el controlador.**
   - Añadir `paint` y `endStroke` a `GameController`.
   - Tests en `game_controller_test.dart`: pone X solo en vacías; borra solo X; no toca aguacates; no hace nada si el nivel está resuelto; `endStroke` guarda el progreso.
2. **Toque desde el tablero.**
   - Mover la detección del toque de `_Cell` al detector único de `BoardView`, sin arrastre todavía.
   - Los tests existentes pasan sin cambios.
3. **Arrastre.**
   - Añadir el modo, el paso a arrastre, el relleno entre eventos y el primer puntero.
   - Tests en `board_stroke_test.dart`: una fila entera; una columna entera; borrar empezando en una X; empezar sobre un aguacate; un salto de un extremo a otro en un solo evento; salir del tablero y volver; un segundo puntero; `enabled: false`; suenan `cross` o `clear` una vez por casilla cambiada.
4. **Tutorial.**
   - Cambiar el texto de la página 4.
   - Test en `tutorial_test.dart`: el texto menciona deslizar y deslizar sobre el ejemplo cambia de página sin pintar.
5. **Plataformas y documentación.**
   - Ejecutar `flutter analyze`, `flutter test`, `flutter build apk` y `flutter build web`.
   - Añadir a `CLAUDE.md` el gesto, `paint` y `endStroke`.

## Criterios de aceptación

- [x] `flutter analyze` en `app/` no da errores ni avisos.
- [x] `flutter test` en `app/` pasa todos los tests.
- [x] `flutter build apk` y `flutter build web` terminan con éxito.
- [x] Deslizar de un extremo a otro de una fila vacía pone X en todas sus casillas (hay un widget test).
- [x] Un gesto que empieza en una X borra las X por las que pasa y no pone ninguna (hay un widget test).
- [x] Ningún arrastre cambia un aguacate, empiece donde empiece (hay un widget test).
- [x] Un arrastre que empieza sobre un aguacate pone X en las vacías (hay un widget test).
- [x] Un gesto rápido con un solo evento de movimiento no deja casillas sin marcar en el recorrido (hay un widget test).
- [x] Un toque, incluso con un movimiento pequeño dentro de la casilla, sigue el ciclo vacía → X → aguacate → vacía (hay un widget test).
- [x] Cada casilla cambiada al deslizar suena una vez y no vibra (hay un widget test).
- [x] Salir del nivel después de deslizar y volver a entrar muestra las mismas X (hay un widget test).
- [x] La página 4 del tutorial menciona el gesto y deslizar sobre sus ejemplos sigue cambiando de página.
- [x] `lib/logic/board_rules.dart`, `lib/models/progress.dart`, `src/` y `levels/` no cambian.
- [x] `CLAUDE.md` documenta el gesto.
- [ ] En un móvil Android, deslizar por un tablero de 12×12 marca las casillas que el usuario espera (comprobación humana).
- [ ] En Chrome, deslizar con el ratón marca las casillas y no selecciona ni arrastra la página (comprobación humana).

## Decisiones

- **Sí:** solo deslizar. Decisión del usuario. Cubre filas, columnas y alrededores con un gesto.
- **No:** autorrelleno de fila, columna, región o vecinas. Quita parte del razonamiento del puzle y puede ir en otra spec.
- **Sí:** la casilla inicial decide si se pone o se borra. Decisión del usuario. Permite corregir un arrastre sin tocar casilla por casilla.
- **No:** que deslizar solo ponga X.
- **Sí:** los aguacates no cambian al deslizar, y empezar sobre uno pone X. Decisión del usuario. Sirve para marcar sus alrededores.
- **Sí:** sonido por casilla y sin vibración. Decisión del usuario.
- **No:** un solo sonido por gesto, ni vibración por casilla.
- **Sí:** explicar el gesto en la página 4 del tutorial. Decisión del usuario.
- **Sí:** el arrastre empieza al entrar en otra casilla, no al superar una distancia. Con casillas pequeñas, un umbral en píxeles confunde toques con arrastres.
- **Sí:** un detector único en el tablero. El de cada casilla no puede seguir un puntero que pasa a otra.
- **Sí:** guardar el progreso al final del gesto y no en cada casilla. `shared_preferences` escribe el progreso entero, y `paused` ya cubre el corte a mitad de gesto.

## Riesgos

| Riesgo                                                                          | Mitigación                                                                                             |
| ------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| Un gesto en diagonal roza una esquina y marca una casilla que no se quería.     | Una X se borra con otro gesto. La comprobación humana valida el 12×12; si molesta, se reduce la zona. |
| Muchos sonidos seguidos se cortan o se acumulan en `AudioplayersEngine`.        | Comprobación humana al deslizar rápido. El efecto es opcional y se puede silenciar.                    |
| El gesto atrás de Android se activa al empezar en el borde de la pantalla.      | El tablero tiene 12 px de margen. Lo ya pintado se conserva al cancelarse el gesto.                    |
| El detector nuevo rompe el toque o la accesibilidad de las casillas.            | El paso 2 cambia solo el toque y los tests existentes deben pasar antes de añadir el arrastre.         |

## Qué **no** entra en esta spec

- Autorrelleno de X.
- Deshacer y rehacer.
- Poner o quitar aguacates deslizando.
- Zoom del tablero.
- Cambios en las reglas, el ciclo de toque, los sonidos o el formato del progreso.

Cada una de estas cosas, si llega, va en su propia spec.
