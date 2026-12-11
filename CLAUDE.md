# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

Package manager is **pnpm** (pinned via `devEngines` in `package.json`).

- `pnpm dev`: run `src/main.ts` with `tsx` in watch mode with the Node inspector on. `.vscode/launch.json` "Debug dev" wraps this.
- `pnpm build`: type-check and compile `src/` to `dist/` with `tsc`.
- `pnpm start`: run the compiled `dist/main.js`.
- `pnpm generate [--seed N] [--max-attempts M]`: generate 30 unique-solution levels per difficulty (easy, medium, hard) with a seeded PRNG and write `levels/levels.json`. Defaults: seed 1, 200000 attempts. Exits 1 without writing if a difficulty cannot be filled. Same seed → byte-identical file.
- `pnpm verify-levels`: check `levels/levels.json` (well-formed boards, unique solution matching `FindSolutions`, `LogicSolver` technique matching the difficulty, steps, ordering, ids, no duplicates). Lists failures and exits 1 if any.

There is no test runner, linter or formatter set up. `src/main.ts` is a scratch entry point: edit the hard-coded board there to try the functions.

## What it is

Fruitsdoku is a solver/validator for an N×N region-placement puzzle. The rules are: one token per row, one per column and one per colored region, and no two tokens may touch diagonally.

### Board representation (shared by all functions)

- A board is a **flat `number[]`** of length N² in row-major order (`index = row * N + col`). Callers build a 2D array and call `.flat()`.
- Each cell holds a **region id from `0` to `N-1`**. There are exactly N regions.

### `src/common/`

- `ValidateBoard(board)`: checks that a board is well formed: N is an integer ≥ 6, every id is in range, each region id forms **one 4-connected area** (BFS; an id that appears in two separate areas fails), and all N ids are used.
- `FindSolutions(board, flat = false)`: backtracks row by row and returns **all** solutions. It tracks used columns and regions in `Uint8Array`s and checks diagonal adjacency only against the previous row (one token per row makes that enough). It returns each solution as a column index per row, or as flat cell indices when `flat` is true. It does not call `ValidateBoard`; it only range-checks the ids.

## Conventions

- ESM (`"type": "module"`, `module: nodenext`): relative imports **must use the `.js` extension** (`./common/FindSolutions.js`) even from `.ts` files.
- Strict tsconfig with `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes` and `verbatimModuleSyntax`. Indexed reads use `!` or `as number` where the bounds are known; use `import type` for type-only imports.
- `tsconfig` sets `"types": []`, so Node-specific globals such as `process` and `Buffer` are not typed unless `"node"` is added there.
- Code comments are written in **Spanish**; keep new comments in Spanish to match.
