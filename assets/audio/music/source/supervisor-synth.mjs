// Render with:
//   node assets/audio/music/source/supervisor-synth.mjs C:\Temp\supervisor-synth.wav
//   ffmpeg -y -i C:\Temp\supervisor-synth.wav -ar 48000 -ac 2 -c:a libvorbis -q:a 8.5 assets/audio/music/supervisor.ogg
// The WAV is 32 bars at 136 BPM (four beats per bar), with a cyclic event buffer.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const sampleRate = 48_000;
const bpm = 136;
const beatSamples = Math.round(sampleRate * 60 / bpm);
const barSamples = beatSamples * 4;
const bars = 32;
const totalSamples = barSamples * bars;
const wavPath = process.argv[2] ?? path.join(os.tmpdir(), 'supervisor-synth.wav');
const left = new Float32Array(totalSamples);
const right = new Float32Array(totalSamples);

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const beatAt = (bar, beat) => bar * 4 + beat;
const phraseBar = (bar) => bar === 31 ? 0 : bar % 16;
const rootFor = (bar) => {
  const p = phraseBar(bar);
  // A minor-key 16-bar phrase with a dominant-to-tonic cadence at bars 15/16.
  const roots = [36.71,36.71,36.71,36.71,31.78,31.78,31.78,31.78,
    43.65,43.65,43.65,43.65,32.70,32.70,43.65,36.71];
  return roots[p];
};
const addSample = (index, mono, pan) => {
  const angle = (clamp(pan, -1, 1) + 1) * Math.PI / 4;
  left[index] += mono * Math.cos(angle);
  right[index] += mono * Math.sin(angle);
};
const wrapAdd = (start, length, render, pan = 0) => {
  for (let n = 0; n < length; n++) {
    const index = (start + n) % totalSamples;
    addSample(index, render(n / sampleRate, n), pan);
  }
};
const phase = (hz, t, offset = 0) => 2 * Math.PI * hz * t + offset;

function addKick(bar, beat, gain, pan = 0) {
  const start = Math.round(beatAt(bar, beat) * beatSamples);
  const length = Math.round(sampleRate * 0.34);
  wrapAdd(start, length, (t) => {
    const env = Math.exp(-t * 17.5);
    const tau = 0.055;
    const f0 = 104;
    const f1 = 43;
    const cycles = f1 * t + (f0 - f1) * tau * (1 - Math.exp(-t / tau));
    const body = Math.sin(2 * Math.PI * cycles) * env;
    const click = Math.sin(phase(1550, t)) * Math.exp(-t * 145) * 0.10;
    return gain * (body * 0.82 + click);
  }, pan);
}

function addLoopStroke(bar, beat, gain) {
  const start = Math.round(beatAt(bar, beat) * beatSamples);
  const length = Math.round(sampleRate * 0.62);
  wrapAdd(start, length, (t) => {
    const env = Math.exp(-t * 6.8);
    const tau = 0.075;
    const f0 = 82;
    const f1 = 38;
    const cycles = f1 * t + (f0 - f1) * tau * (1 - Math.exp(-t / tau));
    const thud = Math.sin(2 * Math.PI * cycles) * env;
    const steel = (Math.sin(phase(312, t, 0.2)) * 0.17
      + Math.sin(phase(527, t, 1.4)) * 0.08) * Math.exp(-t * 12);
    return gain * (0.70 * thud + steel);
  }, 0);
}

function addPiston(bar, beat, gain, pan) {
  const start = Math.round(beatAt(bar, beat) * beatSamples);
  const length = Math.round(sampleRate * 0.31);
  let state = ((bar + 1) * 0x9e3779b1 ^ Math.round(beat * 181) * 0x85ebca6b) >>> 0;
  let low = 0;
  wrapAdd(start, length, (t) => {
    state ^= state << 13; state >>>= 0;
    state ^= state >>> 17; state >>>= 0;
    state ^= state << 5; state >>>= 0;
    const noise = (state / 0x7fffffff) - 1;
    low += (noise - low) * 0.075;
    const air = (noise - low) * Math.exp(-t * 54);
    const thumpEnv = Math.exp(-t * 25);
    const thumpCycles = 49 * t + 30 * 0.035 * (1 - Math.exp(-t / 0.035));
    const thump = Math.sin(2 * Math.PI * thumpCycles) * thumpEnv;
    const metalEnv = Math.exp(-t * 13.5);
    const metal = Math.sin(phase(267, t, 0.3)) * 0.38
      + Math.sin(phase(483, t, 1.0)) * 0.20
      + Math.sin(phase(791, t, 2.1)) * 0.09;
    return gain * (0.48 * thump + 0.30 * metal * metalEnv + 0.18 * air);
  }, pan);
}

