# SPEC 02 — App Flutter jugable con progreso local

> **Estado:** Aprobado
> **Depende de:** SPEC 01
> **Fecha:** 2026-12-10
> **Objetivo:** Una app Flutter en `app/` para Android, iOS y Web, 100 % local, que carga los 90 niveles de `levels/levels.json`, permite jugarlos por dificultad con toque cíclico y guarda el progreso en el dispositivo.

## Por qué existe esta spec

SPEC 01 dejó generados y verificados los niveles en `levels/levels.json`. Esta spec construye el juego que los consume: pantallas, interacción con el tablero, detección de conflictos y victoria, desbloqueo y progreso guardado.

El juego es original: nombre, arte (el aguacate es un SVG propio) y niveles propios. No reproduce el nombre, los gráficos ni los niveles de ningún juego existente.

## Alcance

**Entra:**

- El proyecto Flutter en `app/`, con las plataformas Android, iOS y Web, el identificador `dev.cruxys.fruitsdoku` y el nombre visible `Fruitsdoku`.
- El script `pnpm sync-levels`, que copia `levels/levels.json` a `app/assets/levels.json`. La copia se versiona.
- La carga y el parseo de los niveles desde el asset.
- Tres pantallas: inicio (las 3 dificultades con su progreso `x/30`), lista de 30 niveles por dificultad y pantalla de juego.
- Toque cíclico en cada celda: vacía → X → aguacate → vacía.
- Resaltar en rojo los aguacates en conflicto: comparten fila, columna o región, o se tocan en diagonal.
- La victoria por reglas: N aguacates sin conflictos. Al ganar se muestra un diálogo con «Siguiente» y «Volver».
- Un botón para reiniciar el nivel, que vacía el tablero.
- Desbloqueo secuencial dentro de cada dificultad. Las 3 dificultades están abiertas desde el principio.
- Progreso en `shared_preferences`: niveles completados y estado del tablero de cada nivel empezado, con una huella del `board` por nivel.
- El aguacate como SVG propio en `app/assets/avocado.svg`, dibujado con `flutter_svg`.
- Gestión de estado con `provider`.
- Tests unitarios de la lógica y widget tests con `flutter test`.
- Interfaz solo en español.
- Actualizar `CLAUDE.md` con los comandos de la app y de `sync-levels`.

**Fuera de alcance (para specs futuras):**

- Deshacer, cronómetro y pistas.
- Marcas X automáticas al colocar un aguacate, y cualquier pantalla de ajustes.
- Internacionalización (i18n) y otros idiomas.
- Sonido, animaciones elaboradas, temas y modo oscuro.
- Publicar en tiendas (firma, iconos definitivos, ficha de tienda) y desplegar la Web.
- Sincronizar el progreso en la nube o entre dispositivos.
- Generar niveles en runtime y cambiar el generador de SPEC 01.

## Modelo de datos

### Niveles (lectura de `app/assets/levels.json`)

El formato es el de SPEC 01 (`version: 1`). La app lo parsea a estas clases:

```dart
enum Difficulty { easy, medium, hard } // nombres iguales a las claves del JSON

class Level {
  final String id;          // "easy-01" … "hard-30"
  final Difficulty difficulty;
  final int index;          // 0..29, posición dentro de su dificultad
  final int size;           // 6..10
  final List<int> board;    // plano, fila mayor, ids de región 0..size-1
  final List<int> solution; // columna por fila (no se usa para validar)
  final int steps;
}
```

- Si `version` no es 1, la carga falla y la app muestra una pantalla de error con el texto «No se pudieron cargar los niveles».

### Estado de una partida

```dart
enum CellMark { empty, cross, avocado } // se serializan como 0, 1, 2

// Ciclo de toque: empty → cross → avocado → empty
```

- `cells` es una `List<CellMark>` plana de longitud `size²`, con el mismo índice que `board`.
- `conflicts(board, cells, size)` devuelve el `Set<int>` de índices de aguacates en conflicto.
- `isSolved(board, cells, size)` es `true` si hay exactamente `size` aguacates y `conflicts` está vacío. Las X no cuentan.

### Progreso guardado

Se guarda una única clave de `shared_preferences`, `fruitsdoku.progress.v1`, con un string JSON:

```json
{
  "version": 1,
  "levels": {
    "easy-01": { "fp": "9f3a01c2", "completed": true, "cells": null },
    "easy-02": { "fp": "4b7d11e0", "completed": false, "cells": [0, 2, 1, 0] }
  }
}
```

