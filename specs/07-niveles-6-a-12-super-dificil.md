# SPEC 07 — Niveles de 6×6 a 12×12, nivel «súper difícil» y selector con todos los niveles

> **Estado:** Implementado
> **Depende de:** SPEC 01, SPEC 02, SPEC 04
> **Fecha:** 2026-12-11
> **Objetivo:** Generar de forma incremental, semilla a semilla, todos los tableros válidos de 6×6 a 12×12 que salgan, clasificarlos solo por puntuación en cuatro dificultades (fácil, medio, difícil y súper difícil) y mostrarlos todos, desbloqueados, en el selector de cada dificultad.

## Por qué existe esta spec

SPEC 04 dejó 30 niveles por dificultad, tamaños de 6 a 10 y rangos de tamaño por dificultad. Tres cosas quedan cortas:

1. **Hay pocos niveles.** El generador descarta todo lo que sobra de los 30 (va a `pool.json`, que la app no usa). Se pueden generar muchos más.
2. **El tamaño decide demasiado.** Con `SIZE_RANGES` un 6×6 con puntuación de difícil no entra en «difícil». El usuario quiere que la puntuación sea el único criterio.
3. **No hay un escalón por encima de «difícil»**, y los tamaños 11×11 y 12×12 no existen.

Una medición previa (1500 intentos por tamaño, semilla 1) muestra que 11×11 y 12×12 son viables pero caros:

| Tamaño | Reparados | Resueltos sin adivinar | Tiempo | score p50 | p90 | p98 | máx |
| ------ | --------- | ---------------------- | ------ | --------- | --- | --- | --- |
| 10×10  | 142       | 130                    | 8 s    | 32        | 59  | 77  | 95  |
| 11×11  | 94        | 92                     | 38 s   | 34        | 69  | 90  | 108 |
| 12×12  | 50        | 46                     | 235 s  | 36        | 66  | 83  | 83  |

Un 12×12 cuesta unos 5 s por nivel. Por eso la generación es incremental: cada ejecución con una semilla y un tamaño suma tableros nuevos a los que ya hay, y se puede seguir cuando se quiera.

## Alcance

**Entra:**

- Tamaños de 6×6 a 12×12 en el generador, el verificador, la calibración y la app.
- Una cuarta dificultad, `superHard` («Súper difícil»), con su umbral de puntuación y su color.
- Clasificación **solo por puntuación** (más la exigencia de técnica 3 para difícil y súper difícil). Se eliminan `SIZE_RANGES`, `Fits`, el mínimo por tamaño y el tope de 30.
- Generación incremental: `pnpm generate --seed N --size S [--max-attempts M]` suma a los archivos existentes todos los tableros únicos y resolubles sin adivinar que encuentra, sin cupo.
- Un archivo de niveles por dificultad, en formato compacto (`version: 2`), con id igual a la huella del tablero.
- Desbloqueo libre: todos los niveles disponibles. Se elimina el desbloqueo secuencial.
- Selector de nivel con `GridView.builder`, que muestra todos los niveles de la dificultad ordenados por puntuación.
- 12 colores de región en la paleta (hoy hay 10).
- `calibrate-levels` y `verify-levels` para 6–12 y 4 dificultades.
- Regenerar los niveles iniciales y actualizar `CLAUDE.md` y los tests.

**Fuera de alcance (para specs futuras):**

- Carga perezosa por dificultad en la app (se cargan los cuatro archivos al arrancar, en paralelo).
- Filtrar u ordenar el selector por tamaño, o mostrar `score` o el tamaño en cada ficha.
- Paquetes de niveles, estadísticas, logros y tiempos récord.
- Técnicas nuevas en `LogicSolver`, o cambiar `MakeUnique`, `FindSolutions`, `ValidateBoard` o `CountSolutions` (`ValidateBoard` ya admite N ≥ 6 sin tope).
- Migrar el progreso guardado: regenerar resetea el de los niveles que cambian, por el fingerprint de SPEC 02.
- Un tablero de tamaño mayor que 12.
- Guardar los tableros descartados (los que necesitan adivinar o no se pueden reparar).

