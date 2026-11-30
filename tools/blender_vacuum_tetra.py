# The vacuum drone, remodelled (owner, Nov 29: "make sure it is an even shape
# like this. this is a very rounded pyramid, but all its sides are even ...
# its bottom face should be an aperture, and the inside should be black and
# hollow so it seems like there is a vacuum up there"). Reference:
# assets/drones/ref/vacuum.png. Built in the owner's open Blender via the
# Blender MCP: exec(open('<repo>/tools/blender_vacuum_tetra.py').read())
#
#  * Body: a regular tetrahedron on one face (four equal equilateral faces),
#    with every edge cut by one flat strip and every corner by one flat
#    triangle (owner: "each line has a flat face, and each vertex also has a
#    flat face"): a one-segment bevel of a sharp tetrahedron.
#  * Each side: a deep-set rounded-triangle window, inset and black (owner:
#    "just keep the sides inset and black", no bag, no animation).
#  * Bottom face: an iris aperture (ring + six blades pivoting on the ring);
#    behind it a light grey hollow, a dish that slopes inward up into the body. The whole
#    underside (face, its edge strips and corners), ring and blades: black.
# Origin: the drone's centre line, the base's flat face DROP below it.
exec(open('/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick/tools/blender_drone_kit.py').read())

# (Owner, Nov 29: the hole "overall wider than rn": 0.72 from 0.52, with
# twelve narrower blades so opened they still stay inside the body; checked
# by ray-casting every blade corner, open and shut.)
T = dict(edge=2.4, round=.5, drop=1.0, chamfer=.5,
         window=1.18, window_round=.3, pocket=.26,
         hole=.72, ring=.13, cavity=1.7, dish=(.36, .95), blades=12, blade_open=math.radians(-60), blade_sweep=1.2, iris_up=.3)

def tetra():
    """Inner (sharp) tetrahedron: base triangle and apex, base at drop-round."""
    e, rho = T['edge'], T['round']
    z0 = -T['drop'] + rho
    R = e / math.sqrt(3)
    base = [Vector((R * math.cos(math.pi / 2 + k * math.tau / 3), R * math.sin(math.pi / 2 + k * math.tau / 3), z0))
            for k in range(3)]
    apex = Vector((0, 0, z0 + e * math.sqrt(2 / 3)))
    return base, apex

def ball_points(c, r):
    seg, rings = T['ball']
    pts = []
    for i in range(1, rings):
        th = math.pi * i / rings
        for j in range(seg):
            ph = math.tau * (j + .5 * (i % 2)) / seg
            pts.append(c + Vector((r * math.sin(th) * math.cos(ph), r * math.sin(th) * math.sin(ph), r * math.cos(th))))
    pts += [c + Vector((0, 0, r)), c - Vector((0, 0, r))]
    return pts

def rounded_triangle(corners, r, n=4):
    """Outline of a triangle (corners) shrunk so its rounded corners (radius
    r, n facets each) stay inside it. 2D or 3D Vectors, in order."""
    out = []
    k = len(corners)
    c = sum(corners, Vector((0, 0, 0)) if len(corners[0]) == 3 else Vector((0, 0))) / k
    for i in range(k):
        p, a, b = corners[i], corners[i - 1], corners[(i + 1) % k]
        da, db = (a - p).normalized(), (b - p).normalized()
        half = math.acos(max(-1, min(1, da.dot(db)))) / 2
        centre = p + (da + db).normalized() * (r / math.sin(half))
        # Arc from the edge toward a to the edge toward b, round the centre.
        na = (p - centre) - da * (p - centre).dot(da)
        nb = (p - centre) - db * (p - centre).dot(db)
        for s in range(n + 1):
            u = s / n
            v = (na * (1 - u) + nb * u).normalized() * r
            out.append(centre + v)
    return out

def face_frame(tri, apex_side):
    """A frame on a side face: origin at the face's centroid (inner tetra),
    Z the outward normal, Y up the face toward the apex."""
    c = sum(tri, Vector()) / 3
    n = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
    if n.dot(c - Vector((0, 0, c.z))) < 0:
        n = -n
    up = (apex_side - c)
    up = (up - n * up.dot(n)).normalized()
    x = up.cross(n).normalized()
    m = Matrix((x, up, n)).transposed().to_4x4()
    m.translation = c
    return m

def apply_all(ob):
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
        for mod in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)

