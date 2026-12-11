import { CountSolutions } from "./common/CountSolutions.js";
import { CreateRandom } from "./common/Random.js";
import { GenerateBoard } from "./generator/GenerateBoard.js";
import { LogicSolver } from "./generator/LogicSolver.js";

// Prueba manual: tableros generados con solución única, clasificados por técnica.
const rng = CreateRandom(5);
const byTechnique: Record<string, number> = {};
for (let i = 0; i < 300; i++) {
  const board = GenerateBoard(6 + (i % 5), rng);
  if (CountSolutions(board, 2) !== 1) continue;
  const result = LogicSolver(board);
  const key = result.solved ? `técnica ${result.maxTechnique}` : "sin resolver";
  byTechnique[key] = (byTechnique[key] ?? 0) + 1;
}
console.log(byTechnique);
