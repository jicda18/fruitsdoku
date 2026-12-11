// Punto de entrada de `pnpm sync-levels`: copia levels/<dificultad>.json a
// app/assets/levels/ para que la app Flutter los use como assets. Crea la carpeta si no
// existe.
import { copyFileSync, mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { DIFFICULTIES } from "./Difficulty.js";
import { LevelsPath } from "./LevelsFile.js";

const TARGET_DIR = fileURLToPath(new URL("../../app/assets/levels/", import.meta.url));

try {
  mkdirSync(TARGET_DIR, { recursive: true });
  for (const difficulty of DIFFICULTIES) {
    const target = `${TARGET_DIR}${difficulty}.json`;
    copyFileSync(LevelsPath(difficulty), target);
    console.log(`Copiado ${LevelsPath(difficulty)} → ${target}`);
  }
} catch (error) {
  console.error(`No se pudo copiar los niveles: ${(error as Error).message}`);
  process.exit(1);
}
