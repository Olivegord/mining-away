# The Gear Shop kiosk (owner, Nov 27), after the owner's kiosk concept: a yellow cube on
# black feet, a deep inset image panel on one side, the shop pushed out of the front and
# hollow inside, thin shell roofs whose ends curl down, lemon counter and trim, teal panels.
# Sent to the owner's open Blender through the Blender Lab MCP add-on (127.0.0.1:9876);
# it builds the 'Kiosk' scene. 1 Blender unit = 1 stud, front faces -Y.
# Saved as assets/shops/kiosk.blend; exported (split by material, named <Piece>_<Colour>)
# to assets/shops/export/Kiosk.fbx and uploaded as Roblox model 87719447397925.
# Do not export or upload a change without the owner's OK.
import bpy, bmesh
from mathutils import Vector
sc=bpy.data.scenes['Kiosk']; bpy.context.window.scene=sc
for o in list(bpy.data.objects):
    if o.name.startswith(('Kiosk','cut_')): bpy.data.objects.remove(o)
M=bpy.data.materials;Y,K,G,I,W=M['Kiosk_Yellow'],M['Kiosk_Black'],M['Kiosk_Glass'],M['Kiosk_Inside'],M['Kiosk_SignFace']
def face(bm,n,among=None):
    n=Vector(n);fs=among or bm.faces;bm.faces.ensure_lookup_table()
    return max(fs,key=lambda f:f.normal.dot(n)*100+f.calc_center_median().dot(n))
def extrude(bm,faces,vec,mat=None):
    r=bmesh.ops.extrude_face_region(bm,geom=faces)
    vs=[g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)]
    bmesh.ops.translate(bm,vec=vec,verts=vs);bmesh.ops.delete(bm,geom=faces,context='FACES')
    new=[g for g in r['geom'] if isinstance(g,bmesh.types.BMFace)]
    if mat is not None:
        for f in new: f.material_index=mat
    return new
def cuts(bm,faces,co,no):
    geom=list(faces)+list({e for f in faces for e in f.edges})+list({v for f in faces for v in f.verts})
    bmesh.ops.bisect_plane(bm,geom=geom,plane_co=co,plane_no=no)
def obj(name,bm,mats):
    me=bpy.data.meshes.new(name);bm.normal_update();bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new(name,me);sc.collection.objects.link(o)
    for m in mats: me.materials.append(m)
    for p in me.polygons: p.use_smooth=True
    return o

import math
def srgb(r,g,b):
    f=lambda c:(c/255)/12.92 if c/255<=.04045 else ((c/255+.055)/1.055)**2.4
    return (f(r),f(g),f(b),1)
def mat(n,rgb,rough=.55):
    m=bpy.data.materials.get(n) or bpy.data.materials.new(n);m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=srgb(*rgb);p.inputs['Roughness'].default_value=rough
    m.diffuse_color=srgb(*rgb);return m
Y=mat('Kiosk_Yellow',(226,170,36));K=mat('Kiosk_Black',(36,36,40));G=mat('Kiosk_Glass',(52,62,70),.15)
I=mat('Kiosk_Inside',(132,116,96));L=mat('Kiosk_Lemon',(250,214,58),.45);T=mat('Kiosk_Teal',(54,140,146));W=mat('Kiosk_SignFace',(246,246,240))
YEL,BLK,GLS,INS,LEM,TEA=0,1,2,3,4,5
X0,X1,Y0,Y1,Z0,Z1=-3.5,3.5,-3.25,3.25,.55,7.6
OX0,OX1,OUT=-2.3,3.7,2.1
bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
bmesh.ops.scale(bm,vec=(X1-X0,Y1-Y0,Z1-Z0),verts=bm.verts);bmesh.ops.translate(bm,vec=(0,0,(Z0+Z1)/2),verts=bm.verts)
# side: a thin frame, almost all glass
f=face(bm,(-1,0,0));bmesh.ops.inset_region(bm,faces=[f],thickness=.3,depth=0)
for v in f.verts:
    v.co.z=7.3 if v.co.z>4 else 1.6
    v.co.y=2.95 if v.co.y>0 else -2.0
