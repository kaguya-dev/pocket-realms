"""blend -P plush_blend.py -- folder samples size shots"""
import bpy, sys, os, numpy as np
sys.argv, args = sys.argv, sys.argv[sys.argv.index("--") + 1:]
d, samples, size, shots = args
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "faces_blend.py")).read()
keep = src[src.index("fix = lambda"):src.index("def put(")]
from mathutils import Vector
S = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
exec(keep)
root = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
bpy.ops.import_scene.gltf(filepath=root + "/game/assets/heroes/Knight.glb")
arm = next(o for o in S.objects if o.type == "ARMATURE")
for o in S.objects:
    if o.type == "MESH": o.hide_render = True
D = np.load(f"{d}/plush.npz")
def cloth(name, color, height):
    m = mat(name, image=color, rough=.95, sheen=.6, weave=.9, scale=62); N, L = m.node_tree.nodes, m.node_tree.links; p = N["Principled BSDF"]
    t = N.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(height); t.image.colorspace_settings.name = "Non-Color"; t.extension = "REPEAT"
    for q in N:
        if q.type == "TEX_IMAGE": q.extension = "REPEAT"
    b = N.new("ShaderNodeBump"); b.inputs["Strength"].default_value = 1; b.inputs["Distance"].default_value = .022; L.new(t.outputs[0], b.inputs["Height"])
    old = p.inputs["Normal"].links[0].from_socket; L.new(old, b.inputs["Normal"]); L.new(b.outputs[0], p.inputs["Normal"]); return m
M = {"skin": mat("skin", image=f"{d}/face.png", rough=.85, sheen=.5, weave=.28, scale=95, seam=(1, .06)), "felt": mat("felt", hexa("EDB48F"), rough=.85, sheen=.5, weave=.4, scale=95),
     "hair": mat("hair", hexa("A9512B"), rough=.8, sheen=.35, weave=.7, scale=48), "tunic": cloth("tunic", f"{d}/tunic.png", f"{d}/tunic_h.png"),
     "sleeve": mat("sleeve", hexa("F2E4C8"), rough=.95, sheen=.6, weave=.9, scale=62), "knit": mat("knit", hexa("D9483F"), rough=.95, sheen=.6, weave=1, scale=42),
     "leather": mat("leather", hexa("7E4A2C"), rough=.7, sheen=.3, weave=.35, scale=60), "trousers": mat("trousers", hexa("54506E"), rough=.95, sheen=.6, weave=.9, scale=62), "button": mat("button", hexa("F0BE3C"), rough=.35), "brass": mat("brass", hexa("E2A23A"), rough=.35)}
M["brass"].node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = .8
for name in [k[:-2] for k in D.files if k.endswith("_v")]:
    q, i, n = D[name + "_v"], D[name + "_i"], D[name + "_n"]
    me = bpy.data.meshes.new(name); me.from_pydata(fix(q).tolist(), [], i.tolist()); me.shade_smooth(); kind = str(D[name + "_mat"])
    loops = i.ravel(); p = q[loops]
    if kind == "tunic":
        u = np.arctan2(p[:, 0], p[:, 2]) / 2 / np.pi % 1; u = u.reshape(-1, 3); u[(np.ptp(u, axis=1) > .5)[:, None] & (u < .5)] += 1; xy = np.c_[u.ravel(), (p[:, 1] - .3) / .9]
    else:
        xy = np.c_[(p[:, 0] + .6) / 1.2, (p[:, 1] - 1.1) / 1.2]; xy[p[:, 2] < .02] = (.02, .02)
    me.uv_layers.new().data.foreach_set("uv", xy.astype("f4").ravel()); me.normals_split_custom_set_from_vertices(fix(n).tolist())
    o = bpy.data.objects.new(name, me); me.materials.append(M[kind]); S.collection.objects.link(o)
    for key in D.files:
        if key.startswith(name + "_w_"):
            g = o.vertex_groups.new(name=key[len(name) + 3:])
            for k, w in enumerate(D[key]):
                if w > .001: g.add([k], float(w), "REPLACE")
    o.parent = arm; o.modifiers.new("bones", "ARMATURE").object = arm
fl = bpy.data.meshes.new("floor"); fl.from_pydata([(-300, -300, 0), (300, -300, 0), (300, 300, 0), (-300, 300, 0)], [], [(0, 1, 2, 3)]); fo = bpy.data.objects.new("floor", fl); fl.materials.append(mat("floor", hexa("D8C3A2"), rough=1)); S.collection.objects.link(fo)
def light(at, energy, sz, color):
    l = bpy.data.lights.new("l", "AREA"); l.energy = energy; l.size = sz; l.color = color; o = bpy.data.objects.new("l", l); o.location = at; o.rotation_euler = (Vector((0, 0, 1.1)) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(o)
light((-3.6, -4.8, 5.6), 330, 2, (1, .91, .80)); light((4.4, -3.4, 2.8), 70, 4, (.80, .88, 1)); light((1.6, 4.6, 4.4), 130, 2, (1, .84, .80))
w = bpy.data.worlds.new("w"); S.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = lin(hexa("F6E3CB")); w.node_tree.nodes["Background"].inputs[1].default_value = .30
cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); S.collection.objects.link(co); S.camera = co; cam.sensor_width = 36
S.render.engine = "CYCLES"; S.cycles.device = "CPU"; S.cycles.samples = int(samples); S.cycles.use_denoising = True; S.cycles.max_bounces = 4; S.render.threads_mode = "FIXED"; S.render.threads = 2
S.render.resolution_x = S.render.resolution_y = int(size); S.view_settings.view_transform = "AgX"; S.view_settings.look = "AgX - Medium High Contrast"; S.view_settings.exposure = .35
fps = S.render.fps / S.render.fps_base
#          animation, seconds, yaw, pitch, distance, middle, width
V = {"front": ("Idle", .4, 0, 14, 9, 1.17, 2.7), "three": ("Idle", .4, -34, 14, 9, 1.17, 2.7), "back": ("Idle", .4, 150, 14, 9, 1.17, 2.7), "run": ("Running_A", .12, -50, 14, 9, 1.17, 2.9),
     "chop": ("1H_Melee_Attack_Chop", .45, -40, 14, 9, 1.17, 2.9), "cheer": ("Cheer", .6, -20, 10, 9, 1.35, 3.6), "sit": ("Sit_Floor_Idle", .3, -30, 14, 9, .95, 3.0), "game": ("Idle", .4, -30, 41, 17.5, 1.1, 4.4)}
for shot in shots.split(","):
    a, t, yaw, pitch, far, mid, wide = V[shot]
    act = next(x for x in bpy.data.actions if x.name == a or x.name.startswith(a + "_Rig") or x.name.startswith(a + "."))
    arm.animation_data_create()
    for tr in arm.animation_data.nla_tracks: tr.mute = True
    arm.animation_data.action = act
    if act.slots: arm.animation_data.action_slot = act.slots[0]
    S.frame_set(int(round(t * fps)) + int(act.frame_range[0]))
    y, p = np.radians(yaw), np.radians(pitch); m = Vector((0, 0, mid))
    co.location = m + Vector((np.sin(y) * np.cos(p), -np.cos(y) * np.cos(p), np.sin(p))) * far
    co.rotation_euler = (m - co.location).to_track_quat("-Z", "Y").to_euler(); cam.lens = 18 / (wide / 2 / far)
    S.render.filepath = f"{d}/{shot}.png"; bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=f"{d}/plush.blend")
