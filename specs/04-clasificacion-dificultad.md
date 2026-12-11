# SPEC 04 — Clasificación de dificultad por puntuación y tableros grandes

> **Estado:** Implementado
> **Depende de:** SPEC 01, SPEC 02
> **Fecha:** 2026-12-11
> **Objetivo:** Clasificar los niveles con una puntuación ponderada de las técnicas que necesitan y con rangos de tamaño por dificultad, gracias a un generador que logra tableros únicos de hasta 10×10, y guardar los tableros sobrantes en `levels/pool.json`.

## Por qué existe esta spec

Los niveles «difíciles» de SPEC 01 apenas llegan a medio. Una medición con 3000 tableros por tamaño (semilla 7) muestra dos causas:

| Tamaño     | Con solución única | t1  | t2  | t3  |
| ---------- | ------------------ | --- | --- | --- |
| 6×6        | 101                | 16  | 31  | 54  |
| 7×7        | 14                 | 1   | 2   | 11  |
| 8×8        | 1                  | 0   | 0   | 1   |
| 9×9, 10×10 | 0                  | —   | —   | —   |

1. **Casi todo es 6×6.** El crecimiento aleatorio de regiones casi nunca da solución única desde 8×8. El archivo actual tiene 24 niveles de 6×6 en «difícil» y ningún 10×10.
2. **La técnica 3 es demasiado barata.** Más de la mitad de los 6×6 únicos llegan a la técnica 3, y basta con usarla una sola vez para entrar en «difícil». La clasificación mira la técnica máxima, no cuánto razonamiento duro hace falta.

Esta spec ataca las dos causas. Un paso de reparación hace únicos los tableros grandes. Una puntuación ponderada, junto con rangos de tamaño por dificultad, decide la clasificación.

## Alcance

**Entra:**

- `LogicSolver` cuenta cuántas veces aplica cada técnica, con `group` dividido en k = 2 y k ≥ 3. Su forma de resolver no cambia.
- Un módulo `src/generator/Difficulty.ts` con los pesos, los umbrales, los rangos de tamaño y la función que clasifica un resultado.
- `FindAlternative(board, solution)`: busca una solución distinta de la dada.
- `MakeUnique(board, solution, rng)`: repara un tablero cambiando celdas de región hasta que tenga solución única.
- El script `pnpm calibrate-levels [--seed N] [--samples M]`, que imprime el histograma de puntuaciones por tamaño para fijar los umbrales.
- `pnpm generate` reescrito: puntuación, rangos de tamaño, al menos 10 niveles por tamaño en cada dificultad, orden por `score` y escritura de `levels/pool.json`.
- El campo `score` en cada nivel de `levels/levels.json`, que sigue en `version: 1`.
- `levels/pool.json`: los tableros válidos que no entran en `levels.json`, versionado en el repo.
- `pnpm verify-levels` adaptado a los nuevos criterios, y que comprueba también `levels/pool.json` si existe.
- `Level` en Dart (`app/lib/models/level.dart`) lee `score` como campo opcional, sin mostrarlo. Se añade un test en `app/test/levels_test.dart`.
- Regenerar `levels/levels.json` con la semilla por defecto y sincronizar `app/assets/levels.json`.
- Actualizar `CLAUDE.md`: comandos, `pool.json` y la nueva clasificación.

**Fuera de alcance (para specs futuras):**

- Los paquetes de niveles en la app (el «paquete de inicio» son los 30 por dificultad de `levels.json`). `pool.json` es la materia prima para paquetes futuros, pero no se copia a la app ni se juega.
- Mostrar `score` o cualquier indicador de dificultad en la UI.
- Técnicas de deducción nuevas en `LogicSolver` (por ejemplo, contradicción encadenada).
- Migrar el progreso guardado. Regenerar los niveles resetea el progreso de los niveles que cambian, por el fingerprint de SPEC 02.
- Cambiar `FindSolutions`, `ValidateBoard` o `CountSolutions`.
- Un test runner para el código TypeScript.

