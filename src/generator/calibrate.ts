// Punto de entrada de `pnpm calibrate-levels [--seed N] [--samples M]`: para cada tamaño
// de 6 a 12 genera, repara y resuelve tableros hasta tener M resueltos, e imprime los
// percentiles de la puntuación, el porcentaje con técnica 3, el que necesita adivinar
// y el reparto por dificultad según los umbrales actuales.
// Sirve para fijar THRESHOLDS y WEIGHTS en Difficulty.ts.
import { CreateRandom } from "../common/Random.js";
import type { Difficulty } from "./Difficulty.js";
import { Classify, DIFFICULTIES, Score, THRESHOLDS, WEIGHTS } from "./Difficulty.js";
import { GenerateBoardWithTokens } from "./GenerateBoard.js";
import { LogicSolver } from "./LogicSolver.js";
import { MakeUnique } from "./MakeUnique.js";

const MIN_SIZE = 6;
const MAX_SIZE = 12;
const PERCENTILES = [10, 25, 50, 75, 90, 98];

// Lee un argumento entero `--name N` de la línea de comandos.
const readIntArg = (name: string, fallback: number): number => {
  const index = process.argv.indexOf(name);
  if (index === -1) {
    return fallback;
  }
  const value = Number(process.argv[index + 1]);
  if (!Number.isInteger(value) || value <= 0) {
    console.error(`Valor no válido para ${name}: ${process.argv[index + 1]}`);
    process.exit(1);
  }
  return value;
};

const seed = readIntArg("--seed", 1);
const samples = readIntArg("--samples", 500);
const rng = CreateRandom(seed);

// Percentil por el método del rango más cercano sobre una lista ordenada.
const percentile = (sorted: number[], p: number): number =>
  sorted[Math.max(0, Math.ceil((p / 100) * sorted.length) - 1)]!;

const percent = (part: number, total: number): string =>
  total === 0 ? "—" : `${((100 * part) / total).toFixed(1)} %`;

console.log(`Semilla ${seed}, ${samples} tableros resueltos por tamaño`);
console.log(`Pesos ${JSON.stringify(WEIGHTS)}`);
console.log(`Umbrales actuales ${JSON.stringify(THRESHOLDS)}`);
console.log("");
console.log(
  ["tamaño", ...PERCENTILES.map((p) => `p${p}`), "técnica 3", "adivinar", "intentos", "reparados", ...DIFFICULTIES]
    .map((title) => title.padStart(11))
    .join(""),
);

for (let size = MIN_SIZE; size <= MAX_SIZE; size++) {
  const scores: number[] = [];
  let attempts = 0;
  let repaired = 0;
  let guess = 0;
  let technique3 = 0;
  const byDifficulty: Record<Difficulty, number> = { easy: 0, medium: 0, hard: 0, superHard: 0 };

  while (scores.length < samples) {
    attempts++;
    const { board, tokens } = GenerateBoardWithTokens(size, rng);
    const unique = MakeUnique(board, tokens, rng);
    if (unique === null) {
      continue;
    }
    repaired++;

    const result = LogicSolver(unique);
    if (!result.solved) {
      guess++;
      continue;
    }
    if (result.maxTechnique === 3) {
      technique3++;
    }
    scores.push(Score(result));
    byDifficulty[Classify(result)]++;
  }

  scores.sort((a, b) => a - b);
  const row = [
    `${size}×${size}`,
    ...PERCENTILES.map((p) => String(percentile(scores, p))),
    percent(technique3, scores.length),
    percent(guess, repaired),
    String(attempts),
    String(repaired),
    ...DIFFICULTIES.map((difficulty) => percent(byDifficulty[difficulty], scores.length)),
  ];
  console.log(row.map((cell) => cell.padStart(11)).join(""));
}