- `fp` es la huella del `board`: FNV-1a de 32 bits sobre `board.join(",")` en UTF-8, en hexadecimal con 8 dígitos y minúsculas. Se implementa a mano para que sea estable entre plataformas y versiones de Dart.
- Al cargar, una entrada cuyo `fp` no coincide con el nivel actual con ese `id`, o cuyo `id` ya no existe, se descarta.
- `cells` guarda el tablero en curso, o `null` si no hay partida empezada. Si su longitud no es `size²`, se descarta y queda como `null`.
- `cells` se guarda tras cada toque y tras reiniciar.
- Al ganar se escribe `completed: true` y `cells: null`.
- Volver a abrir un nivel completado empieza con el tablero vacío. Sigue contando como completado.
- Si la clave no existe, o su JSON es inválido o tiene otra `version`, se empieza con el progreso vacío y no se lanza ningún error.

### Desbloqueo

- El nivel de índice 0 de cada dificultad siempre está disponible.
- El nivel de índice `i > 0` está disponible si el de índice `i - 1` de la misma dificultad está completado.
- Cada nivel de la lista se muestra en uno de 4 estados: `locked`, `available`, `inProgress` (tiene `cells`) o `completed`.

### Presentación

- Cada región tiene un color de una paleta fija de 10 colores pastel definida en código (`regionColors[id]`).
- La X se dibuja como icono gris. El aguacate se dibuja con `avocado.svg`, y en conflicto se añade un borde o fondo rojo a su celda.
- El tablero es cuadrado y ocupa el ancho disponible, con un máximo de 600 px de lado para Web.

### Estructura de archivos

```text
app/
  pubspec.yaml                 # provider, shared_preferences, flutter_svg; assets
  assets/levels.json           # copia de levels/levels.json (pnpm sync-levels)
  assets/avocado.svg           # arte propio
  lib/main.dart                # arranque, providers, MaterialApp
  lib/models/level.dart        # Difficulty, Level, parseo de LevelsFile
  lib/models/progress.dart     # LevelProgress, Progress, (de)serialización
  lib/logic/board_rules.dart   # CellMark, ciclo, conflicts, isSolved
  lib/logic/fingerprint.dart   # FNV-1a del board
  lib/logic/unlock.dart        # estado de cada nivel (locked/available/…)
  lib/services/levels_repository.dart # carga el asset con rootBundle
  lib/services/progress_store.dart    # lee y escribe fruitsdoku.progress.v1
  lib/state/progress_controller.dart  # ChangeNotifier global del progreso
  lib/state/game_controller.dart      # ChangeNotifier de la partida en curso
  lib/screens/home_screen.dart
  lib/screens/level_list_screen.dart
  lib/screens/game_screen.dart
  lib/widgets/board_view.dart
  test/…                       # tests unitarios y widget tests
src/generator/sync-levels.ts   # copia levels/levels.json a app/assets/
```

- Los comentarios del código Dart están en español, como en el resto del repo.

## Plan de implementación

1. **Crear el proyecto.** Ejecutar `flutter create --org dev.cruxys --project-name fruitsdoku --platforms android,ios,web app`. Poner el nombre visible `Fruitsdoku` en Android (`android:label`), en iOS (`CFBundleDisplayName`) y en Web (`<title>` y `manifest.json`). Sustituir el contador de ejemplo por un `MaterialApp` con una pantalla vacía, y adaptar el test de ejemplo. Comprobación: `flutter test` y `flutter run -d chrome` funcionan.
2. **Sincronizar los niveles.** Crear `src/generator/sync-levels.ts` y el script `"sync-levels": "tsx src/generator/sync-levels.ts"`. El script copia el archivo y crea `app/assets/` si no existe. Ejecutarlo y declarar `assets/levels.json` en `pubspec.yaml`.
3. **Modelo de niveles.** Crear `level.dart` y `levels_repository.dart`. Test: el asset parsea con 30 niveles por dificultad, ids en orden e `index` correcto; un JSON con `version: 2` produce un error.
4. **Reglas del tablero.** Crear `board_rules.dart` (ciclo, `conflicts`, `isSolved`). Tests: el ciclo de 3 estados; un conflicto por fila, columna, región y diagonal, cada uno por separado; la `solution` de varios niveles reales da `isSolved` `true`; las X no afectan.
5. **Progreso y desbloqueo.** Crear `fingerprint.dart`, `progress.dart`, `progress_store.dart` y `unlock.dart`, y añadir `shared_preferences`. Tests con `SharedPreferences.setMockInitialValues`:
   - Ida y vuelta de la serialización.
   - Una entrada con `fp` distinto se descarta.
   - Una entrada con un `id` inexistente se descarta.
   - Un JSON corrupto da el progreso vacío.
   - Las reglas de desbloqueo.
   - La huella de un `board` fijo da un valor hexadecimal conocido, escrito en el test.
