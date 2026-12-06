"""Add the pose-to-pose combat clips (clips_humanoid.py) to an exported UAL-rig glb without
rebuilding the model: import it into a scratch scene, author its family's clips on the imported
rig as extra NLA tracks, export over the same file. Mesh, skin, atlas and the existing clips go
through the glTF round trip as they are, so a model whose builder has moved on (or needs
uncommitted code) keeps exactly what shipped.

Run in Blender through the MCP: set JOBS = [(glb path, family), ...] before exec.
Families: see clips_humanoid.py. Prints one line per glb.
"""
import os

import bpy

ROOT = r"S:\projects\Project Aether"
TOOLS = os.path.join(ROOT, "tools", "blender")


def _clear(sc):
    for o in list(sc.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)


def augment(path, family):
    win = bpy.context.window
    prev = win.scene
    sc = bpy.data.scenes.get("AUG") or bpy.data.scenes.new("AUG")
    win.scene = sc
    try:
        _clear(sc)  # leftovers would rename the import's meshes and materials (.001)
        bpy.ops.import_scene.gltf(filepath=path)
        objs = list(sc.objects)
        rig = next(o for o in objs if o.type == "ARMATURE")
        ad = rig.animation_data or rig.animation_data_create()
        tracks = {t.name: t for t in ad.nla_tracks}
        kc = {}
        exec(open(os.path.join(TOOLS, "keyframe_clips.py"), encoding="utf-8").read(), kc)
        ns = {"KC": kc, "RIG": rig, "FAMILY": family, "SUFFIX": "_" + rig.name + "_kf"}
        bases = {"staff": "Idle_Loop", "armed": "Sword_Idle", "brawler": "Idle_Loop", "caster": "Idle_Loop",
                 "twohand": "TwoHand_Idle_Loop", "dual": "Sword_Idle", "bow": "Bow_Idle_Loop"}
        tr = tracks.get(bases[family])
        if tr is None or not tr.strips:
            raise RuntimeError("%s: no %s clip to start from" % (path, bases[family]))
        ns["BASE_ACTION"] = tr.strips[0].action
        ad.action = None
        exec(open(os.path.join(TOOLS, "clips_humanoid.py"), encoding="utf-8").read(), ns)
        acts = ns["build_actions"]()
        for name, act in acts.items():
            if name in tracks:
                ad.nla_tracks.remove(tracks[name])
            t = ad.nla_tracks.new()
            t.name = name
            t.strips.new(name, int(act.frame_range[0]), act)
        ad.action = None
        for pb in rig.pose.bones:
            pb.matrix_basis.identity()
        for o in bpy.context.view_layer.objects:
            o.select_set(False)
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, use_active_scene=True,
                                  export_yup=True, export_apply=True, export_vertex_color="ACTIVE",
                                  export_animations=True, export_animation_mode="NLA_TRACKS",
                                  export_force_sampling=True, export_optimize_animation_size=True,
                                  export_def_bones=False)
        clips = sorted(t.name for t in ad.nla_tracks)
        _clear(sc)
        return clips
    finally:
        win.scene = prev


for _path, _family in globals().get("JOBS", []):
    print(os.path.basename(_path), _family, augment(_path, _family), os.path.getsize(_path))
