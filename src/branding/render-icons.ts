// Punto de entrada de `pnpm render-icons`: convierte los SVG de marca de
// app/assets/branding/ a PNG para flutter_launcher_icons y flutter_native_splash.
import { readFileSync, writeFileSync } from "node:fs";
import { Resvg } from "@resvg/resvg-js";
import { renderFruitIcons } from "./render-fruit-icons.js";

const BRANDING = new URL("../../app/assets/branding/", import.meta.url);

// Cada SVG de marca y el lado en píxeles de su PNG.
const TARGETS: readonly { name: string; size: number }[] = [
  { name: "icon", size: 1024 },
  { name: "icon_foreground", size: 1024 },
  { name: "splash", size: 768 },
];

let failed = false;
for (const { name, size } of TARGETS) {
  try {
    const svg = readFileSync(new URL(`${name}.svg`, BRANDING), "utf8");
    const png = new Resvg(svg, {
      fitTo: { mode: "width", value: size },
      background: "rgba(0,0,0,0)",
    })
      .render()
      .asPng();
    writeFileSync(new URL(`${name}.png`, BRANDING), png);
    console.log(`${name}.png (${size}×${size})`);
  } catch (error) {
    console.error(`No se pudo generar ${name}.png: ${(error as Error).message}`);
    failed = true;
  }
}
renderFruitIcons();
if (failed) process.exit(1);
