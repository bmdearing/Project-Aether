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
##   lead: true on the contact key; the lead part points along the motion
##     from the previous key.
##   blade: "hidden" (out of view, behind the shoulder) or "shown" (the
##     blade crosses the view) or omitted (either).
##   hint: a soft preferred tip direction (camera space).
##   hold: keep the previous key's blade direction (small change only).
##   arms: "cross" lets the arms pass over the centre of the view (a brief
##     cocked pose, as in Kingdom Come 2); otherwise they must stay clear.
##   hands: "in" (default) keeps the main hand in frame; "out" allows it to leave.
##   slack: how far (metres) the solver may move the hands (default 0.12).

const SPECS := {
	&"POMMEL": {
		"weapon": "Greatsword",
		"blade": 1.1,
		"lead": "pommel",
		"keys": [
			{"phase": "w", "at": 0.55, "pos": Vector3(-0.12, 0.36, 0.04), "ease": 0.5},
			{"phase": "w", "at": 1.0, "pos": Vector3(-0.52, 0.48, 0.2), "ease": 0.6, "blade": "hidden", "arms": "cross", "hint": Vector3(-0.3, 0.2, 0.93)},
			{"phase": "s", "at": 1.0, "pos": Vector3(-0.5, 0.42, -0.02), "ease": 3.0, "lead": true},
			{"phase": "r", "at": 0.3, "pos": Vector3(-0.49, 0.4, 0.02), "ease": 0.5, "hold": true},
		],
	},
}
