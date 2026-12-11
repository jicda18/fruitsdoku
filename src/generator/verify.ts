// Punto de entrada de `pnpm verify-levels`: comprueba levels/levels.json y lista los fallos.
// Sale con 1 si hay alguno y con 0 si todo es correcto.
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { CountSolutions } from "../common/CountSolutions.js";
import { FindSolutions } from "../common/FindSolutions.js";
import { ValidateBoard } from "../common/ValidateBoard.js";
import { LogicSolver } from "./LogicSolver.js";

const LEVELS_PER_DIFFICULTY = 30;
const DIFFICULTIES = ["easy", "medium", "hard"] as const;
const INPUT = fileURLToPath(new URL("../../levels/levels.json", import.meta.url));

const failures: string[] = [];
const fail = (where: string, message: string): void => {
  failures.push(`${where}: ${message}`);
};

const isIntArray = (value: unknown): value is number[] =>
  Array.isArray(value) && value.every((item) => Number.isInteger(item));

let data: any;
try {
  data = JSON.parse(readFileSync(INPUT, "utf8"));
} catch (error) {
  console.error(`No se pudo leer ${INPUT}: ${(error as Error).message}`);
  process.exit(1);
}

if (data?.version !== 1) {
  fail("archivo", `version debe ser 1 y es ${JSON.stringify(data?.version)}`);
}
if (!Number.isInteger(data?.seed)) {
  fail("archivo", `seed debe ser un entero y es ${JSON.stringify(data?.seed)}`);
}

// Tableros vistos en todo el archivo, para detectar duplicados.
const boards = new Map<string, string>();

for (const [index, difficulty] of DIFFICULTIES.entries()) {
  const list: unknown = data?.levels?.[difficulty];
  if (!Array.isArray(list)) {
    fail(difficulty, "falta la lista de niveles");
    continue;
  }
  if (list.length !== LEVELS_PER_DIFFICULTY) {
    fail(difficulty, `tiene ${list.length} niveles y deben ser ${LEVELS_PER_DIFFICULTY}`);
  }

  const expectedTechnique = index + 1;
  let previousSteps = -Infinity;

  list.forEach((level: any, position: number) => {
    const expectedId = `${difficulty}-${String(position + 1).padStart(2, "0")}`;
    const where = typeof level?.id === "string" ? level.id : `${difficulty}[${position}]`;

    // Los id van de <dificultad>-01 a <dificultad>-30 en orden.
    if (level?.id !== expectedId) {
      fail(where, `id ${JSON.stringify(level?.id)} en la posición de ${expectedId}`);
    }

    const { size, board, solution, steps } = level ?? {};
    if (!Number.isInteger(size) || !isIntArray(board) || board.length !== size * size) {
      fail(where, "size o board con formato incorrecto");
      return;
    }
    if (!isIntArray(solution) || !Number.isInteger(steps)) {
      fail(where, "solution o steps con formato incorrecto");
      return;
    }

    // Sin tableros repetidos en todo el archivo.
    const key = board.join(",");
    const duplicateOf = boards.get(key);
    if (duplicateOf !== undefined) {
      fail(where, `board repetido de ${duplicateOf}`);
    } else {
      boards.set(key, where);
    }

    // steps no decrece dentro de cada dificultad.
    if (steps < previousSteps) {
      fail(where, `steps ${steps} es menor que el del nivel anterior (${previousSteps})`);
    }
    previousSteps = steps;

    if (!ValidateBoard(board)) {
      fail(where, "ValidateBoard devuelve false");
      return;
    }

    if (CountSolutions(board, 2) !== 1) {
      fail(where, "no tiene solución única");
      return;
    }

    const [reference] = FindSolutions(board);
    if (reference === undefined || reference.join(",") !== solution.join(",")) {
      fail(where, `solution [${solution.join(",")}] no coincide con FindSolutions [${reference?.join(",")}]`);
    }

    const result = LogicSolver(board);
    if (!result.solved) {
      fail(where, "LogicSolver no lo resuelve");
      return;
    }
    if (result.maxTechnique !== expectedTechnique) {
      fail(where, `maxTechnique ${result.maxTechnique} no corresponde a ${difficulty} (${expectedTechnique})`);
    }
    if (result.steps !== steps) {
      fail(where, `steps ${steps} y LogicSolver devuelve ${result.steps}`);
    }
  });
}

if (failures.length > 0) {
  console.error(`${failures.length} fallo(s) en ${INPUT}:`);
  for (const failure of failures) {
    console.error(`  - ${failure}`);
  }
  process.exit(1);
}

console.log(`OK: ${boards.size} niveles verificados en ${INPUT}`);
