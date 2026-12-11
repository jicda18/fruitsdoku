import { CountSolutions } from "./common/CountSolutions.js";
import { CreateRandom } from "./common/Random.js";
import { ValidateBoard } from "./common/ValidateBoard.js";
import { GenerateBoardWithTokens } from "./generator/GenerateBoard.js";
import { MakeUnique } from "./generator/MakeUnique.js";

// Prueba manual: de 100 tableros de 10×10, la mayoría acaban únicos, y todos los que
// devuelve MakeUnique son válidos y tienen solución única.
const rng = CreateRandom(11);
let repaired = 0;
let failed = 0;
let invalid = 0;
const start = Date.now();
for (let i = 0; i < 100; i++) {
  const { board, tokens } = GenerateBoardWithTokens(10, rng);
  const unique = MakeUnique(board, tokens, rng);
  if (unique === null) {
    failed++;
    continue;
  }
  repaired++;
  if (!ValidateBoard(unique) || CountSolutions(unique, 2) !== 1) invalid++;
}
console.log({ repaired, failed, invalid, ms: Date.now() - start });
