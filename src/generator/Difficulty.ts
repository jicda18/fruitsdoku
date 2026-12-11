// Clasificación de dificultad: puntuación ponderada de las técnicas que necesita un
// tablero y rangos de tamaño por dificultad.
import type { LogicResult, TechniqueName } from "./LogicSolver.js";
import { TECHNIQUE_NAMES } from "./LogicSolver.js";

export type Difficulty = "easy" | "medium" | "hard";

export const DIFFICULTIES: readonly Difficulty[] = ["easy", "medium", "hard"];

// Peso de cada aplicación de una técnica en la puntuación.
export const WEIGHTS: Record<TechniqueName, number> = {
  single: 1,
  confinement: 2,
  group2: 4,
  contradiction: 5,
  groupN: 7,
};

// Puntuación mínima de medio y de difícil, fijadas con `pnpm calibrate-levels`
// (ver las decisiones de specs/04-clasificacion-dificultad.md).
export const THRESHOLDS = { medium: 15, hard: 35 };

// Tamaños admitidos en cada dificultad, ambos incluidos.
export const SIZE_RANGES: Record<Difficulty, [number, number]> = {
  easy: [6, 7],
  medium: [8, 9],
  hard: [9, 10],
};

// Suma de las aplicaciones de cada técnica por su peso.
export const Score = (result: Pick<LogicResult, "uses">): number =>
  TECHNIQUE_NAMES.reduce((total, name) => total + result.uses[name] * WEIGHTS[name], 0);

// Dificultad que da la puntuación. «Difícil» exige además alguna técnica 3.
export const Classify = (result: Pick<LogicResult, "uses" | "maxTechnique">): Difficulty => {
  const score = Score(result);
  if (score < THRESHOLDS.medium) {
    return "easy";
  }
  if (score < THRESHOLDS.hard) {
    return "medium";
  }
  return result.maxTechnique === 3 ? "hard" : "medium";
};

// Si un tablero de tamaño `size` encaja en los rangos de `difficulty`.
export const Fits = (difficulty: Difficulty, size: number): boolean => {
  const [min, max] = SIZE_RANGES[difficulty];
  return size >= min && size <= max;
};
