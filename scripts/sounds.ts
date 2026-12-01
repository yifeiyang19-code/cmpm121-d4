// deno task sounds: synthesize the game's sound effects into sounds/ as WAV files.
//
//   start.wav  a temple bell, when the first arrow key starts a run
//   eat.wav    a bright two-note chime, when the dragon eats a peach
//   crash.wav  a low thud, when the dragon hits a wall or itself
//
// Every sample comes from the math below, with no recordings and no audio library,
// so running this again rebuilds the same files byte for byte.

const RATE = 22_050;
const OUT = new URL("../sounds/", import.meta.url);

type Voice = (t: number) => number;

// Partials at inharmonic ratios are what make a bell sound like a bell, not a tone.
const bell: Voice = (t) => {
  const partials: [number, number][] = [[1, 1], [2, 0.5], [2.76, 0.35], [5.4, 0.15]];
  const attack = Math.min(1, t / 0.005);
  return attack * partials.reduce(
    (sum, [ratio, level]) =>
      sum + level * Math.sin(2 * Math.PI * 660 * ratio * t) * Math.exp(-t * (2.5 + ratio)),
    0,
  );
};

const note = (frequency: number, start: number, t: number): number => {
  const local = t - start;
  if (local < 0) return 0;
  const envelope = Math.min(1, local / 0.004) * Math.exp(-local * 18);
  return envelope *
    (Math.sin(2 * Math.PI * frequency * local) +
      0.25 * Math.sin(4 * Math.PI * frequency * local));
};

const chime: Voice = (t) => note(1046.5, 0, t) + note(1568, 0.07, t);

// A falling sine gives the body of the hit; a short burst of noise gives its edge.
// The noise comes from a fixed-seed generator, so the file never changes between runs.
let noiseState = 1;
const noise = (): number => {
  noiseState = (noiseState * 16807) % 2147483647;
  return noiseState / 2147483647 * 2 - 1;
};
let smoothed = 0;
const thud: Voice = (t) => {
  const frequency = 140 * Math.exp(-t * 7) + 45;
  const phase = 2 * Math.PI * frequency * t;
  smoothed += 0.15 * (noise() - smoothed);
  const edge = t < 0.08 ? smoothed * Math.exp(-t * 40) * 1.5 : 0;
  return Math.sin(phase) * Math.exp(-t * 9) + edge;
};

function render(seconds: number, voice: Voice): Float32Array {
  const samples = new Float32Array(Math.round(seconds * RATE));
  for (let i = 0; i < samples.length; i++) samples[i] = voice(i / RATE);
  const peak = samples.reduce((max, s) => Math.max(max, Math.abs(s)), 0) || 1;
  return samples.map((s) => (s / peak) * 0.8);
}

// The canonical 44-byte WAV header for 16-bit mono PCM, then the samples.
function wav(samples: Float32Array): Uint8Array {
  const bytes = new Uint8Array(44 + samples.length * 2);
  const view = new DataView(bytes.buffer);
  const text = (offset: number, value: string) =>
    [...value].forEach((c, i) => view.setUint8(offset + i, c.charCodeAt(0)));
  text(0, "RIFF");
  view.setUint32(4, 36 + samples.length * 2, true);
  text(8, "WAVE");
  text(12, "fmt ");
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true);
  view.setUint16(22, 1, true);
  view.setUint32(24, RATE, true);
  view.setUint32(28, RATE * 2, true);
  view.setUint16(32, 2, true);
  view.setUint16(34, 16, true);
  text(36, "data");
  view.setUint32(40, samples.length * 2, true);
  samples.forEach((s, i) => view.setInt16(44 + i * 2, Math.round(s * 32767), true));
  return bytes;
}

const SOUNDS: Record<string, [number, Voice]> = {
  start: [1.4, bell],
  eat: [0.3, chime],
  crash: [0.45, thud],
};

await Deno.mkdir(OUT, { recursive: true });
for (const [name, [seconds, voice]] of Object.entries(SOUNDS)) {
  const file = new URL(`${name}.wav`, OUT);
  await Deno.writeFile(file, wav(render(seconds, voice)));
  console.log(`Wrote ${file.pathname}`);
}