class_name SwingSpecs
## First-person swings described by intent. tests/viewmodel/swing_solver.tscn
## turns each spec into a clip (SolvedClips.gd) by searching blade directions
## on the real arm rig, so the wrists, grips and view rules hold by construction.
##
## Spec fields:
##   weapon: weapon type the spec is solved on (its arms, grips and family).
##   blade: blade length in metres past the main hand.
##   lead: the part that hits first on the "lead" key: "pommel", "point" or "edge".
## Key fields (in clip order, the same phases as hand-written clips):
##   phase "w"/"s"/"r", at (share of that phase), pos (hand offset, as in
##   clips), ease.
##   lead: true on the contact key: the lead part aims at a face AIM_DEPTH
##     ahead on the crosshair; "motion": it points along the hands' path from
##     the previous key instead (a hammer blow).
##   blade: "hidden" (out of view, behind the shoulder) or "shown" (the
##     blade crosses the view) or omitted (either).
##   hint: a soft preferred tip direction (camera space).
##   hold: keep the previous key's blade direction (small change only).
##   arms: "cross" lets the arms pass over the centre of the view (a brief
##     cocked pose, as in Kingdom Come 2); otherwise they must stay clear.
##   hands: "in" (default) keeps the main hand in frame; "out" allows it to leave.
##   slack: how far (metres) the solver may move the hands (default 0.12).
##   one_hand: the left hand has let go (left wrist and grip checks skipped).
##   elbow_out: 0-1 right elbow lifted out to the side (match MeleeMove.elbow_out). The rig swings it
##     out over the first half of the strike, so set it on strike and recovery
##     keys only.

const SPECS := {
	&"POMMEL": {
		# Kingdom Come 2 pommel smash (user's clip, 5.4-6.4 s; user confirmed):
		# from the guard the right arm whips the sword out to the right (out of
		# view) as the left hand lets go, then hooks back in level at head
		# height, fist first, the handle level along the forearm, pommel
		# leading left into the face, blade out to the right; a short press, the
		# blade tipping up.
		# Camera-space hand = (0.27, -0.28, -0.42) + pos.
		"weapon": "Greatsword",
		"blade": 1.1,
		"lead": "pommel",
		"keys": [
			{"phase": "w", "at": 0.4, "pos": Vector3(-0.05, 0.23, -0.03), "ease": 0.5, "hint": Vector3(0.1, 0.98, 0.1)},
			{"phase": "w", "at": 1.0, "pos": Vector3(0.33, 0.28, 0.37), "ease": 0.6, "one_hand": true, "hands": "out", "hint": Vector3(0.45, 0.35, 0.82)},
			{"phase": "s", "at": 0.5, "pos": Vector3(0.12, 0.31, 0.12), "ease": 2.0, "one_hand": true, "elbow_out": 1.0, "lead": "motion", "slack": 0.08, "hint": Vector3(0.75, 0.2, 0.6), "hint_weight": 2.0},
			{"phase": "s", "at": 1.0, "pos": Vector3(-0.21, 0.3, -0.08), "ease": 3.0, "one_hand": true, "elbow_out": 1.0, "lead": "motion", "arms": "cross", "slack": 0.06, "hint": Vector3(0.95, 0.1, 0.3), "hint_weight": 2.5},
			{"phase": "r", "at": 0.3, "pos": Vector3(-0.2, 0.33, -0.06), "ease": 0.5, "one_hand": true, "elbow_out": 1.0, "arms": "cross", "slack": 0.04, "hint": Vector3(0.8, 0.45, 0.4), "hint_weight": 4.0},
		],
	},
}
