import { Classify } from "./generator/Difficulty.js";

// Prueba manual: con técnica 3, puntuaciones 10, 20, 40 y 70 dan easy, medium, hard y
// superHard; sin ella, 40 y 70 dan medium. Se usan `single` (peso 1) para ajustar la puntuación.
const uses = (single: number) => ({ single, confinement: 0, group2: 0, contradiction: 0, groupN: 0 });
for (const maxTechnique of [3, 2] as const) {
  for (const score of [10, 20, 40, 70]) {
    console.log(maxTechnique, score, Classify({ uses: uses(score), maxTechnique }));
  }
}
