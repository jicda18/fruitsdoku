import { CountSolutions } from "./common/CountSolutions.js";
import { FindSolutions } from "./common/FindSolutions.js";
import { CreateRandom } from "./common/Random.js";
import { FindAlternative } from "./generator/FindAlternative.js";
import { GenerateBoard } from "./generator/GenerateBoard.js";

// Prueba manual: en tableros únicos FindAlternative devuelve null; en tableros con
// varias soluciones devuelve una solución válida distinta de la dada.
const rng = CreateRandom(3);
let unique = 0;
let multiple = 0;
let errors = 0;
for (let i = 0; i < 2000; i++) {
  const board = GenerateBoard(6 + (i % 2), rng);
  const count = CountSolutions(board, 2);
  if (count === 0) continue;
  const solutions = FindSolutions(board).map((s) => s.join(","));
  const given = solutions[0]!.split(",").map(Number);
  const alternative = FindAlternative(board, given);
  if (count === 1) {
    unique++;
    if (alternative !== null) errors++;
  } else {
    multiple++;
    const key = alternative?.join(",");
    if (key === undefined || key === given.join(",") || !solutions.includes(key)) errors++;
  }
}
console.log({ unique, multiple, errors });
