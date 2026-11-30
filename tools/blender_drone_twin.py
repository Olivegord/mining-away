# The twin drone (owner, Nov 29, two references of a white-banded drone with a
# black grooved ball), built in the owner's open Blender via the Blender MCP:
#   exec(open('<repo>/tools/blender_drone_twin.py').read())
# Owner: "made of two seperate floating parts ... the white shell is a
# cylinder with a portion cut out of it (rounded corners) ... the little white
# skeleture coming from the ball with harsh angles connecting to the shells,
# add 4 of these ... the top shell should not have the ball"; then "too many
# black terrace ... the 4 armatures should be much thicker and defined, and
# mesh into the white shell much smoother ... the ball does not show through
# and the upper side is white not black, so its like a bowl ... this bowl
# edge is taller and the edge thinner ... for the top one. remove everything
# except for the top portion of the shell".
#
# Low poly, flat facets.
#  * Bottom half: a white bowl (a tall thin wall with a white floor; a wide
#    section of its rim cut away with rounded corners between two arms, so
#    the ears are the arms' tops).
#    Under it two black terraced rings and the black ball (a lower half, so
#    nothing shows through the bowl). Four thick, hard-angled white brackets
#    from beside the ball out and up into the bowl's wall, flaring where they
#    meet it, fused with the bowl into one mesh.
#  * Top half: the same white bowl, no arms, turned over above the gap.
# Origin: the middle of the gap.
exec(open('/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick/tools/blender_drone_kit.py').read())

TW = dict(R=1.72, wall=.11, floor=(-.2, -.1), rim=.62, notch=.32, notch_arc=math.radians(64), corner=.13,
          ring1=(-.44, -.2, 1.48), ring2=(-.64, -.44, 1.1), ball=.92, dome=(1.3, .7), gap=.9,
          sides=32, notch_at=-math.pi / 2, top_bulk=.45)

def rim_profile():
    """The bowl rim's height round the circumference: (angle, z) samples;
    the cut's corners rounded (convex at the ears, concave at its floor)."""
    R, c, r = TW['R'], TW['notch'], TW['corner']
    hi, lo = TW['rim'], TW['rim'] - c
    half = TW['notch_arc'] / 2
    ang = lambda s: s / R
    pts = []
    n = TW['sides']
    for i in range(n):
        a = -math.pi + i / n * math.tau
        if abs(a - TW['notch_at']) > half + 2 * r / R:
            pts.append((a, hi))
    for side in (-1, 1):
        a0 = TW['notch_at'] + side * (half + 2 * r / R)
        for k in range(5):
            t = k / 4 * math.pi / 2
            pts.append((a0 - side * ang(r * math.sin(t)), hi - r + r * math.cos(t)))
        for k in range(1, 5):
            t = k / 4 * math.pi / 2
            pts.append((a0 - side * ang(r + r * (1 - math.cos(t))), lo + r - r * math.sin(t)))
    m = 8
    for i in range(1, m):
        pts.append((TW['notch_at'] - half + (2 * half) * i / m, lo))
    pts.sort(key=lambda p: p[0])
    return pts

def bowl_mesh(extra=0.0, floor=None):
    """Wall (outer R, inner R - wall) from the floor's underside up to the
    rim, closed by the floor: a bowl. `extra` pushes the underside further
    out (a thicker, bulkier base); `floor` raises the inside floor (a
    shallower bowl, more solid)."""
    bm = bmesh.new()
    R, w = TW['R'], TW['wall']
    f0, f1 = TW['floor']
    prof = rim_profile()
    outer_bot, outer_top, inner_top, inner_bot = [], [], [], []
    for a, z in prof:
        c, s = math.cos(a), math.sin(a)
        outer_bot.append(bm.verts.new((R * c, R * s, f0 - extra)))
        outer_top.append(bm.verts.new((R * c, R * s, z)))
        inner_top.append(bm.verts.new(((R - w) * c, (R - w) * s, z)))
        inner_bot.append(bm.verts.new(((R - w) * c, (R - w) * s, f1 if floor is None else floor)))
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([outer_bot[i], outer_bot[j], outer_top[j], outer_top[i]])
        bm.faces.new([outer_top[i], outer_top[j], inner_top[j], inner_top[i]])
        bm.faces.new([inner_top[i], inner_top[j], inner_bot[j], inner_bot[i]])
    bm.faces.new(list(reversed(outer_bot)))   # underside
    bm.faces.new(inner_bot)                   # the floor, seen from above
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def section(a, r_out, r_in, z, half, cham):
    """A chamfered (octagonal) cross-section of an arm, across the radial
    line at angle a: radially from r_in to r_out, tangentially +-half."""
    c, s = math.cos(a), math.sin(a)
    rad, tan = Vector((c, s, 0)), Vector((-s, c, 0))
    pts = []
    for r, w in ((r_out, half - cham), (r_out - cham, half), (r_in + cham, half), (r_in, half - cham)):
        pts.append(rad * r + tan * w + Vector((0, 0, z)))
        pts.append(rad * r - tan * w + Vector((0, 0, z)))
    return pts

