# The puller as the solid the owner sees in the reference (Nov 27: "it is
# clear in the ref that it is made of trianges AND SQUARES but still
# symetrrical"; "i just want the general shape and sillouette"): two
# triangular cupolas back to back, every edge the same length (a triangular
# orthobicupola: 8 triangles and 6 squares round a six-sided waist).
#  * Above the waist it is the solid white shell: a flat triangle on top, a
#    square hanging from each of its edges, a triangle between each pair of
#    squares. The reference from its camera: the front square, the triangle
#    whose point is the top's front corner, the next square going back.
#  * Below the waist the same solid, mirrored, carries on as a frame of round
#    black tubes: the six-sided loop, a square under each square and a
#    triangle under each triangle, down to the bottom triangle.
#  * A thin band at the waist. The bottom triangle is a dark panel with a
#    triangle hole in its middle; on it, lying on its side, the cylinder
#    the in-game tube connects to; above that the spinning rectangle.
# Model it in the owner's open Blender through the Blender MCP:
#   exec(open('<repo>/tools/drone_puller.py').read()); r, s = build_puller(); animate_puller(s)
import os
_HERE = globals().get('DRONE_REPO', '/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick')
exec(open(os.path.join(_HERE, 'tools', 'drone_kit.py')).read())

PULL = dict(edge=1.1, band=.07, tube=.05, round=.03)
SPIN = dict(size=(.62, .05, .26))

def cupola(a, up=1):
    """The corners of a triangular cupola of edge a: the six-sided waist at
    z = 0 (a flat side facing -Y, the front) and the triangle at z = up * h."""
    h = a * math.sqrt(2 / 3)
    waist = [Vector((a * math.cos(math.radians(60 * k)), a * math.sin(math.radians(60 * k)), 0)) for k in range(6)]
    r = a / math.sqrt(3)
    tri = [Vector((r * math.cos(math.radians(d)), r * math.sin(math.radians(d)), up * h)) for d in (210, 330, 90)]
    return waist, tri

def build_puller(at=(0, 0, 0)):
    rig, coll, own = rig_for('Puller', at)
    a, b, t = PULL['edge'], PULL['band'], PULL['tube']
    waist, top = cupola(a, 1)
    # Plain white, no decals or texture (owner, Nov 27).
    own(hull('Puller_Shell', waist + top, 'White', coll, bevel=PULL['round'], segments=3, angle=20))
    own(extrude('Puller_Band', [(p.x * .97, p.y * .97) for p in waist], b, 'MidGrey', coll,
                frame=Matrix.Translation((0, 0, -b)), bevel=.012, segments=2))
    # Frame: the mirrored cupola's edges, drawn in by the tube's own radius so
    # the tubes' outsides lie on the solid's surface: the black carries on
    # from the white with nothing standing proud (owner: "the transition to
    # the black wireframe should be seamless, not jutting out").
    h = a * math.sqrt(2 / 3)
    waist2, low = cupola(a, -1)
    waist2 = [Vector((p.x, p.y, 0)) * ((a - t * 1.15) / a) + Vector((0, 0, -b - t)) for p in waist2]
    r = a / math.sqrt(3)
    low = [Vector((p.x, p.y, 0)) * ((r - t * 1.6) / r) + Vector((0, 0, -b - h + t)) for p in low]
    drop = Vector((0, 0, -b))
    bm = bmesh.new()
    tube(None, waist2, t, None, None, closed=True, sides=20, bm=bm)
    tube(None, low, t, None, None, closed=True, sides=20, bm=bm)
    # Each bottom corner joins the two waist corners either side of it
    # (bottom corners at 210, 330, 90 degrees; waist corners every 60).
    for corner, (i, j) in zip(low, ((3, 4), (5, 0), (1, 2))):
        tube(None, [waist2[i], corner], t, None, None, sides=20, bm=bm)
        tube(None, [waist2[j], corner], t, None, None, sides=20, bm=bm)
    for p in waist2 + low:
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=t, matrix=Matrix.Translation(p))
    own(finish('Puller_Cage', bm, 'Black', coll, clean=False))
    # The bottom triangle is a panel with a triangle hole in its middle
    # (reference; owner: "the bottom should still be open"): a flat dark ring.
    bottom = -b - h
    z0, z1 = bottom + t - .015, bottom + t + .015
    outer = [Vector((p.x, p.y, 0)) for p in low]
    inner = [p * .52 for p in outer]
    bm = bmesh.new()
    V = [[bm.verts.new(p + Vector((0, 0, z))) for p in ring] for z in (z0, z1) for ring in (outer, inner)]
    for i in range(3):
        j = (i + 1) % 3
        for A, B in ((V[0], V[1]), (V[3], V[2]), (V[2], V[0]), (V[1], V[3])):
            bm.faces.new([A[i], A[j], B[j], B[i]])
    own(finish('Puller_Panel', bm, 'Dark', coll, bevel=.006, segments=1))
    # The cylinder the in-game tube (the red rope) connects to, lying on its
    # side on the panel as in the reference, along the front edge; the tube
    # goes into its +X end (Puller_RopePoint).
    cr, cl = .17, .46
    cz = z1 + cr
    # One separate part with its origin at its own middle, so the game can
    # move and turn it by itself (owner: "the cylinder needs to animte
    # dynamically in roblox so make it a seperate part"). Its axis is local X.
    bm = bmesh.new()
    rot = Matrix.Rotation(math.pi / 2, 4, 'Y')
    bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=cr, radius2=cr, depth=cl, matrix=rot)
    bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=cr * .55, radius2=cr * .55, depth=.06,
                          matrix=Matrix.Translation((cl / 2 + .03, 0, 0)) @ rot)
    socket = own(finish('Puller_Socket', bm, 'Dark', coll, bevel=.012, segments=2, clean=False))
    socket.location = (0, 0, cz)
    socket.rotation_mode = 'XYZ'
    point = bpy.data.objects.new('Puller_RopePoint', None)
    point.empty_display_type = 'SPHERE'
    point.empty_display_size = .06
    coll.objects.link(point)
    point.parent = socket
    point.location = (cl / 2 + .06, 0, 0)
    spin = own(box('Puller_Spinner', SPIN['size'], 'Dark', coll, bevel=.012, segments=2))
    spin.location = (0, 0, -b - .06 - SPIN['size'][2] / 2)
    spin.rotation_mode = 'XYZ'
    return rig, spin

def animate_puller(spin):
    """Two turns about the vertical over the loop, at a steady rate."""
    spin.rotation_euler[2] = 0
    spin.keyframe_insert('rotation_euler', index=2, frame=1)
    spin.rotation_euler[2] = math.tau * 2
    spin.keyframe_insert('rotation_euler', index=2, frame=61)
    act = spin.animation_data.action if spin.animation_data else None
    for fc in getattr(act, 'fcurves', []) or []:
        for kp in fc.keyframe_points:
            kp.interpolation = 'LINEAR'
