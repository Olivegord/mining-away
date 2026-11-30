# The laser drone, built in the owner's open Blender via the Blender MCP:
#   exec(open('<repo>/tools/blender_drone_laser.py').read())
# After assets/drones/ref/laser.png (see NOTES.md). Owner: "the legs are
# seamless when folded up, and so is the inner body: seamless".
#  * Saucer: 16 flat facets: top ring, chamfer, outer band; a dark well with a
#    cyan ring and a flat-topped cone cap.
#  * Folded (travel): the dark core is a cone finishing the saucer's
#    underside; four curved plates lie flush on it with gaps between them
#    (the core shows through), one seamless hull, a squat spinning top.
#  * Deployed (mining): the core drops LIFT out of the hull on its socket and
#    each panel swings down about its top edge, now just under the rim, to
#    hang nearly straight: four tapered, curved legs round the core.
# Panels are identical: one mesh, its origin at its hinge (the top edge's
# middle), local X out, Y across, Z up along the panel.
exec(open('/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick/tools/blender_drone_kit.py').read())

CONE_TOP = (1.64, .1)     # (r, z) where the cone meets the band
CONE_TIP = (.76, -.85)    # (r, z) where it meets the core's bottom
PANEL_T = .12             # panel thickness
SPAN = math.radians(67.5) # each plate covers 67.5 of every 90 degrees; the
                          # dark core cone shows in the gaps (the reference)
LASER = dict(
    lift=.6,                                   # core drop when deployed
    stowed_hinge=CONE_TOP, stowed=math.atan2(CONE_TOP[0] - CONE_TIP[0], CONE_TOP[1] - CONE_TIP[1]),
    open_hinge=(1.62, -.02), open=-.4,
)

def panel_frame(a, hinge, angle):
    r, z = hinge
    return (Matrix.Translation((r * math.cos(a), r * math.sin(a), z)) @ Matrix.Rotation(a, 4, 'Z')
            @ Matrix.Rotation(angle, 4, 'Y'))

def panel_mesh(name, coll, a=math.pi / 4):
    """One quarter of the cone shell (drone space, centred on angle a),
    returned in the hinge frame of its stowed pose."""
    (r0, z0), (r1, z1) = CONE_TOP, CONE_TIP
    dr, dz = r1 - r0, z1 - z0
    L = math.hypot(dr, dz)
    n = (-dz / L, dr / L)  # outward-down normal of the underside cone (r, z)
    angles = [a - SPAN / 2] + [a - math.pi / 4 + k * math.pi / 8 for k in (1, 2, 3)] + [a + SPAN / 2]
    inv = panel_frame(a, CONE_TOP, LASER['stowed']).inverted()
    bm = bmesh.new()
    cols = []
    for t in angles:
        c, s = math.cos(t), math.sin(t)
        # On the 16-gon's flat facet (as the core is), not the true circle,
        # so a plate edge that falls mid-facet stays flush with the core.
        mid = (math.floor(t / (math.pi / 8)) + .5) * math.pi / 8
        f = math.cos(math.pi / 16) / math.cos(t - mid)
        def P(r, z):
            return bm.verts.new(inv @ Vector((r * f * c, r * f * s, z)))
        cols.append([P(r0, z0), P(r1, z1), P(r1 - n[0] * PANEL_T, z1 - n[1] * PANEL_T),
                     P(r0 - n[0] * PANEL_T, z0 - n[1] * PANEL_T)])
    for i in range(len(cols) - 1):
        A, B = cols[i], cols[i + 1]
        for j in range(4):
            k = (j + 1) % 4
            bm.faces.new([A[j], B[j], B[k], A[k]])
    bm.faces.new(cols[0])
    bm.faces.new(list(reversed(cols[-1])))
    return finish(name, bm, 'Grey', coll)  # no chamfer: flush with the core

def build_laser(at=(-6, 0, 0)):
    default = bpy.context.view_layer.layer_collection.children.get('Collection')
    if default:
        default.hide_viewport = True
    root = collection('Drones')
    coll = collection('Laser', root)
    clear(coll)
    rig = bpy.data.objects.new('Laser', None)
    rig.empty_display_type = 'PLAIN_AXES'
    rig.empty_display_size = .3
    coll.objects.link(rig)
    rig.location = at

    def own(ob, parent=rig):
        ob.parent = parent
        return ob

    # Facet corners on the panel seams (0, 90, 180, 270 degrees): turn=0.
    own(lathe('Laser_Body', [(1.02, .62), (1.42, .6), (1.65, .42), (1.65, .1), (.6, .1), (.6, .38), (1.02, .38), (1.02, .62)],
              'Grey', coll, caps=False, chamfer=.02, turn=0))
    own(lathe('Laser_Under', [(.55, .04), (1.5, .04), (1.5, .1), (.55, .1), (.55, .04)], 'Dark', coll, caps=False, turn=0))
    own(lathe('Laser_Well', [(.6, .38), (1.02, .38), (1.02, .61), (.97, .61), (.97, .43), (.6, .43), (.6, .38)],
              'Dark', coll, caps=False, turn=0))
    own(lathe('Laser_Glow', [(.74, .43), (.95, .43), (.95, .49), (.74, .49), (.74, .43)], 'Glow', coll, caps=False, turn=0))
    own(lathe('Laser_Cap', [(0, .76), (.3, .76), (.7, .5), (.7, .42), (0, .42)], 'Light', coll, chamfer=.015, turn=0))
    own(lathe('Laser_Socket', [(0, -.55), (.5, -.55), (.5, .4), (0, .4)], 'Dark', coll, sides=16, turn=0))
    # Core: a dark cone on the same surface as the plates (a hair inside), so
    # travelling the plates and the dark body between them read as one flush
    # hull; its flat bottom closes the tip.
    (r0, z0), (r1, z1) = CONE_TOP, CONE_TIP
    core = own(lathe('Laser_Core', [(0, z1 + .003), (r1 - .006, z1 + .003), (r0 - .006, z0), (0, z0)], 'Soot', coll,
                     turn=0))
    panels = []
    for i in range(4):
        a = (i + .5) * math.pi / 2
        p = panel_mesh(f'Laser_Leg{i + 1}', coll, math.pi / 4)
        p.parent = rig
        p.rotation_mode = 'XYZ'
        p.matrix_basis = panel_frame(a, CONE_TOP, LASER['stowed'])
        panels.append((p, a))
    return rig, core, panels

def pose_laser(core, panels, open_k):
    """0 = travelling, 1 = mining. The core drops first, the panels follow."""
    def ease(u):
        u = max(0, min(1, u))
        return u * u * (3 - 2 * u)
    kc, kp = ease(open_k / .6), ease((open_k - .3) / .7)
    core.location.z = -LASER['lift'] * kc
    (r0, z0), (r1, z1) = LASER['stowed_hinge'], LASER['open_hinge']
    hinge = (r0 + (r1 - r0) * kp, z0 + (z1 - z0) * kp)
    angle = LASER['stowed'] + (LASER['open'] - LASER['stowed']) * kp
    for p, a in panels:
        p.matrix_basis = panel_frame(a, hinge, angle)

def animate_laser(core, panels):
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, 60
    for frame, k in ((1, 0), (6, 0), (22, 1), (40, 1), (56, 0), (60, 0)):
        pose_laser(core, panels, k)
        core.keyframe_insert('location', index=2, frame=frame)
        for p, _ in panels:
            p.keyframe_insert('location', frame=frame)
            p.keyframe_insert('rotation_euler', frame=frame)
