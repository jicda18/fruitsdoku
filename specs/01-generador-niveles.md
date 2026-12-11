# SPEC 01 — Generador de niveles clasificados por deducción

> **Estado:** Implementado
> **Depende de:** ninguna
> **Fecha:** 2026-12-10
> **Objetivo:** Un script TypeScript que genera, con una semilla fija, 30 niveles con solución única por dificultad (fácil, medio y difícil), clasificados por la técnica de deducción más avanzada que necesitan, y los exporta a `levels/levels.json`.

## Por qué existe esta spec

El proyecto final es un juego Flutter 100 % local de colocación por regiones: una ficha por fila, columna y región, sin que dos fichas se toquen en diagonal. Las fichas son aguacates. Es un juego original del género, con nombre, arte y niveles propios. No reproduce el nombre, los gráficos ni los niveles de ningún juego existente.

El trabajo se divide en dos specs:

- **SPEC 01 (esta):** el generador de niveles en TypeScript, que reutiliza el solver que ya existe.
- **SPEC 02 (futura):** la app Flutter en `app/`, que consume `levels/levels.json` como asset.

La dificultad no depende del tamaño del tablero. Depende de qué razonamiento hace falta para resolverlo sin adivinar. Para medirlo hace falta un solver «humano» (`LogicSolver`) distinto del `FindSolutions` por backtracking.

## Alcance

**Entra:**

- `CountSolutions(board, limit)`: cuenta soluciones y se detiene al llegar a `limit`.
- Un PRNG con semilla, para que la generación sea reproducible.
- `GenerateBoard(size, rng)`: genera un tablero aleatorio N×N bien formado.
- `LogicSolver(board)`: resuelve aplicando técnicas lógicas por niveles y devuelve la técnica máxima usada y el número de pasos.
- El script `pnpm generate [--seed N] [--max-attempts M]`, que escribe `levels/levels.json`.
- El script `pnpm verify-levels`, que comprueba el JSON generado.
- El archivo `levels/levels.json` generado con la semilla por defecto, versionado en el repo.
- Añadir `"node"` a `types` en `tsconfig.json`, porque los scripts usan `fs` y `process`.
- Actualizar la sección de comandos de `CLAUDE.md` con los dos scripts nuevos.

**Fuera de alcance (para specs futuras):**

- La app Flutter, su UI, su persistencia de progreso y sus plataformas (Android, iOS, Web): SPEC 02.
- Generar niveles en runtime dentro de la app.
- Pistas para el jugador. El JSON incluye la solución, pero mostrar pistas es cosa de la app.
- Un test runner. La verificación se hace con `pnpm verify-levels` y con pruebas manuales en `src/main.ts`.
- Modificar `FindSolutions` o `ValidateBoard`.

## Modelo de datos

### Formato de `levels/levels.json`

```ts
type Difficulty = "easy" | "medium" | "hard";

interface Level {
  id: string; // "easy-01" … "hard-30"
  size: number; // 6..10
  board: number[]; // plano, fila mayor, ids de región 0..size-1 (igual que FindSolutions)
  solution: number[]; // columna de la ficha por fila (formato no plano de FindSolutions)
  steps: number; // pasos que necesitó LogicSolver
}

interface LevelsFile {
  version: 1;
  seed: number;
  levels: Record<Difficulty, Level[]>; // 30 por dificultad, ordenados por steps ascendente
}
```

- El JSON no incluye fecha ni nada que varíe entre ejecuciones: la misma semilla produce el mismo archivo byte a byte.
- Se escribe con `JSON.stringify(data, null, 2)` y termina con un salto de línea.
- El orden dentro de cada dificultad es `steps` ascendente, luego `size` ascendente y, para desempatar, `board.join(",")` en orden lexicográfico.
- Los `id` se asignan después de ordenar: `easy-01` es el primero de fácil.

### Técnicas de `LogicSolver`