6. **Tablero jugable.** Crear `avocado.svg` y añadir `flutter_svg` y `provider`. Crear `game_controller.dart`, `board_view.dart` y `game_screen.dart`: colores de región, toque cíclico, conflictos en rojo y botón de reiniciar. De forma temporal, la pantalla de inicio abre `easy-01`. Widget test: tocar una celda 3 veces la devuelve a vacía; dos aguacates en la misma fila salen marcados como conflicto.
7. **Victoria y guardado de la partida.** Conectar `GameController` con `ProgressController`: guardar `cells` tras cada toque, detectar `isSolved`, marcar el nivel como completado y mostrar el diálogo «¡Nivel completado!» con «Siguiente» (abre el siguiente de la misma dificultad, si existe) y «Volver». Al ganar, el tablero deja de aceptar toques. Al abrir un nivel con `cells` guardadas, se restauran. Widget test: colocar la `solution` de `easy-01` muestra el diálogo y lo marca como completado.
8. **Inicio y lista de niveles.** Crear `home_screen.dart` (3 dificultades con `x/30`) y `level_list_screen.dart` (cuadrícula de 30 con los 4 estados; un nivel `locked` no se puede abrir). Quitar el acceso temporal del paso 6. Widget test: con el progreso vacío, solo el nivel 1 de cada dificultad se puede abrir; tras completar `easy-01`, `easy-02` pasa a `available` y el inicio muestra `1/30` en fácil.
9. **Plataformas y documentación.** Ejecutar `flutter build apk` y `flutter build web`, y probar a mano en un emulador de Android y en Chrome. Añadir a `CLAUDE.md` `pnpm sync-levels`, cómo ejecutar y probar la app (`cd app`, `flutter run`, `flutter test`) y la estructura de `app/`. Corregir en `CLAUDE.md` la frase «There is no test runner», que pasa a aplicar solo al código TS.

## Criterios de aceptación

- [ ] `flutter analyze` en `app/` no da errores ni avisos.
- [ ] `flutter test` en `app/` pasa todos los tests.
- [ ] `flutter build apk` termina con éxito.
- [ ] `flutter build web` termina con éxito.
- [ ] `flutter build ios --no-codesign` termina con éxito en macOS (comprobación humana: no se puede hacer desde Windows).
- [ ] `pnpm sync-levels` deja `app/assets/levels.json` idéntico byte a byte a `levels/levels.json`.
- [ ] Hay un test que carga el asset real y comprueba 30 niveles en `easy`, `medium` y `hard`.
- [ ] Hay tests de `conflicts` que cubren fila, columna, región y diagonal por separado.
- [ ] Hay un test que comprueba que la `solution` de al menos un nivel de cada dificultad da `isSolved == true`.
- [ ] Hay un test que comprueba que una entrada de progreso con `fp` distinto se descarta al cargar.
- [ ] Hay un test que comprueba que un valor corrupto en `fruitsdoku.progress.v1` da el progreso vacío sin excepción.
- [ ] Tocar una celda recorre vacía → X → aguacate → vacía.
- [ ] Dos aguacates en la misma fila, columna o región, o tocándose en diagonal, se ven resaltados en rojo. Al quitar uno, el resaltado desaparece.
- [ ] Colocar N aguacates sin conflictos muestra el diálogo «¡Nivel completado!».
- [ ] «Siguiente» en el diálogo abre el siguiente nivel de la misma dificultad.
- [ ] En el último nivel de una dificultad, el diálogo no muestra «Siguiente».
- [ ] Con el progreso vacío, solo el nivel 1 de cada dificultad se puede abrir.
- [ ] Completar el nivel n desbloquea el nivel n+1 de la misma dificultad.
- [ ] El contador `x/30` del inicio coincide con los niveles completados.
- [ ] Salir de un nivel a medias y volver a entrar restaura las X y los aguacates.
- [ ] Cerrar la app (o recargar la pestaña en Web) conserva los completados y las partidas en curso.
- [ ] El botón de reiniciar vacía el tablero, y el estado vacío persiste tras salir y volver.
- [ ] La app funciona sin conexión a red (verificado en modo avión en Android).
- [ ] La app se ve y se juega en un emulador de Android y en Chrome (comprobación humana).
- [ ] `src/common/` y `src/generator/` de SPEC 01 no cambian, salvo el nuevo `sync-levels.ts`.
- [ ] Los comentarios del código nuevo están en español.
- [ ] `CLAUDE.md` documenta `pnpm sync-levels` y los comandos de la app.

## Decisiones

