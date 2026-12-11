// Punto de entrada de `pnpm verify-levels`: comprueba los cuatro archivos
// levels/<dificultad>.json y lista los fallos. Sale con 1 si hay alguno y con 0 si todo
// es correcto.
import { readFileSync } from "node:fs";
import { BoardFingerprint } from "../common/Fingerprint.js";
import { CountSolutions } from "../common/CountSolutions.js";
import { FindSolutions } from "../common/FindSolutions.js";
import { ValidateBoard } from "../common/ValidateBoard.js";
import { Classify, DIFFICULTIES, Score } from "./Difficulty.js";
import { CompareLevels, LevelsPath, MAX_SIZE, MIN_SIZE } from "./LevelsFile.js";
import type { StoredLevel } from "./LevelsFile.js";
import { LogicSolver } from "./LogicSolver.js";

const failures: string[] = [];
const fail = (where: string, message: string): void => {
  failures.push(`${where}: ${message}`);
};

// Convierte «1,2,3» en [1, 2, 3]; devuelve null si no es una lista de enteros.
const parseList = (value: unknown): number[] | null => {
  if (typeof value !== "string" || !/^\d+(,\d+)*$/.test(value)) {
    return null;
  }
  return value.split(",").map(Number);
};

const readJson = (path: string): any => {
  try {
    return JSON.parse(readFileSync(path, "utf8"));
  } catch (error) {
    console.error(`No se pudo leer ${path}: ${(error as Error).message}`);
    process.exit(1);
  }
};

// Tableros e ids vistos en todos los archivos, para detectar duplicados.
const boards = new Map<string, string>();
const ids = new Map<string, string>();
const sizes = new Set<number>();
let levelCount = 0;

for (const difficulty of DIFFICULTIES) {
  const path = LevelsPath(difficulty);
  const data = readJson(path);

  if (data?.version !== 2) {
    fail(difficulty, `version debe ser 2 y es ${JSON.stringify(data?.version)}`);
  }
  if (data?.difficulty !== difficulty) {
    fail(difficulty, `difficulty debe ser ${difficulty} y es ${JSON.stringify(data?.difficulty)}`);
  }
  if (!Array.isArray(data?.seeds)) {
    fail(difficulty, "falta la lista seeds");
  }
  const list: unknown = data?.levels;
  if (!Array.isArray(list)) {
    fail(difficulty, "falta la lista levels");
    continue;
  }

  let previous: StoredLevel | null = null;

  list.forEach((level: any, position: number) => {
    levelCount++;
    const where = typeof level?.id === "string" ? `${difficulty}/${level.id}` : `${difficulty}[${position}]`;
    const { id, size, steps, score } = level ?? {};
    const board = parseList(level?.board);
    const solution = parseList(level?.solution);

    if (!Number.isInteger(size) || size < MIN_SIZE || size > MAX_SIZE) {
      fail(where, `size ${JSON.stringify(size)} fuera de ${MIN_SIZE}–${MAX_SIZE}`);
      return;
    }
    sizes.add(size);
    if (board === null || board.length !== size * size) {
      fail(where, "board con formato incorrecto");
      return;
    }
    if (solution === null || !Number.isInteger(steps) || !Number.isInteger(score)) {
      fail(where, "solution, steps o score con formato incorrecto");
      return;
    }

    // id igual a la huella, y sin repetidos dentro ni entre archivos.
    const expectedId = BoardFingerprint(board);
    if (id !== expectedId) {
      fail(where, `id ${JSON.stringify(id)} y la huella del tablero es ${expectedId}`);
    }
    const key = level.board as string;
    const duplicateBoard = boards.get(key);
    if (duplicateBoard !== undefined) {
      fail(where, `board repetido de ${duplicateBoard}`);
    } else {
      boards.set(key, where);
    }
    const duplicateId = typeof id === "string" ? ids.get(id) : undefined;
    if (duplicateId !== undefined) {
      fail(where, `id repetido de ${duplicateId}`);
    } else if (typeof id === "string") {
      ids.set(id, where);
    }

    // Orden por score, luego size y board.
    if (previous !== null && CompareLevels(previous, level as StoredLevel) > 0) {
      fail(where, "fuera de orden respecto al nivel anterior");
    }
    previous = level as StoredLevel;

    if (!ValidateBoard(board)) {
      fail(where, "ValidateBoard devuelve false");
      return;
    }
    if (CountSolutions(board, 2) !== 1) {
      fail(where, "no tiene solución única");
      return;
    }
    const [reference] = FindSolutions(board);
    if (reference === undefined || reference.join(",") !== level.solution) {
      fail(where, `solution [${level.solution}] no coincide con FindSolutions [${reference?.join(",")}]`);
    }

    const result = LogicSolver(board);
    if (!result.solved) {
      fail(where, "LogicSolver no lo resuelve");
      return;
    }
    if (result.solution.join(",") !== level.solution) {
      fail(where, `solution [${level.solution}] no coincide con LogicSolver [${result.solution.join(",")}]`);
    }
    if (result.steps !== steps) {
      fail(where, `steps ${steps} y LogicSolver devuelve ${result.steps}`);
    }
    const expectedScore = Score(result);
    if (expectedScore !== score) {
      fail(where, `score ${score} y la puntuación de LogicSolver es ${expectedScore}`);
    }
    const classified = Classify(result);
    if (classified !== difficulty) {
      fail(where, `Classify da ${classified} y el nivel está en ${difficulty}`);
    }
  });
}

if (failures.length > 0) {
  console.error(`${failures.length} fallo(s):`);
  for (const failure of failures) {
    console.error(`  - ${failure}`);
  }
  process.exit(1);
}

console.log(
  `OK: ${levelCount} niveles verificados en ${DIFFICULTIES.length} archivos (tamaños: ${[...sizes].sort((a, b) => a - b).join(", ")})`,
);
