"""Blender 4.3 background build and round-trip review of four Hollowed studies."""
from pathlib import Path
import bpy, bmesh, json, struct
here=Path(__file__).resolve().parent
out=here.parents[1]/"assets/models/creatures/studies"
out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
BUILD=[]
exec((here/"facet_creatures.py").read_text(encoding="utf8"))
exec((here/"bellower_maw.py").read_text(encoding="utf8"))
V=Vector
chest="spine_03"
ash="skin_hollowed"
black="hair_dark"
white="void_white"
cloth="wool_slate"
ivory="bone"
red="wool_oxblood"
def rod(m,a,b,r,w=chest,flat=1,t=(.2,.72),n=6):
    v,f=crystal(a,b,r,sides=n,waist=t,flat=flat)
    pieces.setdefault(m,[]).append((v,f,w))

def oval(m,c,x,y,z,w=chest):
    c=V(c)
    rod(m,c-V((0,0,z)),c+V((0,0,z)),y,w,x/y,(.27,.73),10)

def face(x,y,z,k,w=chest):
    rings=[(-.15,.25),(-.075,.68),(.01,.99),(.082,.93),(.123,.61),(.14,.18)]
    verts=[V((x+.102*k*r*math.sin(i*math.pi/5),y-.11*k*r*math.cos(i*math.pi/5),z+k*h))
           for h,r in rings for i in range(10)]
    faces=[(j+i,j+(i+1)%10,j+10+(i+1)%10,j+10+i) for j in range(0,50,10) for i in range(10)]
    pieces.setdefault(ash,[]).append((verts,faces+[tuple(range(10)),tuple(range(50,60))],w))
    for s in [-1,1]:
        rod(black,(x+s*.071*k,y-.085*k,z+.04*k),(x+s*.012*k,y-.112*k,z+.008*k),.019*k,w)
        rod(black,(x+s*.048*k,y-.097*k,z+.029*k),(x+s*.042*k,y-.078*k,z-.071*k),.01*k,w)
    rod(black,(x,y-.104*k,z-.011*k),(x,y-.065*k,z-.146*k),.033*k,w)
    rod(white,(x,y-.135*k,z-.022*k),(x,y-.093*k,z-.131*k),.009*k,w)

