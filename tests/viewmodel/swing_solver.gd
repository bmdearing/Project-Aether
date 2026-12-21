extends Node
## Solves SwingSpecs into clips on the real arm rig and writes SolvedClips.gd.
## For each key it searches blade directions; for each direction it turns the
## wrist facing until the arm solver no longer has to roll the hands round the
## handle, then scores: wrist bend and twist (both arms), the handle seen
## between the hands from the camera, the lead part along the motion, the
## blade hidden or shown as asked, and continuity with the previous key.
## Run: Godot --headless --path . res://tests/viewmodel/swing_solver.tscn --quit-after 2000000 [-- NAME]

const OUT := "res://entities/player/player_arm/SolvedClips.gd"
## Viewmodel vertical FOV (ViewmodelMaterials.FOV) and the aspect checked.
const ASPECT := 16.0 / 9.0
const WRIST_HARD := 55.0
const WRIST_SOFT := 40.0
const TWIST_SOFT := 60.0
## Handle must cross the view ray to the hands by this much (degrees) and the
## two grips must sit this far apart on screen (tan units).
const HANDLE_ANGLE := 30.0
const HANDLE_SEP := 0.1
const FRAMES := 4
## A visible arm nearer the camera than this (metres) fills the screen.
const ARM_NEAR := 0.27
## How far ahead (metres) a lead key's target sits on the crosshair line (melee range).
const AIM_DEPTH := 1.0

var _player: Player
var _rig: PlayerArmRig
var _arms: ViewmodelArms
var _cam: Camera3D
var _blade := 1.0
var _shift := Vector3.ZERO

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var only: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	GameState.reset_to_defaults()
	var solved := _load_existing()
	for name in SwingSpecs.SPECS:
		if only != "" and String(name) != only:
			continue
		var spec: Dictionary = SwingSpecs.SPECS[name]
		await _setup(spec)
		solved[name] = await _solve(name, spec)
	_write(solved)
	if _rig:
		_rig.release_override = -1.0
		_rig.elbow_override = -1.0
	print("SOLVER_DONE")
	get_tree().quit()

func _setup(spec: Dictionary) -> void:
	if _player:
		_player.queue_free()
		await get_tree().process_frame
	_player = load("res://entities/player/Player.tscn").instantiate()
	add_child(_player)
	var w := Weapon.new()
	w.weapon_type = spec["weapon"]
	w.is_two_handed = ["Greatsword", "Claymore", "Halberd", "Spear", "Staff", "Greataxe"].has(w.weapon_type)
	w.base_damage_min = 1.0
	w.base_damage_max = 1.0
	w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
	_player.equipment.primary_weapon = w
	_player.equipment.equipment_changed.emit()
	for i in 30:
		await get_tree().process_frame
	_rig = _player.arm_rig
	_arms = _rig.find_children("*", "ViewmodelArms", true, false)[0]
	_cam = _player.get_node("Head/Camera3D")
	_rig.wrist_limit = false
	_blade = spec.get("blade", 1.0)
	_shift = PlayerArmRig.MOVE_RECENTRE.get(_rig.get_family(), Vector3.ZERO)

## Holds one pose and measures it.
var _key: Dictionary = {}

func _eval(pos: Vector3, tip: Vector3, face: Vector3) -> Dictionary:
	_rig.release_override = 1.0 if _key.get("one_hand", false) else 0.0
	_rig.elbow_override = float(_key.get("elbow_out", 0.0))
	_rig._start(_rig._main_track, [["s", 1.0, pos + _shift, tip, face, 1.0]], 0.0, 0.01, 30.0, _rig._main_rest())
	for i in FRAMES:
		await get_tree().process_frame
	var inv := _cam.global_transform.affine_inverse()
	var main := inv * _rig._grip.global_position
	var off := inv * _rig._off.global_position
	var tip_dir := (inv.basis * _rig._grip.global_basis.y).normalized()
	return {
		"bend_r": rad_to_deg(_arms.wrist_bend["r"]), "bend_l": rad_to_deg(_arms.wrist_bend["l"]),
		"twist_r": rad_to_deg(_arms.wrist_twist["r"]), "twist_l": rad_to_deg(_arms.wrist_twist["l"]),
		"roll_r": _arms.hand_roll["r"], "roll_l": _arms.hand_roll["l"],
		"main": main, "off": off, "end": main + tip_dir * _blade, "mid": main + tip_dir * _blade * 0.5,
		"arm_near": _arm_near("r", inv) if _key.get("one_hand", false) else minf(_arm_near("r", inv), _arm_near("l", inv)),
	}

