export const ValidateBoard = (board: number[]): boolean => {
  const size = Math.sqrt(board.length);

  if (size < 6 || !Number.isInteger(size)) return false;

  const visited = new Uint8Array(board.length);
  const foundRegion = new Uint8Array(size);
  const queue: number[] = [];

  for (let index = 0; index < board.length; index++) {
    const key = board[index] as number;

    if (key < 0 || key >= size || !Number.isInteger(key)) {
      return false;
    }

    if (visited[index]) {
      continue;
    }

    // Este valor ya tenía otra región desconectada.
    if (foundRegion[key]) {
      return false;
    }
    foundRegion[key] = 1;

    // BFS: explorar toda la región conectada.
    queue.length = 0;
    queue.push(index);
    visited[index] = 1;

    for (let head = 0; head < queue.length; head++) {
      const current = queue[head] as number;
      const row = Math.floor(current / size);
      const col = current % size;

      const neighbors = [
        row > 0 ? current - size : -1, // up
        row < size - 1 ? current + size : -1, // down
        col > 0 ? current - 1 : -1, // left
        col < size - 1 ? current + 1 : -1, // rigth
      ];

      for (const next of neighbors) {
        if (next === -1 || visited[next]) {
          continue;
        }

        if (board[next] !== key) {
          continue;
        }

        visited[next] = 1;
        queue.push(next);
      }
    }
  }

  // Exigir que aparezcan todos los valores de 0 a size - 1.
  for (let value = 0; value < size; value++) {
    if (!foundRegion[value]) {
      return false;
    }
  }

  return true;
};