extrude(bm,[f],(.5,0,0));f=face(bm,(-1,0,0),[g for g in bm.faces if abs(g.calc_center_median().x-(X0+.5))<.01]);f.material_index=GLS
# front: split, push the shop out (a touch wider than the cube on the right)
f=face(bm,(0,-1,0));cuts(bm,[f],(OX0,0,0),(1,0,0))
front=[g for g in bm.faces if g.normal.y<-.9 and g.calc_center_median().x>OX0]
extrude(bm,front,(0,-OUT,0))
for v in bm.verts:
    if v.co.x>X1-.01 and v.co.y<Y0+.01: v.co.x=OX1
# the shop face: thin frame, a wide right pillar, then display / counter / cabinet bands
f=face(bm,(0,-1,0));bmesh.ops.inset_region(bm,faces=[f],thickness=.25,depth=0)
for v in f.verts:
    if v.co.x>0: v.co.x=OX1-1.0
    v.co.z=7.0 if v.co.z>4 else .85
FY=Y0-OUT
cuts(bm,[f],(0,0,4.15),(0,0,1));cuts(bm,[g for g in bm.faces if abs(g.calc_center_median().y-FY)<.01 and g.calc_center_median().z<4.15 and g.calc_center_median().x<OX1-1.05],(0,0,3.05),(0,0,1))
band=lambda lo,hi:[g for g in bm.faces if abs(g.calc_center_median().y-FY)<.01 and lo<g.calc_center_median().z<hi and OX0+.2<g.calc_center_median().x<OX1-1.05]
disp=band(4.15,7.0)
# hollow: through the front wall, open out behind it into a room, back to the rear wall
extrude(bm,disp,(0,.3,0))
cap=[g for g in bm.faces if abs(g.calc_center_median().y-(FY+.3))<.01 and g.normal.y<-.9][0]
extrude(bm,[cap],(0,0,0))
cap=[g for g in bm.faces if abs(g.calc_center_median().y-(FY+.3))<.01 and g.normal.y<-.9 and len(g.verts)==4 and g.calc_area()>4][0]
for v in cap.verts:
    v.co.x=3.2 if v.co.x>0 else -2.0
    v.co.z=7.3 if v.co.z>5 else .85
extrude(bm,[cap],(0,(Y1-.3)-(FY+.3),0))
cab=band(.85,3.05);extrude(bm,cab,(0,-.5,0))
f=[g for g in bm.faces if abs(g.calc_center_median().y-(FY-.5))<.01][0]
bmesh.ops.inset_region(bm,faces=[f],thickness=.12,depth=0)
for g in [g for g in bm.faces if abs(g.calc_center_median().y-(FY-.5))<.01]: g.material_index=LEM
bmesh.ops.inset_region(bm,faces=[f],thickness=.18,depth=0);f.material_index=YEL
cuts(bm,[f],((OX0+OX1-1)/2,0,0),(1,0,0))
for g in [g for g in bm.faces if abs(g.calc_center_median().y-(FY-.5))<.01 and g.material_index==YEL]:
    bmesh.ops.inset_region(bm,faces=[g],thickness=.12,depth=0);extrude(bm,[g],(0,.15,0),None)
    g2=face(bm,(0,-1,0),[h for h in bm.faces if abs(h.calc_center_median().y-(FY-.24))<.01 and abs(h.calc_center_median().x-g.calc_center_median().x)<.5]) if False else None
for g in bm.faces:
    c=g.calc_center_median()
    if abs(c.y-(FY-.35))<.01 and g.normal.y<-.9: g.material_index=TEA
# inside the display
for g in bm.faces:
    c=g.calc_center_median()
    if .8<=c.z<=7.35 and FY+.01<c.y<=Y1-.29 and -2.05<=c.x<=3.25: g.material_index=INS
# underneath: base
bot=[g for g in bm.faces if g.normal.z<-.9];bmesh.ops.dissolve_faces(bm,faces=bot)
f=face(bm,(0,0,-1));bmesh.ops.inset_region(bm,faces=[f],thickness=.25,depth=0);extrude(bm,[f],(0,0,-.3),BLK)
for g in bm.faces:
    if g.calc_center_median().z<Z0-.01: g.material_index=BLK
# a thin black stripe round the walls
allf=list(bm.faces);cuts(bm,allf,(0,0,6.55),(0,0,1));allf=list(bm.faces);cuts(bm,allf,(0,0,6.7),(0,0,1))
for g in bm.faces:
    c=g.calc_center_median()
    if 6.55<c.z<6.7 and g.material_index==YEL and abs(g.normal.z)<.1 and not (FY+.01<c.y<=Y1-.29 and -2.05<=c.x<=3.25): g.material_index=BLK