## Nearest depth (metres) of any part of one arm (shoulder to wrist) over the
## centre of the view; an arm there closer than ARM_NEAR fills the screen.
## Arms at the screen edges may come close, as in a cocked pose.
func _arm_near(side: String, inv: Transform3D) -> float:
	var skel: Skeleton3D = _arms._skeleton
	var a = _arms._arms[side]
	var to_cam := inv * skel.global_transform
	var pts := [to_cam * skel.get_bone_global_pose(a.upper).origin, to_cam * skel.get_bone_global_pose(a.lower).origin, to_cam * skel.get_bone_global_pose(a.hand).origin]
	var near := INF
	for seg in 2:
		for i in 11:
			var p: Vector3 = (pts[seg] as Vector3).lerp(pts[seg + 1], i / 10.0)
			# the middle 55% across and 60% up (sleeves are thick, so a bit wider)
			if _in_central(p):
				near = minf(near, -p.z)
	return near

## Turns the face about the tip until the hands need no roll (3 passes).
## A key that pins `face` (read off a reference frame) keeps it, squared to
## the tip, instead of settling the hand roll.
func _place(pos: Vector3, tip: Vector3, face: Vector3) -> Array:
	if _key.has("face"):
		var f: Vector3 = _key["face"]
		f = (f - tip * f.dot(tip)).normalized()
		return [f, await _eval(pos, tip, f)]
	return await _settle(pos, tip, face)

func _settle(pos: Vector3, tip: Vector3, face: Vector3) -> Array:
	var m := {}
	for i in 3:
		m = await _eval(pos, tip, face)
		var roll: float = (m["roll_r"] + m["roll_l"]) * 0.5
		if absf(roll) < deg_to_rad(4.0):
			break
		face = face.rotated(tip, roll)
	return [face, m]

static func _in_view(p: Vector3, margin := 1.0) -> bool:
	if p.z > -0.03:
		return false
	var t := tan(deg_to_rad(ViewmodelMaterials.FOV) * 0.5) * margin
	return absf(p.y / -p.z) < t and absf(p.x / -p.z) < t * ASPECT

static func _in_central(p: Vector3) -> bool:
	if p.z > -0.03:
		return false
	var t := tan(deg_to_rad(ViewmodelMaterials.FOV) * 0.5)
	return absf(p.y / -p.z) < t * 0.6 and absf(p.x / -p.z) < t * ASPECT * 0.55

static func _screen(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y) / maxf(-p.z, 0.01)