## Modelo de datos

### `src/generator/Difficulty.ts`

```ts
type Difficulty = "easy" | "medium" | "hard" | "superHard";

const THRESHOLDS = { medium: 15, hard: 35, superHard: 0 }; // superHard se fija con la calibración
```

- `WEIGHTS` no cambia.
- `Classify(result)`:
  - `score < THRESHOLDS.medium` → `easy`.
  - `score < THRESHOLDS.hard` → `medium`.
  - `score < THRESHOLDS.superHard` → `hard` si `maxTechnique === 3`, si no `medium`.
  - `score ≥ THRESHOLDS.superHard` → `superHard` si `maxTechnique === 3`, si no `medium`.
- Se eliminan `SIZE_RANGES` y `Fits`. `DIFFICULTIES` pasa a `["easy", "medium", "hard", "superHard"]`.
- El valor de `THRESHOLDS.superHard` se fija en el paso de calibración, mirando los percentiles altos de 6×6 a 12×12 (la medición previa apunta a un valor entre 60 y 70, en torno al p90). Se anota en las decisiones.

### Huella (`src/common/Fingerprint.ts`)

```ts
// FNV-1a de 32 bits sobre board.join(",") en UTF-8, 8 dígitos hexadecimales en minúsculas.
function BoardFingerprint(board: number[]): string;
```

- Debe dar el mismo resultado que `boardFingerprint` de `app/lib/logic/fingerprint.dart`.

### Archivos de niveles: `levels/<dificultad>.json`

Cuatro archivos: `easy.json`, `medium.json`, `hard.json` y `superHard.json`.

```jsonc
{
  "version": 2,
  "difficulty": "easy",
  "seeds": [
    { "seed": 1, "size": 6 },
    { "seed": 1, "size": 7 },
  ],
  "levels": [
    {
      "id": "a1b2c3d4",
      "size": 6,
      "board": "0,0,0,…",
      "solution": "2,4,1,…",
      "steps": 12,
      "score": 9,
    },
  ],
}
```

- `id` es `BoardFingerprint(board)`. No cambia nunca, así que sumar niveles no toca el progreso guardado.
- `board` y `solution` son cadenas separadas por comas, para que el archivo sea compacto. Los ids de región llegan a 11, así que no se pueden pegar sin separador.
- Una línea por nivel. El resto del archivo, con sangría de 2 espacios.
- `levels` va ordenado por `score` ascendente, luego `size` ascendente y, para desempatar, `board` lexicográfico. Se reordena entera en cada ejecución.
- `seeds` es el registro de las ejecuciones que han aportado a ese archivo (semilla y tamaño), en orden. Solo informa.
- Un tablero está en un solo archivo: el que le da su puntuación.
- Dos tableros distintos con la misma huella se tratan como duplicado: el segundo se descarta y no se guarda.
- Se eliminan `levels/levels.json`, `levels/pool.json` y `app/assets/levels.json`. Los assets de la app pasan a `app/assets/levels/<dificultad>.json`.

### `Level` y `LevelsFile` en Dart

```dart
enum Difficulty { easy, medium, hard, superHard }

class Level {
  final String id;          // huella del tablero, 8 hex
  final Difficulty difficulty;
  final int index;          // posición en su dificultad (orden por score), solo para mostrar «Nivel n»
  final int size;           // 6..12
  final List<int> board;
  final List<int> solution;
  final int steps;
  final int? score;
}

class LevelsFile {
  static const supportedVersion = 2;
  final Map<Difficulty, List<Level>> levels;
  factory LevelsFile.fromJsons(Map<Difficulty, Object?> jsons); // una por archivo
}
```

