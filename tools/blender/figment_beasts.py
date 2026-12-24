"""Run with Blender 4.3 in background. Generates three standalone rigged studies."""
from pathlib import Path
from copy import deepcopy
import bpy, math, json, struct
from mathutils import Vector
here = Path(__file__).resolve().parent
out = here.parents[1] / "assets/models/creatures/studies"
out.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
BUILD = []
exec((here / "facet_creatures.py").read_text(encoding="utf8"))
for key, rgb in dict(ink="142232", moss="24645d", ice="b4fff4", jade="3aefc0",
                     sand="d7984f", rust="a44021", coal="412332", sun="ffb52c",
                     pearl="ffe2b2", deep="253666", pink="ff6385", fin="834ba0",
                     blue="4edafa").items():
    fk["MATERIALS"][key] = (tuple(c / 255 for c in bytes.fromhex(rgb)), .7, 0)

def spike(mat, a, b, r, w="Head", flat=1, waist=(.17,.6), n=6):
    v,f = crystal(a,b,r,sides=n,flat=flat,waist=waist)
    pieces.setdefault(mat,[]).append((v,f,w))

def beam(mat,a,b,r,w="Head"):
    d=(Vector(b)-Vector(a)).normalized()*r
    spike(mat,Vector(a)-d,Vector(b)+d,r,w,waist=(.1,.9))

def jewel(mat,c,r,w="Head"):
    x,y,z=c
    spike(mat,(x,y,z-r),(x,y,z+r),r,w,waist=(.3,.7),n=8)

class StudyQuad(Quad):
    def legs(self,n=6):
        # Keep the same front across the knee and ankle when the leg bends back.
        def frame(t):
            side=t.normalized().cross(Vector((0,-1,0))).normalized()
            return side,side.cross(t).normalized()
        old=qd["ring_frame"]
        try:
            qd["ring_frame"]=frame
            super().legs(n)
        finally:
            qd["ring_frame"]=old
        for kind,bone in [("front","hand"),("hind","foot")]:
            x,y,z=self.P[kind]["joints"][-1]
            for s,end in [(1,"_l"),(-1,"_r")]:
                if self.name=="Lanternmaw":
                    for i in (-1,0,1):
                        spike("fin",(s*x,y+.03,.04),(s*x+.069*i,y-.18+.028*abs(i),.013),.036,bone+end,.54)
                else:
                    r=.057 if self.name=="Glasshart" else .072
                    spike("ink",(s*x,y+.045,.055),(s*x,y-.112,.037),r,bone+end,.72,(.33,.76))

def hart():
    p=deepcopy(WOLF)
    p.update(fur="moss",saddle="ink",belly="ice",glow={"jade":.8})
    p["spine"]=[(0,.69,1.13),(0,.62,1.1),(0,.56,1.07),(0,.5,1.04),
                (0,.4,1.05),(0,.1,1.04),(0,-.2,1.09),(0,-.41,1.22),(0,-.55,1.57),(0,-.84,1.43)]
    p["jaw"]=((0,-.6,1.49),(0,-.81,1.385))
    for leg in ("front","hind"):
        l=p[leg]
        l["joints"]=[(x,y,z+dz) for (x,y,z),dz in zip(l["joints"],[.25,.24,.15,.06,0])]
        l["radii"]=[.105,(.1,.12),.057,.032,.04]
        l["toe"]=.045
    q=StudyQuad("Glasshart",p,fk).build()
    _jaw(q,.046,"ice")
    jewel("ink",(0,-.833,1.436),.044)
    spike("jade",(0,-.69,1.56),(0,-.6,1.81),.038)
    for s in (-1,1):
        def pt(x,y,z): return (s*x,y,z)
        spike("moss",pt(.06,-.53,1.6),pt(.32,-.4,1.73),.063,flat=.62)
        spike("ice",pt(.09,-.566,1.6),pt(.3,-.45,1.71),.036)
        jewel("ink",pt(.098,-.647,1.57),.038)
        jewel("jade",pt(.112,-.667,1.575),.023)
        a,b,c,d=pt(.065,-.54,1.63),pt(.17,-.51,1.84),pt(.39,-.39,1.97),pt(.5,-.22,2.16)
        beam("pearl",a,b,.047)
        beam("pearl",b,c,.038)
        beam("pearl",c,d,.028)
        for base,tip,r in [(b,pt(.19,-.64,2.1),.032),(c,pt(.36,-.45,2.28),.033),
                           (d,pt(.53,-.19,2.38),.027),(b,pt(.42,-.71,1.94),.028),
                           (d,pt(.67,-.27,2.27),.024)]:
            mid=Vector(base).lerp(Vector(tip),.48)
            beam("pearl",base,mid,r)
            spike("jade",mid.lerp(Vector(base),.18),tip,r*1.23)
        for i in range(5):
            u=7.05+i*.17
            v,_=q.trunk_point(u)
            spike("ice" if i%2 else "jade",v+Vector(pt(.09,0,0)),v+Vector(pt(.18,.22,.09)),.053,q.trunk_w(u))
        for i in range(5):
            u=4.45+.36*i
            v,_=q.trunk_point(u)
            jewel("jade",v+Vector(pt(.146,0,.07)),.023,q.trunk_w(u))
    return q

