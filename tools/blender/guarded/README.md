# Guarded greatsword

## Play it

Open `res://tests/combat/GuardedPractice.tscn` in Godot 4.7.1 and run the current scene with F6. Hold RMB to brace. Tap LMB for each attack, including the two follow-ups. The existing combat controller can buffer one follow-up at a time. Hold RMB after a strike to return to guard. Release it to return to ordinary play. Escape frees the mouse. The practice floor has no target, so block reactions are exercised by the automated test.

`Guarded_Godot.mp4` is a silent 60 fps Godot capture at the practice weapon's game speed. The capture script queues the moves directly through the player's melee controller. The input test uses the project's stance and attack actions.

## Authoring

Edit **Aether_Arms_Controls.blend**. The original V16 study is preserved one directory up in `idle_study`. Use the camera view to judge the hands. The hilt drives the two wrist targets. The elbow spheres define the bend planes. Select FPArms and use its IK_l and IK_r custom properties to blend between FK at zero and wrist IK at one. Match the poses before switching. The inherited study has dense keys, so keep a copy before simplifying curves.

Use the Torso, Arms, Fingers, Sleeves and Lower body bone collections for visibility. The first-person sleeves run from elbows to rear anchors. Keep those anchors behind the lens. The twist helpers are available for flexible skins. The current segmented gauntlets use the original rigid weights. For another skin bind the mesh to the same rest skeleton and put the mesh object name in the FPArms custom property `arm_mesh`. Changing proportions also calls for checking reach, elbow poles and hand placement. Only the supplied gauntlet mesh has been validated.

**Aether_Arms_Game.blend** is the generated game skeleton with separate actions. Select AetherArms and switch actions in the Action Editor. Each begins at zero. The NLA tracks are muted in the saved file so they do not stack. The builder enables them in memory for glTF export. The bind pose is camera-relative. The item root is parented to the right hand to keep the hilt attached during blends. The camera anchor, two grip bones, blade base and tip are available for attachments.

## Source frames at 60 fps

| Action | V16 frames | Playback |
| --- | --- | --- |
| neutral | 1–17–1 | loop |
| guard_enter | 17–30 | RMB press |
| guard_idle | 30–41–30 | loop while held |
| guard_hit | 37–56 | successful block |
| guard_exit | 30–17 | release from guard |
| pommel | 57–95 | contact 74 |
| diagonal | 95–136 | contact 117 |
| sweep | 136–191 | contact 151 |

Adjacent strikes share an endpoint. The combat controller scales each clip to windup, strike and recovery. The contact marker meets the start of the existing damage sweep. The first two clips finish at the recovery cancel point. The final sweep uses the full recovery. Guard entry, return and block reactions use AnimationPlayer crossfades. Damage checks and input buffering still belong to the game. The exported marker metadata does not dispatch a second damage event.

## Rebuild and verify

From the project root run the following in PowerShell.

```powershell
.\tools\blender\guarded\rebuild.ps1
```

Pass `-Blender` and `-Godot` to override either executable path. The script reads the saved control file, builds the game copy, emits Guarded.glb and clips.json, and samples the control file for comparison. A staging project under .godot imports at 60 fps and checks every sampled joint position against a 1 mm tolerance. It also checks the right-hand grip while blending each attack to guard and neutral. Only then is GuardedArms.scn copied into the game.

The source range is 1–197. Update the clip table in build.py when editing the frame layout. The optional build.py flag `--reset-controls` replaces the editable control file from V16 and discards subsequent authoring edits.

Run the real player checks from the project root.

```powershell
$engine = '.\.godot\creator_engine\Godot_v4.7.1-stable_win64_console.exe'
& $engine --headless --path . --fixed-fps 60 res://tests/combat/test_guarded.tscn
& $engine --headless --path . --fixed-fps 60 res://tests/combat/test_movesets.tscn
```

## Scope

The default Greatsword uses these stance moves. Its diagonal has a single-target cap and no rising lift. The return sweep cleaves from the left. Original motion and stance-damage multipliers are retained. The crafted Whirling Greatsword and Claymore keep their previous chains.

The default greatsword stays on the V16 skeleton and sword from equip to unequip. Neutral, guard and the guarded chain play baked clips. Normal swings blend the procedural hilt path and elbow targets onto that same skeleton. The procedural source meshes stay hidden. Hand offsets are sampled in sword space from neutral after the animation player enters the scene. Keep the rear sleeve bones, sword_pivot, blade_tip and Gauntlets node when rebuilding.

`Greatsword_Light.mp4` shows the three normal LMB cuts with bare hands and then with Warplate and Gauntlets. Reproduce with `light_capture.tscn` at 60 fps. The older `Unified_Greatsword.mp4` predates the dedicated light chain.

## Guard chain (pommel, diagonal, sweep)

`entities/player/guarded/GuardSwings.gd` holds the visible poses. The baked clips still run underneath for markers, guard entry and recovery, but editing their strike poses in Blender no longer changes what the player sees. Each key gives a phase, the right fist, the blade, its edge and the chest turn. Phase 1 begins the strike, 1.6 is contact, 2 starts recovery and 2.4 allows the next buffered attack.

After moving a key, run `res://tests/viewmodel/probe_guard_roll.tscn` headless. It suggests an edge vector per key for natural wrists. Film the chain with `res://tests/viewmodel/capture_guard_moveset.tscn -- guard` in Movie Maker, or add `probe` to a headless run for wrist angles and screen positions per frame.

## Normal LMB chain

`GreatswordLight.gd` samples shoulder, elbow and wrist references from the V16 diagonal and sweep. Its keys set the new grip positions and blade directions in camera space. The default greatsword selects these keys through the light moves in `MovesetCatalog.gd`. Edit the keys there in the animation script to tune reach or timing. Phase 1 begins the strike, 1.6 is contact, 2 starts recovery and 2.4 allows the next buffered swing. Each cut begins from the current pose.

`GuardedView.gd` fits the arm chains to the new strokes. Both hands use the playable character's grip frames. Sleeve and cuff weights in `CharacterArms.gd` meet over rounded elbow and wrist linings. Check both the bare and plated versions when changing proportions.

Run `res://tests/combat/test_greatsword_light.tscn` at 60 and 144 fixed fps to check hand placement, shoulder travel, forearm length, phase continuity, recovery and cancellation.

`CharacterArms.gd` fits the avatar T-pose to first-person joints and caches the mesh per build and cuff thickness. Changes to rest proportions, wrist loops or the hand mesh need a fit check. Equipment base lines select surface treatments and cuff thickness. Items without a known base use their defense values. Dedicated wearable meshes are still future work.

`Character_Arms.mp4` shows bare hands, Scout's Gloves, then Warplate with Gauntlets through the guarded combo. Reproduce with `gear_capture.tscn` in Movie Maker at 60 fps.