- Cada archivo se valida: `version == 2`, `difficulty` igual a la del archivo, `board` y `solution` bien formados para su `size`, ids únicos. Si no, `LevelsFormatException`.
- Se quita `LevelsFile.seed`.
- `index` es solo la posición actual en la lista ordenada. Al sumar niveles puede cambiar el «Nivel n» de uno que ya existe. El progreso no se ve afectado, porque va por `id`.

### Carga

- `LevelsRepository.load()` lee los cuatro assets en paralelo y decodifica cada JSON con `compute`, para no bloquear la interfaz en móvil.
- Se declaran los cuatro assets en `pubspec.yaml`.

### Desbloqueo

- Se elimina `LevelStatus.locked` y `isUnlocked`. El estado de un nivel es `completed`, `inProgress` o `available`.
- `ProgressController.nextLevel(level)` sigue dando el siguiente de la lista ordenada de su dificultad.
- `Sfx.locked` sigue existiendo en el motor de audio, pero ya no se usa en el selector.

### Paleta y dificultad en la UI

- `regionColorsLight` y `regionColorsDark` pasan a 12 colores. Los 10 actuales no cambian. Se añaden dos tonos frutales nuevos, distintos de los demás.
- `difficultyColors[Difficulty.superHard]`: un color nuevo, distinto de rojo fresa (por ejemplo, un morado).
- `difficultyLabels[Difficulty.superHard]`: «Súper difícil».
- La pantalla de inicio muestra cuatro tarjetas de dificultad, con `completados / total`.

### Selector

- `GridView.builder`, 5 columnas, con todos los niveles de la dificultad.
- La animación de entrada escalonada solo se aplica a las primeras 30 fichas, para que no dure en proporción al número de niveles.

### Estructura de archivos

```text
src/
  common/Fingerprint.ts                # nuevo
  generator/Difficulty.ts              # + superHard, - SIZE_RANGES y Fits
  generator/generate.ts                # incremental, --size, sin cupos
  generator/verify.ts                  # 4 archivos, huella, orden
  generator/calibrate.ts               # tamaños 6–12
  generator/sync-levels.ts             # copia 4 archivos
levels/
  easy.json  medium.json  hard.json  superHard.json
  # se eliminan levels.json y pool.json
app/
  assets/levels/<dificultad>.json      # copia versionada
  pubspec.yaml                         # 4 assets en vez de 1
  lib/models/level.dart                # superHard, version 2, fromJsons
  lib/services/levels_repository.dart  # carga en paralelo con compute
  lib/logic/unlock.dart                # sin bloqueo
  lib/theme/palette.dart               # 12 colores y color de superHard
  lib/screens/level_list_screen.dart   # GridView.builder
  lib/screens/home_screen.dart         # cuatro tarjetas
  lib/screens/game_screen.dart         # etiqueta de superHard
  test/                                # niveles, desbloqueo, selector, inicio, paleta
```

- Los comentarios nuevos van en español.

## Plan de implementación

1. **Huella en TypeScript.**
   - Crear `src/common/Fingerprint.ts` con `BoardFingerprint`.
   - Prueba manual: para tres tableros del archivo actual, el valor coincide con el `fp` que calcula la app. Se fija luego en un test de Dart (paso 8).
   - `pnpm build` pasa.
2. **Cuarta dificultad y fin de los rangos de tamaño.**
   - En `Difficulty.ts`: `superHard`, `THRESHOLDS.superHard` provisional (65), nueva `Classify`, fuera `SIZE_RANGES` y `Fits`.
   - Prueba manual en `src/main.ts`: resultados con puntuación 10, 20, 40 y 70 dan `easy`, `medium`, `hard` y `superHard` si usan técnica 3, y `medium` si puntúan 40 o 70 sin ella.
   - Con este paso el proyecto puede dejar de compilar donde se usaban `Fits` y `SIZE_RANGES`; se arregla en los pasos 3 a 5.
