// Punto de entrada de `pnpm render-audio`: lee audio/sources.json y escribe en
// app/assets/audio/ cada efecto y la música, además de CREDITS.txt.
// Las entradas con `synth` se sintetizan aquí, sin dependencias, como WAV mono
// de 44,1 kHz y 16 bits. Mismo manifiesto → archivos idénticos byte a byte.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";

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

const outputName = (entry: Entry): string => `${entry.id}.wav`;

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

mkdirSync(OUT, { recursive: true });
let failed = false;
for (const entry of manifest.entries) {
  try {
    if (entry.source && entry.synth) throw new Error("lleva source y synth a la vez");
    if (!entry.synth) throw new Error("las entradas con source aún no se admiten");
    const samples = synthesize(entry.synth);
    normalize(samples, TARGET_RMS[entry.kind]);
    writeFileSync(new URL(outputName(entry), OUT), encodeWav(samples));
    console.log(`${outputName(entry)} (${(samples.length / SAMPLE_RATE).toFixed(2)} s)`);
  } catch (error) {
    console.error(`No se pudo generar ${entry.id}: ${(error as Error).message}`);
    failed = true;
  }
}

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
