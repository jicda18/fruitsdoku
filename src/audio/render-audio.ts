// Punto de entrada de `pnpm render-audio`: lee audio/sources.json y escribe en
// app/assets/audio/ cada efecto y la música, además de CREDITS.txt.
// Las entradas con `source` se recortan, normalizan (loudnorm) y convierten con
// ffmpeg; las entradas con `synth` se sintetizan aquí como WAV mono de 44,1 kHz
// y 16 bits. Los efectos salen en .wav y la música en .m4a (AAC, 128 kbps).
// Mismo manifiesto → archivos idénticos byte a byte.
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = new URL("../../", import.meta.url);
const MANIFEST = new URL("audio/sources.json", ROOT);
const OUT = new URL("app/assets/audio/", ROOT);

const SAMPLE_RATE = 44100;

type Wave = "sine" | "square" | "triangle" | "sawtooth";

// Un tono con barrido de frecuencia.
interface SynthTone {
  wave: Wave;
  freqStart: number;
  freqEnd: number;
  duration: number; // segundos
}

// Una o varias voces que tocan notas a un tempo dado. "-" es un silencio.
interface SynthVoice {
  wave: Wave;
  gain?: number;
  notes: [string, number][]; // [nota, pulsos]
}
interface SynthSequence {
  bpm: number;
  voices: SynthVoice[];
}

type Synth = SynthTone | SynthSequence;

interface Source {
  file: string;
  url: string;
  author: string;
  license: string;
}

interface Entry {
  id: string;
  kind: "sfx" | "music";
  source?: Source;
  synth?: Synth;
  trim?: { start: number; end: number };
}

interface Manifest {
  version: number;
  entries: Entry[];
}

// Ataque y caída de cada nota, para evitar chasquidos.
const ATTACK = 0.005;
const RELEASE_FRACTION = 0.35;

// Valor de la onda en la fase dada (en ciclos).
const oscillator = (wave: Wave, phase: number): number => {
  const p = phase - Math.floor(phase);
  switch (wave) {
    case "sine":
      return Math.sin(2 * Math.PI * p);
    case "square":
      // Algo suavizada para que no suene tan áspera.
      return Math.tanh(4 * Math.sin(2 * Math.PI * p)) * 0.6;
    case "triangle":
      return 1 - 4 * Math.abs(p - 0.5);
    case "sawtooth":
      return 2 * p - 1;
  }
};

// Envolvente: subida lineal corta y caída exponencial hasta el final.
const envelope = (t: number, duration: number): number => {
  if (t < ATTACK) return t / ATTACK;
  const releaseStart = duration * (1 - RELEASE_FRACTION);
  if (t < releaseStart) return 1;
  const x = (t - releaseStart) / (duration - releaseStart);
  return Math.max(0, (1 - x) * Math.exp(-3 * x));
};

// Suma en `out` un tono que empieza en el instante `start`.
const addTone = (
  out: Float64Array,
  start: number,
  wave: Wave,
  freqStart: number,
  freqEnd: number,
  duration: number,
  gain: number,
): void => {
  const first = Math.round(start * SAMPLE_RATE);
  const count = Math.round(duration * SAMPLE_RATE);
  let phase = 0;
  for (let i = 0; i < count && first + i < out.length; i++) {
    const t = i / SAMPLE_RATE;
    // Barrido exponencial, que suena más natural que el lineal.
    const freq = freqStart * Math.pow(freqEnd / freqStart, t / duration);
    phase += freq / SAMPLE_RATE;
    out[first + i]! += oscillator(wave, phase) * envelope(t, duration) * gain;
  }
};

const NOTE_INDEX: Record<string, number> = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };

