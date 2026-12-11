// Clasificación de dificultad: puntuación ponderada de las técnicas que necesita un
// tablero. El tamaño no influye.
import type { LogicResult, TechniqueName } from "./LogicSolver.js";
import { TECHNIQUE_NAMES } from "./LogicSolver.js";

export type Difficulty = "easy" | "medium" | "hard" | "superHard";

export const DIFFICULTIES: readonly Difficulty[] = ["easy", "medium", "hard", "superHard"];

// Peso de cada aplicación de una técnica en la puntuación.
export const WEIGHTS: Record<TechniqueName, number> = {
  single: 1,
  confinement: 2,
  group2: 4,
  contradiction: 5,
  groupN: 7,
};

// Puntuación mínima de medio, de difícil y de súper difícil, fijadas con
// `pnpm calibrate-levels` (ver las decisiones de las specs 04 y 07). El valor de
// superHard es provisional hasta la calibración.
export const THRESHOLDS = { medium: 15, hard: 35, superHard: 65 };

// Suma de las aplicaciones de cada técnica por su peso.
export const Score = (result: Pick<LogicResult, "uses">): number =>
  TECHNIQUE_NAMES.reduce((total, name) => total + result.uses[name] * WEIGHTS[name], 0);

// Dificultad que da la puntuación. «Difícil» y «súper difícil» exigen además alguna
// técnica 3; sin ella, el tablero se queda en «medio».
export const Classify = (result: Pick<LogicResult, "uses" | "maxTechnique">): Difficulty => {
  const score = Score(result);
  if (score < THRESHOLDS.medium) {
    return "easy";
  }
  if (score < THRESHOLDS.hard) {
    return "medium";
  }
  if (result.maxTechnique !== 3) {
    return "medium";
  }
  return score < THRESHOLDS.superHard ? "hard" : "superHard";
};
