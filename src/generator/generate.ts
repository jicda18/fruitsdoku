// Punto de entrada de `pnpm generate [--seed N] [--max-attempts M]`: genera tableros,
// los repara hasta que tengan solución única, los clasifica por puntuación y escribe
// 30 niveles por dificultad en levels/levels.json y los tableros sobrantes en
// levels/pool.json.
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { CreateRandom } from "../common/Random.js";
import type { Difficulty } from "./Difficulty.js";
import { Classify, DIFFICULTIES, Fits, SIZE_RANGES, Score } from "./Difficulty.js";
import { GenerateBoardWithTokens } from "./GenerateBoard.js";
import { LogicSolver } from "./LogicSolver.js";
import { MakeUnique } from "./MakeUnique.js";

interface Level {
  id: string;
  size: number;
  board: number[];
  solution: number[];
  steps: number;
  score: number;
}

interface LevelsFile {
  version: 1;
  seed: number;
  levels: Record<Difficulty, Level[]>;
}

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
  seed: number;
  boards: PoolBoard[];
}

const LEVELS_PER_DIFFICULTY = 30;
const MAX_PER_SIZE = 20; // con 30 niveles y dos tamaños, deja al menos 10 del otro
const MIN_PER_SIZE = LEVELS_PER_DIFFICULTY - MAX_PER_SIZE;
const MIN_SIZE = 6;
const MAX_SIZE = 10;
const SIZES = Array.from({ length: MAX_SIZE - MIN_SIZE + 1 }, (_, i) => MIN_SIZE + i);
const LEVELS_OUTPUT = fileURLToPath(new URL("../../levels/levels.json", import.meta.url));
const POOL_OUTPUT = fileURLToPath(new URL("../../levels/pool.json", import.meta.url));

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
const pool: PoolBoard[] = [];
const seen = new Set<string>();

const isFull = (): boolean =>
  DIFFICULTIES.every((difficulty) => levels[difficulty].length >= LEVELS_PER_DIFFICULTY);

const countSize = (list: { size: number }[], size: number): number =>
  list.filter((item) => item.size === size).length;

const start = Date.now();
let attempts = 0;

while (attempts < maxAttempts && !isFull()) {
  // Rotar el tamaño 6→10.
  const size = SIZES[attempts % SIZES.length]!;
  attempts++;

  // Generar y reparar; si no se puede reparar, se descarta.
  const { board: raw, tokens } = GenerateBoardWithTokens(size, rng);
  const board = MakeUnique(raw, tokens, rng);
  if (board === null) {
    continue;
  }

  // Descartar duplicados y los tableros que exigen adivinar.
  const key = board.join(",");
  if (seen.has(key)) {
    continue;
  }
  seen.add(key);

  const result = LogicSolver(board);
  if (!result.solved) {
    continue;
  }

  const score = Score(result);
  const difficulty = Classify(result);
  const list = levels[difficulty];

  // Entra en levels si encaja y quedan huecos en su dificultad y en su tamaño.
  if (
    Fits(difficulty, size) &&
    list.length < LEVELS_PER_DIFFICULTY &&
    countSize(list, size) < MAX_PER_SIZE
  ) {
    list.push({ id: "", size, board, solution: result.solution, steps: result.steps, score });
  } else {
    pool.push({ size, board, solution: result.solution, steps: result.steps, score, difficulty });
  }
}

const seconds = ((Date.now() - start) / 1000).toFixed(1);
console.log(`Semilla ${seed}: ${attempts} intentos en ${seconds} s`);

// Recuento por dificultad y por tamaño.
for (const difficulty of DIFFICULTIES) {
  const list = levels[difficulty];
  const [min, max] = SIZE_RANGES[difficulty];
  const bySize = [min, max].map((s) => `${s}×${s}: ${countSize(list, s)}`);
  console.log(`  ${difficulty.padEnd(6)} ${String(list.length).padStart(2)} | ${bySize.join("  ")}`);
}
console.log(`  pool   ${pool.length} tableros`);

if (!isFull()) {
  console.error(
    `No se llegó a ${LEVELS_PER_DIFFICULTY} niveles por dificultad (al menos ${MIN_PER_SIZE} por tamaño) en ${maxAttempts} intentos. No se escribe ningún archivo.`,
  );
  process.exit(1);
}

// Orden: score, luego size y, para desempatar, board.join(",") lexicográfico.
const compare = (a: { score: number; size: number; board: number[] }, b: typeof a): number => {
  if (a.score !== b.score) return a.score - b.score;
  if (a.size !== b.size) return a.size - b.size;
  const keyA = a.board.join(",");
  const keyB = b.board.join(",");
  return keyA < keyB ? -1 : keyA > keyB ? 1 : 0;
};

for (const difficulty of DIFFICULTIES) {
  const list = levels[difficulty];
  list.sort(compare);
  list.forEach((level, index) => {
    level.id = `${difficulty}-${String(index + 1).padStart(2, "0")}`;
  });
}

// El pool se ordena primero por dificultad (easy, medium, hard).
pool.sort(
  (a, b) =>
    DIFFICULTIES.indexOf(a.difficulty) - DIFFICULTIES.indexOf(b.difficulty) || compare(a, b),
);

// El id va primero en cada nivel para que el JSON sea legible.
const toLevel = ({ id, size, board, solution, steps, score }: Level): Level => ({
  id,
  size,
  board,
  solution,
  steps,
  score,
});

const levelsData: LevelsFile = {
  version: 1,
  seed,
  levels: {
    easy: levels.easy.map(toLevel),
    medium: levels.medium.map(toLevel),
    hard: levels.hard.map(toLevel),
  },
};

const poolData: PoolFile = { version: 1, seed, boards: pool };

mkdirSync(dirname(LEVELS_OUTPUT), { recursive: true });
writeFileSync(LEVELS_OUTPUT, JSON.stringify(levelsData, null, 2) + "\n");
writeFileSync(POOL_OUTPUT, JSON.stringify(poolData, null, 2) + "\n");
console.log(`Escrito ${LEVELS_OUTPUT}`);
console.log(`Escrito ${POOL_OUTPUT}`);
