// Iconos y splash de cada fruta (SPEC 10), compuestos a partir de su dibujo de
// app/assets/fruits/. El aguacate conserva los recursos de la marca original,
// que generan flutter_launcher_icons y flutter_native_splash.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { Resvg } from "@resvg/resvg-js";

const APP = new URL("../../app/", import.meta.url);
const RES = new URL("android/app/src/main/res/", APP);
const WEB = new URL("web/fruits/", APP);

// Cada fruta y el color de fondo de su icono, elegido para que contraste.
export const FRUIT_ICONS: Readonly<Record<string, string>> = {
  strawberry: "#FFD9D2",
  lemon: "#7FBF5A",
  cherry: "#FFD6E0",
  grape: "#E6D4F7",
  orange: "#FFF0C9",
  mango: "#BFE3A0",
  pineapple: "#8FD3E8",
  watermelon: "#FFF0C9",
  banana: "#7FC6D9",
  dragonfruit: "#FFE3EF",
  coconut: "#8FDCE0",
  apple: "#FFF0C9",
  kiwi: "#FFE9B8",
  peach: "#CDEBB0",
  pear: "#FFD9B0",
};

// Densidades de Android y su escala respecto a mdpi.
const DENSITIES: readonly [string, number][] = [
  ["mdpi", 1],
  ["hdpi", 1.5],
  ["xhdpi", 2],
  ["xxhdpi", 3],
  ["xxxhdpi", 4],
];

// Contenido del SVG de una fruta, sin la etiqueta raíz.
function fruitArt(name: string): string {
  const svg = readFileSync(new URL(`assets/fruits/${name}.svg`, APP), "utf8");
  return svg.slice(svg.indexOf(">") + 1, svg.lastIndexOf("</svg>"));
}

function svgOf(body: string): string {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">${body}</svg>`;
}

function writePng(url: URL, svg: string, size: number): void {
  mkdirSync(new URL("./", url), { recursive: true });
  const png = new Resvg(svg, {
    fitTo: { mode: "width", value: size },
    background: "rgba(0,0,0,0)",
  })
    .render()
    .asPng();
  writeFileSync(url, png);
}

export function renderFruitIcons(): void {
  for (const [name, color] of Object.entries(FRUIT_ICONS)) {
    const art = fruitArt(name);
    // Icono completo: fondo redondeado y fruta, para Android antiguo y el favicon.
    const icon = svgOf(
      `<rect width="100" height="100" rx="22" fill="${color}"/>` +
        `<g transform="translate(14 14) scale(0.72)">${art}</g>`,
    );
    // Primer plano del icono adaptativo, dentro de la zona segura central.
    const foreground = svgOf(`<g transform="translate(22 22) scale(0.56)">${art}</g>`);
    const splash = svgOf(`<g transform="translate(10 10) scale(0.8)">${art}</g>`);

    for (const [density, scale] of DENSITIES) {
      writePng(new URL(`mipmap-${density}/ic_fruit_${name}.png`, RES), icon, 48 * scale);
      writePng(new URL(`drawable-${density}/ic_fruit_${name}_fg.png`, RES), foreground, 108 * scale);
    }
    writeFileSync(
      new URL(`mipmap-anydpi-v26/ic_fruit_${name}.xml`, RES),
      `<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@color/ic_fruit_${name}_background"/>
  <foreground android:drawable="@drawable/ic_fruit_${name}_fg"/>
</adaptive-icon>
`,
    );
    writePng(new URL(`${name}.png`, WEB), splash, 768);
    writePng(new URL(`${name}-192.png`, WEB), icon, 192);
  }

  const colors = Object.entries(FRUIT_ICONS)
    .map(([name, color]) => `    <color name="ic_fruit_${name}_background">${color}</color>`)
    .join("\n");
  writeFileSync(
    new URL("values/fruit_icon_colors.xml", RES),
    `<?xml version="1.0" encoding="utf-8"?>\n<resources>\n${colors}\n</resources>\n`,
  );
  console.log(`iconos y splash de ${Object.keys(FRUIT_ICONS).length} frutas`);
}
