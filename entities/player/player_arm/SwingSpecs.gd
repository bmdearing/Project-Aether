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
##   tip, face: pin the blade direction and its flat (grip +Z) to what a
##     reference frame shows; the solver then only searches the hand position.
##   one_hand: the left hand has let go (left wrist and grip checks skipped).
##   elbow_out: 0-1 right elbow lifted out to the side (match MeleeMove.elbow_out). The rig swings it
##     out over the first half of the strike, so set it on strike and recovery
##     keys only.

const SPECS := {
	&"POMMEL": {
		# Kingdom Come 2 pommel smash, read off every frame of the user's clip
		# (5.62-6.30 s at 30 fps). The left hand lets go at once. 5.68: the
		# right arm whips the sword out to the lower right, blade up and right.
		# 5.75-5.88: the fist sits off the right edge at mid height while the
		# sword turns back. 5.93: the grip enters from the right edge in the
		# top third, pommel pointing left. From there the wrist is locked: the
		# blade lies back along the outside of the forearm (right, a little up,
		# toward the camera), its flat to the camera and the crossguard upright,
		# and the whole fist punches in to just right of centre (6.00 contact),
		# the forearm running in from the bottom-right corner. The press holds
		# while the blade tips up. tip/face are pinned where the frames show them.
		# Camera-space hand = (0.27, -0.28, -0.42) + pos.
		"weapon": "Greatsword",
		"blade": 1.1,
		"lead": "pommel",
		"keys": [
			{"phase": "w", "at": 0.2, "pos": Vector3(0.15, 0.05, 0.07), "ease": 0.6, "one_hand": true, "slack": 0.06, "hint": Vector3(0.72, 0.6, -0.35), "hint_weight": 3.0},
			{"phase": "w", "at": 0.6, "pos": Vector3(0.33, 0.23, 0.12), "ease": 1.0, "one_hand": true, "hands": "out", "slack": 0.06, "hint": Vector3(0.7, 0.5, 0.5), "hint_weight": 3.0},
			{"phase": "w", "at": 1.0, "pos": Vector3(0.45, 0.36, 0.05), "ease": 0.6, "one_hand": true, "hands": "out", "slack": 0.04, "tip": Vector3(0.78, 0.24, 0.58), "face": Vector3(-0.6, 0.0, 0.8)},
			{"phase": "s", "at": 0.6, "pos": Vector3(-0.05, 0.35, 0.09), "ease": 2.0, "one_hand": true, "elbow_out": 1.0, "slack": 0.04, "tip": Vector3(0.78, 0.24, 0.58), "face": Vector3(-0.6, 0.0, 0.8)},
			{"phase": "s", "at": 1.0, "pos": Vector3(-0.09, 0.34, 0.02), "ease": 3.0, "one_hand": true, "elbow_out": 1.0, "arms": "cross", "slack": 0.03, "tip": Vector3(0.78, 0.24, 0.58), "face": Vector3(-0.6, 0.0, 0.8)},
			{"phase": "r", "at": 0.3, "pos": Vector3(-0.09, 0.34, 0.05), "ease": 0.5, "one_hand": true, "elbow_out": 1.0, "arms": "cross", "slack": 0.03, "tip": Vector3(0.76, 0.3, 0.57), "face": Vector3(-0.6, 0.0, 0.8)},
			{"phase": "r", "at": 0.55, "pos": Vector3(-0.11, 0.33, 0.08), "ease": 0.5, "one_hand": true, "elbow_out": 1.0, "arms": "cross", "slack": 0.03, "tip": Vector3(0.6, 0.55, 0.58), "face": Vector3(-0.7, 0.0, 0.72)},
		],
	},
}