function addSteel(bar, beat, hz, gain, pan, decay = 14) {
  const start = Math.round(beatAt(bar, beat) * beatSamples);
  const length = Math.round(sampleRate * Math.min(0.48, 5 / decay));
  const seed = (bar * 263 + Math.round(beat * 107) + Math.round(hz * 3)) >>> 0;
  let state = (seed || 1) >>> 0;
  let low = 0;
  wrapAdd(start, length, (t) => {
    state ^= state << 13; state >>>= 0;
    state ^= state >>> 17; state >>>= 0;
    state ^= state << 5; state >>>= 0;
    const noise = (state / 0x7fffffff) - 1;
    low += (noise - low) * 0.24;
    const env = Math.exp(-t * decay);
    const ring = Math.sin(phase(hz, t, 0.4))
      + 0.42 * Math.sin(phase(hz * 1.49, t, 1.1))
      + 0.19 * Math.sin(phase(hz * 2.17, t, 2.2));
    const strike = Math.exp(-t * 95) * (noise - low) * 0.42;
    return gain * (0.34 * ring * env + strike);
  }, pan);
}

function addBass(bar, beat, hz, gain, durationBeats, variation = 0) {
  const start = Math.round(beatAt(bar, beat) * beatSamples);
  const gate = durationBeats * beatSamples;
  const length = Math.round(gate + sampleRate * 0.07);
  const offset = ((bar * 37 + Math.round(beat * 61)) % 17) * 0.17;
  wrapAdd(start, length, (t, n) => {
    const attack = Math.min(1, t / 0.012);
    const release = n > gate ? Math.exp(-(n - gate) / (sampleRate * 0.026)) : 1;
    const env = attack * release;
    const fundamental = Math.sin(phase(hz, t, offset));
    const saw = Math.sin(phase(hz, t, offset)) * 0.58
      + Math.sin(phase(hz * 2, t, offset * 1.7)) * 0.26
      + Math.sin(phase(hz * 3, t, offset * 2.1)) * 0.13
      + Math.sin(phase(hz * 4, t, offset * 2.9)) * 0.07;
    const sub = Math.sin(phase(hz / 2, t, offset * 0.4)) * 0.16;
    return Math.tanh((saw + sub + fundamental * variation) * 1.9) * env * gain;
  }, 0);
}

function addMotorChord(bar, root, gain) {
  const start = bar * barSamples;
  const gate = Math.round(3.70 * beatSamples);
  const length = gate + Math.round(sampleRate * 0.11);
  const notes = [root * 8, root * 10, root * 12];
  const offsets = [0.12, 1.73, 2.81];
  wrapAdd(start, length, (t, n) => {
    const attack = Math.min(1, t / 0.045);
    const release = n > gate ? Math.exp(-(n - gate) / (sampleRate * 0.035)) : 1;
    const pulse = 0.88 + 0.12 * Math.sin(phase(5.2, t));
    let chord = 0;
    for (let i = 0; i < notes.length; i++) {
      const hz = notes[i];
      chord += Math.sin(phase(hz, t, offsets[i])) * 0.55
        + Math.sin(phase(hz * 2, t, offsets[i] * 1.7)) * 0.24
        + Math.sin(phase(hz * 3, t, offsets[i] * 2.1)) * 0.11;
    }
    return Math.tanh(chord * 1.25) * attack * release * pulse * gain;
  }, 0);
}

function addMotif(bar, beat, hz, gain, pan) {
  const start = Math.round(beatAt(bar, beat) * beatSamples);
  const length = Math.round(sampleRate * 0.34);
  const offset = ((bar * 13 + Math.round(beat * 31)) % 9) * 0.23;
  wrapAdd(start, length, (t) => {
    const attack = Math.min(1, t / 0.003);
    const env = attack * Math.exp(-t * 9.6);
    const mod = Math.sin(phase(hz * 2.71, t, offset)) * (0.6 * Math.exp(-t * 22));
    const carrier = Math.sin(phase(hz, t, offset) + mod);
    const metallic = Math.sin(phase(hz * 2.03, t, offset * 1.2)) * 0.34
      + Math.sin(phase(hz * 3.97, t, offset * 0.6)) * 0.15;
    return Math.tanh((carrier + metallic) * 1.6) * env * gain;
  }, pan);
}

const motifGroups = [
  [[0,293.66],[1.5,349.23],[2.5,440.00],[3.25,392.00]],
  [[0,311.13],[1.25,369.99],[2.5,466.16],[3.5,415.30]],
  [[0,261.63],[1.5,329.63],[2.25,392.00],[3.5,349.23]],
  [[0,293.66],[1.25,349.23],[2.5,440.00],[3.25,523.25]],
];

