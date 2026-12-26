"""Only for the maker: how far hair reaches behind the chest in the poses `craft fit` tries. Makes no pieces."""
from extras_new_kit import *
from kaykit import Hero
import glob
H = Hero("Knight"); N = H.j["nodes"]; names = {n["name"]: i for i, n in enumerate(N)}
inv = {N[j]["name"]: H.read(H.j["skins"][0]["inverseBindMatrices"])[k].reshape(4, 4).T.astype(float) for k, j in enumerate(H.j["skins"][0]["joints"])}
def trs(t, q, s):
    x, y, z, w = q / np.linalg.norm(q); m = np.eye(4); m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * s; m[:3, 3] = t; return m
def pose(anim, at):
    a = next(q for q in H.j["animations"] if q["name"] == anim); got = {}
    for c in a["channels"]:
        s = a["samplers"][c["sampler"]]; t = H.read(s["input"]).ravel().astype(float); v = H.read(s["output"]).astype(float); got[c["target"]["node"], c["target"]["path"]] = np.array([np.interp(at, t, v[:, k]) for k in range(v.shape[1])])
    def world(i):
        n = N[i]; m = trs(got.get((i, "translation"), np.array(n.get("translation", [0, 0, 0]), float)), got.get((i, "rotation"), np.array(n.get("rotation", [0, 0, 0, 1]), float)), got.get((i, "scale"), np.array(n.get("scale", [1, 1, 1]), float)))
        return world(H.parent[i]) @ m if i in H.parent else m
    return {b: world(names[b]) @ inv[b] for b in inv}
POSES = [("Idle", .4), ("Running_A", .12), ("Running_A", .44), ("1H_Melee_Attack_Chop", .45), ("Cheer", .6), ("Sit_Floor_Idle", .3)]
def swept(name):
    """All points of a piece in all poses, seen from the resting chest."""
    D = np.load(f"build/craft/{name}.npz"); out = []
    for a, t in POSES:
        B = pose(a, t); C = np.linalg.inv(B["chest"])
        for k in range(int(D["count"])):
            v = D[f"{k}_v"]; h = np.c_[v, np.ones(len(v))]; o = 0
            for b in B:
                if f"{k}_w_{b}" in D: o = o + (h @ (C @ B[b]).T)[:, :3] * D[f"{k}_w_{b}"][:, None]
            out.append(o)
    return np.concatenate(out)
if 1:
    for a_, t_ in POSES:
        for n_ in ("doll_handr", "doll_sleever"):
            D = np.load(f"build/craft/{n_}.npz"); B = pose(a_, t_); C = np.linalg.inv(B["head"]); v = D["0_v"]; h = np.c_[v, np.ones(len(v))]; o = sum((h @ (C @ B[b]).T)[:, :3] * D[f"0_w_{b}"][:, None] for b in B if f"0_w_{b}" in D); print(n_, a_, t_, "seen from the head", o.min(0).round(2), o.max(0).round(2))
if 0:
    ys = np.arange(.6, 2.0, .1); print("deepest z behind the chest, by height", " ".join(f"{y:.1f}" for y in ys))
    for f in ["doll_hair", "doll_head", "doll_tunic", "doll_handl", "doll_sleevel"] + sorted(os.path.basename(q)[:-4] for q in glob.glob("build/craft/hair_*.npz") if not q.endswith(("_hat.npz", "_crown.npz"))):
        v = swept(f)
        for lo, hi in ((0, .2), (.2, .45), (.45, .75)):
            r = [(v[(np.abs(v[:, 1] - y) < .05) & (np.abs(v[:, 0]) >= lo) & (np.abs(v[:, 0]) < hi), 2]) for y in ys]; print(f"{f:22s} x{lo:.2f}", " ".join(f"{-q.min():4.2f}" if len(q) and q.min() < 0 else " .  " for q in r))
