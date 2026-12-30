"""Render de conferencia: blender -b --python previa.py -- saida.png modelo[:giro[:altura[:zoom]]] ..."""
import bpy, sys, os, math
from mathutils import Vector
A = sys.argv[sys.argv.index("--") + 1:]; R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")); 
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE_NEXT"; sc.eevee.taa_render_samples = 16
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.35, .38, .42, 1)
c = bpy.data.cameras.new("c"); cam = bpy.data.objects.new("c", c); sc.collection.objects.link(cam); sc.camera = cam; c.lens = 60; c.clip_end = 2000
l = bpy.data.lights.new("l", "SUN"); l.energy = 3.5; lo = bpy.data.objects.new("l", l); lo.rotation_euler = (.8, .2, .9); sc.collection.objects.link(lo)
sc.render.resolution_x = sc.render.resolution_y = 480; sc.view_settings.view_transform = "AgX"
for i, a in enumerate(A[1:]):
    p = (a.split(":") + [""] * 6)[:5]; antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{R}/assets/modelos/{p[0]}.gltf"); novos = [o for o in bpy.data.objects if o not in antes]; pts = []
    for o in novos:
        if "colonly" in o.name or o.name.startswith("Icosphere"): o.hide_render = True
        elif o.type == "MESH": pts += [o.matrix_world @ Vector(b) for b in o.bound_box]
    lo_ = Vector([min(q[k] for q in pts) for k in range(3)]); hi = Vector([max(q[k] for q in pts) for k in range(3)]); ce = (lo_ + hi) / 2; r = (hi - lo_).length / 2
    g = math.radians(float(p[1] or 35)); e = math.radians(float(p[2] or 22)); d = Vector((math.sin(g) * math.cos(e), math.cos(g) * math.cos(e), math.sin(e))); z = float(p[3] or 1)
    if p[4]: x_, y_, z_ = map(float, p[4].split(",")); ce = Vector((x_, -z_, y_))   # foco em eixos da Godot
    cam.location = ce + d * r * 4 / z; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); c.clip_start = .01; sc.render.filepath = f"{A[0]}_{i:02d}.png"; bpy.ops.render.render(write_still=True)
    for o in novos: bpy.data.objects.remove(o)
