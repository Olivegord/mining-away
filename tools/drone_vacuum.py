# The vacuum drone, greatly simplified (owner, Nov 27: "go into the vacuum
# one and GREATLY simplify. these should all be very simple"; white and
# black like the puller and the laser): one soft white three-sided body with
# its top cut off, a plain black window sunk in each side, and in each
# window the black bag (a low tent that pushes out as it fills and pulls in
# when empty) with a small white knob on its middle. Nothing else.
# Model it in the owner's open Blender through the Blender MCP:
#   exec(open('<repo>/tools/drone_vacuum.py').read()); r = build_vacuum(); animate_vacuum(*r[1:])
import os
_HERE = globals().get('DRONE_REPO', '/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick')
exec(open(os.path.join(_HERE, 'tools', 'drone_kit.py')).read())

# Outline at a height: a triangle (inradius rho) with each corner cut to a
# flat `w` wide; (foot, top). Then every edge is rounded by `soft`.
VAC = dict(rho=(1.08, .46), w=(.5, .32), floor=-1.0, height=2.05, soft=.16, frame=.3, well=.14, bulge=.1, knob=.16)

def vac_outline(rho, w, z):
    pts = []
    for i in range(3):
        phi = -math.pi / 2 + i * math.tau / 3
        n, t = Vector((math.cos(phi), math.sin(phi), 0)), Vector((-math.sin(phi), math.cos(phi), 0))
        half = math.sqrt(3) * rho - w
        pts += [n * rho - t * half + Vector((0, 0, z)), n * rho + t * half + Vector((0, 0, z))]
    return pts

def build_vacuum(at=(6, 0, 0)):
    rig, coll, own = rig_for('Vacuum', at)
    z0 = VAC['floor']
    lo = vac_outline(VAC['rho'][0], VAC['w'][0], z0)
    hi = vac_outline(VAC['rho'][1], VAC['w'][1], z0 + VAC['height'])
    bm = bmesh.new()
    A, B = [bm.verts.new(p) for p in lo], [bm.verts.new(p) for p in hi]
    bm.faces.new(list(reversed(A)))
    bm.faces.new(B)
    sides = []
    for i in range(6):
        j = (i + 1) % 6
        f = bm.faces.new([A[i], A[j], B[j], B[i]])
        if i % 2 == 0:
            sides.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    frames = []
    for f in sides:
        f.normal_update()
        n = f.normal.copy()
        ctr = f.calc_center_median()
        up = (Vector((0, 0, 1)) - n * n.z).normalized()
        across = up.cross(n).normalized()
        m = Matrix((across, up, n)).transposed().to_4x4()
        loc = [m.inverted() @ (v.co - ctr) for v in f.verts]
        k = 1 - VAC['frame'] * 2 / max(p.length for p in loc) * .78      # the window: the side, shrunk
        win = [Vector((p.x * k, p.y * k)) for p in loc]
        m.translation = ctr - n * VAC['well'] * .5
        frames.append((m, win))
    own(finish('Vacuum_Body', bm, 'White', coll, bevel=VAC['soft'], segments=5))
    # Windows, bags and knobs: three of each, the same meshes.
    wins = fillet2d(frames[0][1], .1, 5)
    bags, knobs = [], []
    for i, (m, _) in enumerate(frames):
        w = own(extrude(f'Vacuum_Window{i + 1}', wins, VAC['well'] * .5 + .012, 'Black', coll, bevel=.01, segments=1))
        w.matrix_basis = m
        bm = bmesh.new()
        rim = [bm.verts.new((p.x * .94, p.y * .94, 0)) for p in wins]
        tip = bm.verts.new((0, 0, VAC['bulge']))
        for a, b in zip(rim, rim[1:] + rim[:1]):
            bm.faces.new([a, b, tip])
        bag = own(finish(f'Vacuum_Bag{i + 1}', bm, 'Dark', coll, smooth=False))
        knob = own(cyl(f'Vacuum_Knob{i + 1}', VAC['knob'], .07, 'White', coll, at=(0, 0, .035), sides=32, bevel=.012,
                       segments=2))
        bags.append(bag)
        knobs.append(knob)
    pose_vacuum(bags, knobs, frames, .5)
    return rig, bags, knobs, frames

def pose_vacuum(bags, knobs, frames, fill):
    """fill 0 = empty (the bag drawn in to its knob), 1 = full (pushed out)."""
    depth = -.55 + 1.55 * fill
    top = VAC['well'] * .5 + .014
    for bag, knob, (m, _) in zip(bags, knobs, frames):
        bag.matrix_basis = m @ Matrix.Translation((0, 0, top)) @ Matrix.Diagonal(Vector((1, 1, depth if abs(depth) > .05 else .05, 1)))
        knob.matrix_basis = m @ Matrix.Translation((0, 0, top + max(0, VAC['bulge'] * depth)))

def animate_vacuum(bags, knobs, frames):
    for frame, fill in ((1, 0), (8, 0), (46, 1), (52, 1), (58, 0)):
        pose_vacuum(bags, knobs, frames, fill)
        for ob in bags + knobs:
            ob.keyframe_insert('location', frame=frame)
            ob.keyframe_insert('rotation_euler', frame=frame)
            ob.keyframe_insert('scale', frame=frame)