- **Sí:** copiar `levels/levels.json` a `app/assets/` con `pnpm sync-levels` y versionar la copia. Flutter no admite assets fuera del paquete, y la copia funciona en Windows, en CI y en las 3 plataformas.
- **No:** que `pnpm generate` escriba directamente en `app/`. Tocaría SPEC 01.
- **No:** un symlink. Da problemas en Windows y en algunos CI.
- **Sí:** toque cíclico vacía → X → aguacate. Es el estándar del género y permite anotar descartes.
- **No:** pulsación larga para la X. Es incómoda en Web.
- **No:** marcas X automáticas. Se mantiene la deducción manual, y el estado es más simple.
- **Sí:** los conflictos se calculan por reglas, no contra la solución. Así no se revela la solución.
- **Sí:** la victoria se decide por reglas (N aguacates sin conflictos). Con solución única equivale a la `solution`, y no depende de que el JSON sea correcto.
- **No:** comparar contra `solution`. El campo queda para futuras pistas.
- **Sí:** desbloqueo secuencial dentro de cada dificultad, con las 3 dificultades abiertas. Respeta el orden por `steps` de SPEC 01 sin obligar a pasar por fácil.
- **No:** todo abierto, ni desbloqueo secuencial global.
- **Sí:** `shared_preferences` con una única clave versionada `fruitsdoku.progress.v1`. Funciona en las 3 plataformas (localStorage en Web) y el progreso ocupa pocos KB.
- **No:** hive, isar ni archivos con `path_provider`. Son sobredimensionados o no funcionan en Web.
- **Sí:** guardar los completados y la partida en curso de cada nivel, tras cada toque.
- **No:** guardar el mejor tiempo, porque no hay cronómetro.
- **Sí:** huella FNV-1a del `board` por nivel. Si se regeneran los niveles, solo se pierde el progreso de los niveles que cambian.
- **No:** invalidar el progreso por `seed`, porque borraría todo. Tampoco ignorar el problema.
- **No:** usar `hashCode` u `Object.hashAll` para la huella. Dart no garantiza que sean estables entre versiones.
- **Sí:** reabrir un nivel completado empieza vacío y sigue contando como completado.
- **Sí:** de los extras, solo entra reiniciar. Deshacer, cronómetro y pistas quedan para otras specs.
- **Sí:** las pantallas son inicio → lista → juego.
- **Sí:** aguacate como SVG propio con `flutter_svg`. Es arte original y escalable.
- **No:** emoji, porque se ve distinto en cada plataforma. Tampoco un `CustomPainter`, por preferencia del usuario.
- **Sí:** `provider` con `ChangeNotifier` para el estado.
- **No:** Riverpod ni Bloc. Son sobredimensionados para 3 pantallas.
- **Sí:** tests unitarios de la lógica y widget tests con `flutter test`. A diferencia del TS, Flutter trae su runner.
- **Sí:** interfaz solo en español. La i18n queda para otra spec.
- **Sí:** identificador `dev.cruxys.fruitsdoku` y nombre visible `Fruitsdoku`, por la organización cruxys-dev.
- **Sí:** paleta fija de 10 colores de región en código, uno por id. N ≤ 10.

## Riesgos

| Riesgo                                                                                            | Mitigación                                                                                                                         |
| ------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| iOS no se puede compilar desde Windows.                                                           | El proyecto incluye la plataforma iOS. La compilación es una comprobación humana en macOS, marcada así en los criterios.           |
| En tableros de 10×10, las celdas quedan pequeñas en móviles estrechos (~36 px a 360 px de ancho). | El tablero usa todo el ancho, con un margen mínimo. Si resulta incómodo, una spec posterior añade zoom.                            |
| `app/assets/levels.json` se desincroniza de `levels/levels.json`.                                 | Hay un criterio de igualdad byte a byte. `CLAUDE.md` documenta que hay que ejecutar `pnpm sync-levels` después de `pnpm generate`. |
| El navegador borra el localStorage (modo privado, limpieza del usuario).                          | La app arranca con el progreso vacío sin errores. Se acepta para la v1.                                                            |
| Algunos colores de la paleta son difíciles de distinguir con daltonismo.                          | Se acepta para la v1. La accesibilidad de colores, o los bordes gruesos entre regiones, irían en otra spec.                        |
| Una escritura en `shared_preferences` tras cada toque es lenta.                                   | El JSON ocupa pocos KB. Si se nota, se añade un debounce sin cambiar el formato.                                                   |

## Qué **no** entra en esta spec

- Deshacer, cronómetro, pistas y marcas X automáticas.
- Ajustes, i18n, sonido, temas y modo oscuro.
- Publicar en tiendas y desplegar la Web.
- Sincronizar en la nube.
- Generar niveles en la app y cambiar el generador de SPEC 01.

Cada una de estas cosas, si llega, va en su propia spec.
