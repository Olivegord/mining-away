# Helpers for building the drone models in the owner's open Blender (run
# through the Blender MCP with exec(open(this).read())). Owner, Nov 27:
# models must be "nice and blocky like the refs": flat faces, hard edges, at
# most a tiny one-segment chamfer, flat shading. 1 Blender unit = 1 stud;
# Blender Z up is Roblox Y up. See assets/drones/ref/NOTES.md.
import bpy, bmesh, math
from mathutils import Vector, Matrix

def srgb(r, g, b):
    def lin(c):
        c /= 255
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1)

PALETTE = {
    'Grey': (174, 170, 165), 'Light': (206, 202, 196), 'Dark': (54, 52, 58),
    'Soot': (78, 74, 76), 'Glow': (90, 230, 255), 'Shell': (230, 228, 224),
    'Band': (120, 118, 118), 'Frame': (44, 44, 50), 'Bag': (64, 68, 80),
    'LightGrey': (184, 184, 180),
}

def material(name):
    m = bpy.data.materials.get('Drone_' + name)
    if m:
        return m
    m = bpy.data.materials.new('Drone_' + name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    col = srgb(*PALETTE[name])
    p.inputs['Base Color'].default_value = col
    p.inputs['Roughness'].default_value = .6
    if name == 'Glow':
        p.inputs['Emission Color'].default_value = col
        p.inputs['Emission Strength'].default_value = 5
    m.diffuse_color = col
    return m

def collection(name, parent=None):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(c)
    return c

def clear(coll):
    for ob in list(coll.objects):
        data = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if data is not None and getattr(data, 'users', 1) == 0:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Armature):
                bpy.data.armatures.remove(data)

def finish(name, bm, mat, coll, chamfer=.0):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    me.materials.append(material(mat))
    if chamfer:
        b = ob.modifiers.new('Chamfer', 'BEVEL')
        b.width = chamfer
        b.segments = 1
        b.limit_method = 'ANGLE'
        b.angle_limit = math.radians(30)
    return ob

def lathe(name, profile, mat, coll, sides=16, chamfer=0, turn=None, caps=True):
    """Revolve an open (r, z) profile round Z into a `sides`-gon solid.
    A point with r == 0 closes to the axis. Facets: flat, like the refs."""
    bm = bmesh.new()
    turn = math.pi / sides if turn is None else turn
    rings = []
    for i in range(sides):
        a = turn + i / sides * math.tau
        ring = []
        for r, z in profile:
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    n = len(profile)
    for i in range(sides):
        A, B = rings[i], rings[(i + 1) % sides]
        for j in range(n - 1):
            quad = [A[j], B[j], B[j + 1], A[j + 1]]
            uniq = []
            for v in quad:
                if all((v.co - u.co).length > 1e-6 for u in uniq):
                    uniq.append(v)
            if len(uniq) >= 3:
                bm.faces.new(uniq)
    # Caps for profile ends that do not reach the axis.
    for j in ((0, n - 1) if caps else ()):
        if profile[j][0] > 1e-6:
            bm.faces.new([rings[i][j] for i in range(sides)])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return finish(name, bm, mat, coll, chamfer)

def prism(name, outline, depth, mat, coll, frame=Matrix.Identity(4), chamfer=0):
    """Extrude a 2D outline [(u, v)] along local X by `depth` (centred);
    u -> local Y, v -> local Z. `frame` places it."""
    bm = bmesh.new()
    front = [bm.verts.new(frame @ Vector((depth / 2, u, v))) for u, v in outline]
    back = [bm.verts.new(frame @ Vector((-depth / 2, u, v))) for u, v in outline]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    k = len(outline)
    for i in range(k):
        j = (i + 1) % k
        bm.faces.new([front[i], back[i], back[j], front[j]])
    return finish(name, bm, mat, coll, chamfer)

def hull(name, points, mat, coll, chamfer=0):
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(.5), verts=bm.verts, edges=bm.edges)
    return finish(name, bm, mat, coll, chamfer)

def bar(bm, a, b, w, sides=6):
    """A straight bar from a to b (a `sides`-gon section, flat)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    m = Matrix.Translation((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=w, radius2=w, depth=d.length, matrix=m)

def block(bm, center, size, rot=Matrix.Identity(4)):
    m = Matrix.Translation(center) @ rot @ Matrix.Diagonal(Vector((size[0], size[1], size[2], 1)))
    bmesh.ops.create_cube(bm, size=1, matrix=m)