def kiln():
    p=deepcopy(BOAR)
    p.update(fur="coal",saddle="rust",belly="sand",glow={"sun":.85})
    p["stations"]=[(u,x*1.26,t,b) for u,x,t,b in p["stations"]]
    q=StudyQuad("Kilnback",p,fk).build()
    _jaw(q,.07,"coal")
    for i in range(7):
        u=3.85+i*.55
        v,_=q.trunk_point(u)
        w=q.trunk_w(u)
        R=[.225,.29,.31,.33,.36,.39,.355][i]
        for j in range(-2,3):
            angle=j*.59
            radial=Vector((math.sin(angle),0,math.cos(angle)))
            base=v+radial*R*.77
            spike("rust" if (i+j)%2 else "sand",base+Vector((0,-.16,0)),
                  base+Vector((0,.21,0))+radial*.085,.142,w,flat=.78,waist=(.32,.55))
            if j==0:
                spike("coal",base,base+Vector((0,.18,.13+i*.018)),.084,w)
                spike("sun",base+Vector((0,.075,.09)),base+Vector((0,.155,.12+i*.018)),.028,w)
    for s in (-1,1):
        jewel("coal",(.16*s,-.688,.675),.059)
        jewel("sun",(.19*s,-.714,.675),.036)
        spike("sand",(.035*s,-.764,.724),(.252*s,-.475,.87),.099)
        beam("pearl",(.07*s,-.753,.48),(.205*s,-.82,.545),.052,"jaw")
        spike("pearl",(.187*s,-.81,.515),(.246*s,-.885,.765),.048,"jaw")
        for k in range(3):
            spike("rust",(.15*s,-.35,.76-k*.085),(.375*s,-.23,.67-k*.11),.103,"upperarm"+("_l" if s>0 else "_r"))
    spike("sand",(0,-.59,.84),(0,-.932,.514),.117)
    spike("coal",(0,-.72,.65),(0,-1.01,.91),.098)
    return q