3. **Calibración 6–12.**
   - `calibrate-levels` recorre los tamaños 6 a 12. Añade a la salida el reparto por dificultad según los umbrales actuales.
   - Ejecutar con `--samples` bajo para 11 y 12 (por ejemplo 100: el 12×12 tarda minutos).
   - Con la salida se fija `THRESHOLDS.superHard`. Se anotan el valor final y la salida en las decisiones.
4. **Generación incremental.**
   - `pnpm generate --seed N --size S [--max-attempts M]`. `--seed` por defecto 1, `--size` obligatorio (6 a 12), `--max-attempts` por defecto 20000.
   - Lee los archivos que ya existan. Si falta alguno, parte de vacío.
   - Bucle de `M` intentos con el tamaño `S`: generar, reparar con `MakeUnique`, descartar los `null`, los que `LogicSolver` no resuelve, los duplicados y los de huella repetida. El resto entra en el archivo de su dificultad, sin cupo.
   - Reordena cada archivo, añade `{ seed, size }` a `seeds` y escribe los cuatro archivos (los que no tengan niveles quedan con `levels: []`).
   - Muestra: tiempo, intentos, tableros nuevos por dificultad y total por dificultad.
   - Sin tableros nuevos no es un error: sale con 0.
   - Una ejecución con una semilla ya usada para ese tamaño no daña los archivos: sus tableros son duplicados y no se suman.
   - La misma secuencia de ejecuciones sobre archivos vacíos da archivos idénticos byte a byte.
5. **Adaptar `verify-levels` y `sync-levels`.**
   - `verify-levels` revisa los cuatro archivos. Por nivel:
     - formato, `size` entre 6 y 12, `ValidateBoard`, solución única, `solution`, `steps` y `score` iguales a los de `LogicSolver`;
     - `id` igual a `BoardFingerprint(board)`;
     - `Classify` igual a la dificultad del archivo;
     - `version`, `difficulty` y orden de cada archivo;
     - sin duplicados dentro de un archivo ni entre archivos.
   - Se elimina la comprobación de `pool.json`, del mínimo por tamaño y del tope de 30.
   - `sync-levels` copia los cuatro archivos a `app/assets/levels/`.
6. **Niveles iniciales.**
   - Ejecutar `pnpm generate --seed 1 --size S` para S de 6 a 12. Intentos: 20000 de 6 a 10, 5000 en 11 y 3000 en 12.
   - Borrar `levels/levels.json`, `levels/pool.json` y `app/assets/levels.json`.
   - `pnpm sync-levels` y `pnpm verify-levels` pasan.
   - Versionar `levels/*.json` y `app/assets/levels/*.json`.
7. **Modelo y carga en la app.**
   - `Difficulty.superHard`, `LevelsFile.fromJsons`, `LevelsRepository` con cuatro assets y `compute`, `pubspec.yaml`.
   - Adaptar `main.dart`, `ProgressController` y los helpers de los tests al nuevo `LevelsFile`.
   - Tests en `levels_test.dart`: parseo de un archivo `version: 2`; rechazo de `version: 1`; rechazo de un `difficulty` que no coincide, de un `board` de longitud incorrecta y de ids repetidos; `score` opcional como hasta ahora.
   - Test de `boardFingerprint` con tableros cuya huella calcula `BoardFingerprint` de TypeScript.
8. **Desbloqueo libre, selector, inicio y paleta.**
   - Quitar el bloqueo de `unlock.dart` y de las fichas del selector. Pasar el selector a `GridView.builder`, con la entrada escalonada solo en las 30 primeras fichas.
   - Añadir el color y la etiqueta de `superHard`, las cuatro tarjetas del inicio y los 2 colores de región nuevos en cada tema.
   - Tests: ningún nivel aparece bloqueado; el selector de cada dificultad tiene tantas fichas como niveles (se comprueba con un archivo sintético de más de 200 niveles y `scrollUntilVisible`); el inicio muestra cuatro tarjetas con `completados / total`; la paleta tiene 12 colores por tema, todos distintos; el tablero de 12×12 se dibuja sin desbordarse en 360 px de ancho.
   - Revisar los tests existentes que dependían del bloqueo o de 30 niveles (`navigation_test`, `home_test`, `progress_test`, `game_screen_test`).