def bracket_points(a):
    """One arm (owner: "much thicker and defined, and mesh into the white
    shell much smoother", as in the reference): the band carrying on down at
    this spot, its outer face flush with the band's, then angling in with
    hard chamfers to end on the black ring beside the ball. Two convex
    pieces sharing the middle section."""
    R = TW['R'] - .01
    top = section(a, R, R - .34, TW['floor'][1], .42, .08)
    mid = section(a, R, R - .4, -.56, .4, .09)
    end = section(a, 1.36, 1.02, -.82, .28, .07)
    return [top + mid, mid + end]

def build_twin(at=(12, 0, 0)):
    root = collection('Drones')
    coll = collection('Twin', root)
    clear(coll)
    rig = bpy.data.objects.new('Twin', None)
    rig.empty_display_type = 'PLAIN_AXES'
    rig.empty_display_size = .3
    coll.objects.link(rig)
    rig.location = at

    def empty(name, z):
        h = bpy.data.objects.new(name, None)
        h.empty_display_type = 'PLAIN_AXES'
        h.empty_display_size = .2
        coll.objects.link(h)
        h.parent = rig
        h.location = (0, 0, z)
        return h

    # Bottom half: the bowl with its brackets fused in.
    low = empty('Twin_Bottom', -(TW['gap'] / 2 + TW['rim']))
    shell = finish('Twin_Bottom_Shell', bowl_mesh(), 'White', coll)
    shell.parent = low
    pieces = []
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        for pts in bracket_points(a):
            ob = hull(f'_Bracket{i}_{len(pieces)}', pts, 'White', coll)
            ob.parent = low
            pieces.append(ob)
    bpy.context.view_layer.update()
    for p in pieces:
        mod = shell.modifiers.new(p.name, 'BOOLEAN')
        mod.operation = 'UNION'
        mod.solver = 'EXACT'
        mod.object = p
    with bpy.context.temp_override(object=shell, active_object=shell, selected_objects=[shell], selected_editable_objects=[shell]):
        for mod in list(shell.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    for p in pieces:
        bpy.data.objects.remove(p, do_unlink=True)
    bm = bmesh.new()
    bm.from_mesh(shell.data)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1), verts=bm.verts, edges=bm.edges)
    bm.to_mesh(shell.data)
    bm.free()
    for p in shell.data.polygons:
        p.use_smooth = False
    b = shell.modifiers.new('Chamfer', 'BEVEL')
    b.width, b.segments, b.limit_method, b.angle_limit = .02, 1, 'ANGLE', math.radians(30)

    # Under the bowl: two black terraced rings and the ball (a lower half).
    bm = bmesh.new()
    for z0, z1, r in (TW['ring1'], TW['ring2']):
        bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=r, radius2=r, depth=z1 - z0,
                              matrix=Matrix.Translation((0, 0, (z0 + z1) / 2)))
    rings = finish('Twin_Bottom_Rings', bm, 'Black', coll, chamfer=.015)
    rings.parent = low
    z2, rb = TW['ring2'][0], TW['ball']
    prof = [(0, z2)] + [(rb * math.cos(t), z2 - rb * math.sin(t)) for t in [k / 5 * math.pi / 2 for k in range(6)]]
    ball = lathe('Twin_Bottom_Ball', prof, 'Black', coll, sides=16)
    ball.parent = low

    # Top half (owner: "litteraly take the white bowl part from the bottom
    # part and make it the top"): the same bowl, no arms, turned over so its
    # rim faces the bottom bowl's across the gap (its cut on the same side)
    # and its closed white floor is on top.
    top = empty('Twin_Top', TW['gap'] / 2 + TW['rim'])
    top.rotation_euler = (math.pi, 0, math.pi)
    # Its closed face (on top) extruded out for bulk (owner: "so it looks
    # less like a bowl, has more bulk").
    # Solid, not hollow (owner: "make sure there is a chunk of width between
    # the top of the bowl and the top of the drone"): its inside floor is
    # raised to the bottom of the cut, a shallow recess.
    bowl = finish('Twin_Top_Shell', bowl_mesh(TW['top_bulk'], TW['rim'] - TW['notch']), 'White', coll)
    b = bowl.modifiers.new('Chamfer', 'BEVEL')
    b.width, b.segments, b.limit_method, b.angle_limit = .02, 1, 'ANGLE', math.radians(30)
    bowl.parent = top
    return rig, low, top
