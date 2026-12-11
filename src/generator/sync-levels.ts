// Punto de entrada de `pnpm sync-levels`: copia levels/levels.json a app/assets/levels.json
// para que la app Flutter lo use como asset. Crea app/assets/ si no existe.
import { copyFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

const SOURCE = fileURLToPath(new URL("../../levels/levels.json", import.meta.url));
const TARGET = fileURLToPath(new URL("../../app/assets/levels.json", import.meta.url));

try {
  mkdirSync(dirname(TARGET), { recursive: true });
  copyFileSync(SOURCE, TARGET);
  console.log(`Copiado ${SOURCE} → ${TARGET}`);
} catch (error) {
  console.error(`No se pudo copiar los niveles: ${(error as Error).message}`);
  process.exit(1);
}