El estado es una rejilla de celdas `candidate | token | blocked`. Colocar una ficha bloquea automáticamente su fila, su columna, su región y sus 8 vecinas. Ese bloqueo no cuenta como paso propio.

| Nivel | Técnica         | Regla                                                                                                                                                                                                                                                                      | Dificultad |
| ----- | --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- |
| 1     | `single`        | Una fila, columna o región tiene un solo candidato: se coloca ahí la ficha.                                                                                                                                                                                                | fácil      |
| 2     | `confinement`   | Todos los candidatos de una región están en una sola fila o columna: se eliminan los demás candidatos de esa fila o columna. También a la inversa: si todos los candidatos de una fila o columna están en una sola región, se eliminan los demás candidatos de esa región. | medio      |
| 3     | `group`         | Hay k regiones (2 ≤ k < N) cuyos candidatos caben en exactamente k filas o k columnas: se eliminan los demás candidatos de esas filas o columnas. También a la inversa, con k filas o columnas cuyos candidatos caben en k regiones.                                       | difícil    |
| 3     | `contradiction` | Si colocar una ficha en un candidato dejaría sin candidatos alguna fila, columna o región (efecto inmediato, sin encadenar), ese candidato se elimina.                                                                                                                     | difícil    |

```ts
type Technique = 1 | 2 | 3;

interface LogicResult {
  solved: boolean; // false: hace falta adivinar, el tablero se descarta
  maxTechnique: Technique;
  steps: number; // aplicaciones de técnicas que colocaron una ficha o eliminaron algún candidato
  solution: number[]; // solo si solved; columna por fila
}
```

- En cada paso se aplica siempre la técnica de menor nivel que produzca algún cambio.
- Dificultad: `maxTechnique` 1 es `easy`, 2 es `medium` y 3 es `hard`.

### Archivos nuevos

- `src/common/CountSolutions.ts`
- `src/common/Random.ts`: PRNG mulberry32 con semilla y helpers `int(min, max)` y `shuffle(array)`.
- `src/generator/GenerateBoard.ts`
- `src/generator/LogicSolver.ts`
- `src/generator/generate.ts`: punto de entrada de `pnpm generate`.
- `src/generator/verify.ts`: punto de entrada de `pnpm verify-levels`.
- `levels/levels.json`

## Plan de implementación

1. **Tipos de Node y PRNG.** Cambiar `"types": []` por `"types": ["node"]` en `tsconfig.json`. Crear `src/common/Random.ts` (mulberry32). Prueba manual en `src/main.ts`: la misma semilla da la misma secuencia. `pnpm build` pasa.
2. **`CountSolutions(board, limit)`.** Es el mismo backtracking que `FindSolutions`, pero solo cuenta y corta al llegar a `limit`. Prueba manual: un tablero con una solución da 1, y uno con varias da `limit`.
3. **`GenerateBoard(size, rng)`.**
   - Coloca N fichas válidas (una por fila y columna, sin tocarse en diagonal) con columnas en orden aleatorio.
   - Usa cada ficha como semilla de una región y hace crecer las regiones por inundación aleatoria 4-conexa hasta cubrir todas las celdas.
   - Prueba manual: `ValidateBoard` devuelve `true` sobre 100 tableros generados.
