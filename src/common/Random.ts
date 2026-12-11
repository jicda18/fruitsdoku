// Generador pseudoaleatorio con semilla (mulberry32), para que la generación sea reproducible.
export interface Random {
  // Número en [0, 1).
  next(): number;
  // Entero en [min, max], ambos incluidos.
  int(min: number, max: number): number;
  // Baraja el array en su sitio (Fisher-Yates) y lo devuelve.
  shuffle<T>(array: T[]): T[];
}

export const CreateRandom = (seed: number): Random => {
  let state = seed >>> 0;

  const next = (): number => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };

  const int = (min: number, max: number): number =>
    min + Math.floor(next() * (max - min + 1));

  const shuffle = <T>(array: T[]): T[] => {
    for (let i = array.length - 1; i > 0; i--) {
      const j = int(0, i);
      const tmp = array[i] as T;
      array[i] = array[j] as T;
      array[j] = tmp;
    }
    return array;
  };

  return { next, int, shuffle };
};
