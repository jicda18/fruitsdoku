// Punto de entrada de `pnpm verify-levels`: comprueba levels/levels.json y, si existe,
// levels/pool.json, y lista los fallos. Sale con 1 si hay alguno y con 0 si todo es correcto.
import { existsSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { CountSolutions } from "../common/CountSolutions.js";
import { FindSolutions } from "../common/FindSolutions.js";
import { ValidateBoard } from "../common/ValidateBoard.js";
import type { Difficulty } from "./Difficulty.js";
import { Classify, DIFFICULTIES, Fits, SIZE_RANGES, Score } from "./Difficulty.js";
import type { LogicResult } from "./LogicSolver.js";
import { LogicSolver } from "./LogicSolver.js";

const LEVELS_PER_DIFFICULTY = 30;
const MIN_PER_SIZE = 10;
const INPUT = fileURLToPath(new URL("../../levels/levels.json", import.meta.url));
const POOL_INPUT = fileURLToPath(new URL("../../levels/pool.json", import.meta.url));

const failures: string[] = [];
const fail = (where: string, message: string): void => {
  failures.push(`${where}: ${message}`);
};

const isIntArray = (value: unknown): value is number[] =>
  Array.isArray(value) && value.every((item) => Number.isInteger(item));

const readJson = (path: string): any => {
  try {
    return JSON.parse(readFileSync(path, "utf8"));
  } catch (error) {
    console.error(`No se pudo leer ${path}: ${(error as Error).message}`);
    process.exit(1);
  }
};

// Comprobaciones comunes a un nivel y a un tablero del pool: formato, tablero válido,
// solución única y resultado de LogicSolver. Devuelve el resultado, o null si falla
// antes de poder resolverlo.
const checkBoard = (where: string, item: any): LogicResult | null => {
  const { size, board, solution, steps, score } = item ?? {};
  if (!Number.isInteger(size) || !isIntArray(board) || board.length !== size * size) {
    fail(where, "size o board con formato incorrecto");
    return null;
  }
  if (!isIntArray(solution) || !Number.isInteger(steps) || !Number.isInteger(score)) {
    fail(where, "solution, steps o score con formato incorrecto");
    return null;
  }

  if (!ValidateBoard(board)) {
    fail(where, "ValidateBoard devuelve false");
    return null;
  }

  if (CountSolutions(board, 2) !== 1) {
    fail(where, "no tiene solución única");
    return null;
  }

  const [reference] = FindSolutions(board);
  if (reference === undefined || reference.join(",") !== solution.join(",")) {
    fail(where, `solution [${solution.join(",")}] no coincide con FindSolutions [${reference?.join(",")}]`);
  }

  const result = LogicSolver(board);
  if (!result.solved) {
    fail(where, "LogicSolver no lo resuelve");
    return null;
  }
  if (result.solution.join(",") !== solution.join(",")) {
    fail(where, `solution [${solution.join(",")}] no coincide con LogicSolver [${result.solution.join(",")}]`);
  }
  if (result.steps !== steps) {
    fail(where, `steps ${steps} y LogicSolver devuelve ${result.steps}`);
  }
  const expectedScore = Score(result);
  if (expectedScore !== score) {
    fail(where, `score ${score} y la puntuación de LogicSolver es ${expectedScore}`);
  }
  return result;
};

// Orden por score, luego size y, para desempatar, board.join(",") lexicográfico.
// Devuelve un número negativo, cero o positivo, como un comparador.
const compareItems = (a: any, b: any): number => {
  if (a.score !== b.score) return a.score - b.score;
  if (a.size !== b.size) return a.size - b.size;
  const keyA = a.board.join(",");
  const keyB = b.board.join(",");
  return keyA < keyB ? -1 : keyA > keyB ? 1 : 0;
};

// --- levels.json ---

const data = readJson(INPUT);

if (data?.version !== 1) {
  fail("archivo", `version debe ser 1 y es ${JSON.stringify(data?.version)}`);
}
if (!Number.isInteger(data?.seed)) {
  fail("archivo", `seed debe ser un entero y es ${JSON.stringify(data?.seed)}`);
}

// Tableros vistos en levels.json y en el pool, para detectar duplicados.
const boards = new Map<string, string>();

for (const difficulty of DIFFICULTIES) {
  const list: unknown = data?.levels?.[difficulty];
  if (!Array.isArray(list)) {
    fail(difficulty, "falta la lista de niveles");
    continue;
  }
  if (list.length !== LEVELS_PER_DIFFICULTY) {
    fail(difficulty, `tiene ${list.length} niveles y deben ser ${LEVELS_PER_DIFFICULTY}`);
  }

  // Al menos MIN_PER_SIZE niveles de cada tamaño de la dificultad.
  for (const size of SIZE_RANGES[difficulty]) {
    const count = list.filter((level: any) => level?.size === size).length;
    if (count < MIN_PER_SIZE) {
      fail(difficulty, `tiene ${count} niveles de ${size}×${size} y deben ser al menos ${MIN_PER_SIZE}`);
    }
  }

  let previousScore = -Infinity;

  list.forEach((level: any, position: number) => {
    const expectedId = `${difficulty}-${String(position + 1).padStart(2, "0")}`;
    const where = typeof level?.id === "string" ? level.id : `${difficulty}[${position}]`;

    // Los id van de <dificultad>-01 a <dificultad>-30 en orden.
    if (level?.id !== expectedId) {
      fail(where, `id ${JSON.stringify(level?.id)} en la posición de ${expectedId}`);
    }

    // Sin tableros repetidos en todo el archivo.
    if (isIntArray(level?.board)) {
      const key = level.board.join(",");
      const duplicateOf = boards.get(key);
      if (duplicateOf !== undefined) {
        fail(where, `board repetido de ${duplicateOf}`);
      } else {
        boards.set(key, where);
      }
    }

    // El tamaño está en el rango de la dificultad.
    if (Number.isInteger(level?.size) && !Fits(difficulty, level.size)) {
      const [min, max] = SIZE_RANGES[difficulty];
      fail(where, `size ${level.size} fuera del rango de ${difficulty} (${min}–${max})`);
    }

    // score no decrece dentro de cada dificultad.
    if (Number.isInteger(level?.score)) {
      if (level.score < previousScore) {
        fail(where, `score ${level.score} es menor que el del nivel anterior (${previousScore})`);
      }
      previousScore = level.score;
    }

    const result = checkBoard(where, level);
    if (result !== null) {
      const classified = Classify(result);
      if (classified !== difficulty) {
        fail(where, `Classify da ${classified} y el nivel está en ${difficulty}`);
      }
    }
  });
}

const levelCount = boards.size;

// --- pool.json (opcional) ---

let poolCount = 0;

if (existsSync(POOL_INPUT)) {
  const pool = readJson(POOL_INPUT);

  if (pool?.version !== 1) {
    fail("pool", `version debe ser 1 y es ${JSON.stringify(pool?.version)}`);
  }
  if (pool?.seed !== data?.seed) {
    fail("pool", `seed ${JSON.stringify(pool?.seed)} distinta de la de levels.json (${JSON.stringify(data?.seed)})`);
  }

  const list: unknown = pool?.boards;
  if (!Array.isArray(list)) {
    fail("pool", "falta la lista boards");
  } else {
    poolCount = list.length;
    let previous: any = null;

    list.forEach((item: any, position: number) => {
      const where = `pool[${position}]`;
      const difficulty: Difficulty | undefined = DIFFICULTIES.find((d) => d === item?.difficulty);
      if (difficulty === undefined) {
        fail(where, `difficulty ${JSON.stringify(item?.difficulty)} no válida`);
      }

      // Sin repetidos dentro del pool ni con levels.json.
      if (isIntArray(item?.board)) {
        const key = item.board.join(",");
        const duplicateOf = boards.get(key);
        if (duplicateOf !== undefined) {
          fail(where, `board repetido de ${duplicateOf}`);
        } else {
          boards.set(key, where);
        }
      }

      const result = checkBoard(where, item);
      if (result !== null && difficulty !== undefined) {
        const classified = Classify(result);
        if (classified !== difficulty) {
          fail(where, `difficulty ${difficulty} y Classify da ${classified}`);
        }
      }

      // Orden: difficulty (easy, medium, hard), luego score, size y board.
      const comparable =
        difficulty !== undefined &&
        Number.isInteger(item?.score) &&
        Number.isInteger(item?.size) &&
        isIntArray(item?.board);
      if (comparable) {
        if (previous !== null) {
          const order =
            DIFFICULTIES.indexOf(previous.difficulty) - DIFFICULTIES.indexOf(difficulty) ||
            compareItems(previous, item);
          if (order > 0) {
            fail(where, "fuera de orden respecto al tablero anterior");
          }
        }
        previous = item;
      }
    });
  }
}

if (failures.length > 0) {
  console.error(`${failures.length} fallo(s):`);
  for (const failure of failures) {
    console.error(`  - ${failure}`);
  }
  process.exit(1);
}

const poolMessage = existsSync(POOL_INPUT) ? ` y ${poolCount} tableros en ${POOL_INPUT}` : "";
console.log(`OK: ${levelCount} niveles verificados en ${INPUT}${poolMessage}`);