for (let bar = 0; bar < bars; bar++) {
  const p = phraseBar(bar);
  const root = rootFor(bar);
  const density = bar >= 16 && bar < 31 ? 1 : 0;

  // Four-on-the-floor piston weight, with a steel answer on the backbeats.
  addKick(bar, 0, 0.80, -0.03);
  addKick(bar, 2, 0.62, 0.03);
  if (p % 4 === 3) addKick(bar, 3.5, 0.28, 0.02);
  // Matched end/start phrase strokes carry the piston tail through the loop point.
  if (bar === 0 || bar === 31) addLoopStroke(bar, 3.5, 0.34);
  addPiston(bar, 1, 0.78, (bar % 2 ? 0.22 : -0.22));
  addPiston(bar, 3, 0.68, (bar % 2 ? -0.22 : 0.22));

  // Saturated bass locks to the drums but leaves a short mechanical breath each bar.
  addBass(bar, 0, root, 0.53, 1.62, 0.15);
  addBass(bar, 2.5, root * (p % 4 === 2 ? 1.25 : 1.5), 0.30, 0.82, 0.08);
  addMotorChord(bar, root, density ? 0.30 : 0.25);

  // A four-bar metallic call that returns every phrase.
  const notes = motifGroups[Math.floor(p / 4) % motifGroups.length];
  for (const [offset, hz] of notes) {
    const noteBeat = offset + (p % 4 === 3 && offset === 3.25 ? -0.25 : 0);
    addMotif(bar, noteBeat, hz, 0.42, (offset % 2 ? 0.25 : -0.25));
  }

  // Sparse steel ticks in intensity one; piston air and extra steel cadence in intensity two.
  addSteel(bar, 1.5, 1620, 0.48, 0.38, 20);
  if (bar % 2 === 1 || bar === 0) addSteel(bar, 3.5, 2140, 0.40, -0.36, 24);
  if (density) {
    for (const tick of [0.5,1.5,2.5,3.5]) {
      addSteel(bar, tick, tick % 1 ? 1880 : 1460, 0.48, tick < 2 ? -0.47 : 0.47, 18);
    }
    addPiston(bar, 2, 0.31, bar % 2 ? 0.35 : -0.35);
    if (p % 4 === 2) addSteel(bar, 3.75, 2680, 0.38, -0.2, 28);
  }
}

// Render to PCM16 without a fade-out. Peak normalization leaves headroom for Vorbis.
let peak = 0;
let sumSquares = 0;
for (let i = 0; i < totalSamples; i++) {
  const l = left[i];
  const r = right[i];
  peak = Math.max(peak, Math.abs(l), Math.abs(r));
  sumSquares += (l * l + r * r) * 0.5;
}
const rms = Math.sqrt(sumSquares / totalSamples);
const targetPeak = 10 ** (-4.5 / 20);
const gain = targetPeak / peak;
const wav = Buffer.alloc(44 + totalSamples * 4);
wav.write('RIFF', 0); wav.writeUInt32LE(wav.length - 8, 4); wav.write('WAVE', 8);
wav.write('fmt ', 12); wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20);
wav.writeUInt16LE(2, 22); wav.writeUInt32LE(sampleRate, 24);
wav.writeUInt32LE(sampleRate * 4, 28); wav.writeUInt16LE(4, 32); wav.writeUInt16LE(16, 34);
wav.write('data', 36); wav.writeUInt32LE(totalSamples * 4, 40);
for (let i = 0; i < totalSamples; i++) {
  const l = clamp(left[i] * gain, -0.9999, 0.9999);
  const r = clamp(right[i] * gain, -0.9999, 0.9999);
  wav.writeInt16LE(Math.round(l * 32767), 44 + i * 4);
  wav.writeInt16LE(Math.round(r * 32767), 46 + i * 4);
}
fs.mkdirSync(path.dirname(path.resolve(wavPath)), { recursive: true });
fs.writeFileSync(wavPath, wav);
console.log(JSON.stringify({
  wav: path.resolve(wavPath), sampleRate, bpm, bars,
  samplesPerBar: barSamples, samples: totalSamples,
  durationSeconds: totalSamples / sampleRate,
  inputPeakDbfs: 20 * Math.log10(peak),
  inputRmsDbfs: 20 * Math.log10(rms),
  normalizationDb: 20 * Math.log10(gain),
  outputPeakDbfs: 20 * Math.log10(targetPeak),
}));
