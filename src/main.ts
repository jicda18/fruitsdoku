import { FindSolutions } from "./common/FindSolutions.js";
import { LogicSolver } from "./generator/LogicSolver.js";

// Tablero fácil hecho a mano (solución 1,3,5,0,2,4): cada región se reduce
// a un solo candidato tras colocar la ficha anterior.
const easy = [
  [1, 0, 2, 2, 2, 2],
  [1, 1, 1, 1, 2, 2],
  [3, 3, 3, 3, 3, 2],
  [3, 4, 4, 4, 4, 4],
  [4, 4, 4, 5, 5, 5],
  [5, 5, 5, 5, 5, 5],
].flat();

console.log("FindSolutions:", JSON.stringify(FindSolutions(easy)));
console.log("LogicSolver:", JSON.stringify(LogicSolver(easy)));
