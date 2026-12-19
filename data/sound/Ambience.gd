extends RefCounted
class_name Ambience
## Looping ambience beds in assets/sfx/ambience/ (cut by
## tools/sfx_pipeline/process_sfx.js, loudness matched to -24 LUFS). Maps
## pick one by id, or layer several (MapTileset.ambience_id, e.g.
## "river:-9,forest"); AudioManager.play_ambience() plays it.

const DIR := "res://assets/sfx/ambience/"
## id -> extra volume in dB.
const LOOPS := {
	"rain": 0.0,
	"factory_hall": -4.0,
	"boiler_room": -3.0,
	"eerie_tunnel": -3.0,
	"wind_gusts": -2.0,
	"wind_calm": 0.0,
	"forest": 0.0,
	"river": -2.0,
	# From the WC3 install (tools/mdx_pipeline/wc3_sounds.js), loudness matched with ffmpeg loudnorm.
	"waves": 0.0,
	"cave_drip": -2.0,
	"lake": -3.0,
}
## Layers full of distinct events (drips, groans, clanks, lapping) that grow
## tiresome heard nonstop. AudioManager fades these in for a short window,
## then leaves a longer silent gap, so they sound SPARSE_DUTY of the time.
const SPARSE := ["cave_drip", "eerie_tunnel", "lake", "boiler_room", "factory_hall"]
const SPARSE_DUTY := 0.3
const SPARSE_ON_SEC := Vector2(6.0, 14.0)
const SPARSE_FADE_SEC := 2.5

const THUNDER := ["thunder_01", "thunder_02", "thunder_03", "thunder_04", "thunder_05"]

static func load_loop(id: String) -> AudioStream:
	if not LOOPS.has(id) or not ResourceLoader.exists(DIR + id + ".ogg"):
		return null
	var stream := load(DIR + id + ".ogg") as AudioStreamOggVorbis
	if stream:
		stream.loop = true
	return stream

static func volume_db(id: String) -> float:
	return LOOPS.get(id, 0.0)

static func random_thunder() -> AudioStream:
	var path: String = DIR + THUNDER.pick_random() + ".ogg"
	return load(path) as AudioStream if ResourceLoader.exists(path) else null
