// Builds the footsteps in assets/sfx/footsteps/: <surface>_NN.ogg, one footfall
// each, plus the water splashes, layered from Sonniss GDC 2024 recordings.
// A footfall is a boot thud, the ground's own texture under the heel, and a
// softer, shorter toe a moment later. Everything is levelled to the same
// loudness (LEVEL), so Footsteps.gd sets how loud a surface is.
// Run: node tools/sfx_pipeline/build_footsteps.js [surface]   (needs ffmpeg on PATH)
// The library is expected beside the project, in ../Sounds (or AETHER_SOUNDS).
const { execFileSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const ROOT = path.resolve(__dirname, '../..');
const LIB = process.env.AETHER_SOUNDS || path.resolve(ROOT, '../Sounds');
const OUT = path.join(ROOT, 'assets/sfx/footsteps');
const RATE = 48000;
const VARIANTS = 6;
const LEVEL = -20;       // dBFS, loudest 50 ms
const PEAK = -3;         // never above this

// name: [file, [usable onsets in seconds]]
const SRC = {
	box: ['Mechanical Wave - Cardboard and Paper/OBJPack_Big Cardboard Box Impact_ 02_MWSFX_CDAP.wav', [0.02, 0.32]],
	stone: ['BluezoneCorp - Stone Impact/Bluezone_BC0297_stone_impact_015.wav', [0.0, 0.03]],
	rubble: ['BluezoneCorp - Stone Impact/Bluezone_BC0297_stone_impact_041.wav', [0.2, 0.28, 0.36, 0.46, 0.56, 0.64]],
	pebble: ['Sonic Bat - Videogame Foley Essentials Vol. II/SBvfe2_Medium Rock Dropping 011.wav', [0.0, 0.03]],
	ski: ['Wavemotion - Ski Ride/SPRTWntr-EXT_Skiing On Soft Snow 01_WM_SKIRIDE.wav', [1.3, 2.9, 4.6, 6.7, 9.7, 13.1, 14.15, 16.55]],
	stalk: ['InMotionAudio - Sound of the Corn/VEGEMisc_CornStalkMovements20_InMotionAudio_SoundoftheCorn.wav', [0.3, 1.55, 3.95, 5.2, 5.65, 6.97, 7.55, 8.77]],
	leaf: ['InMotionAudio - Sound of the Corn/VEGELeaf_CornLeafMovements02_InMotionAudio_SoundoftheCorn.wav', [0.4, 0.6, 0.8, 1.0, 1.2, 1.4]],
	twig: ['Sonic Bat - Videogame Foley Essentials Vol. II/SBvfe2_Dry Tree Branches Contact 024.wav', [0.05, 0.2, 0.55, 0.75, 1.2]],
	squelch: ['TheWorkRoom Audio Post - Neoprene - Wet- Wetsuit/NEOW030.wav', [0.68, 4.44, 8.72, 13.28, 17.2, 19.3, 21.6, 23.9]],
	plank: ['InMotionAudio - Wood/WOODImpt_Drops20_InMotionAudio_Wood.wav', [0.04]],
	woodbox: ['Sonic Bat - Videogame Foley Essentials Vol. II/SBvfe2_Shaking Small Wooden Box 030.wav', [0.34, 0.9, 1.42]],
	barrel: ['Pole Position - The Metal Hit Sweeteners Library/Oil Barrel - HIT - Hammer - Take 2.wav', [2.14, 4.56, 6.84, 9.08, 11.16, 13.22]],
	toolbox: ['Pole Position - The Metal Hit Sweeteners Library/Toolbox - DROP.wav', [1.88, 3.6, 5.34, 7.24, 8.88, 10.64]],
	// Eight slow sweeps of water; each start is just before the swell.
	water: ['Justsoundeffects - Water in Motion/WATRMvmt_Soft Movement 01_JSE_WIM.wav', [0.8, 5.25, 9.4, 13.4, 17.6, 21.65, 26.0, 30.2]],
	waterrock: ['InMotionAudio - Submerge/WATRMvmt_WaterRockMovement04_InMotionAudio_Submerge.wav', [0.05, 0.38, 0.68, 2.35]],
};

// Layers: src, at (s), len, a: attack, hp/lp (Hz), rate (pitch), gain (dB, against
// the layer's own peak). `toe` layers land with the front of the foot.
const THUD = (gain, lp = 190, rate = 1.0) => ({ src: 'box', len: 0.16, a: 0.004, lp, hp: 45, rate, gain });
const TOE = 0.085;
const RECIPES = {
	stone: [THUD(-8, 260), { src: 'pebble', len: 0.05, a: 0.001, lp: 3200, hp: 180, rate: 0.85, gain: -7 }, { src: 'stone', len: 0.06, a: 0.002, lp: 1400, hp: 120, gain: -9 },
		{ src: 'rubble', len: 0.1, a: 0.02, hp: 900, lp: 5000, gain: -21, at: 0.03 }, { src: 'pebble', len: 0.04, a: 0.002, lp: 2600, hp: 300, rate: 1.0, gain: -13, at: TOE }],
	gravel: [THUD(-16), { src: 'rubble', len: 0.17, a: 0.008, hp: 500, lp: 6500, gain: -4 }, { src: 'rubble', len: 0.14, a: 0.015, hp: 800, lp: 7000, rate: 1.2, gain: -8, at: TOE },
		{ src: 'ski', len: 0.2, a: 0.02, hp: 700, lp: 5000, gain: -13 }],
	dirt: [THUD(-7, 230), { src: 'ski', len: 0.13, a: 0.01, hp: 250, lp: 1900, rate: 0.85, gain: -10 }, { src: 'rubble', len: 0.09, a: 0.012, hp: 400, lp: 2600, gain: -17, at: 0.02 },
		{ src: 'ski', len: 0.11, a: 0.015, hp: 300, lp: 2200, gain: -14, at: TOE }],
	grass: [THUD(-15, 180), { src: 'leaf', len: 0.2, a: 0.03, hp: 600, lp: 5500, gain: -8 }, { src: 'stalk', len: 0.13, a: 0.02, hp: 700, lp: 4200, gain: -14, at: 0.03 },
		{ src: 'leaf', len: 0.16, a: 0.03, hp: 900, lp: 6000, rate: 1.1, gain: -12, at: TOE }],
	leaves: [THUD(-19, 180), { src: 'stalk', len: 0.2, a: 0.006, hp: 700, lp: 8500, gain: -4 }, { src: 'twig', len: 0.1, a: 0.002, hp: 900, lp: 8000, gain: -13, at: 0.03 },
		{ src: 'stalk', len: 0.16, a: 0.012, hp: 900, lp: 9000, rate: 1.12, gain: -9, at: TOE }],
	sand: [THUD(-16, 150), { src: 'ski', len: 0.26, a: 0.035, hp: 250, lp: 2600, rate: 0.72, gain: -6 }, { src: 'ski', len: 0.2, a: 0.04, hp: 400, lp: 3400, rate: 0.85, gain: -10, at: TOE + 0.03 }],
	snow: [THUD(-19, 170), { src: 'ski', len: 0.24, a: 0.018, hp: 350, lp: 7000, gain: -4, crunch: 0.8 }, { src: 'ski', len: 0.18, a: 0.02, hp: 500, lp: 8000, rate: 1.15, gain: -8, at: TOE + 0.02, crunch: 0.9 }],
	ice: [THUD(-14, 240), { src: 'pebble', len: 0.045, a: 0.001, hp: 500, lp: 6000, rate: 1.35, gain: -7 }, { src: 'ski', len: 0.14, a: 0.012, hp: 900, lp: 8000, rate: 1.2, gain: -11, crunch: 1.0 },
		{ src: 'pebble', len: 0.035, a: 0.001, hp: 700, lp: 6500, rate: 1.5, gain: -14, at: TOE }],
	mud: [THUD(-11, 170, 0.9), { src: 'squelch', len: 0.2, a: 0.012, hp: 120, lp: 2400, rate: 0.85, gain: -6 }, { src: 'waterrock', len: 0.2, a: 0.03, hp: 250, lp: 2200, gain: -14, at: 0.05 },
		{ src: 'squelch', len: 0.14, a: 0.02, hp: 250, lp: 3000, rate: 1.05, gain: -12, at: TOE + 0.06 }],
	wood: [THUD(-8, 320, 1.25), { src: 'plank', len: 0.12, a: 0.002, hp: 90, lp: 1300, rate: 0.62, gain: -6 }, { src: 'woodbox', len: 0.08, a: 0.003, hp: 150, lp: 1800, rate: 0.75, gain: -12, at: 0.01 },
		{ src: 'plank', len: 0.09, a: 0.003, hp: 120, lp: 1500, rate: 0.72, gain: -14, at: TOE }],
	metal: [THUD(-12, 260, 1.1), { src: 'barrel', len: 0.17, a: 0.002, hp: 110, lp: 1500, rate: 0.9, gain: -7 }, { src: 'toolbox', len: 0.09, a: 0.002, hp: 500, lp: 3800, gain: -16, at: 0.006 },
		{ src: 'toolbox', len: 0.08, a: 0.003, hp: 600, lp: 4200, rate: 1.1, gain: -20, at: TOE }],
	// A shin pushing through shallows: no thud, a slow swell and nothing sharp.
	water: [{ src: 'water', len: 0.62, a: 0.14, hp: 120, lp: 2600, rate: 1.12, gain: 0 }, { src: 'waterrock', len: 0.26, a: 0.06, hp: 200, lp: 2000, gain: -13, at: 0.22 }],
};
// Stepping in: the same water, quicker and fuller.
const SPLASH = [{ src: 'water', len: 0.75, a: 0.05, hp: 90, lp: 3800, rate: 1.3, gain: 0 }, { src: 'water', len: 0.7, a: 0.12, hp: 150, lp: 3000, rate: 1.0, gain: -5, at: 0.12 }, THUD(-12, 160)];

let seed = 1;
const rand = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const vary = (v, share) => v * (1 + (rand() * 2 - 1) * share);
const amp = (db) => Math.pow(10, db / 20);

const cache = {};
function source(name) {
	if (!cache[name]) {
		const raw = execFileSync('ffmpeg', ['-loglevel', 'fatal', '-i', path.join(LIB, SRC[name][0]), '-ac', '1', '-ar', `${RATE}`, '-f', 'f32le', '-'], { maxBuffer: 1 << 28 });
		cache[name] = new Float32Array(raw.buffer.slice(raw.byteOffset, raw.byteOffset + (raw.length & ~3)));
	}
	return cache[name];
}

// Second-order low- or high-pass (RBJ, Q 0.707).
function filter(buf, hz, high) {
	const w = 2 * Math.PI * hz / RATE, c = Math.cos(w), al = Math.sin(w) / 1.4142, a0 = 1 + al;
	const b1 = (high ? -(1 + c) : 1 - c) / a0, b0 = (high ? (1 + c) / 2 : (1 - c) / 2) / a0, a1 = -2 * c / a0, a2 = (1 - al) / a0;
	let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	for (let i = 0; i < buf.length; i++) {
		const x = buf[i], y = b0 * x + b1 * x1 + b0 * x2 - a1 * y1 - a2 * y2;
		x2 = x1; x1 = x; y2 = y1; y1 = y; buf[i] = y;
	}
}

function layer(out, l, variant) {
	const s = source(l.src), onsets = SRC[l.src][1];
	const from = (onsets[(variant + (l.at ? 3 : 0)) % onsets.length] + rand() * 0.006) * RATE;
	const rate = vary(l.rate || 1, 0.05), len = vary(l.len, 0.12), n = Math.floor(len * RATE);
	const lead = 480;                          // lets the filters settle before the sound starts
	const buf = new Float32Array(n + lead);
	for (let i = 0; i < buf.length; i++) {
		const p = from + (i - lead) * rate, k = Math.floor(p);
		if (k >= 0 && k + 1 < s.length) buf[i] = s[k] + (s[k + 1] - s[k]) * (p - k);
	}
	if (l.lp) filter(buf, vary(l.lp, 0.08), false);
	if (l.hp) filter(buf, l.hp, true);
	// Snow gives way in small breaks, not one smooth hiss.
	let grain = 1, hold = 0;
	const cut = buf.subarray(lead);
	let peak = 1e-9;
	for (let i = 0; i < n; i++) {
		const t = i / RATE;
		const rise = Math.min(1, t / l.a), fall = Math.max(0, (len - t) / (len - Math.min(l.a, len * 0.5)));
		let env = Math.sin(rise * Math.PI / 2) * Math.pow(Math.min(1, fall), 1.8);
		if (l.crunch) {
			if (--hold <= 0) { hold = Math.floor((0.004 + rand() * 0.012) * RATE); grain = 1; }
			grain *= Math.exp(-1 / (0.006 * RATE));
			env *= 1 - l.crunch + l.crunch * grain;
		}
		cut[i] *= env;
		peak = Math.max(peak, Math.abs(cut[i]));
	}
	const g = amp(l.gain + (rand() * 2 - 1) * 1.2) / peak, start = Math.floor(vary(l.at || 0, 0.15) * RATE);
	for (let i = 0; i < n && start + i < out.length; i++) out[start + i] += cut[i] * g;
}

function levelled(out) {
	const w = Math.floor(0.05 * RATE);
	let sum = 0, best = 1e-12, peak = 1e-9;
	for (let i = 0; i < out.length; i++) {
		sum += out[i] * out[i] - (i >= w ? out[i - w] * out[i - w] : 0);
		best = Math.max(best, sum / w);
		peak = Math.max(peak, Math.abs(out[i]));
	}
	const g = Math.min(amp(LEVEL) / Math.sqrt(best), amp(PEAK) / peak);
	for (let i = 0; i < out.length; i++) out[i] *= g;
	return { rms: 20 * Math.log10(Math.sqrt(best) * g), peak: 20 * Math.log10(peak * g) };
}

function emit(name, layers, variant) {
	const len = Math.max(...layers.map(l => (l.at || 0) * 1.15 + l.len * 1.12)) + 0.02;
	const out = new Float32Array(Math.ceil(len * RATE));
	for (const l of layers) layer(out, l, variant);
	const level = levelled(out);
	const file = path.join(OUT, `${name}_${String(variant + 1).padStart(2, '0')}.ogg`);
	execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'f32le', '-ar', `${RATE}`, '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', file], { input: Buffer.from(out.buffer) });
	return `${len.toFixed(2)}s ${level.rms.toFixed(0)}/${level.peak.toFixed(0)}`;
}

fs.mkdirSync(OUT, { recursive: true });
const only = process.argv[2];
Object.entries({ ...RECIPES, splash: SPLASH }).forEach(([name, layers], i) => {
	if (only && only !== name) return;
	seed = 101 + i * 977;
	const made = [];
	for (let v = 0; v < VARIANTS; v++) made.push(emit(name, layers, v));
	console.log(`${name}: ${made.join('  ')}`);
});