body=obj('Kiosk',bm,[Y,K,G,I,L,T])
bv=body.modifiers.new('Bevel','BEVEL');bv.width=.14;bv.segments=4;bv.limit_method='ANGLE';bv.harden_normals=True
# counter: a lemon strip running past the pillar, a dark tray of glass on it
def slab(name,lo,hi,m,w=.05):
    b=bmesh.new();bmesh.ops.create_cube(b,size=1);lo,hi=Vector(lo),Vector(hi)
    bmesh.ops.scale(b,vec=hi-lo,verts=b.verts);bmesh.ops.translate(b,vec=(lo+hi)/2,verts=b.verts)
    o=obj(name,b,[m]);x=o.modifiers.new('Bevel','BEVEL');x.width=w;x.segments=3;x.harden_normals=True;return o
slab('Kiosk_Counter',(OX0-.1,FY-.95,3.0),(OX1+.35,FY+.3,3.18),L)
tray=slab('Kiosk_Tray',(OX0+.25,FY-.8,3.18),(OX1-1.1,FY+.3,3.75),G,.03)
for v in tray.data.vertices:
    if v.co.z>3.5 and v.co.y<FY: v.co.z=3.35
slab('Kiosk_Ledge',(X0-.35,-2.15,1.42),(X0+.05,3.1,1.58),K,.04)
for i in range(5):
    x=OX0+.7+i*.75;p=slab('Kiosk_Pack%d'%i,(x-.25,FY+1.0,5.8),(x+.25,FY+1.05,6.7),[L,W][i%2],.02)
# feet
for i,(x,y) in enumerate(((X0+.6,Y1-.6),(X1-.6,Y1-.6),(X0+.6,Y0+.5),(OX0+.6,FY+.6),(OX1-.6,FY+.6))):
    slab('Kiosk_Foot%d'%i,(x-.35,y-.35,0),(x+.35,y+.35,.3),K,.06)
# roofs: thin shells whose ends curl down
def canopy(name,s0,s1,ztop,drop,t,r,d0,d1,axis):
    prof=[]
    def arc(cx,cz,ri,a0,a1,n=10):
        for i in range(n+1):
            a=a0+(a1-a0)*i/n;prof.append((cx+ri*math.cos(a),cz+ri*math.sin(a)))
    zb=ztop-drop
    prof.append((s0,zb));arc(s0+r,ztop-r,r,math.pi,math.pi/2);arc(s1-r,ztop-r,r,math.pi/2,0);prof.append((s1,zb))
    prof.append((s1-t,zb));arc(s1-r,ztop-r,r-t,0,math.pi/2);arc(s0+r,ztop-r,r-t,math.pi/2,math.pi);prof.append((s0+t,zb))
    b=bmesh.new()
    P=(lambda s,z,d:(s,d,z)) if axis=='x' else (lambda s,z,d:(d,s,z))
    a=[b.verts.new(P(s,z,d0)) for s,z in prof];c=[b.verts.new(P(s,z,d1)) for s,z in prof]
    b.faces.new(a);b.faces.new(c[::-1]);n=len(prof)
    for i in range(n): b.faces.new((a[i],a[(i+1)%n],c[(i+1)%n],c[i]))
    bmesh.ops.recalc_face_normals(b,faces=b.faces)
    o=obj(name,b,[K]);x=o.modifiers.new('Bevel','BEVEL');x.width=.06;x.segments=2;x.limit_method='ANGLE';x.harden_normals=True;return o
canopy('Kiosk_RoofShop',OX0-.25,OX1+.3,8.55,1.35,.28,.6,FY-.45,.4,'x')
canopy('Kiosk_RoofCube',Y0-.05,Y1+.3,8.3,1.25,.28,.55,X0-.4,.8,'y')
slab('Kiosk_RoofFill',(X0+.1,Y0+.1,Z1),(X1-.1,Y1-.1,8.0),K,.02)
# sign: a thin rectangle on an arm off the right pillar, both faces for the image
slab('Kiosk_SignArm',(OX1-.5,FY+.2,7.0),(OX1+1.0,FY+.42,7.18),K,.03)
slab('Kiosk_SignFrame',(OX1+.9,FY+.15,4.95),(OX1+3.3,FY+.47,7.3),K,.08)
slab('Kiosk_SignFace',(OX1+1.02,FY+.12,5.07),(OX1+3.18,FY+.5,7.18),W,.01)
result={'faces':len(body.data.polygons)}
