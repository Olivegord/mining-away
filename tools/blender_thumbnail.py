"""The game's thumbnail (owner, Dec 9): "it should just be the skybox with
drone revolution text and the text will be large and have a gradient. there
should also be some drones positioned, not dragging, and different shells";
"both the title text and drones should have thick outlines".

Run headless; it reads assets/drones/drones.blend and never saves it:

  /Applications/Blender.app/Contents/MacOS/Blender -b assets/drones/drones.blend \
    --python tools/blender_thumbnail.py -- assets/marketing/thumbnail.png

The sky is the game's cartoon day skybox (assets/sky/cartoon_ft.png) on a
plane that fills the frame; the drones are the shells the game loads
(Server.lua DroneMeshes), hovering, each with an inverted-hull ink outline;
the title is Builder Sans ExtraBold (Roblox's own font) in a gold-to-orange
gradient with a thick ink outline, all at a flat, even light.
"""
import bpy, math, sys, pathlib
from mathutils import Vector, Euler

ROOT = pathlib.Path(bpy.data.filepath).resolve().parents[2]
OUT = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else str(ROOT / 'assets/marketing/thumbnail.png')
SKY = str(ROOT / 'assets/marketing/game_sky.png')  # a Studio screenshot of the game's own sky (Lighting.Sky), cropped to 1920x1080
FONT = '/Applications/RobloxStudio.app/Contents/Resources/StudioFonts/BuilderSans-ExtraBold.otf'
W, H = 1920, 1080
INK = (0.006, 0.005, 0.009, 1)
OUTLINE = 0.085     # drone outline, in the models' units (a drone is about 3 across)
TITLE_OUTLINE = 0.055
GOLD_TOP = (1.0, 0.66, 0.03, 1)    # (linear: a deep gold on screen)
GOLD_BOTTOM = (1.0, 0.16, 0.012, 1)  # orange

# (shell, screen x, screen y from the bottom, depth, size, yaw, pitch, roll)
DRONES = [
    # (a positive pitch tips the top toward the camera: never the underside)
    ('Laser',  0.17, 0.20, 15, 0.62,  28, 24,  6),
    ('Twin',   0.40, 0.17, 14, 0.58,  18, 10, -5),
    ('Plated', 0.62, 0.15, 15, 0.66, -14, 18,  8),
    ('Vacuum', 0.85, 0.20, 16, 0.64, -30, 22, -6),
    ('Cradle', 0.07, 0.52, 22, 0.62,  38, 16, -8),
    ('Shard',  0.93, 0.52, 22, 0.62, -38, 20,  7),
    ('Visor',  0.91, 0.87, 28, 0.6,  -40, 18, -4),
]

scene = bpy.context.scene
scene.render.resolution_x, scene.render.resolution_y = W, H
scene.render.resolution_percentage = 100
scene.render.film_transparent = False
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'
try:
    scene.render.engine = 'BLENDER_EEVEE_NEXT'
except TypeError:
    scene.render.engine = 'BLENDER_EEVEE'

# Only the chosen shells render.
keep = set()
def walk(o):
    keep.add(o.name)
    for c in o.children: walk(c)
for name, *_ in DRONES: walk(bpy.data.objects[name])
for o in bpy.data.objects:
    if o.name not in keep:
        o.hide_render = True

# Camera, looking along +Y.
cam_data = bpy.data.cameras.new('ThumbCam'); cam_data.lens = 40
cam = bpy.data.objects.new('ThumbCam', cam_data); scene.collection.objects.link(cam)
cam.location = (0, -60, 0); cam.rotation_euler = Euler((math.radians(90), 0, 0))
scene.camera = cam
fwd, right, up = Vector((0, 1, 0)), Vector((1, 0, 0)), Vector((0, 0, 1))
half_w = (cam_data.sensor_width / 2) / cam_data.lens   # at depth 1
half_h = half_w * H / W
def at(u, v, d):
    return cam.location + fwd * d + right * ((u - .5) * 2 * half_w * d) + up * ((v - .5) * 2 * half_h * d)

def emission(name, color, strength=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial'); e = nt.nodes.new('ShaderNodeEmission')
    e.inputs['Color'].default_value = color; e.inputs['Strength'].default_value = strength
    nt.links.new(e.outputs[0], out.inputs[0])
    return m

# The ink of an inverted hull: black where the hull faces away (the rim
# round the drone), see-through where it faces the camera.
ink = bpy.data.materials.new('ThumbInk'); ink.use_nodes = True
nt = ink.node_tree; nt.nodes.clear()
o_ = nt.nodes.new('ShaderNodeOutputMaterial'); mix = nt.nodes.new('ShaderNodeMixShader')
geo = nt.nodes.new('ShaderNodeNewGeometry'); tr = nt.nodes.new('ShaderNodeBsdfTransparent')
em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = INK
nt.links.new(geo.outputs['Backfacing'], mix.inputs[0])
# (Flipped, the hull's near side faces away: see-through; its far side,
# showing round the drone's edge, faces the camera: ink.)
nt.links.new(em.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2])
nt.links.new(mix.outputs[0], o_.inputs[0])
try:
    ink.surface_render_method = 'DITHERED'
except Exception:
    pass
ink.use_backface_culling = True

