"""Photographs pieces from build/craft on the processor. NAMES: comma list, or a prefix ending in *. One picture per piece and shot,
joined into one sheet (a row per piece). --together puts all of them in one picture.
  --on doll      worn by the doll; --hide hair,scarf,... leaves out those parts of it (tunic belt button scarf tail sleeve cuff hand leg boot bcuff key hair head)
  --pose NAME    an animation instead of the shot's own; --at seconds      --wide metres   --mid height   for things of other sizes
  --shots front,three,back,run,chop,cheer,sit,game     --size 360 --samples 10     --out build/craft/_photos/x.png"""
import bpy, sys, os, glob, argparse, numpy as np
from mathutils import Vector
P = argparse.ArgumentParser(); P.add_argument("names")
for k, v in dict(on="", hide="", shots="three", out="build/craft/_photos/sheet.png", pose="").items(): P.add_argument("--" + k, default=v)
for k, v in dict(size=360, samples=10).items(): P.add_argument("--" + k, type=int, default=v)
for k in ("at", "wide", "mid"): P.add_argument("--" + k, type=float, default=0)
P.add_argument("--together", action="store_true"); A = P.parse_args(sys.argv[sys.argv.index("--") + 1:])
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.abspath(here + "/../.."); src = open(here + "/faces_blend.py").read(); S = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
exec(src[src.index("fix = lambda"):src.index("def put(")])
text = open(here + "/piece.py").read(); exec(text[text.index("MATS = {"):text.index("HEAD = ")])
bpy.ops.import_scene.gltf(filepath=root + "/game/assets/heroes/Knight.glb"); arm = next(o for o in S.objects if o.type == "ARMATURE")
for o in list(S.objects):
    if o.type == "MESH": bpy.data.objects.remove(o)
made = {}
def material(kind, image):
    if (kind, image) in made: return made[kind, image]
    r, sheen, weave, scale, metal, glow = MATS[kind]
    m = mat(kind, color=None if image else (1, 1, 1), image=image, rough=r, sheen=sheen, weave=weave, scale=scale); N, L = m.node_tree.nodes, m.node_tree.links; p = N["Principled BSDF"]; p.inputs["Metallic"].default_value = metal
    if not image:
        c = N.new("ShaderNodeVertexColor"); c.layer_name = "c"; rgb_ = next(q for q in N if q.type == "RGB")
        for l in list(rgb_.outputs[0].links): L.new(c.outputs[0], l.to_socket)
    if glow: L.new(p.inputs["Base Color"].links[0].from_socket, p.inputs["Emission Color"]); p.inputs["Emission Strength"].default_value = glow
    made[kind, image] = m; return m
def load(name):
    D = np.load(f"{root}/build/craft/{name}.npz"); out = []
    for k in range(int(D["count"])):
        v, n, i, c = (D[f"{k}_{a}"] for a in "vnic"); me = bpy.data.meshes.new(name); me.from_pydata(fix(v).tolist(), [], i.tolist()); me.shade_smooth()
        me.normals_split_custom_set_from_vertices(fix(n).tolist()); a = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.c_[np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), np.ones(len(c))].astype("f4").ravel()); img = None
        if f"{k}_uv" in D: me.uv_layers.new().data.foreach_set("uv", D[f"{k}_uv"][i.ravel()].astype("f4").ravel()); img = f"{root}/build/craft/{name}_{k}.png"
        o = bpy.data.objects.new(name, me); me.materials.append(material(str(D[f"{k}_mat"]), img)); S.collection.objects.link(o); bones = 0
        for key in D.files:
            b = key[len(f"{k}_w_"):] if key.startswith(f"{k}_w_") else ""
            if b:
                bones += 1; g = o.vertex_groups.new(name=b)
                for x, w in enumerate(D[key]):
                    if w > .001: g.add([x], float(w), "REPLACE")
        if bones: o.parent = arm; o.modifiers.new("bones", "ARMATURE").object = arm
        out.append(o)
    return out
names = []
for q in A.names.split(","): names += sorted(os.path.basename(f)[:-4] for f in glob.glob(f"{root}/build/craft/{q}.npz")) if "*" in q else [q]
if A.on == "doll":
    off = tuple(x for x in A.hide.split(",") if x)
    for f in glob.glob(f"{root}/build/craft/doll_*.npz"):
        n = os.path.basename(f)[:-4]
        if not (off and n[5:].startswith(off)): load(n)
