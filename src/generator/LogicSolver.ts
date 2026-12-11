// Solver «humano»: resuelve el tablero aplicando técnicas lógicas por niveles,
// sin adivinar, y mide la técnica más avanzada que necesita.

export type Technique = 1 | 2 | 3;

// Nombre de cada técnica para contar sus aplicaciones. `group` se divide según k:
// `group2` para k = 2 y `groupN` para k ≥ 3.
export type TechniqueName = "single" | "confinement" | "group2" | "groupN" | "contradiction";

export const TECHNIQUE_NAMES: readonly TechniqueName[] = [
  "single",
  "confinement",
  "group2",
  "groupN",
  "contradiction",
];

// Contador de aplicaciones a cero.
const emptyUses = (): Record<TechniqueName, number> => ({
  single: 0,
  confinement: 0,
  group2: 0,
  groupN: 0,
  contradiction: 0,
});

export interface LogicResult {
  solved: boolean; // false: hace falta adivinar, el tablero se descarta
  maxTechnique: Technique;
  steps: number; // aplicaciones de técnicas que colocaron una ficha o eliminaron algún candidato
  uses: Record<TechniqueName, number>; // aplicaciones de cada técnica; su suma es steps
  solution: number[]; // solo si solved; columna por fila
}

// Estados de una celda.
const CANDIDATE = 0;
const TOKEN = 1;
const BLOCKED = 2;