func _score(m: Dictionary, key: Dictionary, spec: Dictionary, tip: Vector3, face: Vector3, prev: Array, motion: Vector3) -> Dictionary:
	var notes: Array[String] = []
	var s := 0.0
	var lead_dot := 0.0
	var one_hand: bool = key.get("one_hand", false)
	for side in (["r"] if one_hand else ["r", "l"]):
		var b: float = m["bend_" + side]
		if b > WRIST_HARD:
			s += 1000.0 + b
			notes.append("bend_%s %d" % [side, b])
		s += maxf(b - WRIST_SOFT, 0.0) * 2.0 + maxf(float(m["twist_" + side]) - TWIST_SOFT, 0.0)
		s += absf(rad_to_deg(m["roll_" + side])) * 0.5
	if key.has("square"):
		# blade square to the forearm = a straight main wrist
		s += maxf(float(m["bend_r"]) - float(key["square"]), 0.0) * 8.0
	var main: Vector3 = m["main"]
	var off: Vector3 = m["off"]
	var near: float = m["arm_near"]
	if near < ARM_NEAR and key.get("arms", "") != "cross":
		s += (ARM_NEAR - near) * 600.0
		notes.append("arm %.2f m over the centre" % near)
	if key.get("hands", "in") == "in" and not _in_view(main):
		s += 80.0
		notes.append("hands out of frame")
	var handle := (off - main).normalized()
	var ray := ((main + off) * 0.5).normalized()
	var cross := rad_to_deg(acos(clampf(absf(handle.dot(ray)), 0.0, 1.0)))
	var sep := _screen(main).distance_to(_screen(off))
	if cross < HANDLE_ANGLE and not one_hand:
		s += (HANDLE_ANGLE - cross) * 3.0
		notes.append("handle %d deg" % cross)
	if sep < HANDLE_SEP and not one_hand:
		s += (HANDLE_SEP - sep) * 400.0
		notes.append("grips %.2f apart" % sep)
	if key.get("lead", false):
		# the lead part aims from the hands at the crosshair (AIM_DEPTH ahead), or
		# along the hands' path for a blow that lands by its own travel (hammer)
		var d := (Vector3(0, 0, -AIM_DEPTH) - main).normalized()
		if key.get("lead", false) is String and key["lead"] == "motion" and motion.length() > 0.01:
			d = motion.normalized()
		match spec.get("lead", "point"):
			"pommel": lead_dot = (-tip).dot(d)
			"point": lead_dot = tip.dot(d)
			"edge": lead_dot = tip.cross(face).normalized().dot(d)
		s += (1.0 - lead_dot) * 80.0
		if lead_dot < 0.6:
			notes.append("lead %.2f" % lead_dot)
	match key.get("blade", ""):
		"hidden":
			# behind the shoulder: the blade end past the camera, its middle out of view
			if (m["end"] as Vector3).z < 0.0:
				s += 80.0 + ((m["end"] as Vector3).z * -100.0)
				notes.append("blade end not behind")
			if _in_view(m["mid"]):
				s += 30.0
				notes.append("blade middle in view")
		"shown":
			if not _in_view(m["end"]) and not _in_view(m["mid"]):
				s += 60.0
				notes.append("blade out of view")
	if key.has("hint"):
		s += rad_to_deg(tip.angle_to(key["hint"])) * float(key.get("hint_weight", 1.5))
	if not prev.is_empty():
		var w := 2.0 if key.get("hold", false) else 0.2
		s += rad_to_deg(tip.angle_to(prev[0])) * w + rad_to_deg(face.angle_to(prev[1])) * 0.1
	return {"score": s, "notes": notes, "cross": cross, "sep": sep, "lead": lead_dot}