def build(name):
    global pieces
    pieces={}
    thin=name in ("Wretched","Unstitched")
    caster=name=="Unstitched"
    bell=name=="Bellower"
    style=dict(chest=.76,waist=.63,hips=.83,shoulders=1.06,upperarm=.66,forearm=.66,
               thigh=.75,calf=.69,hand=1.35,neck=.72) if thin else dict(
               chest=1.52,waist=1.32,hips=1.14,upperarm=1.51,forearm=1.56,hand=1.45,
               thigh=1.24,calf=1.24,head=.83,neck=1.23)
    fig=fk["Figure"](name,dict(fk["NEUTRAL"],**style),detail=0,head="male").build()
    fig.dress([(white,lambda f: caster and f.tag.startswith("hand")),
               (cloth,lambda f:f.tag.startswith("leg") and f.c.z>.42 or f.tag=="torso" and f.c.z<1),
               (black,lambda f:f.tag=="head" or caster and f.tag=="torso")],default=ash)
    atlas=fk["Atlas"](fig,512,look=dict(skin=ash,hair=ash,eyes=(1,1,1)))
    ch=fig.realise()
    if name=="Wretched":
        for s,sfx in [(1,"_l"),(-1,"_r")]:
            elbow=fig.bone("lowerarm"+sfx)
            extension=.29 if s==1 else .155
            forearm=fig.obj.vertex_groups["lowerarm"+sfx]
            distal=[v.index for v in fig.obj.data.vertices if v.co.x*s>.56]
            for group in fig.obj.vertex_groups:
                group.remove(distal)
            forearm.add(distal,1.0,"REPLACE")
            for idx in distal:
                v=fig.obj.data.vertices[idx]
                v.co.x+=s*extension*max(0,min(1,(v.co.x*s-.56)/.18))
            for j in range(4):
                p=fig.bone("hand"+sfx)+V((s*(extension+.12),.033*(j-1.5),-.019))
                rod(black,p,p+V((s*(.19-.024*abs(j-1)),.02*(j-1.5),-.054)),.021,"lowerarm"+sfx)
            for j in range(4):
                rod(ivory,(s*.064,.04,1.37-j*.056),(s*(.32-j*.036),.096,1.66-j*.109),.031)
                rod(ash,(s*.144,-.028,1.37-j*.057),(s*.018,-.128,1.328-j*.057),.023)
        oval(black,(0,-.08,1.658),.104,.078,.15,"Head")
        for i in range(6):
            z=1.54+i*.041
            rod(white,((i%2)*.022-.01,-.164,z),(.012-(i%2)*.022,-.164,z+.049),.012,"Head")
        for i in range(4):
            oval(ivory,(0,0,1.534-i*.018),.103+i*.01,.098+i*.009,.018,"neck_01")
    elif caster:
        oval(black,(0,-.055,1.67),.112,.095,.167,"Head")
        oval(white,(0,-.14,1.67),.027,.018,.104,"Head")
        for j in range(15):
            a=(j-7)*.265
            d=V((math.sin(a),0,math.cos(a)))
            c=V((0,.098,1.665))
            rod(ivory,c+d*.213,c+d*(.39 if j%2 else .31),.025,"Head")
            rod(white,c+d*.213,c+V((math.sin(a+.265),0,math.cos(a+.265)))*.213,.008,"Head")
        for i in range(12):
            a=i*math.pi/6
            d=V((math.sin(a),-math.cos(a),0))
            top=V((0,.04,1.32))+d*.138
            low=V((0,.04,.34+.13*math.sin(i*4)))+d*.34
            rod(white,top,low,.006,"spine_01")
            rod(cloth,top.lerp(low,.46),low-V((0,0,.108)),.078,"pelvis",.54)
            rod(ivory,top.lerp(low,.55),top.lerp(low,.66),.034,"pelvis")
        for s in (-1,1):
            for i in range(4):
                a=V((s*(.14+.017*i),.038,1.44))
                b=a+V((s*(.31+.05*i),.02,-.32-.076*i))
                rod(white,a,b,.006)
                rod(black,b+V((0,0,.1)),b-V((0,0,.11)),.044)
        oval(white,(0,.02,1.03),.053,.05,.108,"spine_01")
    elif bell:
        for s in (-1,1):
            for j in range(4):
                rod(ash,(s*.132,.02,1.38-j*.072),(s*(.47-j*.033),.131,1.73-j*.136),.09)
            rod(ivory,(s*.112,-.09,1.39),(s*.325,-.21,1.815),.069)
            rod(white,(s*.016,-.12,1.662),(s*.082,-.091,1.682),.011,"Head")
    else:
        face(0,-.06,1.663,1,"Head")
        for s in (-1,1):
            for j in range(2):
                x=s*(.223+.192*j)
                z=1.93-.255*j+.089*s
                y=.097-.085*j
                rod(cloth,(0,.077,1.09),(x,y,z-.022),.185,flat=.82)
                rod(ash,(x*.56,y,1.36),(x,y,z),.125)
                face(x,y-.049,z,.97)
                shoulder=V((x+s*.064,y,z-.164))
                elbow=shoulder+V((s*.185,-.086,.112 if j==0 else -.25))
                palm=elbow+V((s*.071,-.14,.221 if j==0 else -.197))
                oval(ash,shoulder,.09,.081,.081)
                rod(ash,shoulder,elbow,.069,t=(.08,.85))
                oval(ash,elbow,.054,.054,.055)
                rod(ash,elbow,palm,.048,t=(.09,.89))
                oval(ash,palm,.056,.037,.078)
                for u in range(4):
                    v=V((.022*(u-1.5),0,.038 if j==0 else -.038))
                    rod(ash,palm+v,palm+v*3+V((0,-.05,.048 if j==0 else -.048)),.016)
            face(s*.145,-.174,1.308+.037*s,.83)
            for j in range(4):
                rod(red,(s*.27,-.05,1.485-.108*j),(-s*.19,-.218,1.283-.095*j),.033)
        face(0,.104,2.16,.84)
        rod(ash,(0,.15,1.41),(0,.139,2.168),.162)
    oval(cloth,(0,.04,.823 if bell else .967),.18 if thin else .238,.156 if thin else .193,.114,"pelvis")
    atlas.body(ch)
    if caster: static_uvs(atlas,fig.obj,white)
    armour(ch,fig,"Shroud",_robe(fig,top_z=.884 if bell else 1.04,bot_z=.78 if caster else .61,
           r_top=.121 if thin else .176,r_bot=.198 if thin else .253,hem=.155,rows=3),
           cloth,None,atlas=atlas,thick=.004,back="same")
    for mat,items in pieces.items():
        armour(ch,fig,"Relics_"+mat,shard_surface(items),mat,None,atlas=atlas,thick=0)
    gf=glow_faces(atlas)
    me=fig.obj.data
    skin=[p.index for p in me.polygons if me.materials[p.material_index].name.startswith("skin")]
    atlas.paint(ch)
    cracks=paint_cracked(atlas,fig.obj,skin,scale=21,dark=(.24,.23,.28),glow=.42)
    add_glow(atlas,gf,static=True,extra=cracks)
    if bell:
        make_maw(ch,me)
    if caster:
        bm=bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<1.196 or .325<abs(v.co.x)<.425],context="VERTS")
        bm.to_mesh(me)
        bm.free()
        me.update()
    return ch