9. **Plataformas y documentación.**
   - `flutter analyze`, `flutter test`, `flutter build apk` y `flutter build web`.
   - Medir el arranque con los cuatro archivos (en Chrome y en un móvil Android) y anotarlo.
   - Actualizar `CLAUDE.md`: los comandos nuevos de `generate`, `verify-levels`, `calibrate-levels` y `sync-levels`, los cuatro archivos, el formato `version: 2`, la huella como id, la clasificación solo por puntuación y la dificultad `superHard`, el desbloqueo libre y la carga de los assets. Quitar lo de `pool.json` y `SIZE_RANGES`.

## Criterios de aceptación

- [x] `pnpm build` termina sin errores de tipos.
- [x] `BoardFingerprint` (TypeScript) y `boardFingerprint` (Dart) dan la misma huella para los mismos tableros (hay un test de Dart con valores fijados).
- [x] `Classify` da `superHard` solo con puntuación ≥ `THRESHOLDS.superHard` y técnica 3. Sin técnica 3 da `medium`.
- [x] `SIZE_RANGES` y `Fits` ya no existen. Un 6×6 con puntuación de difícil sale en `hard.json`.
- [x] `pnpm generate --seed 1 --size 12` termina con código 0 y suma niveles a los archivos existentes sin tocar los que ya estaban (sus ids y su contenido no cambian).
- [x] Repetir `pnpm generate --seed 1 --size 8` con los mismos intentos no cambia los archivos.
- [x] Una semilla distinta para el mismo tamaño suma tableros nuevos.
- [x] Partiendo de archivos vacíos, ejecutar dos veces la misma secuencia de `generate` da archivos idénticos byte a byte.
- [x] Los cuatro archivos tienen `version: 2`, su `difficulty` y al menos un nivel de cada tamaño de 6 a 12 en conjunto.
- [x] Cada dificultad tiene como mínimo 50 niveles tras los niveles iniciales.
- [x] En cada archivo, `score` no decrece, los ids son huellas y no hay duplicados dentro ni entre archivos.
- [x] Todos los niveles `hard` y `superHard` tienen `maxTechnique === 3` según `LogicSolver`.
- [x] `pnpm verify-levels` sale con código 0 sobre los archivos versionados.
- [x] Si se cambia a mano el `score` de un nivel o se mueve un nivel a otro archivo, `pnpm verify-levels` sale con código 1 y nombra ese nivel.
- [x] `pnpm calibrate-levels` imprime percentiles, técnica 3 y adivinar para los tamaños de 6 a 12, y el reparto por dificultad.
- [x] El valor final de `THRESHOLDS.superHard` y la salida de calibración están anotados en las decisiones.
- [x] `app/assets/levels/*.json` son idénticos a `levels/*.json`.
- [x] `flutter analyze` no da avisos y `flutter test` pasa.
- [x] La app rechaza un archivo con `version: 1` con `LevelsFormatException` (hay un test).
- [x] El inicio muestra cuatro tarjetas: Fácil, Medio, Difícil y Súper difícil, con `completados / total`.
- [x] El selector de cada dificultad lista todos sus niveles, ninguno bloqueado, y se puede abrir cualquiera (hay un widget test).
- [x] Un tablero de 12×12 se dibuja sin desbordarse en 360 px de ancho (hay un widget test).
- [x] El tema claro y el oscuro tienen 12 colores de región distintos.
- [x] `flutter build apk` y `flutter build web` terminan con éxito.
- [ ] En Chrome y en Android, la app arranca y abre el selector con los cuatro archivos en un tiempo aceptable para el usuario (comprobación humana, con la medición anotada).
- [x] `src/common/FindSolutions.ts`, `ValidateBoard.ts`, `CountSolutions.ts`, `src/generator/MakeUnique.ts` y `LogicSolver.ts` no tienen cambios.
- [x] Los comentarios del código nuevo están en español.
- [x] `CLAUDE.md` refleja los comandos, los archivos y la clasificación nuevos, y ya no menciona `pool.json` ni `SIZE_RANGES`.

