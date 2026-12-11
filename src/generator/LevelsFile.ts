// Formato de los archivos levels/<dificultad>.json (version 2) y sus utilidades comunes.
import { fileURLToPath } from "node:url";
import type { Difficulty } from "./Difficulty.js";

// Nivel tal como se guarda: tablero y solución como cadenas separadas por comas.
export interface StoredLevel {
  id: string;
  size: number;
  board: string;
  solution: string;
  steps: number;
  score: number;
}

export interface LevelsFile {
  version: 2;
  difficulty: Difficulty;
  seeds: { seed: number; size: number }[];
  levels: StoredLevel[];
}

export const MIN_SIZE = 6;
export const MAX_SIZE = 12;
export const LEVELS_DIR = fileURLToPath(new URL("../../levels/", import.meta.url));
export const LevelsPath = (difficulty: Difficulty): string => `${LEVELS_DIR}${difficulty}.json`;

// Orden: score, luego size y, para desempatar, board lexicográfico.
export const CompareLevels = (a: StoredLevel, b: StoredLevel): number => {
  if (a.score !== b.score) return a.score - b.score;
  if (a.size !== b.size) return a.size - b.size;
  return a.board < b.board ? -1 : a.board > b.board ? 1 : 0;
};

// Una línea por nivel y el resto con sangría de 2 espacios.
export const SerializeLevels = (file: LevelsFile): string => {
  const seeds = file.seeds.map((entry) => `    ${JSON.stringify(entry)}`).join(",\n");
  const levels = file.levels.map((level) => `    ${JSON.stringify(level)}`).join(",\n");
  return [
    "{",
    `  "version": ${file.version},`,
    `  "difficulty": ${JSON.stringify(file.difficulty)},`,
    `  "seeds": [${seeds === "" ? "]," : `\n${seeds}\n  ],`}`,
    `  "levels": [${levels === "" ? "]" : `\n${levels}\n  ]`}`,
    "}",
    "",
  ].join("\n");
};
