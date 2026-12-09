// Original 32-bar Pendergast boss theme, rendered as a seamless cyclic WAV.
// Encode with:
//   ffmpeg -y -i <wav> -ar 48000 -ac 2 -c:a libvorbis -b:a 232k assets/boss/pendergast/audio/pendergast.ogg
// Climax render: node assets/boss/pendergast/audio/source/pendergast-synth.mjs <wav> --climax
// Encode that render to assets/boss/pendergast/audio/pendergast-final.ogg with the same ffmpeg options.
// A 232k encoder target yields about 192 kb/s average for this sparse synthetic mix.
// The arrangement uses a four-on-the-floor industrial groove at 146 BPM. The
// second half adds extra piston hits, steel ticks and a counter-line.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const sampleRate = 48_000;
const bpm = 146;
const beatSamples = Math.round(sampleRate * 60 / bpm);
const barSamples = beatSamples * 4;
const bars = 32;
const climaxMode = process.argv.includes('--climax');
const totalSamples = barSamples * bars;
const wavPath = process.argv[2] ?? path.join(os.tmpdir(), 'pendergast-synth.wav');
const left = new Float32Array(totalSamples);
const right = new Float32Array(totalSamples);
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const midi = (n) => 440 * 2 ** ((n - 69) / 12);
const barStart = (bar) => bar * barSamples;
const beatStart = (bar, beat) => Math.round(barStart(bar) + beat * beatSamples);
const phraseIndex = (bar) => (bar === 31 ? 0 : bar % 16);

function mix(index, value, pan) {
  const a = (clamp(pan, -1, 1) + 1) * Math.PI / 4;
  left[index] += value * Math.cos(a);
  right[index] += value * Math.sin(a);
}

// Every event wraps around the full 32-bar buffer. This preserves its tail at
// the loop point instead of fading the end to silence.
function event(start, length, render, pan = 0) {
  for (let n = 0; n < length; n++) {
    const i = (start + n) % totalSamples;
    mix(i, render(n / sampleRate, n), pan);
  }
}

const phase = (hz, t, offset = 0) => 2 * Math.PI * hz * t + offset;

function kick(bar, beat, gain, pan = 0) {
  const length = Math.round(sampleRate * 0.34);
  event(beatStart(bar, beat), length, (t) => {
    const tau = 0.048;
    const f0 = 118;
    const f1 = 39;
    const cycles = f1 * t + (f0 - f1) * tau * (1 - Math.exp(-t / tau));
    const body = Math.sin(2 * Math.PI * cycles) * Math.exp(-t * 16.5);
    const knock = Math.sin(phase(1660, t)) * Math.exp(-t * 138) * 0.095;
    return gain * (0.86 * body + knock);
  }, pan);
}

function snare(bar, beat, gain, pan = 0) {
  const length = Math.round(sampleRate * 0.27);
  let seed = (phraseIndex(bar) * 0x9e3779b1 ^ Math.round(beat * 127) * 0x85ebca6b) >>> 0;
  let low = 0;
  event(beatStart(bar, beat), length, (t) => {
    seed ^= seed << 13; seed >>>= 0;
    seed ^= seed >>> 17; seed >>>= 0;
    seed ^= seed << 5; seed >>>= 0;
    const noise = (seed / 0x7fffffff) - 1;
    low += (noise - low) * 0.18;
    const air = (noise - low) * Math.exp(-t * 18);
    const shell = (Math.sin(phase(183, t)) + 0.38 * Math.sin(phase(247, t, 0.5))) * Math.exp(-t * 20);
    const tick = Math.sin(phase(2200, t)) * Math.exp(-t * 110) * 0.18;
    return gain * (0.58 * air + 0.31 * shell + tick);
  }, pan);
}