names=["Wretched","Unstitched","Bellower","Congregation"]
import sys
for name in names:
    if '--preview' in sys.argv: continue
    if '--bellower' in sys.argv and name!='Bellower': continue
    ch=build(name)
    clips=["Idle_Loop","Walk_Loop","Jog_Fwd_Loop","Punch_Jab","Punch_Cross","Spell_Simple_Shoot","Hit_Chest","Death01"]
    file=out/(name+".glb")
    ch.export(str(file),clips)
    if name=='Bellower': animate_maw(file)
    raw=file.read_bytes()
    doc=json.loads(raw[20:20+struct.unpack_from("<I",raw,12)[0]])
    assert set(clips)=={a["name"] for a in doc["animations"]} and doc["skins"] and doc["images"]
    print(name,ch.triangles(),flush=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=5
scene.cycles.use_denoising=True
scene.render.resolution_x=1740
scene.render.resolution_y=760
scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new("Studio")
scene.world.color=(.19,.21,.28)
scene.view_settings.view_transform="AgX"
scene.view_settings.look="AgX - Medium High Contrast"
for name,x in zip(names,(-2.18,-.91,.51,2.16)):
    if '--maw-loop' in sys.argv:
        if name!='Bellower': continue
        x=0
    file=out/(name+".glb")
    if not file.exists(): continue
    prior=set(bpy.data.actions)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.gltf(filepath=str(file))
    roots=[o for o in bpy.context.selected_objects if not o.parent]
    for o in roots:
        o.rotation_mode="XYZ"
        o.rotation_euler.z=-.12
        o.location.x=x
    for o in bpy.context.selected_objects:
        if o.type=="ARMATURE":
            o.animation_data_clear()
            o.animation_data_create().action=next(a for a in set(bpy.data.actions)-prior if "Idle" in a.name and a.id_root=="OBJECT")
            scene.frame_set(7)
        elif o.type=="MESH" and o.data.shape_keys:
            keys=o.data.shape_keys
            keys.animation_data_clear()
            keys.animation_data_create().action=next(a for a in set(bpy.data.actions)-prior if "Idle" in a.name and a.id_root=="KEY")
bpy.ops.mesh.primitive_plane_add(size=100)
floor=bpy.context.object
mat=bpy.data.materials.new("Slate")
mat.diffuse_color=(.038,.058,.09,1)
floor.data.materials.append(mat)
for loc,power,col in [((-4,-4,6),760,(1,.84,.72)),((2,3,4),670,(.5,.8,1)),((4,-4,3),350,(.8,.9,1))]:
    bpy.ops.object.light_add(type="AREA",location=loc)
    lamp=bpy.context.object
    lamp.data.energy=power
    lamp.data.color=col
    lamp.data.size=4
    lamp.rotation_euler=(-Vector(loc)).to_track_quat("-Z","Y").to_euler()
bpy.ops.object.camera_add(location=(0,-10,2.47))
cam=scene.camera=bpy.context.object
cam.rotation_euler=(Vector((0,0,1.09))-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type="ORTHO"
cam.location.x=.1
cam.data.ortho_scale=6.36
scene.render.filepath=str(here.parents[1]/"docs"/"hollowed_studies.png")
if '--maw-loop' in sys.argv:
    import tempfile, subprocess
    folder=Path(tempfile.mkdtemp(prefix="aether_maw_",dir=here))
    print("Preview folder",folder,flush=True)
    scene.render.resolution_x=scene.render.resolution_y=512
    scene.cycles.samples=2
    scene.render.use_persistent_data=True
    cam.location=(1.6,-9,1.86)
    cam.rotation_euler=(Vector((0,-.1,1.275))-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.ortho_scale=1.19
    values=[]
    for i in range(40):
        frame=i*scene.render.fps/16
        scene.frame_set(int(frame),subframe=frame%1)
        values.append(keys.key_blocks["Gape"].value)
        scene.render.filepath=str(folder/("%03d.png"%i))
        bpy.ops.render.render(write_still=True)
    assert max(values)>.95 and min(values)<.1
    subprocess.run(["ffmpeg","-v","error","-y","-framerate","16","-i",str(folder/"%03d.png"),
                    "-filter_complex","split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer:bayer_scale=4",
                    "-loop","0",str(here.parents[1]/"docs"/"bellower_maw.gif")],check=True)
    for i in range(40):
        (folder/("%03d.png"%i)).unlink()
    folder.rmdir()
else:
    bpy.ops.render.render(write_still=True)