## Modelo de datos

### Resultado de `LogicSolver`

```ts
type TechniqueName =
  | "single"
  | "confinement"
  | "group2"
  | "groupN"
  | "contradiction";

interface LogicResult {
  solved: boolean;
  maxTechnique: Technique; // sin cambios: 1, 2 o 3
  steps: number; // sin cambios
  uses: Record<TechniqueName, number>; // nuevo: aplicaciones de cada técnica
  solution: number[];
}
```

- `group2` cuenta las aplicaciones de `group` con k = 2. `groupN` cuenta las de k ≥ 3.
- La suma de `uses` es igual a `steps`.

### `src/generator/Difficulty.ts`

```ts
type Difficulty = "easy" | "medium" | "hard";

const WEIGHTS: Record<TechniqueName, number> = {
  single: 1,
  confinement: 2,
  group2: 4,
  contradiction: 5,
  groupN: 7,
};

const THRESHOLDS = { medium: 0, hard: 0 }; // valores fijados en el paso de calibración

const SIZE_RANGES: Record<Difficulty, [number, number]> = {
  easy: [6, 7],
  medium: [8, 9],
  hard: [9, 10],
};
```

- `score` = Σ `uses[t] × WEIGHTS[t]`.
- Clasificación por puntuación:
  - `score < THRESHOLDS.medium` → `easy`.
  - `score < THRESHOLDS.hard` → `medium`.
  - `score ≥ THRESHOLDS.hard` y `maxTechnique === 3` → `hard`.
  - `score ≥ THRESHOLDS.hard` sin técnica 3 → `medium`.
- Un tablero **encaja** si su tamaño está dentro de `SIZE_RANGES` de la dificultad que le da su puntuación. Por ejemplo, un 6×6 con puntuación de difícil no encaja. El 9×9 encaja en medio y en difícil, según su puntuación.
- Los pesos de arriba son los iniciales. El paso de calibración puede ajustarlos, y los valores finales de `WEIGHTS` y `THRESHOLDS` se anotan en la sección de decisiones de esta spec.

### `levels/levels.json`

Sigue en `version: 1`. Cada nivel gana el campo `score`:

```ts
interface Level {
  id: string;
  size: number; // dentro de SIZE_RANGES de su dificultad
  board: number[];
  solution: number[];
  steps: number;
  score: number; // nuevo
}
```

- Orden dentro de cada dificultad: `score` ascendente, luego `size` ascendente y, para desempatar, `board.join(",")` lexicográfico.
- Cada dificultad tiene 30 niveles y al menos 10 de cada uno de sus dos tamaños (como mucho 20 de cada uno).
- La misma semilla produce el mismo archivo byte a byte.

### `levels/pool.json`

```ts
interface PoolBoard {
  size: number;
  board: number[];
  solution: number[];
  steps: number;
  score: number;
  difficulty: Difficulty; // la que le da su puntuación, aunque su tamaño no encaje
}

interface PoolFile {
  version: 1;
  seed: number; // la misma que levels.json
  boards: PoolBoard[];
}
```

- Entran los tableros con solución única que `LogicSolver` resuelve y que no entran en `levels.json`. Pueden ser **desencajados** (su tamaño no encaja con su puntuación) o **sobrantes** (su dificultad o su cupo de tamaño ya están llenos).
- No tiene tope.
- Sin `id`. Orden: `difficulty` (easy, medium, hard), luego `score`, `size` y `board.join(",")`.
- Ningún tablero aparece dos veces, ni dentro de `pool.json` ni entre `pool.json` y `levels.json`.
- Los tableros que necesitan adivinar o que no se pudieron reparar no se guardan en ningún sitio.

### `Level` en Dart

- Nuevo campo `final int? score;`. Si falta en el JSON queda `null`. Si está y no es un entero, se lanza `LevelsFormatException`.

### Archivos nuevos

- `src/generator/Difficulty.ts`
- `src/generator/FindAlternative.ts`
- `src/generator/MakeUnique.ts`
- `src/generator/calibrate.ts`: punto de entrada de `pnpm calibrate-levels`.
- `levels/pool.json`

