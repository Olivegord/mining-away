"""The thumbnail's pieces, to be placed by hand (owner, Dec 9: "render and clip
each drone image so they can be moved ... also make the text yourself unless
you can get a lot more colors (mesh gradient please inside the text)").

Each piece is its own PNG on a clear background, trimmed to its edges:
  assets/marketing/parts/title.png          DRONE REVOLUTION, mesh gradient fill, thick ink outline
  assets/marketing/parts/<Shell>_left.png   each shell, a three-quarter view facing left
  assets/marketing/parts/<Shell>_right.png  ... and facing right
Drones: the shells the game loads, an even thick ink outline (inverted hull),
top tipped toward you. Run headless; drones.blend is read, never saved:

  swift tools/title_mesh.swift assets/marketing/title_mesh.png
  /Applications/Blender.app/Contents/MacOS/Blender -b assets/drones/drones.blend \
    --python tools/blender_thumbnail_parts.py
"""
import bpy, math, pathlib
import numpy as np
from mathutils import Vector, Euler

ROOT = pathlib.Path(bpy.data.filepath).resolve().parents[2]
OUT = ROOT / 'assets/marketing/parts'
MESH = str(ROOT / 'assets/marketing/title_mesh.png')
FONT = '/Applications/RobloxStudio.app/Contents/Resources/StudioFonts/BuilderSans-ExtraBold.otf'
INK = (0.006, 0.005, 0.009, 1)
SHELLS = ['Laser', 'Vacuum', 'Twin', 'Plated', 'Cradle', 'Shard', 'Visor', 'Split', 'Puller']
DRONE_PX = 1100
OUTLINE_PX = 24          # the drones' ink, in pixels at DRONE_PX
TITLE_OUTLINE = 0.07     # the title's ink, in font units (a capital is about .7)
PAD = 6                  # clear pixels left round a trimmed piece

OUT.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
scene.render.film_transparent = True
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
try:
    scene.render.engine = 'BLENDER_EEVEE_NEXT'
except TypeError:
    scene.render.engine = 'BLENDER_EEVEE'

for o in bpy.data.objects:
    o.hide_render = True

cam_data = bpy.data.cameras.new('PartCam'); cam_data.type = 'ORTHO'
cam = bpy.data.objects.new('PartCam', cam_data); scene.collection.objects.link(cam)
scene.camera = cam

sun = bpy.data.lights.new('PartSun', 'SUN'); sun.energy = 2.3; sun.angle = math.radians(8)
so = bpy.data.objects.new('PartSun', sun); scene.collection.objects.link(so)
world = bpy.data.worlds.new('PartWorld'); world.use_nodes = True
bg = world.node_tree.nodes.get('Background')
bg.inputs['Color'].default_value = (0.62, 0.78, 1.0, 1); bg.inputs['Strength'].default_value = 0.7
scene.world = world


def emission(name, color):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial'); e = nt.nodes.new('ShaderNodeEmission')
    e.inputs['Color'].default_value = color
    nt.links.new(e.outputs[0], out.inputs[0])
    return m


def ink_hull():
    m = bpy.data.materials.new('PartInk'); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    o_ = nt.nodes.new('ShaderNodeOutputMaterial'); mix = nt.nodes.new('ShaderNodeMixShader')
    geo = nt.nodes.new('ShaderNodeNewGeometry'); tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = INK
    nt.links.new(geo.outputs['Backfacing'], mix.inputs[0])
    # (Flipped, the hull's near side faces away: clear; its far side round the edge: ink.)
    nt.links.new(em.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], o_.inputs[0])
    try:
        m.surface_render_method = 'DITHERED'
    except Exception:
        pass
    m.use_backface_culling = True
    return m
INK_HULL = ink_hull()