4. **`LogicSolver`, técnica 1.** Implementa el estado de candidatos, el bloqueo al colocar y `single`. Devuelve `solved: false` si se atasca. Prueba manual: un tablero fácil hecho a mano se resuelve con `maxTechnique: 1`.
5. **`LogicSolver`, técnica 2.** Añade `confinement` en sus dos direcciones. Prueba manual: un tablero que se atascaba en el paso 4 ahora se resuelve, o sigue sin resolverse sin errores.
6. **`LogicSolver`, técnica 3.** Añade `group` (subconjuntos de regiones, filas y columnas; con N ≤ 10 son como mucho 2¹⁰ subconjuntos) y `contradiction`. Prueba manual sobre tableros generados: cuando `solved` es `true`, la solución coincide con la única de `FindSolutions`.
7. **Script `generate`.**
   - Crear `src/generator/generate.ts` y el script `"generate": "tsx src/generator/generate.ts"` en `package.json`.
   - Opciones: `--seed` (por defecto 1) y `--max-attempts` (por defecto 200000).
   - Bucle:
     - Rotar el tamaño 6→10 y generar un tablero.
     - Descartar el tablero si `CountSolutions(board, 2) !== 1`, si `LogicSolver` no lo resuelve o si es un duplicado.
     - Si no, meterlo en su dificultad.
   - **Reserva de tamaños:** en cada dificultad, un tablero solo entra si `count < 30 - tamañosQueFaltan` o si su tamaño todavía no está. Así queda hueco para al menos 1 nivel de cada tamaño 6–10.
   - Al terminar, ordena, asigna los `id` y escribe `levels/levels.json`. Muestra en consola el recuento por dificultad y por tamaño.
   - Si no hay 30 niveles en todas las dificultades al agotar los intentos: no escribe el archivo y sale con código 1.
   - Si una dificultad llena sus 30 sin algún tamaño: escribe igualmente el archivo y muestra un aviso con los tamaños que faltan.
8. **Script `verify-levels`.** Crear `src/generator/verify.ts` y el script `"verify-levels": "tsx src/generator/verify.ts"`. Lee `levels/levels.json` y comprueba cada criterio de verificación del JSON (sección siguiente). Lista los fallos y sale con 1 si hay alguno, o con 0 si todo es correcto.
9. **Generar y documentar.** Ejecutar `pnpm generate` con la semilla por defecto, versionar `levels/levels.json` y añadir `generate` y `verify-levels` a la sección de comandos de `CLAUDE.md`.

## Criterios de aceptación

- [x] `pnpm build` termina sin errores de tipos.
- [x] `pnpm generate` termina con código 0 en menos de 10 minutos en la máquina de desarrollo y crea `levels/levels.json`.
- [x] `levels/levels.json` tiene `version: 1`, `seed: 1` y exactamente 30 niveles en `easy`, `medium` y `hard`.
- [x] Ejecutar `pnpm generate --seed 1` dos veces produce archivos idénticos byte a byte (mismo hash).
- [x] `pnpm generate --seed 2` produce un archivo distinto del de la semilla 1.
- [x] `pnpm verify-levels` sale con código 0 sobre el archivo versionado.
- [x] `verify-levels` comprueba, para cada nivel, que `ValidateBoard(board)` es `true`.
- [x] `verify-levels` comprueba, para cada nivel, que `CountSolutions(board, 2) === 1`.
- [x] `verify-levels` comprueba, para cada nivel, que `solution` coincide con la única solución de `FindSolutions(board)`.
- [x] `verify-levels` comprueba, para cada nivel, que `LogicSolver(board)` lo resuelve y que su `maxTechnique` corresponde a la dificultad en la que está.
- [x] `verify-levels` comprueba, para cada nivel, que `steps` coincide con el que devuelve `LogicSolver`.
- [x] `verify-levels` comprueba que `steps` no decrece dentro de cada dificultad.
- [x] `verify-levels` comprueba que no hay dos niveles con el mismo `board` en todo el archivo.
- [x] `verify-levels` comprueba que los `id` van de `<dificultad>-01` a `<dificultad>-30` en orden.
- [x] Si se corrompe a mano un nivel del JSON (por ejemplo, se cambia un id de región), `pnpm verify-levels` sale con código 1 y nombra ese nivel.
- [x] `src/common/FindSolutions.ts` y `src/common/ValidateBoard.ts` no tienen cambios.
- [x] Los comentarios del código nuevo están en español.
- [x] `CLAUDE.md` documenta `pnpm generate` y `pnpm verify-levels`.

## Decisiones

