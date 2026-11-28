# The laser drone, simplified to the puller's degree (owner, Nov 27: "now
# simplify the laser drone to this degree. simple shapes and SEAMLESS
# connection of the panels to the body"; "i just want the general shape and
# sillouette"; not low poly): round, smooth, three simple shapes.
#  * A round white disc: flat top ring, sloped shoulder, rim band; in its
#    top a black well with a low flat cone cap. No lights.
#  * A round cone under it, to a flat bottom, with four flats cut into it.
#    The four white leg panels are flat plates lying in those flats; a flat
#    cut in a cone has a curved outline, and that outline is the panel's, so
#    a flat panel sits perfectly flush in the round body. Black round ribs
#    of the cone show between them.
#  * Mining: the black core drops on its neck and the four panels swing down
#    from its rim to stand round it as legs.
# Coloured and finished like the puller (white, black, a little mid-grey).
# Model it in the owner's open Blender through the Blender MCP:
#   exec(open('<repo>/tools/drone_laser.py').read()); r, core, legs = build_laser(); animate_laser(core, legs)
import os
_HERE = globals().get('DRONE_REPO', '/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick')
exec(open(os.path.join(_HERE, 'tools', 'drone_kit.py')).read())

# rim: the disc's widest edge's lower corner (r, z); bottom: the cone's flat
# end (r, z). The cone's line runs between them; the panels start at z = 0.
# Squat like the reference: about 2.6 times as wide as tall.
LASER = dict(rim=(1.66, .16), bottom=(.78, -.72), plate=.09, panel=math.radians(78), seam=.012,
             lift=.28, open=-.1, open_out=.03, sides=72, flat=.13)

def _line():
    (r0, z0), (r1, z1) = LASER['rim'], LASER['bottom']
    k = (r0 - r1) / (z0 - z1)                       # radius gained per unit up
    ra = r1 + k * (0 - z1)                          # the cone's radius at z = 0
    nx = (z0 - z1) / math.hypot(r0 - r1, z0 - z1)   # outward normal's horizontal part
    return ra, r1, z1, LASER['plate'] / nx, math.atan2(ra - r1, 0 - z1)

# Flat panels flush with a round body (the reference's answer): each panel
# lies in a flat CUT into the round cone, a plane leaning with the cone's
# slope `flat` in from its surface. The cut's outline on a cone is a curve
# (wider up top, where the cone is bigger), and that curve is the panel's
# outline: a flat plate whose edge meets the round surface exactly.
def flat_half(r):
    """Half the width of the flat where the cone's radius is r."""
    d = LASER['flat']
    return math.sqrt(max(0, 2 * r * d - d * d))

def flat_points(t, back=0, seam=0):
    """The flat's two edge points t of the way down the cone (facing +X),
    `back` behind the flat (horizontally)."""
    ra, rb, zb, _, _ = _line()
    r = ra + (rb - ra) * t
    w = max(0, flat_half(r) - seam)
    return Vector((r - LASER['flat'] - back, -w, zb * t)), Vector((r - LASER['flat'] - back, w, zb * t))

def panel(bm, thick, seam=0, steps=12, frame=None):
    """The flat panel facing +X: a plate `thick` deep with the cut's outline."""
    frame = frame or Matrix.Identity(4)
    rows = []
    for i in range(steps + 1):
        a, b = flat_points(i / steps, 0, seam)
        c, d = flat_points(i / steps, thick, seam)
        rows.append([bm.verts.new(frame @ v) for v in (a, b, d, c)])
    bm.faces.new([r[0] for r in rows] + [r[1] for r in reversed(rows)])            # the flat face
    bm.faces.new([r[2] for r in rows] + [r[3] for r in reversed(rows)])            # its back
    for A, B in zip(rows, rows[1:]):
        bm.faces.new([A[0], B[0], B[3], A[3]])
        bm.faces.new([A[1], B[1], B[2], A[2]])
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])

