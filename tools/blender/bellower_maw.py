"""Bellower chest jaw. Shape keys follow the existing skeleton clips."""
def make_maw(ch,body):
    # Pull the front of the rib cage clear of the recessed palate.
    for v in body.vertices:
        x,y,z=v.co
        if y<.03 and abs(x)<.25 and .91<z<1.54:
            v.co.y=max(y,.034)
    body.update()
    pts=[[],[]]
    faces=[]
    mats=[]
    def face(ids,mat):
        faces.append(ids)
        mats.append(mat)
    count=32
    # Outer mantle, lips, gums, successive folds into the throat.
    # width, half-height closed/open, depth closed/open, material to next ring
    rings=[
        (.232,.30,.323,-.014,-.014,0),(.298,.246,.341,-.147,-.139,1),
        (.279,.162,.328,-.263,-.253,2),(.254,.121,.294,-.31,-.314,3),
        (.238,.096,.273,-.324,-.335,2),(.219,.077,.251,-.29,-.292,1),
        (.198,.069,.224,-.251,-.238,4),(.177,.061,.194,-.196,-.182,5),
        (.158,.06,.169,-.18,-.17,4),(.145,.048,.151,-.15,-.129,5),
        (.102,.033,.106,-.108,-.108,6),(.071,.019,.073,-.085,-.068,7)]
    def point(i,j,opened):
        x,h,H,d,D,_=rings[j]
        a=math.tau*i/count
        s,c=math.sin(a),math.cos(a)
        # Corners are hinges. Lower jaw descends and retracts on opening.
        f=opened*(.93-.07*c)
        h+=(H-h)*f
        y=d+(D-d)*f+.065*s*s+opened*.053*max(0,-c)**2
        z=1.293-.019*opened+h*c
        ripple=.006*math.sin(7*a+.34*j)
        return V(((x+ripple)*s,y+ripple,z+ripple*c))
    for opened,p in enumerate(pts):
        for j in range(len(rings)):
            p.extend(point(i,j,opened) for i in range(count))
    for j in range(len(rings)-1):
        for i in range(count):
            a=j*count+i
            b=j*count+(i+1)%count
            face((a,a+count,b+count,b),rings[j][-1])
    face(tuple(reversed(range(len(pts[0])-count,len(pts[0])))),7)
    # Curved, tapered teeth. Root and tip move together, keeping the enamel rigid.
    for side in [1,-1]:
        for i in range(-6,7):
            u=(i+(.26 if side<0 else -.26))/7.6
            a=math.asin(u)
            k=a*count/math.tau
            if side<0: k=count/2-k
            length=(.081+.036*(abs(i)==4)+.012*math.cos(i*3.2))*(1-.45*u*u)
            base=len(pts[0])
            for opened,p in enumerate(pts):
                root=point(k,4,opened)+V((0,.012,.012*side))
                for t,r in [(0,.023),(.27,.021),(.67,.012),(1,.001)]:
                    offset=V((-.028*u*t,-.035*math.sin(t*2.32)+(.029 if side<0 else 0)-opened*.021*t,-side*t*length))
                    for q in range(6):
                        phi=math.tau*q/6
                        p.append(root+offset+V((r*math.cos(phi),r*math.sin(phi),0)))
            for j in range(3):
                for q in range(6):
                    a=base+j*6+q
                    b=base+j*6+(q+1)%6
                    ids=(a,b,b+6,a+6)
                    face(ids if side<0 else ids[::-1],8 if j==0 else 9)
            face(tuple(range(base,base+6))[::side],8)
            face(tuple(range(base+18,base+24))[::-side],9)
    me=bpy.data.meshes.new("Bellower_Maw")
    me.from_pydata(pts[0],[],faces)
    ob=bpy.data.objects.new(me.name,me)
    ch.col.objects.link(ob)
    ch._skin(ob)
    ob.vertex_groups.new(name="spine_03").add(list(range(len(pts[0]))),1.0,"REPLACE")
    # One double-sided material with painted vertex colours.
    mat=bpy.data.materials.new("Maw")
    mat.use_nodes=True
    nt=mat.node_tree
    shader=nt.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value=.51
    color=nt.nodes.new("ShaderNodeVertexColor")
    color.layer_name="Pigment"
    nt.links.new(color.outputs["Color"],shader.inputs["Base Color"])
    me.materials.append(mat)
    palette=["463039","672532","993646","be5860","562332","300f1e","170b16","080613","b79771","f6e6bc"]
    col=me.color_attributes.new(name="Pigment",type="BYTE_COLOR",domain="CORNER")
    for f,m in zip(me.polygons,mats):
        for li in f.loop_indices:
            col.data[li].color_srgb=tuple(b/255 for b in bytes.fromhex(palette[m]))+(1,)
    ob.shape_key_add(name="Basis")
    key=ob.shape_key_add(name="Gape")
    for v,p in zip(key.data,pts[1]): v.co=p

def animate_maw(file):
    # Add a weight track to each exported animation, sharing its time span.
    raw=file.read_bytes()
    n=struct.unpack_from("<I",raw,12)[0]
    g=json.loads(raw[20:20+n])
    buf=bytearray(raw[28+n:])
    node=next(i for i,v in enumerate(g["nodes"]) if v["name"]=="Bellower_Maw")
    mesh=g["meshes"][g["nodes"][node]["mesh"]]
    assert all(len(p["targets"])==1 and "COLOR_0" in p["attributes"] for p in mesh["primitives"])
    def floats(values):
        v=len(g["bufferViews"])
        g["bufferViews"].append(dict(buffer=0,byteOffset=len(buf),byteLength=4*len(values)))
        buf.extend(struct.pack("<%df"%len(values),*values))
        g["accessors"].append(dict(bufferView=v,componentType=5126,count=len(values),type="SCALAR",min=[min(values)],max=[max(values)]))
        return len(g["accessors"])-1
    curves={
        "Idle_Loop":[(0,.09),(.14,.18),(.24,.07),(.32,.09),(.49,.88),(.57,1),(.66,.93),(.72,.07),(.77,.15),(.84,.04),(1,.09)],
        "Walk_Loop":[(0,.1),(.25,.44),(.5,.1),(.75,.4),(1,.1)],
        "Jog_Fwd_Loop":[(0,.28),(.25,.59),(.5,.28),(.75,.62),(1,.28)],
        "Punch_Jab":[(0,.1),(.23,.96),(.42,0),(.56,.19),(1,.1)],
        "Punch_Cross":[(0,.1),(.32,1),(.48,0),(.61,.21),(1,.1)],
        "Spell_Simple_Shoot":[(0,.1),(.28,1),(.68,1),(.88,0),(1,.1)],
        "Hit_Chest":[(0,.2),(.25,0),(.67,.73),(1,.1)],
        "Death01":[(0,.1),(.19,1),(.45,.35),(.66,.08),(1,.48)]}
    for a in g["animations"]:
        length=max(g["accessors"][s["input"]]["max"][0] for s in a["samplers"])
        curve=curves[a["name"]]
        a["channels"].append(dict(sampler=len(a["samplers"]),target=dict(node=node,path="weights")))
        a["samplers"].append(dict(input=floats([t*length for t,y in curve]),output=floats([y for t,y in curve]),interpolation="LINEAR"))
    g["buffers"][0]["byteLength"]=len(buf)
    data=json.dumps(g,separators=(",",":")).encode()
    data+=b" "*(-len(data)%4)
    file.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(data)+len(buf),len(data),b"JSON")+data+struct.pack("<I4s",len(buf),b"BIN")+buf)

