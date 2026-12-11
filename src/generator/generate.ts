// Punto de entrada de `pnpm generate --size S [--seed N] [--max-attempts M]`: genera
// tableros de tamaño S, los repara hasta que tengan solución única, descarta los que
// necesitan adivinar y suma el resto, clasificados por puntuación, a los archivos
// levels/<dificultad>.json que ya existan. No hay cupo: todo lo válido entra.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { BoardFingerprint } from "../common/Fingerprint.js";
import { CreateRandom } from "../common/Random.js";
import type { Difficulty } from "./Difficulty.js";
import { Classify, DIFFICULTIES, Score } from "./Difficulty.js";
import { GenerateBoardWithTokens } from "./GenerateBoard.js";
import { LogicSolver } from "./LogicSolver.js";
import type { LevelsFile } from "./LevelsFile.js";
import { CompareLevels, LEVELS_DIR, LevelsPath, MAX_SIZE, MIN_SIZE, SerializeLevels } from "./LevelsFile.js";
import { MakeUnique } from "./MakeUnique.js";

// Lee un argumento entero `--name N` de la línea de comandos.
const readIntArg = (name: string, fallback: number | null): number => {
  const index = process.argv.indexOf(name);
  if (index === -1) {
    if (fallback === null) {
      console.error(`Falta ${name}`);
      process.exit(1);
    }
    return fallback;
  }
  const value = Number(process.argv[index + 1]);
  if (!Number.isInteger(value) || value < 0) {
    console.error(`Valor no válido para ${name}: ${process.argv[index + 1]}`);
    process.exit(1);
  }
  return value;
};

// Lee el archivo de una dificultad; si no existe, parte de vacío.
const readLevelsFile = (difficulty: Difficulty): LevelsFile => {
  const path = LevelsPath(difficulty);
  if (!existsSync(path)) {
    return { version: 2, difficulty, seeds: [], levels: [] };
  }
  return JSON.parse(readFileSync(path, "utf8")) as LevelsFile;
};

{
  const size = readIntArg("--size", null);
  const seed = readIntArg("--seed", 1);
  const maxAttempts = readIntArg("--max-attempts", 20000);
  if (size < MIN_SIZE || size > MAX_SIZE) {
    console.error(`--size debe estar entre ${MIN_SIZE} y ${MAX_SIZE}`);
    process.exit(1);
  }

  const files = Object.fromEntries(
    DIFFICULTIES.map((difficulty) => [difficulty, readLevelsFile(difficulty)]),
  ) as Record<Difficulty, LevelsFile>;

  // Tableros y huellas ya guardados, para descartar duplicados.
  const seenBoards = new Set<string>();
  const seenIds = new Set<string>();
  for (const difficulty of DIFFICULTIES) {
    for (const level of files[difficulty].levels) {
      seenBoards.add(level.board);
      seenIds.add(level.id);
    }
  }

  const rng = CreateRandom(seed);
  const added: Record<Difficulty, number> = { easy: 0, medium: 0, hard: 0, superHard: 0 };
  const start = Date.now();

  for (let attempt = 0; attempt < maxAttempts; attempt++) {
    // Generar y reparar; si no se puede reparar, se descarta.
    const { board: raw, tokens } = GenerateBoardWithTokens(size, rng);
    const board = MakeUnique(raw, tokens, rng);
    if (board === null) {
      continue;
    }

    // Descartar duplicados y las huellas repetidas.
    const key = board.join(",");
    const id = BoardFingerprint(board);
    if (seenBoards.has(key) || seenIds.has(id)) {
      continue;
    }

    // Descartar los tableros que exigen adivinar.
    const result = LogicSolver(board);
    if (!result.solved) {
      continue;
    }
    seenBoards.add(key);
    seenIds.add(id);

    const difficulty = Classify(result);
    files[difficulty].levels.push({
      id,
      size,
      board: key,
      solution: result.solution.join(","),
      steps: result.steps,
      score: Score(result),
    });
    added[difficulty]++;
  }

  const seconds = ((Date.now() - start) / 1000).toFixed(1);
  console.log(`Semilla ${seed}, tamaño ${size}×${size}: ${maxAttempts} intentos en ${seconds} s`);

  mkdirSync(LEVELS_DIR, { recursive: true });
  for (const difficulty of DIFFICULTIES) {
    const file = files[difficulty];
    file.levels.sort(CompareLevels);
    // Repetir una semilla y tamaño ya registrados no cambia el archivo.
    if (!file.seeds.some((entry) => entry.seed === seed && entry.size === size)) {
      file.seeds.push({ seed, size });
    }
    writeFileSync(LevelsPath(difficulty), SerializeLevels(file));
    console.log(
      `  ${difficulty.padEnd(9)} +${String(added[difficulty]).padStart(4)}  total ${file.levels.length}`,
    );
  }
}
