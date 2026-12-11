import { CountSolutions } from "./common/CountSolutions.js";
import { FindSolutions } from "./common/FindSolutions.js";

// Tablero con una sola solución.
const unique = [
  [0, 0, 0, 0, 0, 0, 0, 0, 0],
  [0, 1, 1, 1, 1, 1, 2, 3, 3],
  [0, 1, 4, 4, 5, 2, 2, 3, 6],
  [0, 1, 7, 4, 5, 2, 3, 3, 6],
  [0, 1, 7, 4, 5, 2, 3, 8, 6],
  [0, 1, 7, 4, 5, 8, 8, 8, 8],
  [0, 1, 7, 4, 5, 5, 5, 5, 8],
  [0, 1, 7, 4, 4, 4, 4, 5, 8],
  [0, 1, 7, 7, 7, 7, 7, 5, 8],
].flat();

// Tablero 6×6 con regiones por columnas: muchas soluciones.
const many = Array.from({ length: 36 }, (_, i) => i % 6);

console.log("FindSolutions(unique):", FindSolutions(unique).length);
console.log("CountSolutions(unique, 2):", CountSolutions(unique, 2));
console.log("FindSolutions(many):", FindSolutions(many).length);
console.log("CountSolutions(many, 2):", CountSolutions(many, 2));
console.log("CountSolutions(many, 1000):", CountSolutions(many, 1000));