def lantern():
    p=deepcopy(WOLF)
    p.update(fur="deep",saddle="ink",belly="fin",glow={"pink":.65,"blue":1})
    p["spine"]=[(0,1.53,.58),(0,1.16,.39),(0,.82,.42)]+[(x,y,z*.61) for x,y,z in p["spine"][3:]]
    p["stations"]=[(u,x*(2.15 if u>=8 else 1.25),t*.88,b*.88) for u,x,t,b in p["stations"]]
    p["jaw"]=((0,-.61,.51),(0,-.895,.475))
    for leg in ("hind","front"):
        l=p[leg]
        l["joints"]=[(x*k,y,z*.61) for (x,y,z),k in zip(l["joints"],(1.1,1.45,2.55,2.4,2.5))]
        l["toe"]=.14
    q=StudyQuad("Lanternmaw",p,fk).build()
    _jaw(q,.16,"fin",.4)
    chain=[(0,-.59,.68),(0,-.64,.93),(0,-.84,1.05),(0,-1.045,.992),(0,-1.1,.874)]
    for a,b in zip(chain,chain[1:]): beam("deep",a,b,.026)
    jewel("blue",chain[-1],.081)
    for s in (-1,1):
        for i in range(3):
            root=(s*.155,-.58+i*.05,.62-i*.036)
            tip=(s*(.43+i*.049),-.427+i*.05,.947-i*.19)
            spike("fin",root,tip,.091,flat=.54)
            spike("pink",Vector(root).lerp(Vector(tip),.36)+Vector((0,-.04,0)),tip,.041)
            jewel("blue",(s*(.168-i*.04),-.711-i*.043,.623-i*.008),.034-i*.005)
        for i in range(5):
            x=s*(.027+i*.034)
            y=-.848+i*.026
            spike("pearl",(x,y,.564),(x,y-.017,.441+.03*(i%2)),.021)
        for i in range(10):
            u=2.3+.51*i
            c,_=q.trunk_point(u)
            width=min(p["stations"],key=lambda t:abs(t[0]-u))[1]
            jewel("blue",c+Vector((s*width*.93,0,.044)),.02,q.trunk_w(u))
        spike("fin",(0,1.15,.404),(.265*s,1.72,.65),.111,"tail_03",flat=.4)
        spike("pink",(0,1.35,.51),(.24*s,1.725,.65),.052,"tail_03",flat=.45)
    q.part("Sail",_crest(q,2,7,12,.17,"fin",lean=1,r=.065),"fin")
    return q

models=[]
for build in (hart,kiln,lantern):
    pieces={}
    q=build()
    for m,parts in pieces.items(): q.part(m,parts,m)
    q.paint()
    q.clips()
    path=out/(q.name+".glb")
    q.export(str(path))
    raw=path.read_bytes()
    doc=json.loads(raw[20:20+struct.unpack_from("<I",raw,12)[0]])
    names=[a["name"] for a in doc["animations"]]
    assert set(names)==set(q.actions) and doc["skins"] and doc["images"]
    print(q.name,q.triangles(),names,flush=True)
    models.append(q)

# Inspect the delivered GLBs in a clean scene at a common scale.
files=[out/(q.name+".glb") for q in models]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=5
scene.cycles.use_denoising=True
scene.render.resolution_x=1520
scene.render.resolution_y=720
scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new("Studio")
scene.world.color=(.32,.39,.52)
scene.view_settings.view_transform="AgX"
scene.view_settings.look="AgX - Medium High Contrast"
for file,x in zip(files,(-2.18,0,2.05)):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.gltf(filepath=str(file))
    roots=[o for o in bpy.context.selected_objects if not o.parent]
    for o in roots:
        o.rotation_mode="XYZ"
        o.rotation_euler.z=-.89
        o.location.x=x
    for o in bpy.context.selected_objects:
        if o.type=="ARMATURE":
            o.animation_data_clear()
            o.data.pose_position="REST"
bpy.ops.mesh.primitive_plane_add(size=100)
floor=bpy.context.object
mat=bpy.data.materials.new("Slate")
mat.diffuse_color=(.038,.058,.09,1)
floor.data.materials.append(mat)
for loc,power,col in [((-4,-4,6),720,(1,.84,.72)),((2,3,4),950,(.5,.8,1)),((4,-4,3),350,(.8,.9,1))]:
    bpy.ops.object.light_add(type="AREA",location=loc)
    lamp=bpy.context.object
    lamp.data.energy=power
    lamp.data.color=col
    lamp.data.size=4
    lamp.rotation_euler=(-Vector(loc)).to_track_quat("-Z","Y").to_euler()
bpy.ops.object.camera_add(location=(0,-10,4.5))
cam=scene.camera=bpy.context.object
cam.rotation_euler=(Vector((0,0,1.02))-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type="ORTHO"
cam.location.x=.24
cam.data.ortho_scale=7.32
scene.render.filepath=str(here.parents[1]/"docs"/"figment_beasts.png")
bpy.ops.render.render(write_still=True)
