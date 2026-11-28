# Shared helpers for modelling the drones (and other props) live in the
# owner's open Blender through the Blender MCP (owner, Nov 27: "use blender,
# dont import it but actually please model in blender with mcp"; the models
# are to be recreations of the references in assets/drones/ref, not blocky
# stand-ins). In the open Blender:
#   exec(open('<repo>/tools/drone_kit.py').read())
# 1 Blender unit = 1 stud; Z up.
#
# Look: real product-style hard surface. Faces shade smooth; a Bevel modifier
# with hardened normals rounds every hard edge by a small, even radius (pass
# bevel=...), so flat faces stay flat and edges catch the light. Without a
# bevel, edges sharper than `angle` are marked sharp.
import bpy, bmesh, math
from mathutils import Vector, Matrix

def srgb(r, g, b):
    def lin(c):
        c /= 255
        return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1)

# Shared materials: name -> (rgb, roughness, metallic, emission strength).
# Do not change these from a drone's own file; make a material of your own
# with material('Puller_Something', rgb=..., rough=...).
PALETTE = {
    'White': ((238, 238, 236), .42, 0, 0),
    'LightGrey': ((196, 199, 203), .5, 0, 0),
    'Grey': ((126, 129, 132), .5, 0, 0),
    'MidGrey': ((92, 94, 98), .5, 0, 0),
    'Dark': ((36, 37, 41), .45, 0, 0),
    'Black': ((14, 14, 16), .35, 0, 0),
    'Orange': ((246, 110, 24), .4, 0, 0),
    'Cyan': ((60, 226, 236), .3, 0, 5),
}

def material(name, rgb=None, rough=None, metal=None, emit=None):
    """Get or make material 'Drone_<name>'. Values given here (or the
    palette's) are written every call, so a rebuild picks up changes."""
    base = PALETTE.get(name, ((200, 200, 200), .5, 0, 0))
    rgb = base[0] if rgb is None else rgb
    rough = base[1] if rough is None else rough
    metal = base[2] if metal is None else metal
    emit = base[3] if emit is None else emit
    m = bpy.data.materials.get('Drone_' + name)
    if m is None:
        m = bpy.data.materials.new('Drone_' + name)
        m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    col = srgb(*rgb)
    p.inputs['Base Color'].default_value = col
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    p.inputs['Emission Color'].default_value = col if emit else (0, 0, 0, 1)
    p.inputs['Emission Strength'].default_value = emit
    m.diffuse_color = col
    m.roughness = rough
    return m

def collection(name, parent=None):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(c)
    return c

def clear(coll):
    """Remove every object in a collection (and its unused mesh/curve data)."""
    for ob in list(coll.objects):
        data = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if data is not None and data.users == 0:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Curve):
                bpy.data.curves.remove(data)

def rig_for(name, at, parent='Drones'):
    """An emptied collection `name` with a root empty `name` at `at`.
    Returns (rig, coll, own); own(ob) parents ob to the rig and returns it."""
    coll = collection(name, collection(parent) if parent else None)
    clear(coll)
    rig = bpy.data.objects.new(name, None)
    rig.empty_display_type = 'PLAIN_AXES'
    rig.empty_display_size = .3
    coll.objects.link(rig)
    rig.location = at
    def own(ob, to=None):
        ob.parent = to or rig
        return ob
    return rig, coll, own

def finish(name, bm, mat, coll, bevel=0, segments=3, angle=30, smooth=True, clean=True):
    """bmesh -> object. bevel: edge radius (Bevel modifier on edges sharper
    than `angle` degrees, hardened normals). mat: a palette/material name or
    a Material."""
    if clean:
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    me.materials.append(mat if isinstance(mat, bpy.types.Material) else material(mat))
    for p in me.polygons:
        p.use_smooth = smooth
    if smooth and not bevel:
        me.set_sharp_from_angle(angle=math.radians(angle))
    if bevel:
        b = ob.modifiers.new('Bevel', 'BEVEL')
        b.width = bevel
        b.segments = segments
        b.limit_method = 'ANGLE'
        b.angle_limit = math.radians(angle)
        b.harden_normals = True
        b.miter_outer = 'MITER_ARC'
        b.use_clamp_overlap = True
    return ob

