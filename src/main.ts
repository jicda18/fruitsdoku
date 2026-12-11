import { CreateRandom } from "./common/Random.js";
import { ValidateBoard } from "./common/ValidateBoard.js";
import { GenerateBoard } from "./generator/GenerateBoard.js";

// Prueba manual: ValidateBoard devuelve true sobre 100 tableros generados.
const rng = CreateRandom(1);
let valid = 0;
for (let i = 0; i < 100; i++) {
  const size = 6 + (i % 5);
  if (ValidateBoard(GenerateBoard(size, rng))) valid++;
}
console.log(`válidos: ${valid}/100`);

const sample = GenerateBoard(8, CreateRandom(3));
for (let row = 0; row < 8; row++) {
  console.log(sample.slice(row * 8, row * 8 + 8).join(" "));
}