## Plan de implementación

1. **Contar técnicas en `LogicSolver`.**
   - Añadir `uses` a `LogicResult`. `group` informa del k que aplicó para separar `group2` y `groupN`.
   - La forma de resolver, `maxTechnique` y `steps` no cambian.
   - Prueba manual: `pnpm verify-levels` sigue pasando sobre el archivo actual, y la suma de `uses` es igual a `steps` en varios tableros.
2. **`Difficulty.ts`.**
   - Crear `WEIGHTS`, `THRESHOLDS` provisionales (`medium: 10`, `hard: 20`), `SIZE_RANGES`, `Score(result)`, `Classify(result)` y `Fits(difficulty, size)`.
   - Prueba manual en `src/main.ts`: un resultado sin técnica 3 y con puntuación alta da `medium`.
   - `pnpm build` pasa.
3. **`FindAlternative(board, solution)`.**
   - Backtracking como el de `CountSolutions`. Devuelve la primera solución (columna por fila) distinta de `solution`, o `null` si no hay ninguna.
   - Prueba manual: en un tablero con solución única devuelve `null`. En uno con varias devuelve una solución válida distinta de la dada.
4. **`MakeUnique(board, solution, rng)`.**
   - Repite hasta 200 veces:
     - Pide a `FindAlternative` una solución distinta de `solution`.
     - Si no hay ninguna, el tablero ya es único y lo devuelve.
     - Elige al azar una ficha de la alternativa que no sea ficha de `solution`.
     - Pasa esa celda a la región de una vecina 4-conexa distinta, siempre que su región original siga siendo conexa.
   - Las celdas de las fichas de `solution` nunca cambian de región. Así `solution` sigue siendo válida, y la alternativa queda eliminada: tendría dos fichas en una región y ninguna en otra.
   - Si ninguna ficha de la alternativa admite el cambio, o se agotan las iteraciones, devuelve `null`.
   - `GenerateBoard` gana una variante que devuelve también la colocación de fichas que usó como semillas, y esa colocación es la `solution` de `MakeUnique`.
   - Prueba manual: de 100 tableros de 10×10, la mayoría acaban únicos, y todos los que devuelve pasan `ValidateBoard` y `CountSolutions(board, 2) === 1`.
5. **Script `calibrate-levels`.**
   - Crear `src/generator/calibrate.ts` y el script `"calibrate-levels": "tsx src/generator/calibrate.ts"`.
   - Opciones: `--seed` (por defecto 1) y `--samples` (por defecto 500 tableros resueltos por tamaño).
   - Para cada tamaño de 6 a 10: genera, repara y resuelve, y luego imprime los percentiles 10/25/50/75/90 de `score`, el porcentaje con técnica 3 y el porcentaje que necesita adivinar.
   - Con esa salida se fijan los valores finales de `THRESHOLDS` (y de `WEIGHTS` si hace falta), de modo que haya suficientes 6–7 por debajo de `medium`, 8–9 entre los dos umbrales y 9–10 por encima de `hard`.
   - Los valores finales y la salida que los justifica se anotan en la sección de decisiones de esta spec.
6. **Reescribir `generate`.**
   - Bucle de intentos, con el tamaño rotando de 6 a 10:
     - Generar y reparar con `MakeUnique`. Si devuelve `null`, se descarta.
     - Descartar los duplicados y los que `LogicSolver` no resuelve.
     - Calcular la puntuación y la dificultad.
     - Si el tablero encaja, su dificultad tiene menos de 30 y su tamaño menos de 20 en esa dificultad, entra en `levels`.
     - Si no, va al pool.
   - Se elimina la reserva flexible de SPEC 01. Si al agotar `--max-attempts` falta alguna dificultad por llenar, no se escribe ningún archivo y sale con código 1.
   - Al terminar, ordena, asigna los `id` y escribe `levels/levels.json` y `levels/pool.json`.
   - Muestra en consola el recuento por dificultad y tamaño, y el tamaño del pool.
   - `--max-attempts` mantiene 200000 por defecto, salvo que la calibración demuestre que no basta. En ese caso se sube y se anota en las decisiones.
