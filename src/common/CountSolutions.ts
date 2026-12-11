// Cuenta las soluciones del tablero con el mismo backtracking que FindSolutions,
// pero sin guardarlas y deteniéndose al llegar a `limit`.
export const CountSolutions = (board: number[], limit: number): number => {
  const size = Math.sqrt(board.length);

  if (!Number.isInteger(size) || size === 0 || limit <= 0) {
    return 0;
  }

  // Validar los identificadores de región.
  for (const region of board) {
    if (!Number.isInteger(region) || region < 0 || region >= size) {
      return 0;
    }
  }

  const columns = new Uint8Array(size);
  const regions = new Uint8Array(size);
  const tokenColumns = new Int32Array(size);
  let count = 0;

  function backtrack(row: number): void {
    // Se colocó un token en cada fila.
    if (row === size) {
      count++;
      return;
    }

    for (let col = 0; col < size; col++) {
      const region = board[row * size + col]!;

      // Una columna o región ya tiene un token.
      if (columns[col] || regions[region]) {
        continue;
      }

      // Comprobar las diagonales de la fila anterior.
      if (row > 0 && Math.abs(col - tokenColumns[row - 1]!) === 1) {
        continue;
      }

      columns[col] = 1;
      regions[region] = 1;
      tokenColumns[row] = col;

      backtrack(row + 1);

      columns[col] = 0;
      regions[region] = 0;

      // Cortar en cuanto se alcanza el límite.
      if (count >= limit) {
        return;
      }
    }
  }

  backtrack(0);

  return count;
};
