"""craft fit NAMES [--with other,pieces] [--hide hair,...] [--poses Idle,Running_A,...]: where do pieces cut into the doll or each other?
For every pose it looks from 14 sides (also the game's) and counts the places where a part that lies UNDER a piece shows through it,
or where a piece dips into skin or cloth: the visible seam where two surfaces cross, in millimetres of length, and how deep it goes."""
import bpy, sys, os, glob, argparse, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
P = argparse.ArgumentParser(); P.add_argument("names"); P.add_argument("--with", dest="extra", default=""); P.add_argument("--hide", default="")
P.add_argument("--poses", default="Idle@.4,Running_A@.12,Running_A@.44,1H_Melee_Attack_Chop@.45,Cheer@.6,Sit_Floor_Idle@.3"); A = P.parse_args(sys.argv[sys.argv.index("--") + 1:])
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.abspath(here + "/../.."); S = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
bpy.ops.import_scene.gltf(filepath=root + "/game/assets/heroes/Knight.glb"); arm = next(o for o in S.objects if o.type == "ARMATURE"); hands = {}
for o in list(S.objects):
    if o.type == "MESH": bpy.data.objects.remove(o)
def load(name):
    """All parts of a piece: points, triangles, weights per bone."""
    D = np.load(f"{root}/build/craft/{name}.npz"); V, T, W, at = [], [], {}, 0; count = sum(len(D[f"{k}_v"]) for k in range(int(D["count"])))
    for k in range(int(D["count"])):
        v = D[f"{k}_v"]; V.append(np.c_[v[:, 0], -v[:, 2], v[:, 1]]); T.append(D[f"{k}_i"] + at)
        for key in D.files:
            if key.startswith(f"{k}_w_") and key[len(f"{k}_w_"):]: W.setdefault(key[len(f"{k}_w_"):], np.zeros(count))[at:at + len(v)] = D[key]
        at += len(v)
    return np.concatenate(V), np.concatenate(T), W
def posed(part):
    v, t, W = part; out = np.zeros_like(v); total = np.zeros(len(v)); h = np.c_[v, np.ones(len(v))]
    for b, w in W.items():
        p = arm.pose.bones[b]; m = np.array(p.matrix @ p.bone.matrix_local.inverted()); out += (h @ m.T)[:, :3] * w[:, None]; total += w
    return np.where(total[:, None] > 0, out / np.maximum(total, 1e-9)[:, None], v), t
names = []
for q in A.names.split(","): names += sorted(os.path.basename(f)[:-4] for f in glob.glob(f"{root}/build/craft/{q}.npz")) if "*" in q else [q]
off = tuple(x for x in A.hide.split(",") if x); doll = [os.path.basename(f)[:-4] for f in sorted(glob.glob(f"{root}/build/craft/doll_*.npz"))]
under = {n: load(n) for n in [d for d in doll if not (off and d[5:].startswith(off))] + [x for x in A.extra.split(",") if x]}; mine = {n: load(n) for n in names}
SIDES = [Vector((np.sin(a) * np.cos(p), -np.cos(a) * np.cos(p), np.sin(p))) for p, m in ((.12, 6), (.72, 8)) for a in np.linspace(0, 2 * np.pi, m, endpoint=False)]
fps = S.render.fps / S.render.fps_base; arm.animation_data_create(); worst = {}
for tr in arm.animation_data.nla_tracks: tr.mute = True
for pose in A.poses.split(","):
    a, at = (pose.split("@") + ["0"])[:2]; act = next(x for x in bpy.data.actions if x.name == a or x.name.startswith((a + "_Rig", a + "."))); arm.animation_data.action = act
    if act.slots: arm.animation_data.action_slot = act.slots[0]
    S.frame_set(int(round(float(at) * fps)) + int(act.frame_range[0])); bpy.context.view_layer.update()
    trees = {}
    for n, part in {**under, **mine}.items(): v, t = posed(part); trees[n] = (v, t, BVHTree.FromPolygons(v.tolist(), t.tolist()))
    for n in names:
        v, t, tree = trees[n]
        for u in under:
            if u == n: continue
            v2, t2, tree2 = trees[u]; seen, deep = 0.0, 0.0
            for i, j in tree.overlap(tree2):
                a3, b3 = v[t[i]], v2[t2[j]]; n1 = np.cross(a3[1] - a3[0], a3[2] - a3[0]); n2 = np.cross(b3[1] - b3[0], b3[2] - b3[0]); n1 /= np.linalg.norm(n1) + 1e-12; n2 /= np.linalg.norm(n2) + 1e-12
                ends = []                                       # where the two triangles cross
                for tri, q, nq in ((a3, b3, n2), (b3, a3, n1)):
                    d = (tri - q[0]) @ nq
                    for x, y in ((0, 1), (1, 2), (2, 0)):
                        if (d[x] < 0) != (d[y] < 0):
                            p = tri[x] + (tri[y] - tri[x]) * d[x] / (d[x] - d[y]); e = np.cross(nq, np.roll(q, -1, 0) - q)
                            if (((p - q) * e).sum(1) > -1e-7).all() or (((p - q) * e).sum(1) < 1e-7).all(): ends.append(p)
                if len(ends) < 2: continue
                ends = np.array(ends); mid = ends.mean(0); length = max(np.linalg.norm(p - ends[0]) for p in ends); push = Vector(mid + (n1 + n2) * .006); open_ = False
                for side in SIDES:
                    if side @ Vector(n1) < .1 or side @ Vector(n2) < .1: continue
                    if all(tr[2].ray_cast(push, side)[0] is None for tr in trees.values()): open_ = True; break
                if open_:
                    seen += length; hit = tree2.find_nearest(Vector(a3.mean(0))); deep = max(deep, *(abs(float((p - q) @ nq)) for tri, q, nq in ((a3, b3[0], n2),) for p in tri))
            if seen > .02 and seen > worst.get((n, u), (0,))[0]: worst[n, u] = (seen, deep, pose)
for n in names:
    rows = sorted(((w, u) for (m, u), w in worst.items() if m == n), reverse=True)
    print(f"FIT {n}: " + ("clean" if not rows else "; ".join(f"{u.removeprefix('doll_')} {w[0] * 1000:.0f} mm seam, {w[1] * 1000:.0f} mm deep ({w[2]})" for w, u in rows[:6])), flush=True)