function hat(bar, beat, gain, pan) {
  const length = Math.round(sampleRate * 0.095);
  let seed = ((phraseIndex(bar) + 3) * 0x27d4eb2d ^ Math.round(beat * 251) * 0x165667b1) >>> 0;
  let low = 0;
  event(beatStart(bar, beat), length, (t) => {
    seed ^= seed << 13; seed >>>= 0;
    seed ^= seed >>> 17; seed >>>= 0;
    seed ^= seed << 5; seed >>>= 0;
    const noise = (seed / 0x7fffffff) - 1;
    low += (noise - low) * 0.48;
    const metallic = Math.sin(phase(6300, t)) * 0.18 + Math.sin(phase(8700, t, 0.7)) * 0.09;
    return gain * ((noise - low) * Math.exp(-t * 43) * 0.72 + metallic * Math.exp(-t * 48));
  }, pan);
}

function piston(bar, beat, gain, pan) {
  const length = Math.round(sampleRate * 0.32);
  const id = phraseIndex(bar) * 4 + Math.round(beat * 2);
  let seed = (id * 0x9e3779b1 + 0x85ebca6b) >>> 0;
  let low = 0;
  event(beatStart(bar, beat), length, (t) => {
    seed ^= seed << 13; seed >>>= 0;
    seed ^= seed >>> 17; seed >>>= 0;
    seed ^= seed << 5; seed >>>= 0;
    const noise = (seed / 0x7fffffff) - 1;
    low += (noise - low) * 0.075;
    const air = (noise - low) * Math.exp(-t * 53);
    const thump = Math.sin(phase(47, t)) * Math.exp(-t * 24);
    const ring = (Math.sin(phase(298, t, 0.2)) * 0.35 + Math.sin(phase(521, t, 1.1)) * 0.21
      + Math.sin(phase(783, t, 2.1)) * 0.12) * Math.exp(-t * 13);
    return gain * (0.44 * thump + 0.36 * ring + 0.22 * air);
  }, pan);
}

function steel(bar, beat, hz, gain, pan, decay = 17) {
  const length = Math.round(sampleRate * Math.min(0.38, 5 / decay));
  const phraseBar = phraseIndex(bar);
  let seed = (phraseBar * 263 + Math.round(beat * 107) + Math.round(hz * 3)) >>> 0;
  let low = 0;
  event(beatStart(bar, beat), length, (t) => {
    seed ^= seed << 13; seed >>>= 0;
    seed ^= seed >>> 17; seed >>>= 0;
    seed ^= seed << 5; seed >>>= 0;
    const noise = (seed / 0x7fffffff) - 1;
    low += (noise - low) * 0.21;
    const env = Math.exp(-t * decay);
    const ring = Math.sin(phase(hz, t, 0.4)) + 0.34 * Math.sin(phase(hz * 1.51, t, 1.1))
      + 0.17 * Math.sin(phase(hz * 2.13, t, 2.2));
    return gain * (0.38 * ring * env + 0.35 * Math.exp(-t * 82) * (noise - low));
  }, pan);
}

function bass(bar, beat, note, gain, durationBeats, accent = 0) {
  const hz = midi(note);
  const gate = Math.round(durationBeats * beatSamples);
  const length = gate + Math.round(sampleRate * 0.065);
  const phraseBar = phraseIndex(bar);
  const phaseOffset = ((phraseBar * 37 + Math.round(beat * 61)) % 17) * 0.17;
  event(beatStart(bar, beat), length, (t, n) => {
    const attack = Math.min(1, t / 0.012);
    const release = n > gate ? Math.exp(-(n - gate) / (sampleRate * 0.027)) : 1;
    const env = attack * release;
    const saw = Math.sin(phase(hz, t, phaseOffset)) * 0.58
      + Math.sin(phase(hz * 2, t, phaseOffset * 1.7)) * 0.27
      + Math.sin(phase(hz * 3, t, phaseOffset * 2.1)) * 0.13
      + Math.sin(phase(hz * 4, t, phaseOffset * 2.9)) * 0.06;
    const sub = Math.sin(phase(hz / 2, t, phaseOffset * 0.4)) * 0.15;
    return Math.tanh((saw + sub + Math.sin(phase(hz, t)) * accent) * 1.85) * env * gain;
  }, 0);
}

