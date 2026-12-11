// Punto de entrada de `pnpm generate [--seed N] [--max-attempts M]`: genera 30 niveles
// con solución única por dificultad y los escribe en levels/levels.json.
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { CountSolutions } from "../common/CountSolutions.js";
import { CreateRandom } from "../common/Random.js";
import { GenerateBoard } from "./GenerateBoard.js";
import { LogicSolver } from "./LogicSolver.js";

type Difficulty = "easy" | "medium" | "hard";

interface Level {
  id: string;
  size: number;
  board: number[];
  solution: number[];
  steps: number;
}

interface LevelsFile {
  version: 1;
  seed: number;
  levels: Record<Difficulty, Level[]>;
}

const LEVELS_PER_DIFFICULTY = 30;
const MIN_SIZE = 6;
const MAX_SIZE = 10;
const SIZES = Array.from({ length: MAX_SIZE - MIN_SIZE + 1 }, (_, i) => MIN_SIZE + i);
const DIFFICULTIES: Difficulty[] = ["easy", "medium", "hard"];
const OUTPUT = fileURLToPath(new URL("../../levels/levels.json", import.meta.url));

// Lee un argumento entero `--name N` de la línea de comandos.
const readIntArg = (name: string, fallback: number): number => {
  const index = process.argv.indexOf(name);
  if (index === -1) {
    return fallback;
  }
  const value = Number(process.argv[index + 1]);
  if (!Number.isInteger(value) || value < 0) {
    console.error(`Valor no válido para ${name}: ${process.argv[index + 1]}`);
    process.exit(1);
  }
  return value;
};

const seed = readIntArg("--seed", 1);
const maxAttempts = readIntArg("--max-attempts", 200000);

const rng = CreateRandom(seed);
const levels: Record<Difficulty, Level[]> = { easy: [], medium: [], hard: [] };
const seen = new Set<string>();
// Tableros válidos que la reserva de tamaños rechazó, en orden de generación.
// Si se agotan los intentos, completan las dificultades que no llegaron a 30.
const reserve: Record<Difficulty, Level[]> = { easy: [], medium: [], hard: [] };

const isFull = (): boolean =>
  DIFFICULTIES.every((difficulty) => levels[difficulty].length >= LEVELS_PER_DIFFICULTY);

const sizesIn = (list: Level[]): Set<number> => new Set(list.map((level) => level.size));

const start = Date.now();
let attempts = 0;

while (attempts < maxAttempts && !isFull()) {
  // Rotar el tamaño 6→10.
  const size = SIZES[attempts % SIZES.length]!;
  attempts++;

  const board = GenerateBoard(size, rng);
  const key = board.join(",");

  // Descartar duplicados, tableros sin solución única y los que exigen adivinar.
  // CountSolutions va antes que LogicSolver porque es mucho más barato.
  if (seen.has(key)) {
    continue;
  }
  if (CountSolutions(board, 2) !== 1) {
    continue;
  }
  const result = LogicSolver(board);
  if (!result.solved) {
    continue;
  }

  const difficulty = DIFFICULTIES[result.maxTechnique - 1]!;
  const list = levels[difficulty];
  if (list.length >= LEVELS_PER_DIFFICULTY) {
    continue;
  }

  const level: Level = { id: "", size, board, solution: result.solution, steps: result.steps };
  seen.add(key);

  // Reserva de tamaños: dejar hueco para al menos un nivel de cada tamaño.
  const present = sizesIn(list);
  const missing = SIZES.filter((s) => !present.has(s)).length;
  if (present.has(size) && list.length >= LEVELS_PER_DIFFICULTY - missing) {
    reserve[difficulty].push(level);
    continue;
  }

  list.push(level);
}

// Reserva flexible: si se agotaron los intentos, completar con los tableros apartados.
for (const difficulty of DIFFICULTIES) {
  const list = levels[difficulty];
  const extra = reserve[difficulty].slice(0, Math.max(0, LEVELS_PER_DIFFICULTY - list.length));
  list.push(...extra);
}

const seconds = ((Date.now() - start) / 1000).toFixed(1);
console.log(`Semilla ${seed}: ${attempts} intentos en ${seconds} s`);

// Recuento por dificultad y por tamaño.
for (const difficulty of DIFFICULTIES) {
  const list = levels[difficulty];
  const bySize = SIZES.map((s) => `${s}×${s}: ${list.filter((l) => l.size === s).length}`);
  console.log(`  ${difficulty.padEnd(6)} ${String(list.length).padStart(2)} | ${bySize.join("  ")}`);
}

if (!isFull()) {
  console.error(
    `No se llegó a ${LEVELS_PER_DIFFICULTY} niveles por dificultad en ${maxAttempts} intentos. No se escribe el archivo.`,
  );
  process.exit(1);
}

// Ordenar por steps, luego size y, para desempatar, board.join(",") lexicográfico; asignar ids.
for (const difficulty of DIFFICULTIES) {
  const list = levels[difficulty];
  list.sort((a, b) => {
    if (a.steps !== b.steps) return a.steps - b.steps;
    if (a.size !== b.size) return a.size - b.size;
    const keyA = a.board.join(",");
    const keyB = b.board.join(",");
    return keyA < keyB ? -1 : keyA > keyB ? 1 : 0;
  });
  list.forEach((level, index) => {
    level.id = `${difficulty}-${String(index + 1).padStart(2, "0")}`;
  });

  const present = sizesIn(list);
  const missing = SIZES.filter((s) => !present.has(s));
  if (missing.length > 0) {
    console.warn(`Aviso: ${difficulty} no tiene niveles de tamaño ${missing.join(", ")}.`);
  }
}

// El id va primero en cada nivel para que el JSON sea legible.
const data: LevelsFile = {
  version: 1,
  seed,
  levels: {
    easy: levels.easy.map(({ id, size, board, solution, steps }) => ({ id, size, board, solution, steps })),
    medium: levels.medium.map(({ id, size, board, solution, steps }) => ({ id, size, board, solution, steps })),
    hard: levels.hard.map(({ id, size, board, solution, steps }) => ({ id, size, board, solution, steps })),
  },
};

mkdirSync(dirname(OUTPUT), { recursive: true });
writeFileSync(OUTPUT, JSON.stringify(data, null, 2) + "\n");
console.log(`Escrito ${OUTPUT}`);