export const LogicSolver = (board: number[]): LogicResult => {
  const size = Math.sqrt(board.length);
  const unsolved: LogicResult = {
    solved: false,
    maxTechnique: 1,
    steps: 0,
    uses: emptyUses(),
    solution: [],
  };

  if (!Number.isInteger(size) || size === 0) {
    return unsolved;
  }

  for (const region of board) {
    if (!Number.isInteger(region) || region < 0 || region >= size) {
      return unsolved;
    }
  }

  const cells = new Uint8Array(board.length);

  // Unidades: filas [0, N), columnas [N, 2N) y regiones [2N, 3N).
  const ROW = 0;
  const COL = size;
  const REGION = 2 * size;
  const units: number[][] = Array.from({ length: 3 * size }, () => []);
  for (let cell = 0; cell < board.length; cell++) {
    units[ROW + Math.floor(cell / size)]!.push(cell);
    units[COL + (cell % size)]!.push(cell);
    units[REGION + board[cell]!]!.push(cell);
  }
  const unitHasToken = new Uint8Array(3 * size);

  const rowOf = (cell: number): number => Math.floor(cell / size);
  const colOf = (cell: number): number => cell % size;
  const regionOf = (cell: number): number => board[cell]!;

  // Celdas que quedan bloqueadas al colocar una ficha en `cell`:
  // su fila, su columna, su región y sus 8 vecinas.
  const affectedBy = (cell: number): number[] => {
    const row = rowOf(cell);
    const col = colOf(cell);
    const result = [
      ...units[ROW + row]!,
      ...units[COL + col]!,
      ...units[REGION + regionOf(cell)]!,
    ];
    for (let dr = -1; dr <= 1; dr++) {
      for (let dc = -1; dc <= 1; dc++) {
        const r = row + dr;
        const c = col + dc;
        if (r >= 0 && r < size && c >= 0 && c < size) {
          result.push(r * size + c);
        }
      }
    }
    return result;
  };

  const candidatesOf = (unit: number): number[] =>
    units[unit]!.filter((cell) => cells[cell] === CANDIDATE);

  let placed = 0;

  // Coloca una ficha y bloquea automáticamente lo que afecta (no cuenta como paso propio).
  const place = (cell: number): void => {
    for (const other of affectedBy(cell)) {
      if (cells[other] === CANDIDATE) {
        cells[other] = BLOCKED;
      }
    }
    cells[cell] = TOKEN;
    unitHasToken[ROW + rowOf(cell)] = 1;
    unitHasToken[COL + colOf(cell)] = 1;
    unitHasToken[REGION + regionOf(cell)] = 1;
    placed++;
  };

  // Técnica 1 — single: una fila, columna o región con un solo candidato.
  const single = (): boolean => {
    for (let unit = 0; unit < 3 * size; unit++) {
      if (unitHasToken[unit]) {
        continue;
      }
      const candidates = candidatesOf(unit);
      if (candidates.length === 1) {
        place(candidates[0]!);
        return true;
      }
    }
    return false;
  };

  // Bloquea los candidatos de `unit` que no están en `keep`. Devuelve si eliminó alguno.
  const eliminateExcept = (unit: number, keep: (cell: number) => boolean): boolean => {
    let changed = false;
    for (const cell of units[unit]!) {
      if (cells[cell] === CANDIDATE && !keep(cell)) {
        cells[cell] = BLOCKED;
        changed = true;
      }
    }
    return changed;
  };

  // Técnica 2 — confinement: si todos los candidatos de una región están en una sola
  // fila o columna, se eliminan los demás candidatos de esa fila o columna. Y a la
  // inversa: si los de una fila o columna están en una sola región, se eliminan los
  // demás candidatos de esa región.
  const confinement = (): boolean => {
    // Región → fila o columna.
    for (let region = 0; region < size; region++) {
      if (unitHasToken[REGION + region]) {
        continue;
      }
      const candidates = candidatesOf(REGION + region);
      if (candidates.length === 0) {
        continue;
      }
      const row = rowOf(candidates[0]!);
      if (candidates.every((cell) => rowOf(cell) === row)) {
        if (eliminateExcept(ROW + row, (cell) => regionOf(cell) === region)) {
          return true;
        }
      }
      const col = colOf(candidates[0]!);
      if (candidates.every((cell) => colOf(cell) === col)) {
        if (eliminateExcept(COL + col, (cell) => regionOf(cell) === region)) {
          return true;
        }
      }
    }

    // Fila o columna → región.
    for (let unit = ROW; unit < REGION; unit++) {
      if (unitHasToken[unit]) {
        continue;
      }
      const candidates = candidatesOf(unit);
      if (candidates.length === 0) {
        continue;
      }
      const region = regionOf(candidates[0]!);
      if (candidates.every((cell) => regionOf(cell) === region)) {
        if (eliminateExcept(REGION + region, (cell) => units[unit]!.includes(cell))) {
          return true;
        }
      }
    }

    return false;
  };

  const popcount = (mask: number): number => {
    let count = 0;
    while (mask) {
      mask &= mask - 1;
      count++;
    }
    return count;
  };

  // Busca k unidades de origen (sin ficha) cuyos candidatos caben en exactamente k
  // unidades de destino, y elimina los demás candidatos de esas unidades de destino.
  // `source` y `target` son el desplazamiento de la dimensión (ROW, COL o REGION).
  const groupBetween = (
    k: number,
    source: number,
    sourceIndex: (cell: number) => number,
    target: number,
    targetIndex: (cell: number) => number,
  ): boolean => {
    // Unidades de origen activas y la máscara de destinos de sus candidatos.
    const active: number[] = [];
    const masks: number[] = [];
    for (let index = 0; index < size; index++) {
      if (unitHasToken[source + index]) {
        continue;
      }
      let mask = 0;
      for (const cell of candidatesOf(source + index)) {
        mask |= 1 << targetIndex(cell);
      }
      active.push(index);
      masks.push(mask);
    }

    if (k >= active.length) {
      return false;
    }

    for (let subset = 1; subset < 1 << active.length; subset++) {
      if (popcount(subset) !== k) {
        continue;
      }

      let union = 0;
      const chosen = new Set<number>();
      for (let bit = 0; bit < active.length; bit++) {
        if (subset & (1 << bit)) {
          union |= masks[bit]!;
          chosen.add(active[bit]!);
        }
      }

      if (popcount(union) !== k) {
        continue;
      }

      let changed = false;
      for (let index = 0; index < size; index++) {
        if (union & (1 << index)) {
          if (eliminateExcept(target + index, (cell) => chosen.has(sourceIndex(cell)))) {
            changed = true;
          }
        }
      }
      if (changed) {
        return true;
      }
    }

    return false;
  };

  // Técnica 3 — group: k regiones (2 ≤ k < N) cuyos candidatos caben en exactamente
  // k filas o k columnas, y a la inversa, k filas o columnas que caben en k regiones.
  // Devuelve el k que aplicó, o 0 si no hubo cambios.
  const group = (): number => {
    for (let k = 2; k < size; k++) {
      if (
        groupBetween(k, REGION, regionOf, ROW, rowOf) ||
        groupBetween(k, REGION, regionOf, COL, colOf) ||
        groupBetween(k, ROW, rowOf, REGION, regionOf) ||
        groupBetween(k, COL, colOf, REGION, regionOf)
      ) {
        return k;
      }
    }
    return 0;
  };

  // Técnica 3 — contradiction: si colocar una ficha en un candidato dejaría sin
  // candidatos alguna fila, columna o región (efecto inmediato), ese candidato se elimina.
  const contradiction = (): boolean => {
    const marked = new Uint8Array(board.length);

    for (let cell = 0; cell < board.length; cell++) {
      if (cells[cell] !== CANDIDATE) {
        continue;
      }

      marked.fill(0);
      for (const other of affectedBy(cell)) {
        marked[other] = 1;
      }

      const own = [ROW + rowOf(cell), COL + colOf(cell), REGION + regionOf(cell)];

      for (let unit = 0; unit < 3 * size; unit++) {
        if (unitHasToken[unit] || own.includes(unit)) {
          continue;
        }
        if (candidatesOf(unit).every((other) => marked[other])) {
          cells[cell] = BLOCKED;
          return true;
        }
      }
    }

    return false;
  };

  // Técnicas por nivel; en cada paso se aplica la de menor nivel que produzca cambios.
  // Cada una devuelve el nombre con el que se cuenta su aplicación, o null si no cambió nada.
  const techniques: [Technique, () => TechniqueName | null][] = [
    [1, () => (single() ? "single" : null)],
    [2, () => (confinement() ? "confinement" : null)],
    [
      3,
      () => {
        const k = group();
        return k === 0 ? null : k === 2 ? "group2" : "groupN";
      },
    ],
    [3, () => (contradiction() ? "contradiction" : null)],
  ];

  // Alguna unidad sin ficha se ha quedado sin candidatos: el tablero no tiene solución.
  const isDead = (): boolean => {
    for (let unit = 0; unit < 3 * size; unit++) {
      if (!unitHasToken[unit] && candidatesOf(unit).length === 0) {
        return true;
      }
    }
    return false;
  };

  let steps = 0;
  let maxTechnique: Technique = 1;
  const uses = emptyUses();

  while (placed < size) {
    if (isDead()) {
      return { ...unsolved, maxTechnique, steps, uses };
    }

    let changed = false;
    for (const [level, apply] of techniques) {
      const name = apply();
      if (name !== null) {
        steps++;
        uses[name]++;
        if (level > maxTechnique) {
          maxTechnique = level;
        }
        changed = true;
        break;
      }
    }

    // Ninguna técnica avanza: haría falta adivinar.
    if (!changed) {
      return { ...unsolved, maxTechnique, steps, uses };
    }
  }

  // Columna de la ficha en cada fila.
  const solution = new Array<number>(size).fill(-1);
  for (let cell = 0; cell < board.length; cell++) {
    if (cells[cell] === TOKEN) {
      solution[rowOf(cell)] = colOf(cell);
    }
  }

  return { solved: true, maxTechnique, steps, uses, solution };
};