function motorChord(bar, rootNote, gain) {
  const gate = Math.round(3.66 * beatSamples);
  const length = gate + Math.round(sampleRate * 0.10);
  const notes = [rootNote + 24, rootNote + 31, rootNote + 36];
  const offsets = [0.19, 1.37, 2.73];
  event(barStart(bar), length, (t, n) => {
    const attack = Math.min(1, t / 0.04);
    const release = n > gate ? Math.exp(-(n - gate) / (sampleRate * 0.035)) : 1;
    const tremolo = 0.9 + 0.1 * Math.sin(phase(5.4, t));
    let stack = 0;
    for (let i = 0; i < notes.length; i++) {
      const hz = midi(notes[i]);
      stack += Math.sin(phase(hz, t, offsets[i])) * 0.56
        + Math.sin(phase(hz * 2, t, offsets[i] * 1.7)) * 0.23
        + Math.sin(phase(hz * 3, t, offsets[i] * 2.2)) * 0.10;
    }
    return Math.tanh(stack * 1.22) * attack * release * tremolo * gain;
  }, 0);
}

function motif(bar, beat, note, gain, pan) {
  const hz = midi(note);
  const length = Math.round(sampleRate * 0.32);
  const phraseBar = phraseIndex(bar);
  const offset = ((phraseBar * 13 + Math.round(beat * 31)) % 9) * 0.23;
  event(beatStart(bar, beat), length, (t) => {
    const attack = Math.min(1, t / 0.003);
    const env = attack * Math.exp(-t * 10.1);
    const mod = Math.sin(phase(hz * 2.68, t, offset)) * (0.53 * Math.exp(-t * 24));
    const carrier = Math.sin(phase(hz, t, offset) + mod);
    const metal = Math.sin(phase(hz * 2.01, t, offset * 1.1)) * 0.31
      + Math.sin(phase(hz * 3.97, t, offset * 0.6)) * 0.13;
    return Math.tanh((carrier + metal) * 1.62) * env * gain;
  }, pan);
}

// F# minor / chromatic dominant motif; its contour and cadence are original.
const roots = [30,30,30,30,27,27,27,27,33,33,33,33,28,28,33,30];
const motifs = [
  [[0,78],[0.75,81],[1.5,85],[3,85]],
  [[0,78],[1.25,83],[2,87],[3.25,86]],
  [[0,76],[1.5,83],[2.25,85],[3.5,90]],
  [[0,78],[1,81],[2.75,85],[3.25,90]],
];

for (let bar = 0; bar < bars; bar++) {
  const p = phraseIndex(bar);
  const root = roots[p];
  // Bar 31 mirrors bar 0, including its timbre, to close the loop naturally.
  const dense = bar >= 16 && bar <= 30;

  kick(bar, 0, 0.77, -0.025);
  kick(bar, 2, p % 4 === 3 ? 0.72 : 0.59, 0.025);
  snare(bar, 1, 0.45, 0.16);
  snare(bar, 3, p % 4 === 3 ? 0.60 : 0.48, -0.16);
  piston(bar, 1.5, 0.53, p % 2 ? -0.24 : 0.24);
  piston(bar, 3.5, 0.49, p % 2 ? 0.24 : -0.24);
  for (const tick of [0.5,1.5,2.5,3.5]) hat(bar, tick, 0.19, tick < 2 ? -0.48 : 0.48);

  bass(bar, 0, root, 0.43, 1.55, 0.12);
  bass(bar, 2.5, root + (p % 4 === 2 ? 7 : 12), 0.27, 0.80, 0.06);
  if (p % 4 === 3) bass(bar, 3.5, root + 5, 0.18, 0.38, 0.03);
  motorChord(bar, root, dense ? 0.23 : 0.19);

  const call = motifs[Math.floor(p / 4) % motifs.length];
  for (const [beat,note] of call) motif(bar, beat, note, 0.34, beat % 2 ? 0.29 : -0.29);
  steel(bar, 0.75, 1280, 0.24, -0.37, 22);
  if (p % 2 === 1 || p === 0) steel(bar, 3.25, 1780, 0.25, 0.37, 22);

  if (dense) {
    // The later phases gain a busier piston lattice and high-register answer.
    for (const tick of [0.25,1.25,2.25,3.25]) {
      steel(bar, tick, tick < 2 ? 1660 : 2040, 0.28, tick < 2 ? -0.52 : 0.52, 20);
    }
    piston(bar, 2.75, 0.28, p % 2 ? 0.36 : -0.36);
    if (p % 2 === 0) {
      motif(bar, 2.5, [90,92,94,97][Math.floor(p / 2) % 4], 0.22, 0.43);
      snare(bar, 2.75, 0.24, 0.12);
    }
    if (p % 4 === 2) steel(bar, 3.75, 2520, 0.27, -0.22, 25);
  }

  if (climaxMode) {
    // Test mix layer: retain the F# minor motif and 146 BPM while adding a busier low end.
    for (const tick of [0.75, 2.75]) steel(bar, tick, tick < 2 ? 1460 : 2180, 0.18, tick < 2 ? -0.42 : 0.42, 24);
    bass(bar, 1.5, root - 12, 0.16, 0.58, 0.04);
    if (p % 2 === 0) {
      snare(bar, 2.5, 0.22, -0.12);
      piston(bar, 2.25, 0.20, p % 4 ? 0.34 : -0.34);
    }
  }
}

