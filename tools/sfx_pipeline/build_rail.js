// Builds the railway sounds in assets/sfx/rail/ from Sonniss GDC 2024 recordings.
// Run: node tools/sfx_pipeline/build_rail.js   (needs ffmpeg on PATH)
// The library is expected beside the project, in ../Sounds (or AETHER_SOUNDS).
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '../..');
const LIB = process.env.AETHER_SOUNDS || path.resolve(ROOT, '../Sounds');
const OUT = path.join(ROOT, 'assets/sfx/rail');
const fade = (len, inn, out) => `afade=t=in:d=${inn},afade=t=out:st=${len - out}:d=${out}`;

// name: [file, start, length, filters]
const CUTS = {
	horn: ['Pole Position - Steam Engine Model/Steam Engine Model - Engine - Whistle Short - CO-100k - Pitched Down 3 Octaves.wav', 14.5, 5, `highpass=f=70,lowpass=f=5000,${fade(5, 0.08, 2.6)}`],
	brake: ['Jake Fielding - Train Onboards/TRNSbwy_London Underground, Metro, Break Squeal,_JF_Train Tracks_03.wav', 56, 9, `highpass=f=120,lowpass=f=4200,${fade(9, 1.5, 3)}`],
	door: ['Jake Fielding - Train Onboards/DOORHydr_Train Door Close_JF_Train Tracks .wav', 0, 1.2, fade(1.2, 0.005, 0.2)],
};
// The roll loops: its last 3 s are crossfaded under its first.
const ROLL = ['InMotionAudio - UK Train Interior Ambience/AMBTran_TrainInterior21_InMotionAudio_UKTrainInteriorAmbience.wav', 41, 27, 3];

const ff = (args) => execFileSync('ffmpeg', ['-loglevel', 'error', '-y', ...args], { stdio: 'inherit' });
const enc = (out) => ['-ac', '1', '-ar', '44100', '-c:a', 'libvorbis', '-q:a', '5', path.join(OUT, out + '.ogg')];
fs.mkdirSync(OUT, { recursive: true });
for (const [name, [file, at, len, filters]] of Object.entries(CUTS))
	ff(['-ss', `${at}`, '-t', `${len}`, '-i', path.join(LIB, file), '-af', `${filters},loudnorm=I=-18:TP=-3`, ...enc(name)]);
const [file, at, len, x] = ROLL;
ff(['-ss', `${at}`, '-t', `${len + x}`, '-i', path.join(LIB, file), '-filter_complex',
	`[0:a]aformat=channel_layouts=mono,highpass=f=35,lowpass=f=6500,asplit[a][b];[a]atrim=${x}:${len + x},asetpts=PTS-STARTPTS[body];[b]atrim=0:${x},asetpts=PTS-STARTPTS[head];[body][head]acrossfade=d=${x}:c1=qsin:c2=qsin,volume=2dB,alimiter=limit=0.7[o]`,
	'-map', '[o]', ...enc('roll')]);