def solid(name, verts, faces, mat, coll, **kw):
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in verts]
    for f in faces:
        bm.faces.new([vs[i] for i in f])
    return finish(name, bm, mat, coll, **kw)

def hull(name, points, mat, coll, **kw):
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(.5), verts=bm.verts, edges=bm.edges)
    return finish(name, bm, mat, coll, **kw)

def lathe(name, profile, mat, coll, sides=48, turn=None, caps=True, **kw):
    """Revolve an (r, z) profile round Z. A point with r == 0 closes to the
    axis; an end that does not reach the axis is capped (caps=True). For a
    ring section repeat the first point last and pass caps=False. `turn`
    is the first corner's angle (default: half a side, so a flat faces +X)."""
    bm = bmesh.new()
    turn = math.pi / sides if turn is None else turn
    rings = []
    for i in range(sides):
        a = turn + i / sides * math.tau
        rings.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z)) for r, z in profile])
    n = len(profile)
    for i in range(sides):
        A, B = rings[i], rings[(i + 1) % sides]
        for j in range(n - 1):
            uniq = []
            for v in (A[j], B[j], B[j + 1], A[j + 1]):
                if all((v.co - u.co).length > 1e-6 for u in uniq):
                    uniq.append(v)
            if len(uniq) >= 3:
                bm.faces.new(uniq)
    for j in ((0, n - 1) if caps else ()):
        if profile[j][0] > 1e-6:
            bm.faces.new([rings[i][j] for i in range(sides)])
    return finish(name, bm, mat, coll, **kw)

def fillet2d(points, radius, segs=8):
    """Round the corners of a closed 2D polygon [(x, y)]. radius: one number
    or one per corner (0 keeps a corner sharp). Returns the new outline."""
    n = len(points)
    radii = radius if isinstance(radius, (list, tuple)) else [radius] * n
    out = []
    for i in range(n):
        p = Vector(points[i]).to_2d()
        a = Vector(points[i - 1]).to_2d()
        b = Vector(points[(i + 1) % n]).to_2d()
        r = radii[i]
        u, v = (a - p).normalized(), (b - p).normalized()
        th = u.angle(v)
        if r <= 0 or th < 1e-4 or abs(th - math.pi) < 1e-4:
            out.append(p)
            continue
        d = min(r / math.tan(th / 2), (a - p).length * .499, (b - p).length * .499)
        r = d * math.tan(th / 2)
        c = p + (u + v).normalized() * (r / math.sin(th / 2))
        e1, t2 = (p + u * d - c) / r, (p + v * d - c) / r
        phi = math.pi - th
        e2 = (t2 - e1 * math.cos(phi)) / math.sin(phi)
        for k in range(segs + 1):
            t = phi * k / segs
            out.append(c + (e1 * math.cos(t) + e2 * math.sin(t)) * r)
    return out

def extrude(name, outline, depth, mat, coll, frame=None, taper=1.0, **kw):
    """A closed 2D outline in local XY extruded from z=0 to z=depth (the far
    end scaled by `taper` about the origin). `frame` (Matrix) places it."""
    frame = frame or Matrix.Identity(4)
    bm = bmesh.new()
    lo = [bm.verts.new(frame @ Vector((p[0], p[1], 0))) for p in outline]
    hi = [bm.verts.new(frame @ Vector((p[0] * taper, p[1] * taper, depth))) for p in outline]
    bm.faces.new(list(reversed(lo)))
    bm.faces.new(hi)
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    return finish(name, bm, mat, coll, **kw)

def box(name, size, mat, coll, at=(0, 0, 0), rot=None, **kw):
    bm = bmesh.new()
    m = Matrix.Translation(at) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal(Vector((size[0], size[1], size[2], 1)))
    bmesh.ops.create_cube(bm, size=1, matrix=m)
    return finish(name, bm, mat, coll, **kw)

