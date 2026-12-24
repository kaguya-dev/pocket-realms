"""Models made of coloured pieces, tied to the bones of the shared skeleton."""
import json, struct
import numpy as np
from kaykit import Hero

SLOTS = ["fixed", "skin", "hair", "top", "legs", "boots", "hat", "cape", "extra", "trim", "gear", "face", "worn", "neck", "back"]     # face = skin that the shader paints eyes and a mouth on; worn = on the face; extra = ears, horns and ribbons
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


def welded(v, n):
    """One shared normal for all points on the same spot, so the ink line never tears at a hard edge."""
    _, spot = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    spot = spot.ravel()
    each = np.unique(np.column_stack([spot, np.round(n, 2)]), axis=0)       # every direction counts once
    total = np.zeros((spot.max() + 1, 3))
    np.add.at(total, each[:, 0].astype(int), each[:, 1:])
    size = np.linalg.norm(total, axis=1)[:, None]
    out = (total / np.maximum(size, 1e-9))[spot]
    return np.where(size[spot] > 0.2, out, n)


def smoothed(v, n, crease=38.0):
    """Facets that meet at a soft angle share their light; sharper edges stay."""
    _, spot = np.unique(np.round(v, 4), axis=0, return_inverse=True)
    spot, out = spot.ravel(), n.copy()
    order = np.argsort(spot, kind="stable")
    for group in np.split(order, np.flatnonzero(np.diff(spot[order])) + 1):
        if len(group) > 1:
            near = (n[group] @ n[group].T) > np.cos(np.radians(crease))
            total = near.astype(float) @ n[group]
            out[group] = total / np.maximum(np.linalg.norm(total, axis=1), 1e-9)[:, None]
    return out


def rounder(v, n, tri, *looks):
    """Cuts long low-poly edges in two and swells them, so six-sided things look round. Flat areas stay as they are."""
    soft = welded(v, n)
    a, b = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]).T
    keys, back = np.unique(np.sort(np.stack([a, b], 1), 1), axis=0, return_inverse=True)
    back = back.reshape(3, -1).T
    a, b = keys.T
    along = v[b] - v[a]
    swell = (np.sum(along / 2 * soft[b], 1)[:, None] * soft[b] - np.sum(along / 2 * soft[a], 1)[:, None] * soft[a]) / 2
    turn = np.sum(soft[a] * soft[b], 1)
    swell = swell * (0.62 * np.clip((turn - 0.25) / 0.35, 0, 1))[:, None]
    cut = (np.linalg.norm(swell, axis=1) > 0.0022) & (np.linalg.norm(along, axis=1) > 0.03)
    new = np.full(len(keys), -1); new[cut] = len(v) + np.arange(cut.sum())
    a, b = a[cut], b[cut]
    middle = n[a] + n[b]
    v2 = np.concatenate([v, (v[a] + v[b]) / 2 + swell[cut]])
    n2 = np.concatenate([n, middle / np.maximum(np.linalg.norm(middle, axis=1), 1e-9)[:, None]])
    out = []
    for t, e in zip(tri, new[back]):
        k = int((e >= 0).sum())
        if k == 0:
            out.append(t); continue
        if k == 3:
            out += [(t[0], e[0], e[2]), (e[0], t[1], e[1]), (e[2], e[1], t[2]), (e[0], e[1], e[2])]; continue
        r = next(i for i in range(3) if (e[i] >= 0 and (k == 1 or e[(i + 1) % 3] >= 0)))
        p, q, s = t[r], t[(r + 1) % 3], t[(r + 2) % 3]
        if k == 1:
            out += [(p, e[r], s), (e[r], q, s)]
        else:
            m, o = e[r], e[(r + 1) % 3]
            out += [(m, q, o), (p, m, o), (p, o, s)]
    half = lambda x: np.concatenate([x, x[a] if x.dtype.kind == "i" else (x[a] + x[b]) / 2])
    return (v2, n2, np.array(out), *[half(np.asarray(x)) for x in looks])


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

    def raw(self, part, slots, line=1.0, sway=0.0, tris=None, shine=None):
        """A KayKit part, rounded off. slots: {atlas cell (column, row): slot}, where the main colour of each slot can be dyed.
        shine: {cell: gloss}; grey buckles and studs gleam by themselves."""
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
        gloss = np.where((kinds == 0) & (np.ptp(part["c"], axis=1) < 0.13) & (part["c"][:, 2] >= part["c"][:, 0] - 0.01) & (light > 0.35), 0.55, 0.0)
        for k, value in (shine or {}).items():
            gloss[(cell == k).all(1)] = value
        used, back = np.unique(tri, return_inverse=True)
        self.pieces.append(rounder(part["v"][used], smoothed(part["v"][used], part["n"][used]), back.reshape(-1, 3), part["c"][used], kinds[used], shade[used], gloss[used], full(line)[used], full(sway)[used], w[used]))
        return self

    def arrays(self):
        v, n, o, c, uv, uv2, b, g, idx, at = [], [], [], [], [], [], [], [], [], 0
        for pv, pn, pi, pc, slot, shade, shine, line, sway, w in self.pieces:
            count = len(pv)
            # The slot travels in the colour's alpha. Meshes cut that down to 8 bits, so it aims well above the whole number.
            slot = np.broadcast_to(np.array(slot), (count,))
            top = np.argsort(-w, axis=1)[:, :4]
            tw = np.take_along_axis(w, top, 1); tw = tw / tw.sum(1)[:, None]
            v.append(pv); n.append(pn); o.append(np.concatenate([welded(pv, pn), np.ones((count, 1))], 1)); c.append(np.concatenate([np.clip(pc, 0, 1), (slot[:, None] + 0.4) / 255.0], 1))
            uv.append(np.stack([shade, shine], 1)); uv2.append(np.stack([line, sway], 1))
            b.append(top); g.append(tw); idx.append(pi[:, ::-1] + at); at += count      # Godot winds the other way
        # Whole fractions pack far smaller than raw floats, and nobody can see the difference.
        join = lambda a, t: (np.concatenate(a) if t == "<i4" else np.round(np.concatenate(a) * 16384) / 16384).astype(t)
        aim = lambda a: (np.round(np.concatenate(a) * 256) / 256).astype("<f4")
        return {"v": join(v, "<f4"), "n": aim(n), "o": aim(o), "c": join(c, "<f4"), "s": aim(uv), "l": aim(uv2), "b": join(b, "<i4"), "w": join(g, "<f4"), "i": join(idx, "<i4")}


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