// "A4" → 440 Hz. Admite sostenidos ("F#4") y bemoles ("Bb3").
const noteFrequency = (note: string): number => {
  const match = /^([A-G])([#b]?)(-?\d)$/.exec(note);
  if (!match) throw new Error(`Nota no válida: ${note}`);
  const [, letter, accidental, octave] = match;
  let semitone = NOTE_INDEX[letter!]!;
  if (accidental === "#") semitone += 1;
  if (accidental === "b") semitone -= 1;
  const midi = 12 * (Number(octave) + 1) + semitone;
  return 440 * Math.pow(2, (midi - 69) / 12);
};

const synthesize = (synth: Synth): Float64Array => {
  if ("voices" in synth) {
    const beat = 60 / synth.bpm;
    const beats = Math.max(...synth.voices.map((v) => v.notes.reduce((s, [, b]) => s + b, 0)));
    const out = new Float64Array(Math.round(beats * beat * SAMPLE_RATE));
    for (const voice of synth.voices) {
      let at = 0;
      for (const [note, length] of voice.notes) {
        if (note !== "-") {
          const freq = noteFrequency(note);
          addTone(out, at * beat, voice.wave, freq, freq, length * beat, voice.gain ?? 1);
        }
        at += length;
      }
    }
    return out;
  }
  const out = new Float64Array(Math.round(synth.duration * SAMPLE_RATE));
  addTone(out, 0, synth.wave, synth.freqStart, synth.freqEnd, synth.duration, 1);
  return out;
};

// Iguala el volumen percibido por RMS, sin dejar que el pico pase de 0,95.
const normalize = (samples: Float64Array, targetRms: number): void => {
  let sum = 0;
  let peak = 0;
  for (const s of samples) {
    sum += s * s;
    peak = Math.max(peak, Math.abs(s));
  }
  const rms = Math.sqrt(sum / samples.length);
  if (rms === 0) return;
  const gain = Math.min(targetRms / rms, 0.95 / peak);
  for (let i = 0; i < samples.length; i++) samples[i]! *= gain;
};

// WAV PCM mono de 16 bits.
const encodeWav = (samples: Float64Array): Buffer => {
  const data = samples.length * 2;
  const buffer = Buffer.alloc(44 + data);
  buffer.write("RIFF", 0, "ascii");
  buffer.writeUInt32LE(36 + data, 4);
  buffer.write("WAVE", 8, "ascii");
  buffer.write("fmt ", 12, "ascii");
  buffer.writeUInt32LE(16, 16);
  buffer.writeUInt16LE(1, 20); // PCM
  buffer.writeUInt16LE(1, 22); // mono
  buffer.writeUInt32LE(SAMPLE_RATE, 24);
  buffer.writeUInt32LE(SAMPLE_RATE * 2, 28);
  buffer.writeUInt16LE(2, 32);
  buffer.writeUInt16LE(16, 34);
  buffer.write("data", 36, "ascii");
  buffer.writeUInt32LE(data, 40);
  for (let i = 0; i < samples.length; i++) {
    const s = Math.max(-1, Math.min(1, samples[i]!));
    buffer.writeInt16LE(Math.round(s * 32767), 44 + i * 2);
  }
  return buffer;
};

// Volumen RMS objetivo: la música queda por debajo de los efectos.
const TARGET_RMS = { sfx: 0.2, music: 0.12 } as const;

const outputName = (entry: Entry): string =>
  `${entry.id}.${entry.kind === "music" ? "m4a" : "wav"}`;

// Sonoridad objetivo de loudnorm (LUFS), coherente con TARGET_RMS.
const TARGET_LUFS = { sfx: -16, music: -20 } as const;

// Opciones que quitan metadatos variables (versión, fecha) de la salida.
const BITEXACT = ["-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact"];

const runFfmpeg = (args: string[]): string => {
  const result = spawnSync("ffmpeg", ["-hide_banner", "-nostdin", "-y", ...args], {
    encoding: "utf8",
  });
  if (result.status !== 0) {
    throw new Error(`ffmpeg falló: ${result.stderr.trim().split("\n").slice(-3).join(" | ")}`);
  }
  return result.stderr;
};

// Recorta, normaliza en dos pasadas (loudnorm lineal) y convierte `input` en `output`.
const convert = (input: string, output: string, entry: Entry): void => {
  const trim = entry.trim ? ["-ss", String(entry.trim.start), "-to", String(entry.trim.end)] : [];
  const lufs = TARGET_LUFS[entry.kind];
  const base = `loudnorm=I=${lufs}:TP=-1.5:LRA=11`;
  // Primera pasada: medir.
  const log = runFfmpeg(["-i", input, ...trim, "-af", `${base}:print_format=json`, "-f", "null", "-"]);
  const json = /\{[^{}]*"input_i"[^{}]*\}/.exec(log);
  if (!json) throw new Error("loudnorm no devolvió medidas");
  const m = JSON.parse(json[0]) as Record<string, string>;
  const filter =
    `${base}:measured_I=${m.input_i}:measured_TP=${m.input_tp}:measured_LRA=${m.input_lra}` +
    `:measured_thresh=${m.input_thresh}:offset=${m.target_offset}:linear=true`;
  // Segunda pasada: aplicar y codificar.
  const codec =
    entry.kind === "music"
      ? ["-ac", "2", "-c:a", "aac", "-b:a", "128k"]
      : ["-ac", "1", "-c:a", "pcm_s16le"];
  runFfmpeg(["-i", input, ...trim, "-af", filter, "-ar", String(SAMPLE_RATE), ...codec, ...BITEXACT, output]);
};

// Comprueba que ffmpeg está en el PATH; si no, explica cómo instalarlo.
const requireFfmpeg = (): void => {
  const probe = spawnSync("ffmpeg", ["-version"], { encoding: "utf8" });
  if (probe.error || probe.status !== 0) {
    console.error(
      "No se encontró ffmpeg en el PATH. pnpm render-audio lo necesita para convertir los audios.\n" +
        "Instálalo con `winget install ffmpeg` (Windows), `brew install ffmpeg` (macOS)\n" +
        "o el gestor de paquetes de tu sistema, y abre una terminal nueva.",
    );
    process.exit(1);
  }
};

// Una línea de créditos por archivo.
const creditLine = (entry: Entry): string => {
  const name = outputName(entry);
  if (entry.source) {
    const { author, license, url } = entry.source;
    return `${name}: ${author} (${license}), ${url}`;
  }
  return `${name}: sintetizado con pnpm render-audio (CC0 1.0)`;
};

const manifest = JSON.parse(readFileSync(MANIFEST, "utf8")) as Manifest;
if (manifest.version !== 1) {
  console.error(`Versión de manifiesto no admitida: ${manifest.version}`);
  process.exit(1);
}

requireFfmpeg();
mkdirSync(OUT, { recursive: true });
const temp = mkdtempSync(join(tmpdir(), "render-audio-"));
let failed = false;
for (const entry of manifest.entries) {
  try {
    if (entry.source && entry.synth) throw new Error("lleva source y synth a la vez");
    const output = fileURLToPath(new URL(outputName(entry), OUT));
    if (entry.source) {
      convert(fileURLToPath(new URL(entry.source.file, ROOT)), output, entry);
    } else if (entry.synth) {
      const samples = synthesize(entry.synth);
      normalize(samples, TARGET_RMS[entry.kind]);
      if (entry.kind === "music") {
        // La música sintetizada pasa también por ffmpeg para salir en .m4a.
        const wav = join(temp, `${entry.id}.wav`);
        writeFileSync(wav, encodeWav(samples));
        convert(wav, output, entry);
      } else {
        writeFileSync(output, encodeWav(samples));
      }
    } else {
      throw new Error("no lleva source ni synth");
    }
    console.log(outputName(entry));
  } catch (error) {
    console.error(`No se pudo generar ${entry.id}: ${(error as Error).message}`);
    failed = true;
  }
}
rmSync(temp, { recursive: true, force: true });

const credits = [
  "Fruitsdoku: créditos de los audios",
  "",
  "Todos los audios son CC0 1.0 (dominio público). La atribución no es",
  "obligatoria; se indica igualmente el origen de cada archivo.",
  "",
  ...manifest.entries.map(creditLine),
  "",
].join("\n");
writeFileSync(new URL("CREDITS.txt", OUT), credits);
console.log("CREDITS.txt");

if (failed) process.exit(1);
