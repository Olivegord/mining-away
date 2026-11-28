# The sell station kiosk (owner, Nov 27: "similar to the other one, but also different"),
# after the owner's photo of a red two-module kiosk: two very rounded cubes joined at a
# corner on one pedestal, a deep service bay with a window and counter under a thin black
# hood (cream underside), a tall framed window on the second module, black stripes, and
# the Gear kiosk's rectangle sign. Sent to the owner's open Blender through the Blender
# Lab MCP add-on (127.0.0.1:9876); builds the 'SellKiosk' scene. 1 unit = 1 stud, the
# bay faces -Y. Saved as assets/shops/sell_kiosk.blend; exported split by material
# (<Piece>_<Colour>) to assets/shops/export/SellKiosk.fbx; Roblox model 111229099027603.
# Do not export or upload a change without the owner's OK.
import bpy, bmesh, math
from mathutils import Vector
sc=bpy.data.scenes.get('SellKiosk') or bpy.data.scenes.new('SellKiosk'); bpy.context.window.scene=sc
for o in list(sc.objects): bpy.data.objects.remove(o)
def srgb(r,g,b):
    f=lambda c:(c/255)/12.92 if c/255<=.04045 else ((c/255+.055)/1.055)**2.4
    return (f(r),f(g),f(b),1)
def mat(n,rgb,rough=.35):
    m=bpy.data.materials.get(n) or bpy.data.materials.new(n);m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=srgb(*rgb);p.inputs['Roughness'].default_value=rough
    m.diffuse_color=srgb(*rgb);return m
R=mat('Sell_Red',(214,48,40));K=mat('Sell_Black',(30,28,30),.3);G=mat('Sell_Glass',(52,62,70),.1)
I=mat('Sell_Inside',(92,58,46),.6);C=mat('Sell_Cream',(240,232,214),.5);W=mat('Sell_SignFace',(246,246,240))
RED,BLK,GLS,INS,CRM=0,1,2,3,4
def face(bm,n,among=None):
    n=Vector(n);fs=among or bm.faces;bm.faces.ensure_lookup_table()
    return max(fs,key=lambda f:f.normal.dot(n)*100+f.calc_center_median().dot(n))
def extrude(bm,faces,vec):
    r=bmesh.ops.extrude_face_region(bm,geom=faces)
    vs=[g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)]
    bmesh.ops.translate(bm,vec=vec,verts=vs);bmesh.ops.delete(bm,geom=faces,context='FACES')
def cuts(bm,faces,co,no):
    geom=list(faces)+list({e for f in faces for e in f.edges})+list({v for f in faces for v in f.verts})
    bmesh.ops.bisect_plane(bm,geom=geom,plane_co=co,plane_no=no)
def obj(name,bm,mats,bevel=0,seg=6):
    me=bpy.data.meshes.new(name);bm.normal_update();bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new(name,me);sc.collection.objects.link(o)
    for m in mats: me.materials.append(m)
    for p in me.polygons: p.use_smooth=True
    if bevel:
        b=o.modifiers.new('Bevel','BEVEL');b.width=bevel;b.segments=seg;b.limit_method='ANGLE';b.harden_normals=True
    return o
def cube(lo,hi):
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1);lo,hi=Vector(lo),Vector(hi)
    bmesh.ops.scale(bm,vec=hi-lo,verts=bm.verts);bmesh.ops.translate(bm,vec=(lo+hi)/2,verts=bm.verts);return bm
def slab(name,lo,hi,m,w=.05):
    return obj(name,cube(lo,hi),[m],w,3)
def stripes(bm,zs):
    for z0,z1 in zs:
        cuts(bm,list(bm.faces),(0,0,z0),(0,0,1));cuts(bm,list(bm.faces),(0,0,z1),(0,0,1))
    for g in bm.faces:
        c=g.calc_center_median()
        if g.material_index==RED and abs(g.normal.z)<.1 and any(z0<c.z<z1 for z0,z1 in zs): g.material_index=BLK

def round_edges(bm,offset,seg=8):
    es=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(30)]
    bmesh.ops.bevel(bm,geom=es,offset=offset,segments=seg,profile=.5,affect='EDGES',clamp_overlap=True)
def paint(bm,fn):
    for g in bm.faces:
        m=fn(g.calc_center_median(),g.normal)
        if m is not None: g.material_index=m