def rib(bm, k, thick, steps=12, across=6):
    """The round cone's skin left between flat k and flat k+1."""
    ra, rb, zb, _, _ = _line()
    grid = []
    for i in range(steps + 1):
        t = i / steps
        r = ra + (rb - ra) * t
        a0 = math.acos(max(-1, min(1, (r - LASER['flat']) / r)))
        row = []
        for j in range(across + 1):
            a = k * math.pi / 2 + a0 + (math.pi / 2 - 2 * a0) * j / across
            row.append((bm.verts.new((r * math.cos(a), r * math.sin(a), zb * t)),
                        bm.verts.new(((r - thick) * math.cos(a), (r - thick) * math.sin(a), zb * t))))
        grid.append(row)
    for i in range(steps):
        for j in range(across):
            for s_ in (0, 1):
                bm.faces.new([grid[i][j][s_], grid[i + 1][j][s_], grid[i + 1][j + 1][s_], grid[i][j + 1][s_]])
    for i in range(steps):
        for j in (0, across):
            bm.faces.new([grid[i][j][0], grid[i + 1][j][0], grid[i + 1][j][1], grid[i][j][1]])
    for i in (0, steps):
        for j in range(across):
            bm.faces.new([grid[i][j][0], grid[i][j + 1][0], grid[i][j + 1][1], grid[i][j][1]])

def laser_frame(a, hinge, angle):
    r, z = hinge
    return (Matrix.Translation((r * math.cos(a), r * math.sin(a), z)) @ Matrix.Rotation(a, 4, 'Z')
            @ Matrix.Rotation(angle, 4, 'Y'))

def build_laser(at=(-6, 0, 0)):
    """Coloured like the puller: white body and panels, black works, a
    mid-grey accent; small soft edges. No lights."""
    rig, coll, own = rig_for('Laser', at)
    n = LASER['sides']
    ra, rb, zb, inset, stowed = _line()
    rr, rz = LASER['rim']
    own(lathe('Laser_Body', [(1.1, .56), (1.42, .56), (rr, .4), (rr, rz), (ra, 0), (1.1, 0), (1.1, .56)], 'White', coll,
              sides=n, caps=False, bevel=.02, segments=3))
    own(lathe('Laser_Well', [(0, 0), (1.095, 0), (1.095, .54), (1.05, .54), (1.05, .3), (0, .3)], 'Black', coll, sides=n))
    own(lathe('Laser_Cap', [(0, .66), (.36, .66), (.7, .46), (.7, .3), (0, .3)], 'White', coll, sides=n, bevel=.015,
              segments=2))
    own(lathe('Laser_Neck', [(0, -LASER['lift'] - .02), (.9, -LASER['lift'] - .02), (.9, 0), (0, 0)], 'Black', coll,
              sides=n))
    # Core: the cone inside the panels, and ribs between them that come out
    # flush with the panels' faces.
    d = LASER['flat']
    core = own(lathe('Laser_Core', [(0, zb), (rb - d - inset, zb), (ra - d - inset, 0), (0, 0)], 'Black', coll, sides=n))
    bm = bmesh.new()
    for k in range(4):
        rib(bm, k, d + inset)
    ribs = finish('Laser_Ribs', bm, 'Black', coll)
    ribs.parent = core
    # Legs: four flat white plates, one mesh, origin at the hinge (the middle
    # of the top edge). Plain: no relief, no marks.
    inv = laser_frame(0, (ra - d, 0), stowed).inverted()
    legs = []
    for i in range(4):
        bm = bmesh.new()
        panel(bm, inset, seam=LASER['seam'], frame=inv)
        p = own(finish(f'Laser_Leg{i + 1}', bm, 'White', coll, bevel=.012, segments=2))
        p.rotation_mode = 'XYZ'
        legs.append((p, i * math.pi / 2))
    pose_laser(core, legs, 0)
    return rig, core, legs

def pose_laser(core, legs, open_k):
    """0 = travelling (one closed spinning top), 1 = mining (the core down on
    its neck, the panels hanging from its rim as legs). The core drops first,
    the panels follow."""
    def ease(u):
        u = max(0, min(1, u))
        return u * u * (3 - 2 * u)
    kc, kp = ease(open_k / .6), ease((open_k - .3) / .7)
    ra, _, _, _, stowed = _line()
    core.location.z = -LASER['lift'] * kc
    hinge = (ra - LASER['flat'] + LASER['open_out'] * kp, -LASER['lift'] * kc)
    angle = stowed + (LASER['open'] - stowed) * kp
    for p, a in legs:
        p.matrix_basis = laser_frame(a, hinge, angle)

def animate_laser(core, legs):
    for frame, k in ((1, 0), (6, 0), (22, 1), (40, 1), (56, 0), (60, 0)):
        pose_laser(core, legs, k)
        core.keyframe_insert('location', index=2, frame=frame)
        for p, _ in legs:
            p.keyframe_insert('location', frame=frame)
            p.keyframe_insert('rotation_euler', frame=frame)
    pose_laser(core, legs, 0)