## Decisiones

- **Sí:** generación incremental por semilla. Decisión del usuario: «una semilla diferente genera tableros diferentes, puedo luego continuar con los que faltan». «Todos» es imposible (hay una cantidad práctica infinita), así que se acumulan los que se encuentran.
- **No:** un cupo fijo por dificultad o un tiempo máximo. El cupo no es «todos», y el tiempo no es reproducible.
- **Sí:** un tamaño por ejecución, con `--size`, sin rotar. Decisión del usuario. El 12×12 cuesta 100 veces más que el 8×8, y así se reparte el esfuerzo a mano.
- **Sí:** clasificar solo por puntuación; se quitan `SIZE_RANGES`, `Fits` y los mínimos por tamaño. Decisión del usuario. La puntuación apenas depende del tamaño (SPEC 04), así que cada dificultad tendrá mezcla de tamaños.
- **Sí:** mantener la exigencia de técnica 3 para difícil y súper difícil. Un tablero mecánico con muchos pasos no es difícil de razonar.
- **Sí:** súper difícil por umbral de puntuación, fijado con calibración medida. Decisión del usuario.
- **No:** exigir un número mínimo de técnicas duras para súper difícil, ni admitir tableros que necesitan adivinar. Mantiene la regla «se resuelve sin adivinar».
- **Sí:** `THRESHOLDS.superHard` = 65, fijado con `pnpm calibrate-levels --samples 100` (semilla 1). Está en torno al p90 de 10×10 a 12×12 (57, 60 y 65) y por encima del p98 de 6×6 y 7×7, así que súper difícil es poco frecuente en tableros pequeños y más común en los grandes (0–11 % según el tamaño). Salida:

```text
Semilla 1, 100 tableros resueltos por tamaño
Pesos {"single":1,"confinement":2,"group2":4,"contradiction":5,"groupN":7}
Umbrales actuales {"medium":15,"hard":35,"superHard":65}

     tamaño        p10        p25        p50        p75        p90        p98  técnica 3   adivinar   intentos  reparados       easy     medium       hard  superHard
        6×6          8         12         19         31         37         45     72.0 %      2.9 %        176        103     32.0 %     49.0 %     19.0 %      0.0 %
        7×7          9         13         21         34         46         62     72.0 %      6.5 %        253        107     26.0 %     51.0 %     22.0 %      1.0 %
        8×8         10         17         26         40         60         64     77.0 %      2.0 %        350        102     20.0 %     49.0 %     29.0 %      2.0 %
        9×9         13         17         30         40         50         58     79.0 %      9.9 %        673        111     12.0 %     52.0 %     36.0 %      0.0 %
      10×10         14         22         31         49         57         69     83.0 %      9.9 %       1100        111     10.0 %     47.0 %     37.0 %      6.0 %
      11×11         15         21         31         45         60         73     83.0 %      9.1 %       2008        110      4.0 %     50.0 %     40.0 %      6.0 %
      12×12         22         27         38         49         65         78     89.0 %     10.7 %       3629        112      1.0 %     45.0 %     43.0 %     11.0 %
```

- **Medición de arranque (paso 9):** los niveles iniciales son 31 432 (fácil 8 918, medio 14 733, difícil 7 215, súper difícil 566), unos 6 MB de JSON en total. Leer y decodificar los cuatro archivos con `JSON.parse` en Node tarda unos 40 ms. `flutter build web` y `flutter build apk` terminan bien (el APK pesa 49,9 MB). El tiempo real de arranque en Chrome y en un móvil Android queda para la comprobación humana.