SW,Z0,Z1=6.0,1.0,9.0
BAY=1.7
# module A: the service bay, faces -Y
bm=cube((-SW/2,-SW/2,Z0),(SW/2,SW/2,Z1))
round_edges(bm,.85)
f=max([g for g in bm.faces if g.normal.y<-.99],key=lambda g:g.calc_area())
bmesh.ops.inset_region(bm,faces=[f],thickness=.08,depth=0)
extrude(bm,[f],(0,BAY,0))
rim=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(60) and all(v.co.y<-SW/2+BAY+.05 for v in e.verts) and all(v.co.y>-SW/2+.5 for v in e.verts)]
bmesh.ops.bevel(bm,geom=rim,offset=.35,segments=5,profile=.5,affect='EDGES',clamp_overlap=True)
BY=-SW/2+BAY
paint(bm,lambda c,n: INS if (-SW/2+.02<c.y<BY+.02 and n.y>-.9 and abs(c.x)<SW/2-.5 and Z0+.5<c.z<Z1-.5) else None)
back=max([g for g in bm.faces if abs(g.calc_center_median().y-BY)<.02 and g.normal.y<-.9],key=lambda g:g.calc_area())
bmesh.ops.inset_region(bm,faces=[back],thickness=.16,depth=0)
paint(bm,lambda c,n: BLK if (abs(c.y-BY)<.02 and n.y<-.9) else None)
cuts(bm,[back],(0,0,4.5),(0,0,1))
paint(bm,lambda c,n: (GLS if c.z>4.5 else INS) if (abs(c.y-BY)<.02 and n.y<-.9 and abs(c.x)<SW/2-1.0 and Z0+.6<c.z<Z1-.8) else None)
stripes(bm,[(2.9,3.05),(7.55,7.7)])
A=obj('Sell_ModuleA',bm,[R,K,G,I,C])
# module B: back and to the right; its tall window faces +X
OX,OY=SW*.5,SW*.62
bm=cube((OX-SW/2,OY-SW/2,Z0),(OX+SW/2,OY+SW/2,Z1))
round_edges(bm,1.0)
XF=OX+SW/2
f=max([g for g in bm.faces if g.normal.x>.99],key=lambda g:g.calc_area())
bmesh.ops.inset_region(bm,faces=[f],thickness=.25,depth=0)
paint(bm,lambda c,n: BLK if (abs(c.x-XF)<.01 and n.x>.99) else None)
bmesh.ops.inset_region(bm,faces=[f],thickness=.18,depth=0)
cuts(bm,[f],(0,0,3.6),(0,0,1))
win=[g for g in bm.faces if abs(g.calc_center_median().x-XF)<.01 and g.normal.x>.99 and abs(g.calc_center_median().y-OY)<SW/2-1.3 and g.calc_center_median().z>3.6 and g.calc_center_median().z<Z1-1.2]
for g in win: extrude(bm,[g],(-.3,0,0))
paint(bm,lambda c,n: GLS if abs(c.x-(XF-.3))<.01 else None)
stripes(bm,[(2.9,3.05),(7.55,7.7)])
B=obj('Sell_ModuleB',bm,[R,K,G,I,C])
for o in (A,B):
    m=o.modifiers.new('Soft','BEVEL');m.width=.04;m.segments=2;m.limit_method='ANGLE';m.harden_normals=True
# counter across the bay
slab('Sell_Counter',(-SW/2+.6,-SW/2-.15,4.25),(SW/2-.6,BY,4.45),K,.05)
# roof over A: thin shell, ends curl down, cream underside (like the Gear kiosk's)
def canopy(name,s0,s1,ztop,drop,t,r,d0,d1):
    prof=[]
    def arc(cx,cz,ri,a0,a1,n=12):
        for i in range(n+1):
            a=a0+(a1-a0)*i/n;prof.append((cx+ri*math.cos(a),cz+ri*math.sin(a)))
    zb=ztop-drop
    prof.append((s0,zb));arc(s0+r,ztop-r,r,math.pi,math.pi/2);arc(s1-r,ztop-r,r,math.pi/2,0);prof.append((s1,zb))
    prof.append((s1-t,zb));arc(s1-r,ztop-r,r-t,0,math.pi/2);arc(s0+r,ztop-r,r-t,math.pi/2,math.pi);prof.append((s0+t,zb))
    b=bmesh.new();a=[b.verts.new((s,d0,z)) for s,z in prof];c=[b.verts.new((s,d1,z)) for s,z in prof]
    b.faces.new(a);b.faces.new(c[::-1]);n=len(prof)
    for i in range(n): b.faces.new((a[i],a[(i+1)%n],c[(i+1)%n],c[i]))
    bmesh.ops.recalc_face_normals(b,faces=b.faces)
    return obj(name,b,[K],.06,2)
canopy('Sell_Roof',-SW/2-.1,SW/2+.1,Z1+.4,1.9,.3,1.1,-SW/2-.45,SW/2-.6)
slab('Sell_RoofGlow',(-SW/2+.4,-SW/2-.4,Z1+.02),(SW/2-.4,-SW/2+.2,Z1+.1),C,.02)
# one pedestal under the middle, on a dark plate
slab('Sell_Pedestal',(OX/2-.7,OY/2-.7,.2),(OX/2+.7,OY/2+.7,Z0+.1),K,.2)
slab('Sell_Plate',(OX/2-1.6,OY/2-1.6,0),(OX/2+1.6,OY/2+1.6,.2),K,.1)
# rectangular sign on an arm off module A's far side, facing front, like the Gear kiosk's
X=-SW/2
slab('Sell_SignArm',(X-1.3,-SW/2+.9,7.6),(X+.2,-SW/2+1.12,7.8),K,.03)
slab('Sell_SignFrame',(X-3.6,-SW/2+.85,5.4),(X-1.2,-SW/2+1.17,7.9),K,.08)
slab('Sell_SignFace',(X-3.48,-SW/2+.82,5.52),(X-1.32,-SW/2+1.2,7.78),W,.01)
result={'n':len(sc.objects)}
