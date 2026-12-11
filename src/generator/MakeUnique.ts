// Repara un tablero para que `solution` sea su única solución: mientras exista una
// alternativa, pasa una de sus fichas (que no sea ficha de `solution`) a la región de
// una vecina, lo que deja la alternativa con dos fichas en una región y ninguna en otra.
import type { Random } from "../common/Random.js";
import { FindAlternative } from "./FindAlternative.js";

const MAX_ITERATIONS = 200;

// Devuelve el tablero reparado (una copia), o null si no se pudo reparar.
export const MakeUnique = (board: number[], solution: number[], rng: Random): number[] | null => {
  const size = Math.sqrt(board.length);
  if (!Number.isInteger(size) || size === 0 || solution.length !== size) {
    return null;
  }

  const result = [...board];

  // Vecinas 4-conexas de una celda.
  const neighbors = (cell: number): number[] => {
    const row = Math.floor(cell / size);
    const col = cell % size;
    const list: number[] = [];
    if (row > 0) list.push(cell - size);
    if (row < size - 1) list.push(cell + size);
    if (col > 0) list.push(cell - 1);
    if (col < size - 1) list.push(cell + 1);
    return list;
  };

  // Si la región de `cell` sigue siendo conexa sin esa celda (BFS desde otra celda suya).
  const staysConnected = (cell: number): boolean => {
    const region = result[cell]!;
    const remaining: number[] = [];
    for (let other = 0; other < result.length; other++) {
      if (other !== cell && result[other] === region) {
        remaining.push(other);
      }
    }
    if (remaining.length === 0) {
      return false;
    }

    const visited = new Uint8Array(result.length);
    visited[cell] = 1;
    visited[remaining[0]!] = 1;
    const queue = [remaining[0]!];
    let reached = 1;
    while (queue.length > 0) {
      const current = queue.pop()!;
      for (const next of neighbors(current)) {
        if (!visited[next] && result[next] === region) {
          visited[next] = 1;
          reached++;
          queue.push(next);
        }
      }
    }
    return reached === remaining.length;
  };

  for (let iteration = 0; iteration < MAX_ITERATIONS; iteration++) {
    const alternative = FindAlternative(result, solution);
    if (alternative === null) {
      return result;
    }

    // Fichas de la alternativa que no son fichas de `solution`, en orden aleatorio.
    // Como hay una ficha de `solution` por fila, ninguna de estas celdas lo es.
    const cells = rng.shuffle(
      alternative
        .map((col, row) => (col === solution[row] ? -1 : row * size + col))
        .filter((cell) => cell !== -1),
    );

    let moved = false;
    for (const cell of cells) {
      if (!staysConnected(cell)) {
        continue;
      }
      const targets = rng.shuffle(neighbors(cell).filter((next) => result[next] !== result[cell]));
      if (targets.length === 0) {
        continue;
      }
      result[cell] = result[targets[0]!]!;
      moved = true;
      break;
    }

    // Ninguna ficha de la alternativa admite el cambio.
    if (!moved) {
      return null;
    }
  }

  return null;
};