def cyl(name, radius, depth, mat, coll, at=(0, 0, 0), axis='Z', sides=32, radius2=None, **kw):
    """A cylinder (or cone frustum with radius2 at the +axis end) centred on `at`."""
    bm = bmesh.new()
    rot = {'Z': Matrix.Identity(4), 'X': Matrix.Rotation(math.pi / 2, 4, 'Y'), 'Y': Matrix.Rotation(-math.pi / 2, 4, 'X')}[axis]
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius, radius2=radius if radius2 is None else radius2,
                          depth=depth, matrix=Matrix.Translation(at) @ rot)
    return finish(name, bm, mat, coll, **kw)

def fillet3d(points, radius, segs=6, closed=False):
    """Round the corners of a 3D polyline. Returns the new point list."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    out = []
    for i in range(n):
        if not closed and i in (0, n - 1):
            out.append(pts[i])
            continue
        p, a, b = pts[i], pts[i - 1], pts[(i + 1) % n]
        u, v = (a - p).normalized(), (b - p).normalized()
        th = u.angle(v)
        if radius <= 0 or th < 1e-4 or abs(th - math.pi) < 1e-4:
            out.append(p)
            continue
        d = min(radius / math.tan(th / 2), (a - p).length * .499, (b - p).length * .499)
        r = d * math.tan(th / 2)
        c = p + (u + v).normalized() * (r / math.sin(th / 2))
        e1, t2 = (p + u * d - c) / r, (p + v * d - c) / r
        phi = math.pi - th
        e2 = (t2 - e1 * math.cos(phi)) / math.sin(phi)
        for k in range(segs + 1):
            t = phi * k / segs
            out.append(c + (e1 * math.cos(t) + e2 * math.sin(t)) * r)
    return out

def tube(name, points, radius, mat, coll, closed=False, corner=0, sides=14, corner_segs=6, bm=None, **kw):
    """A round tube along a 3D polyline, corners rounded to radius `corner`.
    Pass bm to add to an existing bmesh (then returns None; finish it yourself)."""
    path = fillet3d(points, corner, corner_segs, closed) if corner else [Vector(p) for p in points]
    own_bm = bm is None
    bm = bm or bmesh.new()
    n = len(path)
    tangents = []
    for i in range(n):
        a = path[i - 1] if (closed or i > 0) else path[i]
        b = path[(i + 1) % n] if (closed or i < n - 1) else path[i]
        tangents.append((b - a).normalized())
    normal = tangents[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        if i:
            normal = tangents[i - 1].rotation_difference(tangents[i]) @ normal
            normal = (normal - tangents[i] * normal.dot(tangents[i])).normalized()
        bi = tangents[i].cross(normal)
        rings.append([bm.verts.new(path[i] + (normal * math.cos(k / sides * math.tau) + bi * math.sin(k / sides * math.tau)) * radius)
                      for k in range(sides)])
    for i in range(n if closed else n - 1):
        A, B = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            bm.faces.new([A[k], A[(k + 1) % sides], B[(k + 1) % sides], B[k]])
    if not closed:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    if own_bm:
        return finish(name, bm, mat, coll, **kw)

def paint(ob, mat, test):
    """Give the faces where test(polygon) is true a second material."""
    m = mat if isinstance(mat, bpy.types.Material) else material(mat)
    if m.name not in [s.name for s in ob.data.materials if s]:
        ob.data.materials.append(m)
    idx = [s.name for s in ob.data.materials].index(m.name)
    for p in ob.data.polygons:
        if test(p):
            p.material_index = idx
    return ob

def frame_of(origin, x=None, z=None):
    """A placement matrix at `origin` whose local Z points along `z` and local
    X as near `x` as it can."""
    z = Vector(z or (0, 0, 1)).normalized()
    x = Vector(x or (1, 0, 0))
    x = (x - z * x.dot(z))
    x = x.normalized() if x.length > 1e-6 else z.orthogonal().normalized()
    y = z.cross(x)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = Vector(origin)
    return m
