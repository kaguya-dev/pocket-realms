"""Parts of a crafted model: each has a mesh, a material, a colour and the bones it hangs on."""
import json, sys, os
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "looks"))
from shapes import *
from shapes import _len

def rgb(t): return np.array([int(t[k:k + 2], 16) / 255 for k in (0, 2, 4)])
def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

class Model:
    def __init__(self, name): self.name, self.parts, self.solid = name, [], []
    def add(self, m, mat, color, bone="", paint=None):
        """bone: a name, or a function v -> {bone: weight}. paint(v, base) -> colours."""
        v, n, i = m
        c = np.tile(rgb(color), (len(v), 1))
        if paint is not None: c = paint(v, c)
        w = bone(v) if callable(bone) else {bone: np.ones(len(v))}
        self.parts.append(dict(v=v, n=n, i=i, c=c, mat=mat, w=w)); return self
    def carve(self, f, low, high, h, mat, color, bone="", paint=None, keep=1.0, shade=True):
        if shade: self.solid.append(f)
        return self.add(mesh(f, low, high, h, keep), mat, color, bone, paint)
    def shade(self, p, reach):
        out = np.ones(len(p["v"]))
        for k, d in enumerate(reach * np.array([0.15, 0.35, 0.65, 1.0])):
            q = p["v"] + p["n"] * d
            near = np.full(len(q), 1e9)
            for f in self.solid:
                near = np.minimum(near, f(q))
            out -= 0.36 / (1 + 0.5 * k) * np.clip(1 - near / d, 0, 1.0)
        return np.clip(out, 0.12, 1)
    def save(self, folder, reach=0.22):
        mats, names = {}, []
        for p in self.parts:
            p["ao"] = self.shade(p, reach)
            for b in p["w"]:
                if b and b not in names: names.append(b)
            mats.setdefault(p["mat"], []).append(p)
        head, blob, at = {"bones": names, "surfaces": []}, [], 0
        for mat, ps in mats.items():
            nv = sum(len(p["v"]) for p in ps); base = 0
            idx, bones, weights = [], np.zeros((nv, 4), np.int32), np.zeros((nv, 4), np.float32)
            for p in ps:
                idx.append(p["i"][:, ::-1] + base)          # Godot winds the other way
                w = [(names.index(b), x) for b, x in p["w"].items() if b]
                for k, (b, x) in enumerate(w[:4]):
                    bones[base:base + len(p["v"]), k] = b; weights[base:base + len(p["v"]), k] = x
                base += len(p["v"])
            cat = lambda key: np.concatenate([p[key] for p in ps])
            weights /= np.maximum(weights.sum(1), 1e-6)[:, None]
            arrays = [cat("v").astype("<f4"), cat("n").astype("<f4"), np.c_[cat("c"), cat("ao")].astype("<f4"), np.concatenate(idx).astype("<i4"), bones.astype("<i4"), weights.astype("<f4")]
            spans = []
            for a in arrays:
                b = a.tobytes(); spans.append([at, len(b)]); blob.append(b); at += len(b)
            head["surfaces"].append({"mat": mat, "spans": spans})
        os.makedirs(folder, exist_ok=True)
        open(f"{folder}/{self.name}.json", "w").write(json.dumps(head)); open(f"{folder}/{self.name}.bin", "wb").write(b"".join(blob))
        print(self.name, "triangles", sum(len(p["i"]) for p in self.parts), {m: sum(len(p["i"]) for p in ps) for m, ps in mats.items()})

def arm(side):
    s, t = (1, "l") if side > 0 else (-1, "r")
    def w(v):
        x = v[:, 0] * s
        a, b, c = step(0.17, 0.27, x), step(0.40, 0.52, x), step(0.68, 0.76, x)
        return {"chest": 1 - a, f"upperarm.{t}": a * (1 - b), f"lowerarm.{t}": b * (1 - c), f"hand.{t}": c}
    return w
def leg(side):
    t = "l" if side > 0 else "r"
    def w(v):
        y = v[:, 1]; a, b, c = step(0.56, 0.46, y), step(0.34, 0.24, y), step(0.18, 0.10, y)
        return {"hips": 1 - a, f"upperleg.{t}": a * (1 - b), f"lowerleg.{t}": b * (1 - c), f"foot.{t}": c}
    return w
def trunk(v):
    y = v[:, 1]; a, b = step(0.50, 0.68, y), step(0.85, 1.02, y)
    return {"hips": 1 - a, "spine": a * (1 - b), "chest": b}

def stitches(f, path, size=0.028, gap=1.0, r=0.0075, lift=0.004, slant=0.0):
    """Running stitches along points that are pulled onto shape f."""
    p = np.array(path, float)
    for _ in range(4): p = p - f(p)[:, None] * slope(f, p)
    d = np.r_[0, np.cumsum(_len(np.diff(p, axis=0)))]
    count = max(int(d[-1] / (size * (1 + gap))), 1); out = []
    at = lambda s: np.stack([np.interp(s, d, p[:, k]) for k in range(3)], -1)
    for k in range(count):
        s = (k + 0.5) * d[-1] / count
        a, b = at(np.array([s - size / 2, s + size / 2]))
        n = slope(f, np.array([(a + b) / 2]))[0]
        if slant:
            side = np.cross(n, b - a) / size; m = (a + b) / 2
            a, b = m - side * slant * size, m + side * slant * size
        out.append(tube([a - n * .003, (a + b) / 2 + n * (lift + r * .6), b - n * .003], [r * .8, r, r * .8], 6, 5))
    return merged(out)
def merged(ms):
    v, n, i, b = [], [], [], 0
    for m in ms: v.append(m[0]); n.append(m[1]); i.append(np.asarray(m[2]) + b); b += len(m[0])
    return np.concatenate(v), np.concatenate(n), np.concatenate(i)
def around(r, y, n=80, squash=1.0, a0=0, a1=2 * np.pi):
    a = np.linspace(a0, a1, n); return np.c_[np.sin(a) * r, np.full(n, y), np.cos(a) * r * squash]
def wind_key(m, bone, y, z, s=1.0, color="E9A93A"):
    m.carve(can((0, y, z - .10 * s), .038 * s, .13 * s, .01, (0, 0, 1)), (-.06, y - .06, z - .26 * s), (.06, y + .06, z + .06), .014, "metal", color, bone)
    f = join(can((0, y, z - .22 * s), .06 * s, .035 * s, .015, (0, 0, 1)), ring((-.13 * s, y, z - .24 * s), .095 * s, .036 * s, (0, 0, 1)), ring((.13 * s, y, z - .24 * s), .095 * s, .036 * s, (0, 0, 1)), k=.03)
    m.carve(f, (-.3 * s, y - .16 * s, z - .32 * s), (.3 * s, y + .16 * s, z - .16 * s), .014, "metal", color, bone)
