# The puller (Grabber) drone, built in the owner's open Blender via the
# Blender MCP: exec(open('<repo>/tools/blender_drone_puller.py').read())
# After assets/drones/ref/puller.webp (see NOTES.md), blocky:
#  * Shell: a square cupola, every edge the same length (owner: "made up of
#    even edges"): a square top, a regular octagon base, four square sides
#    with a triangle between each.
#  * A thin dark plate under it.
#  * Cage: plain square-section bars (no joint blocks), an upside-down
#    truncated pyramid: a big square under the plate, a smaller square at the
#    bottom, four slanted corner bars, one bar across the bottom (the rope's
#    point is its middle).
#  * In the cage, one flat rectangle that spins about the vertical while it
#    pulls (owner: "i just want a spinning like rectnagle").
# Origin at the top of the plate.
exec(open('/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick/tools/blender_drone_kit.py').read())

PULL = dict(edge=1.04, plate=(-.12, 0), cage_top=-.16, cage_w=.9, bottom_w=.46, tip=-1.1, bar=.07)
SPIN = dict(z=-.6, size=(.95, .07, .55))   # across, thick, tall

def build_puller(at=(0, 0, 0)):
    root = collection('Drones')
    coll = collection('Puller', root)
    clear(coll)
    rig = bpy.data.objects.new('Puller', None)
    rig.empty_display_type = 'PLAIN_AXES'
    rig.empty_display_size = .3
    coll.objects.link(rig)
    rig.location = at

    def own(ob, parent=rig):
        ob.parent = parent
        return ob

    a = PULL['edge']
    R = a / (2 * math.sin(math.pi / 8))  # octagon circumradius

    def octagon(r, z):
        return [Vector((r * math.cos(math.pi / 8 + k * math.pi / 4), r * math.sin(math.pi / 8 + k * math.pi / 4), z))
                for k in range(8)]
    top = [Vector((x, y, a / math.sqrt(2))) for x in (-a / 2, a / 2) for y in (-a / 2, a / 2)]
    own(hull('Puller_Shell', octagon(R, 0) + top, 'Shell', coll, chamfer=.015))
    p0, p1 = PULL['plate']
    own(hull('Puller_Plate', octagon(R - .02, p0) + octagon(R - .02, p1), 'Band', coll, chamfer=.01))

    bm = bmesh.new()
    c, z0, d, tip, b = PULL['cage_w'], PULL['cage_top'], PULL['bottom_w'], PULL['tip'], PULL['bar']
    up = [Vector((x, y, z0)) for x, y in ((-c, -c), (c, -c), (c, c), (-c, c))]
    low = [Vector((x, y, tip)) for x, y in ((-d, -d), (d, -d), (d, d), (-d, d))]
    for i in range(4):
        j = (i + 1) % 4
        bar(bm, up[i], up[j], b, 4)
        bar(bm, low[i], low[j], b, 4)
        bar(bm, up[i], low[i], b, 4)
    bar(bm, Vector((-d, 0, tip)), Vector((d, 0, tip)), b, 4)
    own(finish('Puller_Cage', bm, 'Frame', coll))

    bm = bmesh.new()
    block(bm, Vector((0, 0, 0)), SPIN['size'])
    spin = own(finish('Puller_Spinner', bm, 'Light', coll, chamfer=.01))
    spin.location = (0, 0, SPIN['z'])
    spin.rotation_mode = 'XYZ'
    return rig, spin

def animate_puller(spin):
    """Spinning about the vertical while it pulls (two turns a loop)."""
    spin.rotation_euler[2] = 0
    spin.keyframe_insert('rotation_euler', index=2, frame=1)
    spin.rotation_euler[2] = math.tau * 2
    spin.keyframe_insert('rotation_euler', index=2, frame=61)