let peak = 0;
let sumSquares = 0;
for (let i = 0; i < totalSamples; i++) {
  peak = Math.max(peak, Math.abs(left[i]), Math.abs(right[i]));
  sumSquares += (left[i] * left[i] + right[i] * right[i]) * 0.5;
}
const rms = Math.sqrt(sumSquares / totalSamples);
const targetPeak = 10 ** (-3.4 / 20);
const gain = targetPeak / peak;
let maxStep = 0;
for (let i = 1; i < totalSamples; i++) {
  maxStep = Math.max(maxStep, Math.abs(left[i] - left[i - 1]), Math.abs(right[i] - right[i - 1]));
}
const seamStep = Math.max(Math.abs(left[0] - left[totalSamples - 1]), Math.abs(right[0] - right[totalSamples - 1]));
const wav = Buffer.alloc(44 + totalSamples * 4);
wav.write('RIFF', 0); wav.writeUInt32LE(wav.length - 8, 4); wav.write('WAVE', 8);
wav.write('fmt ', 12); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20);
wav.writeUInt16LE(2, 22); wav.writeUInt32LE(sampleRate, 24); wav.writeUInt32LE(sampleRate * 4, 28);
wav.writeUInt16LE(4, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(totalSamples * 4, 40);
for (let i = 0; i < totalSamples; i++) {
  const l = clamp(left[i] * gain, -0.9999, 0.9999);
  const r = clamp(right[i] * gain, -0.9999, 0.9999);
  wav.writeInt16LE(Math.round(l * 32767), 44 + i * 4);
  wav.writeInt16LE(Math.round(r * 32767), 46 + i * 4);
}
fs.mkdirSync(path.dirname(path.resolve(wavPath)), { recursive: true });
fs.writeFileSync(wavPath, wav);
console.log(JSON.stringify({
  wav: path.resolve(wavPath), sampleRate, bpm, bars, climaxMode,
  durationSeconds: totalSamples / sampleRate,
  unnormalizedPeakDbfs: 20 * Math.log10(peak),
  unnormalizedRmsDbfs: 20 * Math.log10(rms),
  normalizationDb: 20 * Math.log10(gain),
  outputPeakDbfs: 20 * Math.log10(targetPeak),
  loopSeamJumpDbfs: 20 * Math.log10(Math.max(seamStep * gain, 1e-12)),
  maxInteriorSingleSampleStepDbfs: 20 * Math.log10(Math.max(maxStep * gain, 1e-12)),
  loop: 'cyclic event buffer; last bar mirrors first bar',
}));