def render_trimmed(path):
    """Renders, then cuts the image down to what is not clear (plus PAD)."""
    tmp = str(OUT / '_tmp.png')
    scene.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(tmp, check_existing=False)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    ys, xs = np.nonzero(px[:, :, 3] > 0.01)
    y0, y1 = max(0, ys.min() - PAD), min(h, ys.max() + 1 + PAD)
    x0, x1 = max(0, xs.min() - PAD), min(w, xs.max() + 1 + PAD)
    crop = px[y0:y1, x0:x1].copy()
    out = bpy.data.images.new('crop', x1 - x0, y1 - y0, alpha=True)
    out.colorspace_settings.name = img.colorspace_settings.name
    out.pixels[:] = crop.ravel()
    out.filepath_raw = path; out.file_format = 'PNG'; out.save()
    bpy.data.images.remove(img); bpy.data.images.remove(out)
    pathlib.Path(tmp).unlink(missing_ok=True)
    print('PART', path, x1 - x0, 'x', y1 - y0)


def show_only(names):
    keep = set()
    def walk(o):
        keep.add(o.name)
        for c in o.children: walk(c)
    for n in names: walk(bpy.data.objects[n])
    for o in bpy.data.objects:
        o.hide_render = o.name not in keep and o.type not in ('LIGHT', 'CAMERA')
    so.hide_render = False; cam.hide_render = False


# ---------------------------------------------------------------- the title
# Layers, front to back (owner, Dec 9: "add some shines to the text too, and
# give it the texture, layers, just make it pop"): the mesh-gradient face with
# a gloss band over the top of each line and faint halftone dots at its foot;
# a thin white rim; a darker extrusion dropped below; the thick ink round all.
import sys
TITLE_ONLY = '--title-only' in sys.argv
font = bpy.data.fonts.load(FONT)
RIM, DROP = 0.022, 0.075
def text(name, offset, mat, z, dy=0.0):
    c = bpy.data.curves.new(name, 'FONT'); c.body = 'DRONE\nREVOLUTION'; c.font = font
    c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.space_line = .82; c.offset = offset
    o = bpy.data.objects.new(name, c); scene.collection.objects.link(o)
    o.data.materials.append(mat); o.location = (0, dy, z)
    return o

