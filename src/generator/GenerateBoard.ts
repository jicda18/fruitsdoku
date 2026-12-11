import type { Random } from "../common/Random.js";

// Coloca `size` fichas válidas (una por fila y columna, sin tocarse en diagonal)
// probando las columnas de cada fila en orden aleatorio. Devuelve la columna por fila.
const PlaceTokens = (size: number, rng: Random): number[] => {
  const columns = new Uint8Array(size);
  const tokenColumns: number[] = [];

  function backtrack(row: number): boolean {
    if (row === size) {
      return true;
    }

    const order = rng.shuffle(Array.from({ length: size }, (_, i) => i));

    for (const col of order) {
      if (columns[col]) {
        continue;
      }

      // Sin tocar en diagonal la ficha de la fila anterior.
      if (row > 0 && Math.abs(col - tokenColumns[row - 1]!) === 1) {
        continue;
      }

      columns[col] = 1;
      tokenColumns.push(col);

      if (backtrack(row + 1)) {
        return true;
      }

      tokenColumns.pop();
      columns[col] = 0;
    }

    return false;
  }

  backtrack(0);

  return tokenColumns;
};

// Tablero generado junto con la colocación de fichas que sirvió de semillas.
export interface GeneratedBoard {
  board: number[];
  tokens: number[]; // columna de la ficha por fila; es una solución del tablero
}

// Genera un tablero N×N bien formado: cada ficha es la semilla de una región y las
// regiones crecen por inundación aleatoria 4-conexa hasta cubrir todas las celdas.
export const GenerateBoard = (size: number, rng: Random): number[] =>
  GenerateBoardWithTokens(size, rng).board;

// Igual que GenerateBoard, pero devuelve también las fichas semilla.
export const GenerateBoardWithTokens = (size: number, rng: Random): GeneratedBoard => {
  const tokens = PlaceTokens(size, rng);
  const board = new Array<number>(size * size).fill(-1);

  // Frontera: pares [celda, región] candidatos a crecer.
  const frontier: [number, number][] = [];

  const pushNeighbors = (cell: number, region: number): void => {
    const row = Math.floor(cell / size);
    const col = cell % size;

    if (row > 0) frontier.push([cell - size, region]);
    if (row < size - 1) frontier.push([cell + size, region]);
    if (col > 0) frontier.push([cell - 1, region]);
    if (col < size - 1) frontier.push([cell + 1, region]);
  };

  // Sembrar una región por ficha.
  for (let row = 0; row < size; row++) {
    const cell = row * size + tokens[row]!;
    board[cell] = row;
    pushNeighbors(cell, row);
  }

  let remaining = size * size - size;

  while (remaining > 0 && frontier.length > 0) {
    // Sacar un elemento aleatorio de la frontera (intercambio con el último).
    const index = rng.int(0, frontier.length - 1);
    const [cell, region] = frontier[index]!;
    frontier[index] = frontier[frontier.length - 1]!;
    frontier.pop();

    if (board[cell] !== -1) {
      continue;
    }

    board[cell] = region;
    remaining--;
    pushNeighbors(cell, region);
  }

  return { board, tokens };
};