rows = [[o for n in names for o in load(n)]] if A.together else [load(n) for n in names]
fl = bpy.data.meshes.new("floor"); fl.from_pydata([(-300, -300, 0), (300, -300, 0), (300, 300, 0), (-300, 300, 0)], [], [(0, 1, 2, 3)]); fo = bpy.data.objects.new("floor", fl); fl.materials.append(mat("floor", hexa("D8C3A2"), rough=1)); S.collection.objects.link(fo)
def light(at, energy, sz, color):
    l = bpy.data.lights.new("l", "AREA"); l.energy = energy; l.size = sz; l.color = color; o = bpy.data.objects.new("l", l); o.location = at; o.rotation_euler = (Vector((0, 0, 1.1)) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(o)
light((-3.6, -4.8, 5.6), 330, 2, (1, .91, .80)); light((4.4, -3.4, 2.8), 70, 4, (.80, .88, 1)); light((1.6, 4.6, 4.4), 130, 2, (1, .84, .80))
w = bpy.data.worlds.new("w"); S.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = lin(hexa("F6E3CB")); w.node_tree.nodes["Background"].inputs[1].default_value = .30
cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); S.collection.objects.link(co); S.camera = co; cam.sensor_width = 36
S.render.engine = "CYCLES"; S.cycles.device = "CPU"; S.cycles.samples = A.samples; S.cycles.use_denoising = True; S.cycles.max_bounces = 4; S.render.threads_mode = "FIXED"; S.render.threads = int(os.environ.get("CRAFT_CORES", 2))
S.render.resolution_x = S.render.resolution_y = A.size; S.view_settings.view_transform = "AgX"; S.view_settings.look = "AgX - Medium High Contrast"; S.view_settings.exposure = .35
fps = S.render.fps / S.render.fps_base
V = {"front": ("Idle", .4, 0, 14, 9, 1.17, 2.7), "three": ("Idle", .4, -34, 14, 9, 1.17, 2.7), "back": ("Idle", .4, 150, 14, 9, 1.17, 2.7), "run": ("Running_A", .12, -50, 14, 9, 1.17, 2.9),
     "chop": ("1H_Melee_Attack_Chop", .45, -40, 14, 9, 1.17, 2.9), "cheer": ("Cheer", .6, -20, 10, 9, 1.35, 3.6), "sit": ("Sit_Floor_Idle", .3, -30, 14, 9, .95, 3.0), "game": ("Idle", .4, -30, 41, 17.5, 1.1, 4.4)}
shots = A.shots.split(","); files = []
for r, row in enumerate(rows):
    for q, other in enumerate(rows):
        for o in other: o.hide_render = q != r
    for shot in shots:
        a, t, yaw, pitch, far, mid, wide = V[shot]; a, t, mid = A.pose or a, A.at or t, A.mid or mid
        if A.wide: far, wide = far * max(1, A.wide / wide), A.wide
        act = next(x for x in bpy.data.actions if x.name == a or x.name.startswith((a + "_Rig", a + "."))); arm.animation_data_create()
        for tr in arm.animation_data.nla_tracks: tr.mute = True
        arm.animation_data.action = act
        if act.slots: arm.animation_data.action_slot = act.slots[0]
        S.frame_set(int(round(t * fps)) + int(act.frame_range[0])); y, p = np.radians(yaw), np.radians(pitch); m = Vector((0, 0, mid))
        co.location = m + Vector((np.sin(y) * np.cos(p), -np.cos(y) * np.cos(p), np.sin(p))) * far; co.rotation_euler = (m - co.location).to_track_quat("-Z", "Y").to_euler(); cam.lens = 18 / (wide / 2 / far)
        f = f"{bpy.app.tempdir}{r}_{shot}.png"; S.render.filepath = f; bpy.ops.render.render(write_still=True); files.append(f)
s = A.size; sheet = np.zeros((s * len(rows), s * len(shots), 4), "f4")
for k, f in enumerate(files):
    im = bpy.data.images.load(f); px = np.empty(s * s * 4, "f4"); im.pixels.foreach_get(px); r, c = divmod(k, len(shots)); sheet[s * (len(rows) - 1 - r):s * (len(rows) - r), s * c:s * (c + 1)] = px.reshape(s, s, 4)
out = os.path.join(root, A.out); os.makedirs(os.path.dirname(out), exist_ok=True); im = bpy.data.images.new("sheet", s * len(shots), s * len(rows)); im.pixels.foreach_set(sheet.ravel()); im.filepath_raw = out; im.file_format = "PNG"; im.save()
print("SHEET", out, "rows:", ", ".join(["all"] if A.together else names))
