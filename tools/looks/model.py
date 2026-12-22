"""Models made of coloured pieces, tied to the bones of the shared skeleton."""
import json, struct
import numpy as np
from kaykit import Hero

SLOTS = ["fixed", "skin", "hair", "top", "legs", "boots", "hat", "cape", "extra", "trim", "gear"]
KNIGHT = Hero("Knight")
BONES = KNIGHT.joints
MODELS = {}          # finished models by name
RECIPES = {}         # name -> function that fills a Model


def rgb(text):
    return np.array([int(text[k:k + 2], 16) / 255 for k in (0, 2, 4)])


def _body():
    """Points of the original bodies, whose bone weights new clothes borrow."""
    v, b, w = [], [], []
    for name in ["Body", "ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
        p = KNIGHT.part("Knight_" + name)
        v.append(p["v"]); b.append(p["b"]); w.append(p["w"])
    dense = np.zeros((sum(map(len, v)), len(BONES)))
    np.add.at(dense, (np.arange(len(dense))[:, None], np.concatenate(b)), np.concatenate(w))
    return np.concatenate(v), dense


BODY_V, BODY_W = _body()


def body_weights(v, only=None, near=12):
    """Bends with the body underneath."""
    out = np.zeros((len(v), len(BONES)))
    allowed = np.arange(len(BODY_V))
    if only is not None:
        allowed = np.where(BODY_W[:, [BONES.index(b) for b in only]].sum(1) > 0.5)[0]
    for k, p in enumerate(v):
        d = ((BODY_V[allowed] - p) ** 2).sum(1)
        best = np.argpartition(d, near)[:near]
        out[k] = (BODY_W[allowed[best]] / (d[best] + 1e-4)[:, None]).sum(0)
    return out / out.sum(1)[:, None]


def mix(v, **bones):
    """Weights from functions of the points: mix(v, hips=..., upperleg_l=...)."""
    out = np.zeros((len(v), len(BONES)))
    for name, value in bones.items():
        out[:, BONES.index(name.replace("_l", ".l").replace("_r", ".r"))] = value
    return out / np.maximum(out.sum(1), 1e-9)[:, None]


def recipe(name, *args):
    """Marks a function that sculpts one model: def f(m, *args)."""
    def keep(f):
        RECIPES[name] = (f, args)
        return f
    return keep


def sculpt(name):
    m = Model()
    f, args = RECIPES[name]
    f(m, *args)
    return name, m


def build(names=None):
    """Sculpts everything asked for, a few at a time."""
    from multiprocessing import get_context
    todo = [n for n in (names or RECIPES) if n not in MODELS]
    with get_context("fork").Pool(min(6, max(1, len(todo)))) as pool:
        MODELS.update(pool.imap_unordered(sculpt, todo))


class Model:
    def __init__(self):
        self.pieces = []

    def add(self, mesh, color="ffffff", slot="fixed", bone="head", shade=None, line=1.0, sway=0.0, shine=0.0):
        """bone: a name, "body" to follow the body, or weights per point.
        shade: (bottom, top) brightness, one number, or per point. line: outline thickness.
        sway: how much cloth floats, a number or function of points. shine: 0..1 gloss, above 1 it glows."""
        v, n, i = mesh
        count = len(v)
        if isinstance(bone, str):
            if bone == "body":
                w = body_weights(v)
            else:
                w = np.zeros((count, len(BONES))); w[:, BONES.index(bone)] = 1
        else:
            w = bone(v) if callable(bone) else bone
        if shade is None:
            shade = (0.9, 1.06)
        if isinstance(shade, tuple):
            low, high = v[:, 1].min(), v[:, 1].max()
            shade = shade[0] + (shade[1] - shade[0]) * (v[:, 1] - low) / max(high - low, 1e-6)
        shade = np.broadcast_to(np.array(shade, float), (count,))
        c = np.broadcast_to(rgb(color) if isinstance(color, str) else color, (count, 3))
        full = lambda x: np.broadcast_to(np.array(x(v) if callable(x) else x, float), (count,))
        self.pieces.append((v, n, i, c * shade[:, None], SLOTS.index(slot), shade, full(shine), full(line), full(sway), w))
        return self

    def raw(self, part, slots, line=1.0, sway=0.0, tris=None, color=None):
        """A KayKit part. slots: {atlas cell (column, row): slot}, where the main colour of each slot can be dyed."""
        cell = np.floor(part["uv"] * [8, 4]).astype(int)
        tri = part["i"] if tris is None else part["i"][tris]
        kinds = np.array([SLOTS.index(slots.get(tuple(c), "fixed")) for c in cell])
        light = part["c"] @ [0.35, 0.5, 0.15]
        shade = np.ones(len(cell))
        for k in set(kinds) - {0}:
            pick = kinds == k
            shade[pick] = np.clip(light[pick] / np.median(light[pick]), 0.55, 1.6) ** 0.85
        w = np.zeros((len(cell), len(BONES)))
        np.add.at(w, (np.arange(len(cell))[:, None], part["b"]), part["w"])
        full = lambda x: np.broadcast_to(np.array(x(part["v"]) if callable(x) else x, float), (len(cell),))
        used, back = np.unique(tri, return_inverse=True)
        self.pieces.append((part["v"][used], part["n"][used], back.reshape(-1, 3), part["c"][used], kinds[used], shade[used], np.zeros(len(used)), full(line)[used], full(sway)[used], w[used]))
        return self

    def arrays(self):
        v, n, c, uv, uv2, b, g, idx, at = [], [], [], [], [], [], [], [], 0
        for pv, pn, pi, pc, slot, shade, shine, line, sway, w in self.pieces:
            count = len(pv)
            slot = np.broadcast_to(np.array(slot), (count,))
            top = np.argsort(-w, axis=1)[:, :4]
            tw = np.take_along_axis(w, top, 1); tw = tw / tw.sum(1)[:, None]
            v.append(pv); n.append(pn); c.append(np.concatenate([np.clip(pc, 0, 1), slot[:, None] / 255.0], 1))
            uv.append(np.stack([shade, shine], 1)); uv2.append(np.stack([line, sway], 1))
            b.append(top); g.append(tw); idx.append(pi[:, ::-1] + at); at += count      # Godot winds the other way
        join = lambda a, t: np.concatenate(a).astype(t)
        return {"v": join(v, "<f4"), "n": join(n, "<f4"), "c": join(c, "<f4"), "s": join(uv, "<f4"), "l": join(uv2, "<f4"), "b": join(b, "<i4"), "w": join(g, "<f4"), "i": join(idx, "<i4")}


def save(path):
    head, data = {"bones": BONES, "slots": SLOTS, "models": {}}, b""
    chunks, at = [], 0
    for name in sorted(MODELS):
        entry = {}
        for key, a in MODELS[name].arrays().items():
            raw = a.tobytes()
            entry[key] = [at, len(raw)]; chunks.append(raw); at += len(raw)
        head["models"][name] = entry
    text = json.dumps(head).encode()
    with open(path, "wb") as f:
        f.write(struct.pack("<I", len(text)) + text + b"".join(chunks))
    for name in sorted(MODELS):
        a = MODELS[name]
        print(f"  {name}: {sum(len(p[0]) for p in a.pieces)} points, {sum(len(p[2]) for p in a.pieces)} triangles")