func _solve(name: StringName, spec: Dictionary) -> Array:
	var rest := _rig._main_rest()
	var base := await _eval(Vector3.ZERO, rest.tip, rest.face)
	print("%s rest: arm %.2f m, bend r %d l %d, main %s" % [name, base["arm_near"], base["bend_r"], base["bend_l"], _v(base["main"])])
	var prev: Array = [rest.tip.normalized(), rest.face.normalized()]
	var prev_pos := Vector3.ZERO
	var clip: Array = []
	for key: Dictionary in spec["keys"]:
		_key = key
		var pos: Vector3 = key["pos"]
		var cands: Array = []
		if key.has("tip"):
			cands.append((key["tip"] as Vector3).normalized())
		for el in (range(-60, 81, 10) if not key.has("tip") else []):
			for yaw in range(0, 360, 15):
				var tip := Vector3(0, 0, -1).rotated(Vector3.RIGHT, deg_to_rad(el)).rotated(Vector3.UP, deg_to_rad(yaw))
				# cheap filters before touching the rig
				if key.get("hold", false) and tip.angle_to(prev[0]) > deg_to_rad(25.0):
					continue
				cands.append(tip)
		var ranked: Array = []
		for tip: Vector3 in cands:
			# start the face from the previous key's, kept square to the tip
			var face: Vector3 = prev[1] - tip * (prev[1] as Vector3).dot(tip)
			if face.length() < 0.05:
				face = Vector3.UP - tip * tip.y
			var settled := await _place(pos, tip, face.normalized())
			var sc := _score(settled[1], key, spec, tip, settled[0], prev, pos - prev_pos)
			ranked.append({"tip": tip, "face": settled[0], "m": settled[1], "sc": sc, "pos": pos})
		ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sc"]["score"] < b["sc"]["score"])
		if OS.get_environment("SOLVER_DEBUG") != "":
			var dbg: Array = ranked.slice(0, 4)
			if key.get("lead", false):
				var lead_sorted := ranked.duplicate()
				lead_sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sc"]["lead"] > b["sc"]["lead"])
				dbg += lead_sorted.slice(0, 6)
			for r: Dictionary in dbg:
				var mm: Dictionary = r["m"]
				print("   cand main %s end %s tip %s bend r %d l %d roll r %d l %d score %.0f %s" % [_v(mm["main"]), _v(mm["end"]), _v(r["tip"]), mm["bend_r"], mm["bend_l"], rad_to_deg(mm["roll_r"]), rad_to_deg(mm["roll_l"]), r["sc"]["score"], ", ".join(r["sc"]["notes"])])
		var best: Dictionary = ranked[0]
		var best_s: float = best["sc"]["score"]
		# The hands may move up to `slack` metres (grid of 5 per axis) to reach a
		# better pose; the blade search then reruns at the chosen spot.
		var slack: float = key.get("slack", 0.12)
		if slack > 0.0:
			var pool: Array = ranked.slice(0, 5)
			if key.get("lead", false):
				var by_lead := ranked.duplicate()
				by_lead.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sc"]["lead"] > b["sc"]["lead"])
				pool += by_lead.slice(0, 4)
			var steps := [-slack, -slack * 0.5, 0.0, slack * 0.5, slack]
			for r: Dictionary in pool:
				for dx in steps:
					for dy in steps:
						for dz in steps:
							var p := pos + Vector3(dx, dy, dz)
							var st := await _place(p, r["tip"], r["face"])
							var sc2 := _score(st[1], key, spec, r["tip"], st[0], prev, p - prev_pos)
							var s2: float = sc2["score"] + Vector3(dx, dy, dz).length() * 60.0
							if s2 < best_s:
								best_s = s2
								best = {"tip": r["tip"], "face": st[0], "m": st[1], "sc": sc2, "pos": p}
			var moved: Vector3 = best["pos"]
			if moved != pos:
				for tip: Vector3 in cands:
					var face: Vector3 = (best["face"] as Vector3) - tip * (best["face"] as Vector3).dot(tip)
					if face.length() < 0.05:
						face = Vector3.UP - tip * tip.y
					var st := await _place(moved, tip, face.normalized())
					var sc3 := _score(st[1], key, spec, tip, st[0], prev, moved - prev_pos)
					var s3: float = sc3["score"] + (moved - pos).length() * 60.0
					if s3 < best_s:
						best_s = s3
						best = {"tip": tip, "face": st[0], "m": st[1], "sc": sc3, "pos": moved}
		pos = best["pos"]
		var m: Dictionary = best["m"]
		var sc: Dictionary = best["sc"]
		print("%s %s %.2f: pos %s tip %s face %s | bend r %d l %d, twist r %d l %d, handle %d deg, grips %.2f apart, arm %.2f m, score %.0f %s" % [
			name, key["phase"], key["at"], _v(pos), _v(best["tip"]), _v(best["face"]), m["bend_r"], m["bend_l"], m["twist_r"], m["twist_l"],
			sc["cross"], sc["sep"], m["arm_near"], best_s, ", ".join(sc["notes"])])
		clip.append([key["phase"], key["at"], pos, (best["tip"] as Vector3).snapped(Vector3.ONE * 0.01), (best["face"] as Vector3).normalized().snapped(Vector3.ONE * 0.01), key.get("ease", 0.5)])
		prev = [best["tip"], (best["face"] as Vector3).normalized()]
		prev_pos = pos
	return clip

static func _v(v: Vector3) -> String:
	return "Vector3(%s, %s, %s)" % [_f(v.x), _f(v.y), _f(v.z)]

func _load_existing() -> Dictionary:
	var out := {}
	var script: GDScript = load(OUT) if ResourceLoader.exists(OUT) else null
	if script:
		var consts := script.get_script_constant_map()
		for k in consts:
			out[StringName(k)] = consts[k]
	return out

func _write(solved: Dictionary) -> void:
	var lines: Array[String] = ["class_name SolvedClips", "## Generated by tests/viewmodel/swing_solver.tscn from SwingSpecs: edit the spec", "## and re-run the solver, not this file.", ""]
	for name in solved:
		lines.append("const %s := [" % name)
		for k: Array in solved[name]:
			lines.append("\t[\"%s\", %s, %s, %s, %s, %s]," % [k[0], _f(k[1]), _v(k[2]), _v(k[3]), _v(k[4]), _f(k[5])])
		lines.append("]")
		lines.append("")
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()

static func _f(x: float) -> String:
	var s := str(snappedf(x, 0.01))
	return "0.0" if s == "-0" or s == "0" else (s if s.contains(".") else s + ".0")