7. **Adaptar `verify-levels`.**
   - Para `levels.json`:
     - Se quita la comprobación de `maxTechnique` por dificultad y la de `steps` no decreciente.
     - Se añade que `score` coincide con `Score(LogicSolver(board))` y que `Classify` da la dificultad del nivel.
     - Se añade que el tamaño está en `SIZE_RANGES`, que hay al menos 10 niveles de cada tamaño de la dificultad y que `score` no decrece.
     - Se mantienen las comprobaciones de SPEC 01: tablero válido, solución única, solución igual a `FindSolutions`, `steps`, ids y duplicados.
   - Si existe `levels/pool.json`, comprueba su `version` y su `seed`, y para cada tablero:
     - que el tablero es válido y tiene solución única;
     - que `solution`, `steps`, `score` y `difficulty` coinciden con `LogicSolver` y `Classify`;
     - el orden;
     - que no hay duplicados dentro del pool ni con `levels.json`.
8. **`score` en la app.**
   - `Level` gana `int? score`, y `_parseLevel` lo lee como opcional y rechaza un valor que no sea entero.
   - Tests en `app/test/levels_test.dart`: un nivel con `score` lo conserva, uno sin `score` da `null` y uno con `score: "x"` lanza `LevelsFormatException`.
   - `flutter test` y `flutter analyze` pasan.
9. **Generar, sincronizar y documentar.**
   - Ejecutar `pnpm generate` con la semilla por defecto, luego `pnpm sync-levels` y `pnpm verify-levels`.
   - Versionar `levels/levels.json`, `levels/pool.json` y `app/assets/levels.json`.
   - Actualizar `CLAUDE.md`:
     - `pnpm calibrate-levels`;
     - lo que hacen ahora `generate` y `verify-levels`;
     - `pool.json`;
     - la clasificación por puntuación y la reparación de tableros.

## Criterios de aceptación

- [x] `pnpm build` termina sin errores de tipos.
- [x] `pnpm generate` termina con código 0 en menos de 30 minutos en la máquina de desarrollo y escribe `levels/levels.json` y `levels/pool.json`.
- [x] Ejecutar `pnpm generate --seed 1` dos veces produce los dos archivos idénticos byte a byte.
- [x] `levels/levels.json` tiene `version: 1`, `seed: 1` y 30 niveles en cada dificultad, todos con un `score` entero.
- [x] Todos los niveles `easy` son de 6×6 o 7×7, todos los `medium` de 8×8 o 9×9 y todos los `hard` de 9×9 o 10×10.
- [x] Cada dificultad tiene al menos 10 niveles de cada uno de sus dos tamaños.
- [x] Todos los niveles `hard` tienen `maxTechnique === 3` según `LogicSolver`.
- [x] Dentro de cada dificultad, `score` no decrece.
- [x] Todos los `score` de `easy` son menores que `THRESHOLDS.medium` y todos los de `hard` son mayores o iguales que `THRESHOLDS.hard`.
- [x] `levels/pool.json` tiene `version: 1`, la misma `seed` y al menos un tablero, y ninguno de sus tableros está en `levels.json`.
- [x] `pnpm verify-levels` sale con código 0 sobre los archivos versionados.
- [x] Si se cambia a mano el `score` de un nivel de `levels.json`, `pnpm verify-levels` sale con código 1 y nombra ese nivel.
- [x] Si se cambia a mano el `difficulty` de un tablero de `pool.json`, `pnpm verify-levels` sale con código 1 y lo señala.
- [x] `pnpm calibrate-levels` imprime, para cada tamaño de 6 a 10, los percentiles de `score`, el porcentaje con técnica 3 y el porcentaje que necesita adivinar.
- [x] Los valores finales de `WEIGHTS` y `THRESHOLDS` están anotados en la sección de decisiones de esta spec.
- [x] `app/assets/levels.json` es idéntico a `levels/levels.json`.
- [x] `flutter test` pasa, incluidos los tres casos nuevos de `score` en `levels_test.dart`.
- [x] `flutter analyze` no da avisos.
- [x] `src/common/FindSolutions.ts`, `src/common/ValidateBoard.ts` y `src/common/CountSolutions.ts` no tienen cambios.
- [x] Los comentarios del código nuevo están en español.
- [x] `CLAUDE.md` documenta `pnpm calibrate-levels`, `levels/pool.json` y la clasificación por puntuación.

