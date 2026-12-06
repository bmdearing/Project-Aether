// Synthesises the wading sounds into assets/sfx/world/ (no recordings needed):
//   water_step_NN   a foot sloshing through shallow water
//   water_splash_NN stepping or jumping in
// Each is filtered noise for the slosh plus a scatter of bubble "plinks"
// (a decaying sine whose pitch rises, like a small air bubble ringing).
// Run: node tools/sfx_pipeline/synth_water.js   (needs ffmpeg on PATH)
const { execFileSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const ROOT = path.resolve(__dirname, '../..');
const OUT = path.join(ROOT, 'assets/sfx/world');
const RATE = 44100;

let seed = 1;
function rand() {
	seed = (seed * 1664525 + 1013904223) >>> 0;
	return seed / 4294967296;
}
const range = (a, b) => a + (b - a) * rand();

// One-pole low-pass and high-pass over a buffer.
function lowpass(buf, hz) {
	const a = Math.exp(-2 * Math.PI * hz / RATE);
	let y = 0;
	for (let i = 0; i < buf.length; i++) { y = (1 - a) * buf[i] + a * y; buf[i] = y; }
}
function highpass(buf, hz) {
	const copy = Float32Array.from(buf);
	lowpass(copy, hz);
	for (let i = 0; i < buf.length; i++) buf[i] -= copy[i];
}

// Filtered noise under an attack/decay envelope, added into buf.
function noise(buf, at, attack, decay, lo, hi, gain) {
	const n = Math.floor((attack + decay * 5) * RATE);
	const tmp = new Float32Array(n);
	for (let i = 0; i < n; i++) tmp[i] = rand() * 2 - 1;
	highpass(tmp, lo);
	lowpass(tmp, hi);
	lowpass(tmp, hi);
	const start = Math.floor(at * RATE);
	for (let i = 0; i < n && start + i < buf.length; i++) {
		const t = i / RATE;
		const env = t < attack ? t / attack : Math.exp(-(t - attack) / decay);
		buf[start + i] += tmp[i] * env * gain;
	}
}

// A bubble: sine rising from f0, ringing out over tau seconds.
function plink(buf, at, f0, tau, gain) {
	const start = Math.floor(at * RATE);
	const n = Math.floor(tau * 6 * RATE);
	let phase = 0;
	for (let i = 0; i < n && start + i < buf.length; i++) {
		const t = i / RATE;
		const f = f0 * (1 + t / tau * 0.9);
		phase += 2 * Math.PI * f / RATE;
		const env = Math.min(1, t / 0.0015) * Math.exp(-t / tau);
		buf[start + i] += Math.sin(phase) * env * gain;
	}
}

function step() {
	const len = range(0.45, 0.6);
	const buf = new Float32Array(Math.floor(len * RATE));
	// The foot pushing water aside, then the wash falling back.
	noise(buf, 0.0, range(0.03, 0.05), range(0.07, 0.1), 250, range(1800, 2600), 0.9);
	noise(buf, range(0.08, 0.12), 0.04, range(0.08, 0.12), 600, range(3500, 5000), 0.35);
	for (let i = 0, c = Math.floor(range(3, 7)); i < c; i++) {
		plink(buf, range(0.02, 0.3), range(350, 1100), range(0.012, 0.03), range(0.15, 0.35));
	}
	return buf;
}

function splash() {
	const len = range(0.9, 1.2);
	const buf = new Float32Array(Math.floor(len * RATE));
	// Impact thump, the sheet of spray, then droplets falling back.
	plink(buf, 0.0, range(80, 110), 0.05, 0.5);
	noise(buf, 0.0, 0.012, range(0.12, 0.16), 300, 6500, 1.0);
	noise(buf, 0.03, 0.05, range(0.18, 0.25), 900, 8000, 0.45);
	for (let i = 0, c = Math.floor(range(14, 22)); i < c; i++) {
		const t = 0.05 + Math.pow(rand(), 1.6) * (len - 0.4);
		plink(buf, t, range(500, 2200), range(0.008, 0.025), range(0.08, 0.3));
	}
	return buf;
}

function writeWav(buf, file) {
	let peak = 0;
	for (const v of buf) peak = Math.max(peak, Math.abs(v));
	const scale = peak > 0 ? Math.pow(10, -3 / 20) / peak : 0;
	// Short fade-out so nothing clicks at the end.
	const fade = Math.floor(0.03 * RATE);
	const data = Buffer.alloc(buf.length * 2);
	for (let i = 0; i < buf.length; i++) {
		const f = Math.min(1, (buf.length - i) / fade);
		data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, buf[i] * scale * f)) * 32767), i * 2);
	}
	const h = Buffer.alloc(44);
	h.write('RIFF', 0); h.writeUInt32LE(36 + data.length, 4); h.write('WAVE', 8);
	h.write('fmt ', 12); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22);
	h.writeUInt32LE(RATE, 24); h.writeUInt32LE(RATE * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34);
	h.write('data', 36); h.writeUInt32LE(data.length, 40);
	fs.writeFileSync(file, Buffer.concat([h, data]));
}

function emit(name, buf) {
	const wav = path.join(os.tmpdir(), `aether_${name}.wav`);
	writeWav(buf, wav);
	const out = path.join(OUT, `${name}.ogg`);
	execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '5', out]);
	fs.unlinkSync(wav);
	console.log(path.relative(ROOT, out));
}

fs.mkdirSync(OUT, { recursive: true });
seed = 7;
for (let i = 1; i <= 6; i++) emit(`water_step_${String(i).padStart(2, '0')}`, step());
for (let i = 1; i <= 3; i++) emit(`water_splash_${String(i).padStart(2, '0')}`, splash());
