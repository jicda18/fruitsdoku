export const FindSolutions = (board: number[], flat = false): number[][] => {
  const size = Math.sqrt(board.length);

  if (!Number.isInteger(size) || size === 0) {
    return [];
  }

  // Validar los identificadores de región.
  for (const region of board) {
    if (!Number.isInteger(region) || region < 0 || region >= size) {
      return [];
    }
  }

  const solutions: number[][] = [];
  const columns = new Uint8Array(size);
  const regions = new Uint8Array(size);
  const tokenColumns: number[] = [];

  function backtrack(row: number): void {
    // Se colocó un token en cada fila.
    if (row === size) {
      solutions.push([...tokenColumns]);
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

      // Colocar el token.
      columns[col] = 1;
      regions[region] = 1;
      tokenColumns.push(col);

      backtrack(row + 1);

      // Deshacer la elección para explorar otras soluciones.
      tokenColumns.pop();
      columns[col] = 0;
      regions[region] = 0;
    }
  }

  backtrack(0);

  return flat
    ? solutions.map((solution) => solution.map((col, row) => row * size + col))
    : solutions;
};