def dish_cutter(z0, sides=16, steps=6):
    """The hollow behind the iris (owner, Nov 29: "make the hole not just a
    direct hole but more of a dish ... so it slopes inward"): straight up
    from the base past the blades (dish[0]), then curving inward like the
    inside of a bowl to a point dish[1] higher."""
    r, (straight, deep) = T['hole'], T['dish']
    prof = [(r, z0 - .2), (r, z0 + straight)]
    for k in range(1, steps):
        a = k / steps * math.pi / 2
        prof.append((r * math.cos(a), z0 + straight + deep * math.sin(a)))
    bm = bmesh.new()
    rings = []
    for rr, z in prof:
        rings.append([bm.verts.new((rr * math.cos(i * math.tau / sides), rr * math.sin(i * math.tau / sides), z))
                      for i in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new([a[i], a[j], b[j], b[i]])
    tip = bm.verts.new((0, 0, z0 + straight + deep))
    for i in range(sides):
        bm.faces.new([rings[-1][i], rings[-1][(i + 1) % sides], tip])
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def cutter(name, bm, coll, parent, mat='Black'):
    ob = finish(name, bm, mat, coll)
    ob.parent = parent  # same frame as the body (booleans work in world space)
    ob.hide_render = True
    ob.display_type = 'WIRE'
    return ob

def build_vacuum(at=(6, 0, 0)):
    root = collection('Drones')
    coll = collection('Vacuum', root)
    # Keep the previous version, hidden, in its own collection.
    keep = bpy.data.collections.get('Vacuum_prev')
    if keep is None and len(coll.objects):
        keep = bpy.data.collections.new('Vacuum_prev')
        root.children.link(keep)
        for ob in list(coll.objects):
            keep.objects.link(ob)
            coll.objects.unlink(ob)
        bpy.context.view_layer.layer_collection.children['Drones'].children['Vacuum_prev'].exclude = True
    clear(coll)
    rig = bpy.data.objects.new('Vacuum', None)
    rig.empty_display_type = 'PLAIN_AXES'
    rig.empty_display_size = .3
    coll.objects.link(rig)
    rig.location = at

    base, apex = tetra()
    rho = T['round']
    # The sharp tetrahedron whose faces are the inner one's pushed out by rho
    # (base still at -drop), then every edge and corner cut flat.
    cen = (sum(base, Vector()) + apex) / 4
    inr = (cen - (sum(base, Vector()) / 3)).length
    k = (inr + rho) / inr
    outer = [cen + (p - cen) * k for p in base + [apex]]
    bm = bmesh.new()
    for p in outer:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=T['chamfer'], offset_type='OFFSET',
                    segments=1, profile=.5, affect='EDGES', clamp_overlap=True)
    body = finish('Vacuum_Body', bm, 'White', coll)
    body.parent = rig

    # Cutters: three windows and the base cavity.
    frames = []
    cuts = []
    for k in range(3):
        tri = [base[k], base[(k + 1) % 3], apex]
        m = face_frame(tri, apex)
        frames.append(m)
        inv = m.inverted()
        local = [inv @ p for p in tri]
        c = sum(local, Vector()) / 3
        small = [Vector(((p - c) * T['window'] + c).xy) for p in local]
        outline = rounded_triangle(small, T['window_round'])
        bm = bmesh.new()
        top = rho + .5
        floor = rho - T['pocket']
        vt = [bm.verts.new(m @ Vector((q.x, q.y, top))) for q in outline]
        vb = [bm.verts.new(m @ Vector((q.x, q.y, floor))) for q in outline]
        bm.faces.new(vt)
        bm.faces.new(list(reversed(vb)))
        for i in range(len(outline)):
            j = (i + 1) % len(outline)
            bm.faces.new([vt[i], vb[i], vb[j], vt[j]])
        cuts.append(cutter(f'_CutWindow{k + 1}', bm, coll, rig, 'Black'))
    z0 = -T['drop']
    cuts.append(cutter('_CutCavity', dish_cutter(z0), coll, rig))
    body.data.materials.append(material('Black'))
    for cut in cuts:
        mod = body.modifiers.new(cut.name, 'BOOLEAN')
        mod.operation = 'DIFFERENCE'
        mod.solver = 'EXACT'
        mod.object = cut
        mod.material_mode = 'TRANSFER'
    bpy.context.view_layer.update()
    apply_all(body)
    for cut in cuts:
        bpy.data.objects.remove(cut, do_unlink=True)
    # The underside is black (owner, Nov 29): the bottom face and the edge
    # strips and corners round it (every face that looks downward).
    black = [m.name for m in body.data.materials].index('Drone_Black')
    for p in body.data.polygons:
        p.use_smooth = False
        if p.normal.z < -.01:
            p.material_index = black
    # The hollow inside the iris light grey (owner, Nov 29: "the bottom is
    # completely dark. in blender perhaps make the hole light grey so it is
    # clear what is there"): every face of the cavity (all its corners within
    # the hole's radius, above the base).
    body.data.materials.append(material('LightGrey'))
    grey = len(body.data.materials) - 1
    vs = body.data.vertices
    for p in body.data.polygons:
        if p.center.z > z0 + .01 and all(math.hypot(vs[v].co.x, vs[v].co.y) <= T['hole'] + .005 for v in p.vertices):
            p.material_index = grey
    # Every edge softly rounded like the other drones' (owner: "make sure the
    # hard edges of the vacuum drone are rounded like all other edges").
    # Only the outer shell's edges (both faces white); the window insets and
    # the cavity keep crisp edges (owner: "the inset edges do not need to be
    # rounded"). The bevel takes edges by weight.
    me = body.data
    white = [m.name == 'Drone_White' for m in me.materials]
    att = me.attributes.get('bevel_weight_edge') or me.attributes.new('bevel_weight_edge', 'FLOAT', 'EDGE')
    faces_of = {}
    for p in me.polygons:
        for key in p.edge_keys:
            faces_of.setdefault(key, []).append(p)
    for e in me.edges:
        fs = faces_of.get(e.key, [])
        sharp = len(fs) == 2 and fs[0].normal.angle(fs[1].normal) > math.radians(25)
        att.data[e.index].value = 1.0 if sharp and all(white[f.material_index] for f in fs) else 0.0
    b = body.modifiers.new('Round', 'BEVEL')
    b.width, b.segments, b.limit_method = .03, 3, 'WEIGHT'
    b.harden_normals = True
    # White shell smooth-shaded so the bevels read round; black pockets and
    # underside flat (smooth, the viewport light glints off the black).
    for p in body.data.polygons:
        p.use_smooth = body.data.materials[p.material_index].name == 'Drone_White'

    # Aperture: a ring in the base and six iris blades pivoting on it.
    ring = lathe('Vacuum_ApertureRing', [(T['hole'] - .02, z0 - .02), (T['hole'] + T['ring'], z0 - .02),
                                         (T['hole'] + T['ring'], z0 + .05), (T['hole'] - .02, z0 + .05),
                                         (T['hole'] - .02, z0 - .02)], 'Black', coll, sides=16, caps=False)
    ring.parent = rig
    blades = []
    for i in range(T['blades']):
        blade = iris_blade(f'Vacuum_Blade{i + 1}', coll, i)
        blade.parent = rig
        blades.append((blade, i))
    return rig, body, blades

def iris_blade(name, coll, i):
    """One blade, lying in the aperture just inside the ring. Closed, the six
    overlap to cover the hole; each turns about its pivot on the ring
    (blade_open, measured to clear the hole and stay inside the body)."""
    r = T['hole'] + .04
    phi = i * math.tau / T['blades']
    sweep = math.tau / T['blades'] * T['blade_sweep']
    pts = [Vector((r * math.cos(phi + sweep * s / 4), r * math.sin(phi + sweep * s / 4), 0)) for s in range(5)]
    pts.append(Vector((math.cos(phi + sweep / 2) * -.06, math.sin(phi + sweep / 2) * -.06, 0)))
    # Recessed up the mouth, where the body is wide enough to take an opened blade.
    z = -T['drop'] + T['iris_up'] + i * .008
    bm = bmesh.new()
    top = [bm.verts.new(p + Vector((0, 0, z + .025))) for p in pts]
    bot = [bm.verts.new(p + Vector((0, 0, z))) for p in pts]
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    for k in range(len(pts)):
        j = (k + 1) % len(pts)
        bm.faces.new([top[k], bot[k], bot[j], top[j]])
    ob = finish(name, bm, 'Black', coll)
    # Origin at the pivot (the blade's first ring point), so it turns there.
    pivot = Vector((pts[0].x, pts[0].y, z))
    ob.data.transform(Matrix.Translation(-pivot))
    ob.location = pivot
    ob.rotation_mode = 'XYZ'
    return ob

def pose_vacuum(blades, open_k):
    """open_k 0 = iris shut, 1 = open."""
    for blade, i in blades:
        blade.rotation_euler[2] = T['blade_open'] * open_k

def animate_vacuum(blades):
    """The iris opens to suck, holds, and shuts."""
    for frame, open_k in ((1, 0), (6, 1), (40, 1), (46, 0), (60, 0)):
        pose_vacuum(blades, open_k)
        for blade, _ in blades:
            blade.keyframe_insert('rotation_euler', index=2, frame=frame)
