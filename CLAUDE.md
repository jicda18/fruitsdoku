# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

Package manager is **pnpm** (pinned via `devEngines` in `package.json`).

- `pnpm dev`: run `src/main.ts` with `tsx` in watch mode with the Node inspector on. `.vscode/launch.json` "Debug dev" wraps this.
- `pnpm build`: type-check and compile `src/` to `dist/` with `tsc`.
- `pnpm start`: run the compiled `dist/main.js`.
- `pnpm generate --size S [--seed N] [--max-attempts M]`: incremental. It generates boards of size S (6 to 12, required) with a seeded PRNG, repairs each one to a unique solution with `MakeUnique`, drops the ones `LogicSolver` cannot solve without guessing and the duplicates (same board or same fingerprint), classifies the rest by score (see "Difficulty classification" below) and **adds** them to `levels/<difficulty>.json` (`easy`, `medium`, `hard`, `superHard`; a missing file starts empty). There is no quota. Format `version: 2`: `{ version, difficulty, seeds: [{seed, size}], levels: [{id, size, board, solution, steps, score}] }`, `board` and `solution` as comma-separated strings, one level per line, `id` = `BoardFingerprint(board)` (never changes, so adding levels keeps saved progress), `levels` sorted by score, then size, then `board`. Defaults: seed 1, 20000 attempts. No new boards is not an error. Repeating a seed and size changes nothing; the same sequence of runs on empty files gives byte-identical files. A 12×12 costs about 5 s per level, so run one size at a time.
- `pnpm verify-levels`: check the four `levels/<difficulty>.json` (`version` 2, `difficulty`, well-formed boards with size 6 to 12, unique solution matching `FindSolutions`, `steps` and `score` matching `LogicSolver`, `id` equal to `BoardFingerprint`, `Classify` matching the file's difficulty, order, no duplicates within a file or across files). Lists failures and exits 1 if any. It is slow with tens of thousands of levels.
- `pnpm calibrate-levels [--seed N] [--samples M]`: for each size from 6 to 12, generate, repair and solve boards until M are solved (default 500; use about 100 for 11 and 12, which take minutes), then print the score percentiles 10/25/50/75/90/98, the share needing technique 3, the share that needs guessing and the split by difficulty with the current thresholds. Use it to set `THRESHOLDS` and `WEIGHTS` in `src/generator/Difficulty.ts`; the current values and the output that justifies them are in the decisions of `specs/04-clasificacion-dificultad.md` and `specs/07-niveles-6-a-12-super-dificil.md`.
- `pnpm sync-levels`: copy `levels/<difficulty>.json` (four files) to `app/assets/levels/` (the Flutter app's assets; the copies are committed). Run it after every `pnpm generate`.
- `pnpm render-icons`: render the brand SVGs in `app/assets/branding/` (`icon`, `icon_foreground`, `splash`) to PNG with `@resvg/resvg-js`. The PNGs are committed. Run it after changing the brand art, then regenerate the native icon and splash (see below).
- `pnpm render-audio`: build the app's audio in `app/assets/audio/` from the manifest `audio/sources.json` (`version: 1`; one entry per `Sfx` plus `music`, each with either `source`, a CC0 original in `audio/src/` with `url`, `author` and `license`, plus an optional `trim`, or `synth`, synthesis parameters). Originals are trimmed, normalised with two-pass `loudnorm` and converted by **`ffmpeg`**, which must be on the PATH (`winget install ffmpeg`); without it the script exits 1 and says how to install it. Synth entries are written in Node with no dependencies. Sound effects come out as mono 44.1 kHz 16-bit `.wav`, the music as stereo 128 kbps AAC `music.m4a` (< 3 MB), and it also writes `CREDITS.txt`. The output is committed and reproducible (same manifest → same bytes). Currently the effects are synthesised and the music is MintoDog's «Cozy Puzzle In-Game 2» (OpenGameArt, CC0).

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

### `src/generator/`

- `GenerateBoard` / `GenerateBoardWithTokens(size, rng)`: place N valid tokens and grow one region from each by random 4-connected flood fill. The `WithTokens` variant also returns the seed tokens, which are always a solution of the board.
- `FindAlternative(board, solution)`: the first solution (column per row) different from `solution`, or `null`.
- `MakeUnique(board, solution, rng)`: up to 200 times, take an alternative solution, pick one of its tokens that is not a token of `solution` and move that cell to a 4-neighbour's region, as long as its own region stays connected. Cells of `solution` never change, so `solution` stays valid and each move kills that alternative. Returns the repaired copy, or `null`. It repairs only about 10 % of 10×10 boards, which is still enough.
- `LogicSolver(board)`: solves like a human, by technique levels (1 `single`, 2 `confinement`, 3 `group` and `contradiction`), without guessing. It returns `solved`, `maxTechnique`, `steps` and `uses`, the count of each technique (`group` split into `group2` for k = 2 and `groupN` for k ≥ 3; their sum is `steps`).

### Difficulty classification (`src/generator/Difficulty.ts`)

- `score` = Σ `uses[t] × WEIGHTS[t]`, with `WEIGHTS` = `single` 1, `confinement` 2, `group2` 4, `contradiction` 5, `groupN` 7.
- `Classify`: `score < THRESHOLDS.medium` (15) → easy, `score < THRESHOLDS.hard` (35) → medium; from there, `maxTechnique !== 3` → medium, `score < THRESHOLDS.superHard` (65) → hard, otherwise superHard. The size does not matter: each difficulty mixes sizes 6 to 12.
- Every valid board goes into the file of its difficulty. Boards that need guessing or cannot be repaired are discarded and not saved.

### `app/` structure

The Flutter app (Android, iOS, Web; id `dev.cruxys.fruitsdoku`) is 100 % local and plays the levels from `app/assets/levels/<difficulty>.json` (four files; `LevelsRepository.load()` reads them in parallel and decodes each with `compute`). Material comes from the `material_ui` package. State uses `provider` with `ChangeNotifier`.

- `lib/models/`: `level.dart` (`Difficulty`, `Level`, `LevelsFile` parsing; `Difficulty` has `easy`, `medium`, `hard` and `superHard` («Súper difícil»); `LevelsFile.fromJsons` takes one JSON per difficulty and rejects any `version` other than 2, a `difficulty` that does not match its file, malformed boards and repeated ids with `LevelsFormatException`; `Level.id` is the board fingerprint and `index` is the position in the score-sorted list, so «Nivel n» can change when levels are added; `score` is optional and not shown) and `progress.dart` (saved progress and its JSON; each entry has an optional `elapsedMs`, the time of the game in progress, which is 0 if it is missing, not an integer or negative, and `version` stays 1).
- `lib/logic/`: `board_rules.dart` (`CellMark`, tap cycle empty → cross → avocado, `conflicts`, `isSolved` by rules), `fingerprint.dart` (FNV-1a of the board, written by hand so it is stable on Web), `time_format.dart` (`formatElapsed`: `m:ss`, or `h:mm:ss` from one hour) and `unlock.dart` (level status `available`, `inProgress` or `completed`; there is no unlocking, every level is open).
- `lib/services/`: `levels_repository.dart` (loads the asset), `progress_store.dart` (`shared_preferences` key `fruitsdoku.progress.v1`) and `theme_store.dart` (key `fruitsdoku.theme.v1`, `"system"` | `"light"` | `"dark"`; an unknown value means `system`), `audio_prefs_store.dart` (key `fruitsdoku.audio.v1`, JSON `{"sfx": bool, "music": bool}`; a missing key, invalid JSON or a non-boolean field makes that field `true`) and `timer_prefs_store.dart` (key `fruitsdoku.timer.v1`, `"shown"` | `"hidden"`; a missing or unknown value means shown) and `audio_engine.dart` (`Sfx`, `Haptic`, the `AudioEngine` interface, `AudioplayersEngine`, which uses `audioplayers` and `HapticFeedback`, swallows every error and never vibrates on Web, and `registerAudioCredits()`, which adds `assets/audio/CREDITS.txt` to the licence page).
- `lib/state/`: `progress_controller.dart` (global progress, saved after every change), `game_controller.dart` (the game in progress; its clock reads `clock.now()` from the `clock` package, so tests drive it with the fake clock: `elapsed`, `resumeClock`, `pauseClock`, which saves only if there is a game, `restart` resets it to 0, winning freezes it) and `timer_prefs_controller.dart` (show or hide the timer; `FruitsdokuApp` takes an optional `timerPrefsStore`) and `theme_controller.dart` (theme preference; the AppBar button on every screen cycles system → light → dark) and `audio_controller.dart` (`AudioController`: sound-effect and music preferences, `play(sfx, haptic:)` that does nothing when effects are off, `duckForVictory()` that drops the music to `duckedVolume` for `duckDuration`, music paused on `paused`/`hidden` and resumed on `resumed`, and on Web the music waits for `unlock()`, called by a root `Listener` on the first `PointerDown`). `FruitsdokuApp` takes optional `audioEngine` and `audioPrefsStore`.
- `lib/theme/`: `app_theme.dart` (light and dark `ThemeData`; titles in Baloo 2, body text in Nunito, both bundled in `assets/fonts/` with their OFL licences), `palette.dart` (12 region colors for light and dark, difficulty colors, conflict red) and `motion.dart` (`reduceMotion` / `motionDuration`: every animation honours `MediaQuery.disableAnimations`).
- `lib/screens/`: home (four difficulty cards with `completed/total`) → level list (`GridView.builder`, 5 columns, every level of the difficulty ordered by score; only the first 30 tiles animate in) → game, and the tutorial (`tutorial_screen.dart`: five swipeable pages with a 5×5 example board each, from `lib/tutorial/tutorial_pages.dart`, which `BoardView(enabled: false)` draws with a fake `Level`; opened only by the `help` button in the home AppBar, never on its own; keys `tutorial-skip`, `tutorial-next`, `tutorial-done`). The level list and the game use `lib/widgets/brand_app_bar.dart` (avocado, «Fruitsdoku», the screen's context below and, after the screen's own actions, the sound-effect, music and theme buttons from `audio_toggles.dart` (`sfx-toggle`, `music-toggle`) and `theme_toggle.dart`); the home AppBar only has those three buttons, and «Fruitsdoku» sits under the big avocado in its header. `lib/widgets/loading_view.dart` is the loading screen (the avocado hops in a loop; the Web splash does the same hop with the `fruitsdoku-splash-motion` CSS block in `web/index.html`, which `flutter_native_splash:create` keeps). `lib/widgets/board_view.dart`: the board (rounded cells with a gap and no background of its own, conflict badge, sad avocado `assets/avocado_sad.svg`). `lib/widgets/victory_overlay.dart`: the win celebration (chain bounce and `confetti` from the centre and both top corners; the dialog appears `victoryDialogDelay` = 1200 ms later). Widget tests that win a level must `pump(victoryDialogDelay)` before looking for the dialog.
- Sounds: `game_screen.dart` picks the cell effect from the new mark (`cross`, `place` + light vibration, `conflict` + medium when the tapped cell is in conflict, `clear`); the winning tap plays `victory` + heavy instead and ducks the music. Difficulty cards, level tiles, restart, the victory dialog's buttons and the AppBar buttons play `tap` (the sound-effect button only when switching on). `Sfx.locked` still exists in the engine but nothing uses it.
- The game screen has an info bar, `lib/widgets/game_hud.dart`: the avocado counter `placed/total` (`avocado-count`, counts every avocado, in conflict or not) on the left and the timer (`timer`, `timer-text`) on the right. Tapping the timer hides or shows it and plays `tap`; hidden it keeps counting. Its `Timer.periodic` exists only while the timer is visible and the level is unsolved. The victory dialog shows «Tiempo: m:ss» (`victory-time`), even with the timer hidden. Widget tests that need the time use `pump(Duration)`.
- Tests never play audio: every test that builds `FruitsdokuApp` passes a `FakeAudioEngine` (`test/support/fake_audio_engine.dart`, which records each call in `calls`; `pumpApp(tester, audio: ...)` takes one).
- Saved progress entries carry the board's fingerprint. Entries whose fingerprint no longer matches are dropped on load, so regenerating the levels only resets the levels that changed.

## Conventions

- ESM (`"type": "module"`, `module: nodenext`): relative imports **must use the `.js` extension** (`./common/FindSolutions.js`) even from `.ts` files.
- Strict tsconfig with `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes` and `verbatimModuleSyntax`. Indexed reads use `!` or `as number` where the bounds are known; use `import type` for type-only imports.
- `tsconfig` sets `"types": []`, so Node-specific globals such as `process` and `Buffer` are not typed unless `"node"` is added there.
- Code comments are written in **Spanish**; keep new comments in Spanish to match (TypeScript and Dart).
