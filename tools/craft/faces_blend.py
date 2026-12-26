"""blend -P faces_blend.py -- folder samples size views faces : photographs the heads on the processor."""
import bpy, sys, numpy as np
from mathutils import Vector
d, samples, size, views, which = sys.argv[sys.argv.index("--") + 1:]
D = np.load(f"{d}/faces.npz"); S = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
fix = lambda v: np.c_[v[:, 0], -v[:, 2], v[:, 1]]             # our y is up, Blender's z is
def lin(c): c = np.array(c, float); return (*np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), 1)
def hexa(t): return [int(t[k:k + 2], 16) / 255 for k in (0, 2, 4)]
def mat(name, color=None, image=None, rough=.6, sheen=0.0, weave=0.0, scale=140, seam=None, soft=0.0, comb=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; p = N["Principled BSDF"]
    p.inputs["Roughness"].default_value = rough; p.inputs["Sheen Weight"].default_value = sheen; p.inputs["Sheen Roughness"].default_value = .45; p.inputs["Specular IOR Level"].default_value = .3
    p.inputs["Subsurface Weight"].default_value = soft; p.inputs["Subsurface Radius"].default_value = (.06, .025, .015); p.inputs["Subsurface Scale"].default_value = 1
    tc = N.new("ShaderNodeTexCoord"); src = None
    if image:
        t = N.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(image); t.extension = "EXTEND"; src = t.outputs[0]
    else:
        r = N.new("ShaderNodeRGB"); r.outputs[0].default_value = lin(color); src = r.outputs[0]
    height = None
    if weave:
        n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = 3; L.new(tc.outputs["Object"], n.inputs["Vector"])
        b = N.new("ShaderNodeBump"); b.inputs["Strength"].default_value = weave; b.inputs["Distance"].default_value = .012; L.new(n.outputs[0], b.inputs["Height"]); height = b
        mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"; mix.inputs[0].default_value = .35
        ramp = N.new("ShaderNodeMapRange"); ramp.inputs[1].default_value = .3; ramp.inputs[2].default_value = .7; ramp.inputs[3].default_value = .72; ramp.inputs[4].default_value = 1.15
        L.new(n.outputs[0], ramp.inputs[0]); L.new(src, mix.inputs[6]); L.new(ramp.outputs[0], mix.inputs[7]); src = mix.outputs[2]
    if seam is not None:                                          # a sewn line: the cloth sinks in and puckers
        sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
        f = lambda op, a, b=None: (lambda q: ([L.new(x, q.inputs[i]) if hasattr(x, "links") else setattr(q.inputs[i], "default_value", x) for i, x in enumerate((a, b)) if x is not None], q.outputs[0])[1])(setup(N, op))
        dist = f("ABSOLUTE", f("SUBTRACT", sep.outputs[seam[0]], seam[1]))
        pucker = f("MULTIPLY", f("SINE", f("MULTIPLY", sep.outputs[2 if seam[0] != 2 else 0], 95.0)), .012)
        near = f("SMOOTH_MIN", f("DIVIDE", f("ADD", dist, f("MULTIPLY", pucker, .5)), .035), 1.0)
        b = N.new("ShaderNodeBump"); b.inputs["Strength"].default_value = .8; b.inputs["Distance"].default_value = .02; L.new(near, b.inputs["Height"])
        if height: L.new(height.outputs[0], b.inputs["Normal"])
        height = b
    L.new(src, p.inputs["Base Color"])
    if height: L.new(height.outputs[0], p.inputs["Normal"])
    return m
def setup(N, op):
    q = N.new("ShaderNodeMath")
    q.operation = {"SMOOTH_MIN": "MINIMUM"}.get(op, op); return q
def put(key, material, at):
    v, i = fix(D[key + "_v"]), D[key + "_i"]
    me = bpy.data.meshes.new(key); me.from_pydata(v.tolist(), [], i.tolist()); me.shade_smooth()
    uv = me.uv_layers.new(); loops = np.array([l.vertex_index for l in me.loops]); q = D[key + "_v"][loops]
    xy = np.c_[(q[:, 0] + .6) / 1.2, (q[:, 1] - 1.1) / 1.2]
    # the painting is only for the front; the rest shows plain skin
    n = D[key + "_n"][loops]; xy[(q[:, 2] < .02)] = (.02, .02)
    uv.data.foreach_set("uv", xy.ravel())
    me.normals_split_custom_set_from_vertices(fix(D[key + "_n"]).tolist())
    o = bpy.data.objects.new(key, me); o.location = at; me.materials.append(material); S.collection.objects.link(o); return o
CLOTH = {"a": ("3C74B4", "D9483F"), "b": ("4E9B6A", "F2C14A"), "c": ("D9673F", "F6E6C8")}
rows = {}
for k in which.split(","):
    felt = k == "a"
    skin = mat("skin" + k, image=f"{d}/face_{k}.png", rough=.85 if felt else .55, sheen=.5 if felt else .15, weave=.28 if felt else .08, scale=95, seam=(1, .06) if felt else None, soft=0 if felt else .12)
    objs = [put(k + "_head", skin, (0, 0, 0))]
    j = 0
    while f"{k}_hair{j}_v" in D: objs.append(put(f"{k}_hair{j}", mat(f"hair{k}{j}", D[f"{k}_hair{j}_c"], rough=.8 if felt else .6, sheen=.35, weave=.8 if felt else .35, scale=48 if felt else 40), (0, 0, 0))); j += 1
    objs += [put(k + "_body", mat("cloth" + k, hexa(CLOTH[k][0]), rough=.95, sheen=.6, weave=.9, scale=62, seam=(0, 0.0)), (0, 0, 0)), put(k + "_collar", mat("knit" + k, hexa(CLOTH[k][1]), rough=.95, sheen=.6, weave=.8, scale=45), (0, 0, 0))]
    rows[k] = objs
fl = bpy.data.meshes.new("floor"); fl.from_pydata([(-20, -20, .62), (20, -20, .62), (20, 20, .62), (-20, 20, .62)], [], [(0, 1, 2, 3)]); fo = bpy.data.objects.new("floor", fl); fl.materials.append(mat("floor", hexa("E7D2B4"), rough=1)); S.collection.objects.link(fo)
def light(at, energy, sz, color):
    l = bpy.data.lights.new("l", "AREA"); l.energy = energy; l.size = sz; l.color = color; o = bpy.data.objects.new("l", l); o.location = at; o.rotation_euler = (Vector((0, 0, 1.55)) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(o)
light((-2.6, -3.4, 4.2), 185, 1.6, (1, .90, .78)); light((3.4, -2.6, 2.2), 34, 3, (.80, .88, 1)); light((1.2, 3.4, 3.4), 120, 1.6, (1, .84, .80))
w = bpy.data.worlds.new("w"); S.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = lin(hexa("F6E3CB")); w.node_tree.nodes["Background"].inputs[1].default_value = .38
cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); S.collection.objects.link(co); S.camera = co
S.render.engine = "CYCLES"; S.cycles.device = "CPU"; S.cycles.samples = int(samples); S.cycles.use_denoising = True; S.cycles.max_bounces = 4; S.render.threads_mode = "FIXED"; S.render.threads = 2
S.render.resolution_x = S.render.resolution_y = int(size); S.view_settings.view_transform = "AgX"; S.view_settings.look = "AgX - Medium High Contrast"; S.view_settings.exposure = .35
S.render.use_persistent_data = True
V = {"front": (0, 5, 4.9, 1.62, 1.82), "three": (-34, 8, 4.9, 1.62, 1.82), "side": (-90, 5, 4.9, 1.62, 1.82), "game": (-30, 41, 17.5, 1.5, 6.0)}
for k, objs in rows.items():
    for q, os_ in rows.items():
        for o in os_: o.hide_render = q != k
    for name in views.split(","):
        fo.hide_render = name != "game"
        yaw, pitch, far, mid, wide = V[name]; y, p = np.radians(yaw), np.radians(pitch); m = Vector((0, 0, mid))
        co.location = m + Vector((np.sin(y) * np.cos(p), -np.cos(y) * np.cos(p), np.sin(p))) * far
        co.rotation_euler = (m - co.location).to_track_quat("-Z", "Y").to_euler(); cam.sensor_width = 36; cam.lens = 18 / (wide / 2 / far)
        S.render.filepath = f"{d}/{k}_{name}.png"; bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=f"{d}/faces.blend")
