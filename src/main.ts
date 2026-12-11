import { CountSolutions } from "./common/CountSolutions.js";
import { FindSolutions } from "./common/FindSolutions.js";
import { CreateRandom } from "./common/Random.js";
import { GenerateBoard } from "./generator/GenerateBoard.js";
import { LogicSolver } from "./generator/LogicSolver.js";

// Prueba manual: cuando LogicSolver resuelve un tablero generado con solución única,
// su solución coincide con la de FindSolutions.
const rng = CreateRandom(5);
const byTechnique: Record<string, number> = {};
let mismatches = 0;
const start = Date.now();
for (let i = 0; i < 5000; i++) {
  const board = GenerateBoard(6 + (i % 5), rng);
  if (CountSolutions(board, 2) !== 1) continue;
  const result = LogicSolver(board);
  const key = result.solved ? `técnica ${result.maxTechnique}` : "sin resolver";
  byTechnique[key] = (byTechnique[key] ?? 0) + 1;
  if (result.solved && result.solution.join(",") !== FindSolutions(board)[0]!.join(",")) {
    mismatches++;
  }
}
console.log(byTechnique, "discrepancias:", mismatches, `${Date.now() - start} ms`);
