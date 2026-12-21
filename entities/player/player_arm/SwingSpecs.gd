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

const SPECS := {
	&"POMMEL": {
		# Hammer from above (user ruling 2026-12-21): out of the guard the hands
		# cock high by the left side with the blade hidden behind the left
		# shoulder, then drop to just above eye level, pommel first along the drop.
		"weapon": "Greatsword",
		"blade": 1.1,
		"lead": "pommel",
		"keys": [
			{"phase": "w", "at": 0.55, "pos": Vector3(-0.2, 0.4, 0.05), "ease": 0.5, "arms": "cross"},
			{"phase": "w", "at": 1.0, "pos": Vector3(-0.47, 0.53, 0.17), "ease": 0.6, "blade": "hidden", "arms": "cross", "hint": Vector3(-0.3, 0.2, 0.93)},
			{"phase": "s", "at": 1.0, "pos": Vector3(-0.3, 0.3, -0.2), "ease": 3.0, "lead": "motion", "slack": 0.06, "hint": Vector3(-0.4, 0.6, 0.7)},
			{"phase": "r", "at": 0.3, "pos": Vector3(-0.31, 0.32, -0.15), "ease": 0.5, "hold": true},
		],
	},
}
