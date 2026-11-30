# Exports the four drones to assets/drones/export/<Name>.fbx for Roblox, in
# the owner's open Blender via the Blender MCP (only with the owner's OK):
#   exec(open('<repo>/tools/blender_drone_export.py').read()); export_drones()
# Each drone is exported at its resting pose (frame 1: laser folded, iris
# shut), at its standardised size (the rig's scale baked in), as a root empty
# at the drone's origin holding one mesh per piece and colour, named
# '<Piece>__<Colour>' (Server.lua paints by the colour and names the part
# after the piece). The meshes are baked in the rig's space, so every part
# keeps its place under the root. A drone made of separate parts that move
# on their own (the twin's Top and Bottom, owner: "export the new two part
# drone as two parts as they need to be animated individually") keeps each as
# an empty at that part's origin (no turn) holding its own pieces: a Model
# with its own pivot in Roblox.
import bpy, bmesh, os
from mathutils import Matrix

OUT = '/Users/sorenwidman/Projects/ChatGPT/Get Rich Quick/assets/drones/export'
DRONES = ('Laser', 'Puller', 'Vacuum', 'Twin')

def export_drones(names=DRONES):
    os.makedirs(OUT, exist_ok=True)
    scene = bpy.context.scene
    frame = scene.frame_current
    scene.frame_set(1)
    dg = bpy.context.evaluated_depsgraph_get()
    vl = bpy.context.view_layer
    was_sel = [o for o in scene.objects if o.select_get()]
    was_act = vl.objects.active
    report = {}
    for name in names:
        rig = bpy.data.objects[name]
        to_rig = Matrix.Translation(-rig.matrix_world.translation)
        made = []
        root = bpy.data.objects.new(name + '_Export', None)
        scene.collection.objects.link(root)
        made.append(root)
        groups_of = {}
        for ob in rig.children:
            if ob.type == 'EMPTY' and any(c.type == 'MESH' for c in ob.children_recursive):
                g = bpy.data.objects.new(ob.name + '_Export', None)
                scene.collection.objects.link(g)
                g.parent = root
                g.location = (to_rig @ ob.matrix_world).translation
                made.append(g)
                for c in ob.children_recursive:
                    groups_of[c] = g
        for ob in rig.children_recursive:
            if ob.type != 'MESH' or not ob.visible_get():
                continue
            group = groups_of.get(ob)
            me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
            me.transform(to_rig @ ob.matrix_world)
            if group:
                me.transform(Matrix.Translation(-group.location))
            groups = {}
            for p in me.polygons:
                groups.setdefault(p.material_index, set()).add(p.index)
            for mi, keep in groups.items():
                mat = me.materials[mi] if mi < len(me.materials) else None
                colour = mat.name.replace('Drone_', '') if mat else 'White'
                bm = bmesh.new()
                bm.from_mesh(me)
                bm.faces.ensure_lookup_table()
                bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context='FACES')
                piece = bpy.data.meshes.new(f'{ob.name}__{colour}')
                bm.to_mesh(piece)
                bm.free()
                piece.materials.clear()
                piece.materials.append(mat)
                t = bpy.data.objects.new(f'{ob.name}__{colour}', piece)
                scene.collection.objects.link(t)
                t.parent = group or root
                made.append(t)
            bpy.data.meshes.remove(me)
        for o in scene.objects:
            o.select_set(False)
        for o in made:
            o.select_set(True)
        vl.objects.active = root
        path = os.path.join(OUT, name + '.fbx')
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, use_mesh_modifiers=False, bake_anim=False,
                                 object_types={'MESH', 'EMPTY'}, mesh_smooth_type='FACE', add_leaf_bones=False,
                                 axis_forward='-Z', axis_up='Y')
        report[name] = {'bytes': os.path.getsize(path),
                        'parts': sorted((o.parent.name if o.parent != root else '') + '/' + o.name for o in made[1:])}
        for o in made:
            data = o.data
            bpy.data.objects.remove(o, do_unlink=True)
            if data:
                bpy.data.meshes.remove(data)
    for o in scene.objects:
        o.select_set(o in was_sel)
    vl.objects.active = was_act
    scene.frame_set(frame)
    return report