- **Sí:** descartar sin guardar los tableros que necesitan adivinar o no se pueden reparar. Sin `pool.json`: ya no hay «sobrantes», todo lo válido entra.
- **Sí:** tamaño máximo 12×12. Decisión del usuario.
- **Sí:** id igual a la huella del tablero. Decisión del usuario. Es estable al sumar niveles y no necesita contador. Con 32 bits hay colisión probable solo a decenas de miles de niveles; si ocurre se descarta el segundo tablero.
- **No:** ids por contador ni renumerar. Renumerar rompe el progreso en cada ejecución.
- **Sí:** un archivo por dificultad, `version: 2`, con `board` y `solution` como cadenas. Decisión del usuario sobre los archivos. Mantiene cada archivo en un tamaño manejable y el JSON compacto.
- **No:** una carga perezosa por dificultad. El inicio necesita el total y los completados de las cuatro, y el progreso guardado se valida contra todos los niveles. Se cargan los cuatro en paralelo y se deja la carga perezosa para otra spec si el arranque resulta lento.
- **Sí:** `compute` para decodificar el JSON, así no se bloquea la interfaz de móvil.
- **Sí:** desbloqueo libre y selector con `GridView.builder`. Decisión del usuario. Con miles de niveles, el desbloqueo secuencial es inviable.
- **Sí:** el «Nivel n» es la posición actual por puntuación y puede cambiar al sumar niveles. El progreso va por `id`, así que no se pierde nada.
- **Sí:** 12 colores de región. Con N = 11 y 12 hay regiones con id 10 y 11 que hoy no tienen color.
- **Sí:** regenerar desde cero y resetear el progreso de los niveles que cambian. La app es local y no está publicada.
- **No:** `version: 1` con clave nueva. El formato de los niveles cambia (cadenas, un archivo por dificultad, ids), así que se sube la versión.

## Riesgos

| Riesgo                                                                                                      | Mitigación                                                                                                                                       |
| ----------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| El 12×12 es muy lento (unos 5 s por nivel) y `verify-levels` también tarda con decenas de miles de niveles. | Cada ejecución es por tamaño y con `--max-attempts`. Los niveles iniciales de 11 y 12 son pocos a propósito. `verify-levels` se acepta lento.    |
| Cuatro archivos de varios MB retrasan el arranque de la app, sobre todo en Web.                             | Carga en paralelo y `compute`. Se mide en el paso 9. Si es lento, otra spec añade carga perezosa o un índice.                                    |
| El selector con miles de fichas se atasca.                                                                  | `GridView.builder` solo construye las visibles. La animación de entrada se limita a 30 fichas.                                                   |
| Un tablero 12×12 no cabe en 360 px y las celdas quedan demasiado pequeñas para tocar.                       | Celdas de unos 28 px, que cabe. El test del paso 8 comprueba que no desborda. Si se ve incómodo, otra spec añade zoom.                           |
| Colisión de huella de 32 bits entre dos tableros distintos.                                                 | El generador descarta el segundo como duplicado, y `verify-levels` comprueba ids únicos.                                                         |
| Cambiar `THRESHOLDS` después deja niveles en el archivo equivocado.                                         | `verify-levels` lo detecta (`Classify` igual a la dificultad del archivo). Habría que regenerar o mover los niveles; esta spec no lo automatiza. |
| El `UNIQUE` del 12×12 es raro (≈ 3 %) y la dificultad súper difícil queda con pocos niveles de ese tamaño.  | Aceptado: cada dificultad mezcla tamaños, y se puede seguir generando 11 y 12 con otras semillas.                                                |

## Qué **no** entra en esta spec

- Carga perezosa por dificultad, filtros u orden por tamaño en el selector.
- Mostrar `score` o el tamaño en las fichas.
- Paquetes de niveles, estadísticas, logros y récords de tiempo.
- Técnicas nuevas en `LogicSolver` o cambios en `MakeUnique`.
- Tableros de tamaño mayor que 12.
- Migrar el progreso guardado.
- Zoom del tablero.

Cada una de estas cosas, si llega, va en su propia spec.
