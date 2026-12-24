"""Blender background build. Optional role names follow -- on the command line."""
import sys
from pathlib import Path

LIBRARY = True
exec(Path(__file__).with_name("facet_roster.py").read_text(encoding="utf8"))
ROLES = "rifleman legionary justicar duelist captain adjudicator pikeman soldier".split()


def build(role):
    heavy = role in ("justicar", "legionary", "adjudicator")
    officer = role in ("captain", "adjudicator")
    light = role in ("duelist", "rifleman")
    plate = "crimson_plate" if officer else "gunmetal" if heavy else "darksteel"
    cloth = "wool_crimson" if officer else "wool_ochre" if light else "wool_blue"
    size = 1.23 if heavy else 1.0 if light else 1.11
    name = "Dir" + role.title()
    fig = fk["Figure"](name, dict(fk["HEROIC"], chest=size, shoulders=size, thigh=1.1, calf=1.1), detail=0,
                       head="male").build()
    fig.dress([
        ("blackened", lambda f: f.tag.startswith("foot") or f.tag.startswith("hand")),
        ("wool_slate", lambda f: f.tag.startswith("leg") or f.tag == "torso" or f.tag.startswith("arm")),
    ])
    atlas = fk["Atlas"](fig, 512, look=dict(hair="hair_dark", eyes=(0.35, 0.35, 0.4)))
    atlas.gear_grid = (5, 5)
    ch = fig.realise()
    atlas.body(ch)
    kw = dict(atlas=atlas, thick=0.008)
    armour(ch, fig, "Cuirass", ring_patch(fig, ("waist", "ribs", "bust", "armpit", "shoulder"), 0.03, scale=chest_bulge(0.02)),
           plate, "brass", **kw)
    armour(ch, fig, "Coat", ring_patch(fig, ("hip", "pelvis"), 0.04), "wool_slate", "brass", **kw)
    for sfx, s in (("_l", 1), ("_r", -1)):
        for i, surf in enumerate(fk["pauldron"](fig, s, size=size, lames=2 if heavy or (officer and s == 1) else 0 if light else 1, n=8, rows=2)):
            armour(ch, fig, f"Pauldron{i}{sfx}", surf, plate, "brass", **kw)
    for name, part, ring, mat in (("Vambrace", "arm", "wrist", "blackened"), ("Greave", "leg", "ankle", "blackened")):
        for sfx, surf in limb_patch(fig, part, ring, 0.02).items():
            armour(ch, fig, name + sfx, surf, mat, "brass", **kw)
    armour(ch, fig, "Skirt", panel(
        [Vector((0.15 * math.sin(a), 0.11 * -math.cos(a) + fig.mid_y, fig.m.co[fig.trows["hip"][0][0]].z + 0.02))
         for a in [math.radians(-150 + 30 * k) for k in range(11)]], 0.23 if light else 0.42, None, 2,
        lambda f, t: {"pelvis": 1 - 0.7 * f, "thigh_l": 0.35 * f * (1 + t), "thigh_r": 0.35 * f * (1 - t)},
        out=(0,-1,0), flare=0.28, folds=0.014), "wool_slate", "brass", atlas=atlas, thick=0.005, back="same")
    armour(ch, fig, "Tabard", tabard(fig, 0.065 if light else 0.1, 0.63 if officer else 0.39),
           cloth, "brass", atlas=atlas, thick=0.005, back="same")
    # Flared pressure hood, recessed smoked glass and projecting filter grille.
    crown = 0.25 if officer else 0.19
    brim = 0.205 if role in ("pikeman","rifleman") else 0.16
    shell = [(crown,crown,.065,.072,.068),(.17,.17,.13,.14,.121),
             (.085,.08,.154,.165,.144),(.066,.04,brim,brim,brim-.012)]
    for label, rings, mat in [
        ("Sallet",shell,plate),
        ("Glass",[(.08,.08,.15,.16,.14),(-.04,-.055,.155,.16,.139)],"blackened"),
        ("Mask",[(-.018,-.03,.17,.169,.15),(-.10,-.13,.166,.15,.135),(-.16,-.14,.11,.11,.108)],plate)]:
        armour(ch,fig,label,hm["helm"](fig,rings,Surface),mat,"brass",atlas=atlas,thick=.004)
    def fit(label, bone, transform, parts):
        for mat, meshes in parts.items():
            armour(ch,fig,label+mat,solid_surface(meshes,transform,bone),mat,None,atlas=atlas,thick=0)
    bezel = [box((.085,.035,.012),(0,-.173,z)) for z in (-.045,-.075,-.105)]
    bezel += [box((.013,.022,.098),(x,-.169,-.074)) for x in (-.043,.043)]
    if officer:
        bezel += [box((.025,.16,h),(x,0,.204+h/2)) for x,h in [(-.04,.09),(0,.14),(.04,.09)]]
    fit("Breather","Head",Matrix.Translation(hm["head_frame"](fig)),{
        "brass":bezel,"gilt":[box((.064,.018,.021),(x,-.149,.022)) for x in (-.046,.046)],
        "blackened":[box((.09,.036,.093),(0,-.154,-.074))]})
    left = Vector((.8,.07,1.405))
    if role == "rifleman":
        # Barrel and sights aligned to the two-handed firing pose.
        grip = Matrix.Translation(GRIP_R) @ Matrix.Rotation(-math.pi/2,4,"Y") @ Matrix.Rotation(-math.pi/2,4,"Z")
        fit("Carbine","hand_r",grip,{
            "gunmetal":[lathe([(.09,.036),(.28,.036),(.31,.022),(.68,.022),(.69,.035),(.76,.035)],10,False),
                        box((.092,.075,.32),(-.018,0,.055)),box((.14,.046,.06),(-.107,0,.145))],
            "brass":[lathe([(z,.039),(z+.019,.039)],10,False) for z in (.22,.27,.66)],
            "wood":[box((.16,.05,.067),(-.085,0,0)),box((.085,.06,.19),(-.026,0,-.17))]})
    elif role == "pikeman":
        prop(ch,fig,atlas,"Pike",{"wood":[lathe([(-.53,.021),(1.15,.018)],8,False)],
            "steel":[blade(1.12,1.55,.065,.035,.012,.008,1.72,"diamond",steps=4)],
            "brass":[lathe([(1.0,.023),(1.1,.046),(1.15,.031)],8,False)]})
    elif role in ("justicar","adjudicator"):
        length = .68 if role == "justicar" else .48
        prop(ch,fig,atlas,"Gavel",{"blackened":[lathe([(-.18,.025),(length,.025)],8,False)],
            "steel":[box((.38,.148,.17),(0,0,length))],
            "brass":[box((.035,.164,.19),(x,0,length)) for x in (-.15,0,.15)]})
    else:
        sword = arming_sword()
        if role == "duelist":
            sword["steel"] = [blade(.07,.54,.045,.025,.008,.005,.74,"diamond",steps=4)]
            prop(ch,fig,atlas,"Offhand",sword,"hand_l",left)
        prop(ch,fig,atlas,"Sword",sword)
        if role in ("legionary","captain"):
            w,h = (.29,.47) if heavy else (.21,.28)
            shield = Matrix.Translation(left) @ Matrix.Rotation(math.pi/4,4,"X") @ Matrix.Rotation(math.pi/2,4,"Z") @ Matrix.Translation((0,-.11,0))
            fit("Pavise","hand_l",shield,{plate:[prism([(-w,h*.85),(0,h),(w,h*.85),(w,-h*.69),(0,-h),(-w,-h*.69)],.065)],
                "brass":[box((.035,.035,h*1.85),(0,-.037,0)),box((w*1.9,.035,.033),(0,-.037,h*.45))]})
    atlas.paint(ch)
    heal_cells(atlas,DOMES)
    ch.rig.location = (0,0,0)
    clips = CLIPS + combat_clips(ch.rig,"directorate_soldier")
    if role == "rifleman":
        clips += ["Pistol_Idle_Loop","Pistol_Shoot"]
    ch.export(os.path.join(ROOT,"assets","models","characters","facet_directorate_"+role+".glb"),clips)
    print("Built",role,ch.triangles())


for role in (sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ROLES):
    assert role in ROLES
    build(role)

