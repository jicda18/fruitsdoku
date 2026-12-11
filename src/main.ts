import { Classify, Fits, Score } from "./generator/Difficulty.js";

// Prueba manual: un resultado sin técnica 3 y con puntuación alta da `medium`.
const result = {
  maxTechnique: 2 as const,
  uses: { single: 10, confinement: 8, group2: 0, groupN: 0, contradiction: 0 },
};
console.log("score", Score(result), "→", Classify(result));
console.log("con técnica 3 →", Classify({ ...result, maxTechnique: 3 }));
console.log("Fits(hard, 6)", Fits("hard", 6), "Fits(medium, 9)", Fits("medium", 9), "Fits(hard, 9)", Fits("hard", 9));