# Pose the drones, each with its outline.
for name, u, v, d, size, yaw, pitch, roll in DRONES:
    root = bpy.data.objects[name]
    root.location = at(u, v, d)
    root.scale = root.scale * size
    # (Their fronts face +X; turned to the camera, then a little each way.)
    root.rotation_euler = Euler((math.radians(roll), math.radians(pitch), math.radians(-90 + yaw)), 'XYZ')
bpy.context.view_layer.update()
for name, *_ in DRONES:
    root = bpy.data.objects[name]
    for o in [root] + list(root.children_recursive):
        if o.type != 'MESH': continue
        o.data = o.data.copy()
        o.data.materials.append(ink)
        mod = o.modifiers.new('Outline', 'SOLIDIFY')
        # (the same thickness on screen whatever the part's own scale)
        mod.thickness = OUTLINE / max(1e-6, max(o.matrix_world.to_scale()))
        mod.offset = 1; mod.use_flip_normals = True; mod.use_even_offset = False  # (even offset spikes at sharp corners)
        mod.material_offset = len(o.data.materials) - 1
        mod.use_rim = False

# The sky: the skybox's front face on a plane far behind, filling the frame.
img = bpy.data.images.load(SKY)
sky_mat = bpy.data.materials.new('ThumbSky'); sky_mat.use_nodes = True
nt = sky_mat.node_tree; nt.nodes.clear()
o_ = nt.nodes.new('ShaderNodeOutputMaterial'); e = nt.nodes.new('ShaderNodeEmission')
t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; t.extension = 'EXTEND'; t.interpolation = 'Cubic'
nt.links.new(t.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], o_.inputs[0])
SKY_D = 400
bpy.ops.mesh.primitive_plane_add(size=1)
sky = bpy.context.active_object; sky.name = 'ThumbSky'
sky.location = at(.5, .5, SKY_D); sky.rotation_euler = Euler((math.radians(90), 0, 0))
sky.scale = (2 * half_w * SKY_D, 2 * half_h * SKY_D, 1)
sky.data.materials.append(sky_mat)
# (The screenshot is already 16:9: it fills the plane.)
uv = sky.data.uv_layers.active.data
for loop in sky.data.loops:
    co = sky.data.vertices[loop.vertex_index].co
    uv[loop.index].uv = (co.x + .5, co.y + .5)

# The title, flat to the camera.
font = bpy.data.fonts.load(FONT)
def title_text(name, depth_off, offset, mat):
    c = bpy.data.curves.new(name, 'FONT'); c.body = 'DRONE\nREVOLUTION'; c.font = font
    c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.space_line = .82; c.size = 1
    c.offset = offset; c.extrude = 0
    o = bpy.data.objects.new(name, c); scene.collection.objects.link(o)
    o.data.materials.append(mat)
    o.parent = cam
    o.location = (0, 0, -(10 + depth_off))
    return o
grad = bpy.data.materials.new('ThumbGold'); grad.use_nodes = True
nt = grad.node_tree; nt.nodes.clear()
o_ = nt.nodes.new('ShaderNodeOutputMaterial'); e = nt.nodes.new('ShaderNodeEmission')
tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ')
mr = nt.nodes.new('ShaderNodeMapRange'); ramp = nt.nodes.new('ShaderNodeValToRGB')
nt.links.new(tc.outputs['Object'], sep.inputs[0]); nt.links.new(sep.outputs['Y'], mr.inputs[0])
mr.inputs['From Min'].default_value = -.75; mr.inputs['From Max'].default_value = .75
nt.links.new(mr.outputs[0], ramp.inputs[0])
ramp.color_ramp.elements[0].color = GOLD_BOTTOM; ramp.color_ramp.elements[1].color = GOLD_TOP
# (a lighter band just under the top of each line reads as a sheen)
nt.links.new(ramp.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], o_.inputs[0])
front = title_text('ThumbTitle', 0, 0, grad)
back = title_text('ThumbTitleInk', .01, TITLE_OUTLINE, emission('ThumbTitleInkMat', INK))
# Title size: about 70% of the frame's width at its depth, in the upper part.
bpy.context.view_layer.update()
span = front.dimensions.x
want = .66 * 2 * half_w * 10
for o in (front, back):
    o.scale = (want / span,) * 3
    o.location.y = .2 * 2 * half_h * 10

# Light: a sun from the upper left and a bright sky fill, so the shells read
# white and grey as in the game.
sun = bpy.data.lights.new('ThumbSun', 'SUN'); sun.energy = 3.2; sun.angle = math.radians(8)
so = bpy.data.objects.new('ThumbSun', sun); scene.collection.objects.link(so)
so.rotation_euler = Euler((math.radians(50), math.radians(-25), math.radians(-35)))
world = bpy.data.worlds.new('ThumbWorld'); world.use_nodes = True
bg = world.node_tree.nodes.get('Background')
bg.inputs['Color'].default_value = (0.62, 0.78, 1.0, 1); bg.inputs['Strength'].default_value = 0.9
scene.world = world

pathlib.Path(OUT).parent.mkdir(parents=True, exist_ok=True)
scene.render.filepath = OUT
scene.render.image_settings.file_format = 'PNG'
bpy.ops.render.render(write_still=True)
print('THUMB', OUT)
