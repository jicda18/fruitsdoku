import { CreateRandom } from "./common/Random.js";

// Prueba manual: la misma semilla da la misma secuencia.
const a = CreateRandom(42);
const b = CreateRandom(42);
const seqA = Array.from({ length: 10 }, () => a.int(0, 99));
const seqB = Array.from({ length: 10 }, () => b.int(0, 99));
console.log(seqA.join(","));
console.log(seqB.join(","));
console.log("iguales:", seqA.join(",") === seqB.join(","));
console.log("shuffle:", CreateRandom(7).shuffle([0, 1, 2, 3, 4, 5]).join(","));