## Decisiones

- **Sí:** atacar las dos causas en la misma spec: la puntuación y los tableros grandes. Con solo una de las dos, «difícil» seguiría siendo 6×6 o seguiría siendo barato.
- **Sí:** puntuación ponderada por aplicación de técnica. Mide cuánto razonamiento duro hace falta, no solo si aparece una vez.
- **No:** subdividir solo los niveles de técnica (bajar `group` k = 2 a medio). Sigue sin medir la cantidad.
- **No:** reparto por cuantiles. «Difícil» sería relativo a lo que saliera en cada ejecución.
- **Sí:** separar `group` en k = 2 y k ≥ 3 con pesos distintos. k ≥ 3 es mucho más difícil de ver para una persona.
- **Sí:** «difícil» exige al menos una técnica 3, además del umbral. Así un tablero grande pero mecánico no sube a difícil por acumular pasos.
- **Sí:** rangos de tamaño por dificultad: fácil 6–7, medio 8–9 y difícil 9–10. El 9×9 se reparte entre medio y difícil según su puntuación. Decisión del usuario.
- **No:** tamaños libres de 6 a 10 en todas las dificultades. Es lo que dejó «difícil» lleno de 6×6.
- **Sí:** mínimo de 10 niveles por tamaño en cada dificultad. Si no se llega, el generador falla con código 1. Evita que una dificultad acabe con un solo tamaño.
- **No:** la reserva flexible de SPEC 01. Contradice el mínimo por tamaño.
- **Sí:** reparar los tableros con `MakeUnique` (mover celdas no-ficha de región para eliminar soluciones alternativas) en lugar de generar a ciegas. Sin reparar, 9×9 y 10×10 no aparecen nunca (0 de 3000).
- **Sí:** funciones nuevas `FindAlternative` y `MakeUnique`. `FindSolutions` y `CountSolutions` no se tocan, como en SPEC 01.
- **Sí:** pesos iniciales (`single` 1, `confinement` 2, `group2` 4, `contradiction` 5, `groupN` 7) y umbrales fijados con un paso de calibración medido, no a ojo.
- **Sí:** `calibrate-levels` como script permanente. Sirve para reajustar si cambian las técnicas o el generador.
- **Sí:** guardar los tableros desencajados y sobrantes en `levels/pool.json`, sin tope. Es trabajo caro y sirve para futuros paquetes de niveles. Decisión del usuario.
- **No:** copiar `pool.json` a la app ni mostrarlo. Los paquetes van en otra spec.
- **Sí:** `verify-levels` también verifica `pool.json` si existe, para que esté listo para usarse.
- **Sí:** el campo `score` en `levels.json`, manteniendo `version: 1`. Es un campo añadido que la app trata como opcional, así que no rompe nada.
- **No:** `version: 2`. Obligaría a cambiar el parser sin necesidad.
- **Sí:** la app solo parsea `score` y no lo muestra. Mostrar dificultad en la UI es otra spec.
- **Sí:** orden por `score` ascendente dentro de cada dificultad. La curva sube de forma continua.
- **Sí:** se acepta que regenerar resetee el progreso de los niveles que cambian. Es el comportamiento del fingerprint de SPEC 02, y no se migra nada.
- **Sí:** límite de 30 minutos para `pnpm generate`. Se ejecuta pocas veces y la reparación de 9×9 y 10×10 es cara.
- **Sí (paso 5):** `WEIGHTS` se queda con los pesos iniciales (`single` 1, `confinement` 2, `group2` 4, `contradiction` 5, `groupN` 7) y `THRESHOLDS` queda en `medium: 15` y `hard: 35`. `--max-attempts` sigue en 200000. Salida de `pnpm calibrate-levels` (semilla 1, 500 tableros resueltos por tamaño) que lo justifica:

  ```
       tamaño        p10        p25        p50        p75        p90  técnica 3   adivinar   intentos  reparados
          6×6          8         11         19         31         43     70.4 %      2.0 %        835        510
          7×7          9         13         22         33         45     70.6 %      4.6 %       1195        524
          8×8         10         16         26         37         50     77.8 %      4.9 %       1940        526
          9×9         13         19         29         42         55     78.0 %      8.8 %       3084        548
        10×10         16         21         30         42         56     82.2 %      6.0 %       5314        532
  ```

  - La puntuación apenas depende del tamaño, así que los umbrales no separan tamaños: los rangos de `SIZE_RANGES` lo hacen. Los umbrales separan franjas de razonamiento.
  - `medium: 15` deja por debajo entre el 25 % y el 50 % de los 6×6 y 7×7: sobran fáciles.
  - `hard: 35` queda cerca del p75 de 9×9 y 10×10. «Difícil» es el cuarto más exigente, y el 9×9 se reparte entre medio (de 15 a 34) y difícil (35 o más).
  - Con 200000 intentos (40000 por tamaño) y unos 500 resueltos cada 5300 intentos de 10×10, hay cientos de candidatos por cada hueco. No hace falta subir `--max-attempts`.
  - Observación: `MakeUnique` repara solo en torno al 10 % de los 10×10 (en lugar de «la mayoría» que esperaba la prueba manual del paso 4). Unas veces ninguna ficha de la alternativa admite el cambio, y otras se agotan las 200 iteraciones. Basta para llenar las dificultades, así que se mantiene el algoritmo de la spec.