def mesh_mat(name, face):
    """face=True: the lit face (gloss, dots); False: the extrusion, the mesh darkened."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear(); N = nt.nodes.new; L = nt.links.new
    out = N('ShaderNodeOutputMaterial'); e = N('ShaderNodeEmission')
    tc = N('ShaderNodeTexCoord'); tex = N('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(MESH, check_existing=True); tex.extension = 'EXTEND'; tex.interpolation = 'Cubic'
    L(tc.outputs['Generated'], tex.inputs['Vector'])
    col = tex.outputs['Color']
    def math(op, a, b=None):
        n = N('ShaderNodeMath'); n.operation = op
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L(v, n.inputs[i])
        return n.outputs[0]
    def mix(fac, a, b, blend='MIX'):
        n = N('ShaderNodeMix'); n.data_type = 'RGBA'; n.blend_type = blend
        for sock, v in ((0, fac), (6, a), (7, b)):
            if isinstance(v, (int, float)): n.inputs[sock].default_value = v
            elif isinstance(v, tuple): n.inputs[sock].default_value = v
            else: L(v, n.inputs[sock])
        return n.outputs[2]
    if not face:
        col = mix(1.0, col, (0.36, 0.22, 0.5, 1), 'MULTIPLY')
    else:
        sep = N('ShaderNodeSeparateXYZ'); L(tc.outputs['Generated'], sep.inputs[0])
        # Each line's own height, 0 at its foot to 1 at its head (two lines in the box).
        ly = math('FRACT', math('MULTIPLY', sep.outputs['Y'], 2.0))
        # Gloss: a white band over the top ~40% of each line, with a soft lower edge.
        soft = N('ShaderNodeMapRange'); L(ly, soft.inputs[0])
        soft.inputs[1].default_value, soft.inputs[2].default_value = 0.66, 0.72
        col = mix(math('MULTIPLY', soft.outputs[0], 0.32), col, (1, 1, 1, 1))
        # Halftone: a dot grid in object space, dots growing toward each line's foot.
        ob = N('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], ob.inputs[0])
        def cell(v):
            return math('SUBTRACT', math('FRACT', math('MULTIPLY', v, 26.0)), 0.5)
        d = math('SQRT', math('ADD', math('POWER', cell(ob.outputs['X']), 2.0), math('POWER', cell(ob.outputs['Y']), 2.0)))
        foot = N('ShaderNodeMapRange'); L(ly, foot.inputs[0])
        foot.inputs[1].default_value, foot.inputs[2].default_value = 0.45, 0.0
        foot.inputs[3].default_value, foot.inputs[4].default_value = 0.0, 0.34
        dot = math('LESS_THAN', d, foot.outputs[0])
        col = mix(math('MULTIPLY', dot, 0.22), col, (0.25, 0.08, 0.35, 1), 'MULTIPLY')
    L(col, e.inputs['Color']); L(e.outputs[0], out.inputs[0])
    return m

layers = [
    text('Title', 0, mesh_mat('TitleFace', True), 0.04),
    text('TitleRim', RIM, emission('TitleRimMat', (1, 1, 1, 1)), 0.03),
    text('TitleDrop', RIM, mesh_mat('TitleDropMat', False), 0.02, -DROP),
    text('TitleInk', TITLE_OUTLINE, emission('TitleInkMat', INK), 0.01),
    text('TitleInkDrop', TITLE_OUTLINE, emission('TitleInkMat2', INK), 0.0, -DROP),
]
show_only([o.name for o in layers])
bpy.context.view_layer.update()
cam.location = (0, -DROP / 2, 10); cam.rotation_euler = Euler((0, 0, 0))
back = layers[3]
cam_data.ortho_scale = max(back.dimensions.x, (back.dimensions.y + DROP) * 2) * 1.08
scene.render.resolution_x, scene.render.resolution_y = 2400, 1200
render_trimmed(str(OUT / 'title.png'))
for o in layers: o.hide_render = True
if TITLE_ONLY:
    raise SystemExit

# ---------------------------------------------------------------- the drones
for name in SHELLS:
    root = bpy.data.objects.get(name)
    if root is None:
        print('MISSING', name); continue
    meshes = [o for o in [root] + list(root.children_recursive) if o.type == 'MESH']
    for side, yaw in (('left', 32), ('right', -32)):
        show_only([name])
        root.rotation_euler = Euler((0, math.radians(22), math.radians(-90 + yaw)), 'XYZ')
        bpy.context.view_layer.update()
        # The camera looks along +Y at the drone's middle; ortho, sized to it.
        pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        mid = (lo + hi) / 2
        size = max(hi.x - lo.x, hi.z - lo.z)
        cam.location = (mid.x, lo.y - 20, mid.z); cam.rotation_euler = Euler((math.radians(90), 0, 0))
        cam_data.ortho_scale = size * 1.2
        scene.render.resolution_x = scene.render.resolution_y = DRONE_PX
        # The outline: OUTLINE_PX on screen, whatever the part's scale.
        world_per_px = cam_data.ortho_scale / DRONE_PX
        for o in meshes:
            if 'PartOutline' not in o.modifiers:
                o.data = o.data.copy(); o.data.materials.append(INK_HULL)
                mod = o.modifiers.new('PartOutline', 'SOLIDIFY')
                mod.offset = 1; mod.use_flip_normals = True; mod.use_even_offset = False; mod.use_rim = False
                mod.material_offset = len(o.data.materials) - 1
            o.modifiers['PartOutline'].thickness = OUTLINE_PX * world_per_px / max(1e-6, max(o.matrix_world.to_scale()))
        so.rotation_euler = Euler((math.radians(50), math.radians(-25), math.radians(-35 if side == 'left' else 35)))
        render_trimmed(str(OUT / f'{name}_{side}.png'))
print('DONE')
