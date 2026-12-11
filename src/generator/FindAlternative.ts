// Busca una solución del tablero distinta de `solution` con el mismo backtracking que
// CountSolutions, y se detiene en la primera. Devuelve la columna por fila, o null si
// `solution` es la única.
export const FindAlternative = (board: number[], solution: number[]): number[] | null => {
  const size = Math.sqrt(board.length);

  if (!Number.isInteger(size) || size === 0) {
    return null;
  }

  // Validar los identificadores de región.
  for (const region of board) {
    if (!Number.isInteger(region) || region < 0 || region >= size) {
      return null;
    }
  }

  const columns = new Uint8Array(size);
  const regions = new Uint8Array(size);
  const tokenColumns = new Int32Array(size);

  // `differs`: si alguna fila ya colocada se aparta de `solution`.
  function backtrack(row: number, differs: boolean): boolean {
    if (row === size) {
      return differs;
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

      const found = backtrack(row + 1, differs || col !== solution[row]);

      columns[col] = 0;
      regions[region] = 0;

      if (found) {
        return true;
      }
    }

    return false;
  }

  return backtrack(0, false) ? Array.from(tokenColumns) : null;
};
