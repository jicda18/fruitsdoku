# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

Package manager is **pnpm** (pinned via `devEngines` in `package.json`).

- `pnpm dev`: run `src/main.ts` with `tsx` in watch mode with the Node inspector on. `.vscode/launch.json` "Debug dev" wraps this.
- `pnpm build`: type-check and compile `src/` to `dist/` with `tsc`.
- `pnpm start`: run the compiled `dist/main.js`.
- `pnpm generate [--seed N] [--max-attempts M]`: generate 30 unique-solution levels per difficulty (easy, medium, hard) with a seeded PRNG and write `levels/levels.json`. Defaults: seed 1, 200000 attempts. Exits 1 without writing if a difficulty cannot be filled. Same seed → byte-identical file.
- `pnpm verify-levels`: check `levels/levels.json` (well-formed boards, unique solution matching `FindSolutions`, `LogicSolver` technique matching the difficulty, steps, ordering, ids, no duplicates). Lists failures and exits 1 if any.
- `pnpm sync-levels`: copy `levels/levels.json` to `app/assets/levels.json` (the Flutter app's asset; the copy is committed). Run it after every `pnpm generate`.
- `pnpm render-icons`: render the brand SVGs in `app/assets/branding/` (`icon`, `icon_foreground`, `splash`) to PNG with `@resvg/resvg-js`. The PNGs are committed. Run it after changing the brand art, then regenerate the native icon and splash (see below).

The TypeScript code has no test runner, linter or formatter set up. `src/main.ts` is a scratch entry point: edit the hard-coded board there to try the functions.

### Flutter app (`app/`)

Run these from `app/`:

- `flutter run` (add `-d chrome` for Web): run the app on Android, iOS or Web.
- `flutter test`: unit tests of the logic and widget tests in `app/test/`.
- `flutter analyze`: static analysis with `flutter_lints`.
- `flutter build apk` / `flutter build web` / `flutter build ios --no-codesign` (macOS only).
- `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`: regenerate the launcher icon and the splash for Android, iOS and Web from `app/assets/branding/*.png`, using `flutter_launcher_icons.yaml` and `flutter_native_splash.yaml`. The generated native files are committed. `flutter_launcher_icons` wrongly changes `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` in `ios/Runner.xcodeproj/project.pbxproj`: discard that change with `git checkout -- ios/Runner.xcodeproj/project.pbxproj`.

## What it is

Fruitsdoku is a solver/validator for an N×N region-placement puzzle. The rules are: one token per row, one per column and one per colored region, and no two tokens may touch diagonally.

### Board representation (shared by all functions)

- A board is a **flat `number[]`** of length N² in row-major order (`index = row * N + col`). Callers build a 2D array and call `.flat()`.
- Each cell holds a **region id from `0` to `N-1`**. There are exactly N regions.

### `src/common/`

- `ValidateBoard(board)`: checks that a board is well formed: N is an integer ≥ 6, every id is in range, each region id forms **one 4-connected area** (BFS; an id that appears in two separate areas fails), and all N ids are used.
- `FindSolutions(board, flat = false)`: backtracks row by row and returns **all** solutions. It tracks used columns and regions in `Uint8Array`s and checks diagonal adjacency only against the previous row (one token per row makes that enough). It returns each solution as a column index per row, or as flat cell indices when `flat` is true. It does not call `ValidateBoard`; it only range-checks the ids.

### `app/` structure

The Flutter app (Android, iOS, Web; id `dev.cruxys.fruitsdoku`) is 100 % local and plays the levels from `app/assets/levels.json`. Material comes from the `material_ui` package. State uses `provider` with `ChangeNotifier`.

- `lib/models/`: `level.dart` (`Difficulty`, `Level`, `LevelsFile` parsing; it rejects any `version` other than 1) and `progress.dart` (saved progress and its JSON).
- `lib/logic/`: `board_rules.dart` (`CellMark`, tap cycle empty → cross → avocado, `conflicts`, `isSolved` by rules), `fingerprint.dart` (FNV-1a of the board, written by hand so it is stable on Web) and `unlock.dart` (level status and sequential unlock per difficulty).
- `lib/services/`: `levels_repository.dart` (loads the asset), `progress_store.dart` (`shared_preferences` key `fruitsdoku.progress.v1`) and `theme_store.dart` (key `fruitsdoku.theme.v1`, `"system"` | `"light"` | `"dark"`; an unknown value means `system`).
- `lib/state/`: `progress_controller.dart` (global progress, saved after every change), `game_controller.dart` (the game in progress) and `theme_controller.dart` (theme preference; the AppBar button on every screen cycles system → light → dark).
- `lib/theme/`: `app_theme.dart` (light and dark `ThemeData`; titles in Baloo 2, body text in Nunito, both bundled in `assets/fonts/` with their OFL licences), `palette.dart` (region colors for light and dark, difficulty colors, conflict red) and `motion.dart` (`reduceMotion` / `motionDuration`: every animation honours `MediaQuery.disableAnimations`).
- `lib/screens/`: home → level list → game. The level list and the game use `lib/widgets/brand_app_bar.dart` (avocado, «Fruitsdoku», the screen's context below and the theme button from `theme_toggle.dart`); the home AppBar only has the theme button, and «Fruitsdoku» sits under the big avocado in its header. `lib/widgets/loading_view.dart` is the loading screen (the avocado hops in a loop; the Web splash does the same hop with the `fruitsdoku-splash-motion` CSS block in `web/index.html`, which `flutter_native_splash:create` keeps). `lib/widgets/board_view.dart`: the board (rounded cells with a gap and no background of its own, conflict badge, sad avocado `assets/avocado_sad.svg`). `lib/widgets/victory_overlay.dart`: the win celebration (chain bounce and `confetti` from the centre and both top corners; the dialog appears `victoryDialogDelay` = 1200 ms later). Widget tests that win a level must `pump(victoryDialogDelay)` before looking for the dialog.
- Saved progress entries carry the board's fingerprint. Entries whose fingerprint no longer matches are dropped on load, so regenerating the levels only resets the levels that changed.

## Conventions

- ESM (`"type": "module"`, `module: nodenext`): relative imports **must use the `.js` extension** (`./common/FindSolutions.js`) even from `.ts` files.
- Strict tsconfig with `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes` and `verbatimModuleSyntax`. Indexed reads use `!` or `as number` where the bounds are known; use `import type` for type-only imports.
- `tsconfig` sets `"types": []`, so Node-specific globals such as `process` and `Buffer` are not typed unless `"node"` is added there.
- Code comments are written in **Spanish**; keep new comments in Spanish to match (TypeScript and Dart).