## Riesgos

| Riesgo                                                                                                                | Mitigación                                                                                                                                                                      |
| --------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Muchos 10×10 reparados necesitan adivinar y se descartan, así que «difícil» no se llena.                              | `calibrate-levels` mide el porcentaje que necesita adivinar antes de generar. `--max-attempts` es configurable. Si no basta, una spec posterior añade técnicas a `LogicSolver`. |
| La reparación produce regiones con formas raras (largas, de una celda de ancho).                                      | Se acepta en esta spec. `ValidateBoard` garantiza que siguen siendo conexas. La forma de las regiones puede ir en otra spec.                                                    |
| `FindAlternative` es lento en 10×10 con muchas soluciones.                                                            | Se detiene en la primera solución distinta. `MakeUnique` tiene un tope de 200 iteraciones y descarta el tablero al alcanzarlo.                                                  |
| Los umbrales hacen que los 9×9 se vayan casi todos a una sola dificultad, y el mínimo de 10 por tamaño no se alcanza. | La calibración mira los percentiles del 9×9 en concreto, y los umbrales se ajustan para que caigan en los dos lados.                                                            |
| `pool.json` crece mucho y abulta el repo.                                                                             | Se acepta. Su tamaño lo limita `--max-attempts`, y si molesta se añade un tope en otra spec.                                                                                    |
| Regenerar resetea casi todo el progreso guardado de los jugadores.                                                    | La app es local y no está publicada todavía. Se acepta.                                                                                                                         |

## Qué **no** entra en esta spec

- Paquetes de niveles en la app y cualquier uso de `pool.json` fuera del generador y de `verify-levels`.
- Mostrar `score` o un indicador de dificultad en la UI.
- Técnicas nuevas en `LogicSolver`.
- Controlar la forma de las regiones más allá de la reparación.
- Migrar el progreso guardado.
- Cambios en `FindSolutions`, `ValidateBoard` o `CountSolutions`.

Cada una de estas cosas, si llega, va en su propia spec.