- **Sí:** dividir en dos specs (generador TS y app Flutter). Son áreas distintas y cada una se verifica por separado.
- **Sí:** la app Flutter irá en la subcarpeta `app/` de este repo (SPEC 02). El TS sigue como herramienta de generación.
- **Sí:** niveles pregenerados con TS e incluidos como asset. Es determinista, verificable y no hace falta portar el solver a Dart.
- **No:** generación en runtime en Dart. Habría que portar el solver y sería lento en tableros de 10×10.
- **No:** niveles hechos a mano. No escala a 90 niveles.
- **Sí:** la dificultad la decide la técnica de deducción más avanzada necesaria. Refleja mejor la dificultad real que el tamaño o el número de pasos.
- **No:** dificultad por tamaño del tablero, ni por número de pasos con umbrales.
- **Sí:** el número de pasos solo ordena los niveles dentro de cada dificultad, en orden ascendente.
- **Sí:** todos los niveles se resuelven sin adivinar. Un tablero que `LogicSolver` no resuelve se descarta.
- **Sí:** `contradiction` es solo de un nivel (efecto inmediato de una colocación). Encadenar hipótesis equivale a adivinar.
- **Sí:** tamaños de 6 a 10 en cualquier dificultad, con reserva de hueco para al menos 1 de cada tamaño si aparece dentro del presupuesto de intentos.
- **No:** reparto uniforme de 6 por tamaño. Un difícil de 6×6 puede ser muy raro y bloquearía la generación.
- **Sí:** 30 niveles por dificultad (90 en total).
- **Sí:** un único `levels/levels.json` con `version` y `seed`. La versión permite cambiar el formato sin romper la app.
- **No:** un JSON por dificultad, ni escribir directamente en `app/assets/`, porque `app/` todavía no existe.
- **Sí:** una función nueva `CountSolutions(board, limit)`. `FindSolutions` no se toca.
- **No:** añadir un parámetro `limit` a `FindSolutions`.
- **Sí:** PRNG propio con semilla (mulberry32). `Math.random` no admite semilla.
- **Sí:** verificación con un script (`verify-levels`) y no con un test runner, porque el proyecto no tiene ninguno.
- **Sí:** límite de 10 minutos para `pnpm generate` y 200000 intentos por defecto. Son valores iniciales y se pueden ajustar si los difíciles resultan raros.

## Riesgos

| Riesgo                                                                                               | Mitigación                                                                                                                                                                                               |
| ---------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Las regiones aleatorias casi nunca producen tableros que exijan la técnica 3: «difícil» no se llena. | `--max-attempts` es configurable, y el recuento por dificultad se muestra en consola para diagnosticar. Si no basta, una spec posterior ajusta el crecimiento de regiones; esta spec no fuerza la forma. |
| `CountSolutions` es lento en tableros de 10×10 con pocas restricciones.                              | Se corta en `limit = 2`. Además, `LogicSolver` se puede ejecutar antes para descartar pronto los tableros que necesitan adivinar.                                                                        |
| `group` es costoso al recorrer subconjuntos.                                                         | N ≤ 10 da como mucho 1024 subconjuntos por tipo. Solo se ejecuta cuando las técnicas 1 y 2 no producen cambios.                                                                                          |
| Un bug en `LogicSolver` clasifica mal o «resuelve» con una solución incorrecta.                      | `verify-levels` compara cada solución con la única de `FindSolutions`, que es la referencia independiente.                                                                                               |
| Las técnicas no capturan toda la dificultad percibida por una persona.                               | Se acepta para la v1. El formato tiene `version` por si se añaden técnicas o métricas.                                                                                                                   |

## Qué **no** entra en esta spec

- La app Flutter (UI, interacción, progreso guardado, Android, iOS, Web): va en SPEC 02.
- Generación de niveles dentro de la app.
- Pistas, deshacer, cronómetro y cualquier mecánica de juego.
- Un test runner, un linter o un formateador.
- Cambios en `FindSolutions` o `ValidateBoard`.

Cada una de estas cosas, si llega, va en su propia spec.
