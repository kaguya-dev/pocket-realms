"""Glasses, scarves, things on the back, capes and wind-up keys."""
import numpy as np
from face import X, Y, decal, front, oval, reach, skull
from kaykit import Hero
from model import body_weights, mix, recipe, KNIGHT
from shapes import *

CREAM, GOLD, RED, INK = "f7ead0", "ffc93d", "e2484c", "2a1a35"


# --- On the face ---------------------------------------------------------------------------------

def temples(m, z, color, slot):
    """Arms of the glasses, back to the ears."""
    for s in (-1, 1):
        m.add(tube([(s * 0.315, Y + 0.02, z), (s * 0.455, Y + 0.02, 0.30), (s * 0.488, Y, 0.06), (s * 0.485, Y - 0.05, -0.03)], [0.015, 0.015], 6, 8), color, slot, line=0.4)


def glasses(m, poly, color, fat, slot="worn", shine=0.6):
    n = len(poly)
    for s in (-1, 1):
        ring_ = np.array([(s * X + x, Y + y, 0) for x, y in poly])
        ring_[:, 2] = 0.487 - 0.9 * np.maximum(np.abs(ring_[:, 0]) - 0.16, 0) ** 2 * 3
        ring_ = np.vstack([ring_, ring_[:2]])
        m.add(tube(ring_, [fat, fat], 6, up=(0, 0, 1)), color, slot, line=0.45, shine=shine)
        shine_line = [(s * X - 0.055, Y + 0.02, 0.492), (s * X - 0.015, Y + 0.07, 0.492)]
        m.add(tube(shine_line, [0.008, 0.008], 5), "ffffff", line=0, shine=1.2, shade=1.0)
    m.add(tube([(-0.075, Y + 0.02, 0.488), (0, Y + 0.045, 0.505), (0.075, Y + 0.02, 0.488)], [fat, fat], 6, 6), color, slot, line=0.45, shine=shine)
    temples(m, 0.42, color, slot)


@recipe("face_round_glasses")
def round_glasses(m):
    glasses(m, oval(0.128, 0.132, 22), GOLD, 0.018)


@recipe("face_square_glasses")
def square_glasses(m):
    glasses(m, oval(0.132, 0.108, 24, power=5), "33274a", 0.024)


@recipe("face_monocle")
def monocle(m):
    rim = np.array([(X + x, Y + y, 0.49 - 2.0 * max(X + x - 0.16, 0) ** 2) for x, y in oval(0.128, 0.132, 22)])
    m.add(tube(np.vstack([rim, rim[:2]]), [0.021, 0.021], 6, up=(0, 0, 1)), GOLD, "worn", line=0.45, shine=0.9)
    m.add(tube([(X - 0.055, Y + 0.02, 0.495), (X - 0.015, Y + 0.07, 0.495)], [0.008, 0.008], 5), "ffffff", line=0, shine=1.2, shade=1.0)
    chain = curve([(X + 0.10, Y - 0.10, 0.45), (0.37, 1.40, 0.36), (0.44, 1.36, 0.22), (0.49, 1.45, 0.06)], 15)
    for p in chain:
        m.add(mesh(ball(p, 0.0165), p - 0.02, p + 0.02, 0.014), GOLD, "worn", line=0.35, shine=0.8)


@recipe("face_eye_patch")
def eye_patch(m):
    pad = [(-0.115, 0.075), (-0.06, 0.105), (0.06, 0.105), (0.115, 0.075), (0.10, -0.03), (0.055, -0.105), (0, -0.125), (-0.055, -0.105), (-0.10, -0.03)][::-1]
    m.add(decal(np.array(pad) * 1.05, (-X, Y), 0.055, 0.022), INK, "worn", shade=(0.95, 1.3), line=0.5)
    for a, b in (((0.0, 1.87), (52, 15)),):
        path = [front(-0.10, Y + 0.09, 0.03), front(0.10, 1.80, 0.03), reach(42, 16, 0.064), reach(75, 13, 0.070), reach(110, 6, 0.070), reach(150, -2, 0.070), reach(180, -5, 0.070), reach(-150, -6, 0.070), reach(-110, -6, 0.070), reach(-75, -5, 0.066), reach(-52, -5, 0.050), front(-0.28, Y + 0.05, 0.035)]
        m.add(tube(path, [0.021, 0.021], 6, 40, 0.5), INK, "worn", line=0.4)


@recipe("face_mask")
def mask(m):
    def rim(p):
        """Distance to a domino outline on the face."""
        q = np.stack([np.abs(p[:, 0]), p[:, 1] - Y], 1)
        lobe = np.hypot((q[:, 0] - 0.19) / 1.35, q[:, 1] + 0.005 - 0.20 * np.maximum(q[:, 0] - 0.2, 0)) - 0.142
        return lobe
    hole = lambda p: np.hypot((np.abs(p[:, 0]) - X) / 1.0, (p[:, 1] - Y) / 1.1) - 0.101
    f = both(grow(skull, 0.034), rim, lambda p: 0.05 - p[:, 2], lambda p: -hole(p), k=0.012)
    m.add(mesh(f, (-0.55, 1.4, 0.0), (0.55, 1.85, 0.6), 0.024, 0.6), "8f5bd0", "worn", line=0.45, shade=(0.92, 1.08))
    for s in (-1, 1):
        ring_ = np.array([front(s * X + x, Y + y, 0.036) for x, y in oval(0.110, 0.120, 22)])
        m.add(tube(np.vstack([ring_, ring_[:2]]), [0.012, 0.012], 6, up=(0, 0, 1)), GOLD, line=0, shine=0.8)
    m.add(placed(mesh(cut_out(outline("star", 0.062, 5, 0.5), 0.012, 0.01), (-0.07, -0.07, -0.03), (0.07, 0.07, 0.03), 0.014), front(0, 1.70, 0.045), (-3, 0, 0)), GOLD, line=0.3, shine=0.9)
    band = [reach(yaw, -4 + 3 * np.cos(np.radians(yaw)), 0.066 if 65 < yaw < 295 else 0.034) for yaw in range(48, 313, 15)]
    m.add(tube(band, [0.018, 0.018], 6, flat=0.5), INK, line=0.4)


# --- Around the neck ------------------------------------------------------------------------------

@recipe("neck_scarf")
def scarf(m):
    folds = lambda p: 0.012 * np.sin(p[:, 1] * 60 + np.arctan2(p[:, 0], p[:, 2]) * 2)
    wrap = bumpy(lambda p: ring((0, 0, 0), 0.335, 0.098)(((p - [0, 1.205, 0.0]) @ euler((8, 0, 0))) * [1, 0.86, 1]), folds)
    m.add(mesh(wrap, (-0.55, 1.0, -0.55), (0.55, 1.42, 0.55), 0.042, 0.7), "e2574c", "neck", "chest", shade=(0.82, 1.06))
    knot = mesh(ball((0.17, 1.15, 0.37), (0.085, 0.080, 0.075)), (0.05, 1.05, 0.25), (0.3, 1.25, 0.5), 0.036)
    m.add(knot, "e2574c", "neck", "chest", shade=(0.9, 1.05))
    for k, (dx, end) in enumerate(((0.015, 0.70), (0.13, 0.80))):
        path = [(0.17, 1.13, 0.38), (0.18 + dx * 0.6, 1.00, 0.43), (0.18 + dx, 0.86, 0.445), (0.18 + dx * 1.2, end, 0.46)]
        v, n, i = tube(path, [0.055, 0.080, 0.085, 0.085], 10, 12, 0.32, up=(0, 0, 1))
        loose = lambda q: np.clip((1.05 - q[:, 1]) * 1.1, 0, 0.35)
        stripe = np.where(np.sin(v[:, 1] * 40) > 0.55, 1.35, 1.0)
        m.add((v, n, i), "e2574c", "neck", "chest", shade=stripe * 0.95, sway=loose)
        for x in (-0.05, 0.0, 0.05):
            tip = np.array(path[-1]) + [x, 0.01, 0]
            m.add(tube([tip, tip - [0, 0.075, 0]], [0.018, 0.012], 5), CREAM, bone="chest", line=0.5, sway=0.4)


def bow(m, at, size, color, slot, bone, line=0.8, tails=False, shade=(0.88, 1.08), sway=0.0, turn=(0, 0, 0)):
    """A ribbon bow facing +z."""
    loop = carve(join(ball((0.13, 0.012, 0), (0.125, 0.088, 0.055)), ball((0.21, 0.022, 0), (0.065, 0.105, 0.05)), k=0.05), ball((0.16, 0.0, 0.075), (0.062, 0.018, 0.05)), k=0.02)
    v, n, i = mesh(loop, (-0.02, -0.14, -0.08), (0.32, 0.17, 0.1), 0.030, 0.7)
    for part in ((v, n, i), flipped((v, n, i))):
        m.add(placed(part, at, turn, size), color, slot, bone, shade=shade, line=line, sway=sway)
    if tails:
        for s in (-1, 1):
            tail = tube([(0, 0, -0.01), (s * 0.07, -0.13, 0.01), (s * 0.12, -0.27, 0.0)], [0.035, 0.050, 0.055], 6, 7, 0.25, up=(0, 0, 1))
            m.add(placed(tail, at, turn, size), color, slot, bone, shade=0.88, line=line, sway=lambda q: sway + np.clip((at[1] - q[:, 1]) * 1.2, 0, 0.35))
    m.add(placed(mesh(ball((0, 0.0, 0.02), (0.048, 0.056, 0.05)), (-0.06, -0.07, -0.04), (0.06, 0.07, 0.08), 0.03), at, turn, size), color, slot, bone, shade=1.14, line=line, sway=sway)


@recipe("neck_bow_tie")
def bow_tie(m):
    m.add(tube([(np.sin(a) * 0.30, 1.21 - 0.07 * np.cos(a), np.cos(a) * 0.31 - 0.015) for a in np.linspace(0, 2 * np.pi, 25)], [0.028, 0.028], 6), "e2484c", "neck", "chest", line=0.7)
    bow(m, (0, 1.135, 0.375), 1.12, "e2484c", "neck", "chest", turn=(-12, 0, 0))


@recipe("neck_bell")
def bell(m):
    m.add(mesh(lambda p: ring((0, 0, 0), 0.315, 0.040)(((p - [0, 1.20, 0]) @ euler((13, 0, 0))) * [1, 0.7, 1]), (-0.45, 1.0, -0.45), (0.45, 1.4, 0.45), 0.034, 0.7), "d9433f", "neck", "chest", line=0.8)
    shape = turned(np.vstack([[(0, 0.10)], curve([(0.055, 0.10, 0), (0.095, 0.04, 0), (0.115, -0.05, 0), (0.15, -0.10, 0)], 8)[:, :2], [(0.15, -0.125), (0, -0.125)]]), round=0.008)
    m.add(placed(mesh(shape, (-0.17, -0.15, -0.17), (0.17, 0.12, 0.17), 0.026, 0.8), (0, 1.03, 0.415), (-6, 0, 0)), GOLD, bone="chest", line=0.8, shine=1.0, sway=0.05)
    m.add(mesh(ball((0, 0.89, 0.425), 0.042), (-0.05, 0.84, 0.37), (0.05, 0.94, 0.48), 0.024), "c98a1e", bone="chest", line=0.8, sway=0.05)


@recipe("neck_ruff")
def ruff(m):
    prof = []
    steps, rows = 96, [(0.24, 0.0), (0.36, 0.55), (0.52, 1.0)]
    v, tri = [], []
    for face_ in (0, 1):
        for r, wide in rows:
            for k in range(steps):
                a = 2 * np.pi * k / steps
                wave = 0.050 * np.sin(a * 15) * wide
                x, z = np.sin(a) * r, np.cos(a) * r
                v.append((x, 1.185 + wave + (0.014 if face_ == 0 else -0.014) - 0.10 * z - 0.05 * wide, z))
    for face_ in (0, 1):
        for r in range(2):
            for k in range(steps):
                a, b = face_ * 3 * steps + r * steps + k, face_ * 3 * steps + r * steps + (k + 1) % steps
                f = [(a, a + steps, b), (b, a + steps, b + steps)]
                tri += f if face_ == 0 else [t[::-1] for t in f]
    for k in range(steps):
        a, b = 2 * steps + k, 2 * steps + (k + 1) % steps
        tri += [(a, a + 3 * steps, b), (b, a + 3 * steps, b + 3 * steps)]
    q, n, i = soften(np.array(v), np.array(tri), 60)
    a = np.arctan2(q[:, 0], q[:, 2])
    m.add((q, n, i), "fbf6ea", "neck", "chest", shade=0.93 + 0.12 * np.sin(a * 15) * np.clip(np.hypot(q[:, 0], q[:, 2]) * 2 - 0.4, 0, 1), line=0.7)


# --- On the back ------------------------------------------------------------------------------------

STRAPS = {"backpack": ((-1, 1), "7d4326"), "quiver": ((1,), "6d3a24"), "wings": ((-1, 1), "e8d7b4")}


def straps(m, kind, front_only):
    """Over the shoulders and under the arms. Under a cape only the front shows."""
    sides, color = STRAPS[kind]
    for side in sides:
        path = [(side * 0.20, 1.16, -0.27), (side * 0.22, 1.315, -0.16), (side * 0.215, 1.30, 0.10), (side * 0.215, 1.12, 0.315), (side * 0.25, 0.92, 0.345), (side * 0.36, 0.80, 0.18), (side * 0.375, 0.77, -0.08), (side * 0.18, 0.80, -0.20)]
        if kind == "quiver":          # one strap around the body, from the quiver and back to it
            path[0], path[-1:] = (-0.02, 1.13, -0.34), [(0.22, 0.79, -0.31), (-0.05, 0.84, -0.40)]
        if front_only:
            path = [(side * 0.21, 1.22, -0.16)] + path[2:6] + [(side * 0.35, 0.755, -0.05), (side * 0.22, 0.77, -0.12)]
        m.add(tube(path, [0.040, 0.040], 6, 26, 0.5, up=(1, 0, 0)), color, "fixed", "chest", line=0.7)


for kind in STRAPS:
    recipe("strap_" + kind, kind, False)(straps)
    recipe("strap_" + kind + "_front", kind, True)(straps)


@recipe("back_backpack")
def backpack(m):
    main = box((0, 0.92, -0.53), (0.27, 0.27, 0.16), 0.11)
    m.add(mesh(main, (-0.35, 0.6, -0.75), (0.35, 1.25, -0.3), 0.05, 0.6), "c97f4a", "back", "chest", shade=(0.84, 1.04))
    flap = both(grow(main, 0.026), lambda p: 0.98 - p[:, 1] - 0.9 * np.maximum(-p[:, 2] - 0.62, 0) + 0.35 * p[:, 0] ** 2, k=0.02)
    m.add(mesh(flap, (-0.36, 0.8, -0.78), (0.36, 1.3, -0.3), 0.045, 0.6), "a65f35", "back", "chest", shade=(0.72, 0.86))
    for s in (-1, 1):
        m.add(mesh(box((s * 0.30, 0.82, -0.52), (0.065, 0.12, 0.10), 0.05), (s * 0.30 - 0.1, 0.65, -0.65), (s * 0.30 + 0.1, 1.0, -0.38), 0.036, 0.7), "a65f35", "back", "chest", shade=0.8, line=0.8)
        m.add(placed(slab(outline("circle", 0.036, steps=14), 0.016, 0.008, 0.004), (s * 0.13, 0.915, -0.725), (0, 180, 0)), GOLD, bone="chest", line=0.5, shine=0.9)
    roll = can((0, 1.255, -0.50), 0.095, 0.30, 0.05, (1, 0, 0))
    m.add(mesh(roll, (-0.35, 1.1, -0.65), (0.35, 1.4, -0.35), 0.04, 0.6), "62b6a8", bone="chest", shade=(0.85, 1.08))
    for x in (-0.17, 0.17):
        m.add(tube([(x, 1.255 + np.cos(a) * 0.105, -0.50 + np.sin(a) * 0.105) for a in np.linspace(0, 2 * np.pi, 15)], [0.018, 0.018], 5), "7d4326", bone="chest", line=0.4)


@recipe("back_quiver")
def quiver(m):
    tilt = dict(by=(-0.15, 0.95, -0.45), turn=(-7, 0, 27))
    m.add(placed(lathe([(0, -0.36), (0.085, -0.35), (0.115, -0.30), (0.135, 0.27), (0.125, 0.29), (0.10, 0.28), (0.0, 0.22)], 18, 45), **tilt), "a5623c", "back", "chest", shade=(0.82, 1.05))
    for y, r in ((0.22, 0.140), (-0.26, 0.126)):
        m.add(placed(lathe([(r - 0.03, y - 0.04), (r + 0.010, y - 0.03), (r + 0.010, y + 0.03), (r - 0.03, y + 0.04)], 18, 40), **tilt), "6d3a24", bone="chest", line=0.7)
    for k, (x, z, h, color) in enumerate(((-0.05, 0.03, 0.50, "ff6f5e"), (0.05, 0.035, 0.56, "ffd04f"), (0.0, -0.05, 0.47, "62b6f0"))):
        m.add(placed(tube([(x, 0.1, z), (x * 1.3, h, z * 1.3)], [0.016, 0.016], 6), **tilt), "e8c98e", bone="chest", line=0.5)
        for turn in (0, 90):
            feather = slab([(0.0, -0.13), (0.055, -0.07), (0.06, 0.05), (0.0, 0.0), (-0.06, 0.05), (-0.055, -0.07)], 0.008, 0.004)
            m.add(placed(placed(feather, (x * 1.3, h + 0.02, z * 1.3), (0, turn + k * 25, 0)), **tilt), color, bone="chest", line=0.5)


@recipe("back_wings")
def wings(m):
    # Folded paper: flat facets fanned out from the shoulder.
    root, tips = np.array([0.10, 1.04, -0.40]), [(0.60, 1.68, -0.56), (0.93, 1.50, -0.60), (1.00, 1.17, -0.60), (0.84, 0.90, -0.56), (0.50, 0.76, -0.50)]
    folds = [(0.64, 1.44, -0.47), (0.82, 1.27, -0.50), (0.78, 1.06, -0.50), (0.58, 0.88, -0.46)]
    for side in (1, -1):
        v, tri, shade = [], [], []
        ridge = [root] + [np.array(p) for pair in zip(tips, folds + [None]) for p in pair if p is not None]
        for a, b, tone in zip(ridge[1:-1], ridge[2:], [1.05, 0.90] * 5):
            for off in (0.012, -0.012):
                base = len(v)
                v += [ridge[0] + [0, 0, off], a + [0, 0, off], b + [0, 0, off]]
                tri.append((base, base + 1, base + 2) if off < 0 else (base, base + 2, base + 1)); shade += [tone * (1.0 if off < 0 else 0.97)] * 3
            base = len(v)
            v += [a + [0, 0, 0.012], a - [0, 0, 0.012], b + [0, 0, 0.012], b - [0, 0, 0.012]]; shade += [0.9] * 4
            tri += [(base, base + 2, base + 1), (base + 1, base + 2, base + 3)]
        v, tri = np.array(v), np.array(tri)
        fn = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]); fn /= np.linalg.norm(fn, axis=1)[:, None]
        w, n, tone = v[tri].reshape(-1, 3), np.repeat(fn, 3, 0), np.array(shade)[tri].ravel()
        piece = (w, n, np.arange(len(w)).reshape(-1, 3))
        # Flat facets need an outline that does not split at the folds.
        piece = piece if side == 1 else flipped(piece)
        m.add(piece, "fbf4e6", "back", "chest", shade=tone, line=0.75, sway=lambda q: np.clip(np.abs(q[:, 0]) - 0.3, 0, 1) * 0.16)


@recipe("back_balloon")
def balloon(m):
    c = np.array([0.56, 2.52, -0.62])
    drop = join(ball(c, (0.245, 0.285, 0.245)), pill(c - [0, 0.12, 0], c - [0, 0.27, 0], 0.13, 0.03), k=0.08)
    free = 0.55
    m.add(mesh(drop, c - 0.36, c + 0.36, 0.05, 0.7), "ff5f6d", "back", "chest", shade=(0.85, 1.05), shine=0.9, sway=free)
    m.add(placed(lathe([(0.0, 0.03), (0.02, 0.03), (0.05, -0.02), (0.0, -0.015)], 10), c - [0, 0.31, 0]), "e2484c", "back", "chest", line=0.6, sway=free, shade=0.85)
    knot = np.array([0.12, 0.98, -0.37])
    m.add(tube([knot, (0.24, 1.35, -0.52), (0.42, 1.75, -0.50), c - [0, 0.31, 0]], [0.011, 0.011], 5, 18), CREAM, bone="chest", line=0.5, sway=lambda q: np.clip((q[:, 1] - 1.0) / 1.2, 0, 1) * free)


# --- Capes -------------------------------------------------------------------------------------------

def cape_weights(v):
    """Hangs from the shoulders; lower down it follows the hips and is lifted by the legs."""
    low = np.clip((1.0 - v[:, 1]) / 0.75, 0, 1)
    side = np.clip(v[:, 0] / 0.35, -1, 1)
    leg = 0.30 * low
    return mix(v, chest=1 - 0.65 * low, hips=0.65 * low - leg, upperleg_l=leg * (0.5 + side / 2), upperleg_r=leg * (0.5 - side / 2))


CAPES = {"knight": ("Knight", {(0, 1): "cape"}), "barbarian": ("Barbarian", {(7, 0): "cape"}), "mage": ("Mage", {(2, 1): "cape"}), "rogue": ("Rogue", {(1, 1): "cape"})}


def finer(v, tri):
    """Every triangle cut in four."""
    edges = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), 1)
    keys, back = np.unique(edges, axis=0, return_inverse=True)
    e = back.reshape(3, -1).T + len(v)
    out = np.concatenate([np.column_stack([tri[:, 0], e[:, 0], e[:, 2]]), np.column_stack([e[:, 0], tri[:, 1], e[:, 1]]), np.column_stack([e[:, 2], e[:, 1], tri[:, 2]]), e])
    return np.concatenate([v, (v[keys[:, 0]] + v[keys[:, 1]]) / 2]), out


def folds(v):
    """Deep soft folds that open toward the hem."""
    low = np.clip((1.10 - v[:, 1]) / 0.9, 0, 1)
    return low ** 1.2 * (0.034 * np.sin(v[:, 0] * 21 + 1.6) + 0.010 * np.sin(v[:, 0] * 47 + 1.3) - 0.036)


def cloth(v, t):
    """Two layers and a rim, so the ink line goes all the way around."""
    _, up, order = soften(v, t, 180)
    flat = np.zeros_like(v); flat[t.ravel()] = up[order.ravel()]
    sides = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    seen = set(map(tuple, sides.tolist()))
    rim = [x for a_, b_ in sides.tolist() if (b_, a_) not in seen for x in ((b_, a_, a_ + len(v)), (b_, a_ + len(v), b_ + len(v)))]
    return soften(np.concatenate([v + flat * 0.011, v - flat * 0.011]), np.concatenate([t, t[:, ::-1] + len(v), np.array(rim)]), 60)


def kit_cape(m, kit):
    """The kit's cape, cut finer, with folds pressed in and a darker hem."""
    name, slots = CAPES[kit]
    part = (KNIGHT if name == "Knight" else Hero(name)).part(f"{name}_Cape")
    spots, back = np.unique(np.round(part["v"], 4), axis=0, return_inverse=True)
    tri = back.ravel()[part["i"]]
    cell = np.floor(part["uv"] * [8, 4]).astype(int)
    main = next(iter(slots))
    looks = [(part["c"][(cell == c).all(1)][0], slots.get(tuple(c), "fixed"), (cell[part["i"][:, 0]] == c).all(1)) for c in np.unique(cell, axis=0)]
    for color, slot, mine in looks:
        v, t = spots, tri[mine]
        used, b = np.unique(t, return_inverse=True)
        v, t = v[used], b.reshape(-1, 3)
        for _ in range(2):
            v, t = finer(v, t)
        v = v + np.column_stack([0 * v[:, 0], 0 * v[:, 0], folds(v)])
        q, n, i = cloth(v, t)
        hem = np.clip((0.33 - q[:, 1]) / 0.05, 0, 1)
        tone = np.interp(q[:, 1], [0.1, 1.2], [0.86, 1.04]) + (folds(q) + 0.03) * -2.6 - 0.10 * hem
        m.add((q, n, i), color, slot, cape_weights, shade=tone, sway=lambda p: np.clip((1.05 - p[:, 1]) / 0.95, 0, 1) ** 1.4)


for kit in CAPES:
    recipe("cape_" + kit, kit)(kit_cape)


# --- Wind-up keys (made around the origin, the shaft pointing at +z into the back) -------------------

def key(m, *lobes, bend=0.0):
    m.add(placed(lathe([(0, -0.02), (0.06, -0.02), (0.06, 0.42), (0, 0.42)], 14), turn=(90, 0, 0)), GOLD, "trim", shine=0.8, shade=0.95)
    m.add(placed(lathe([(0.05, 0.02), (0.095, 0.03), (0.095, 0.09), (0.05, 0.10)], 14), turn=(90, 0, 0)), GOLD, "trim", shine=0.8, shade=0.85)
    for piece in lobes:
        m.add(piece, GOLD, "trim", shine=0.9, shade=(0.92, 1.06))


def cookie(f, reach_, h=0.026, keep=0.9):
    return mesh(f, (-reach_, -reach_, -0.08), (reach_, reach_, 0.08), h, keep)


@recipe("key_classic")
def key_classic(m):
    loops = twin(join(ring((0.205, 0, 0), 0.150, 0.062, (0, 0, 1)), k=0.0))
    key(m, cookie(join(loops, can((0, 0, 0), 0.10, 0.055, 0.03, (0, 0, 1)), k=0.03), 0.45, 0.034))


@recipe("key_heart")
def key_heart(m):
    out, inn = outline("heart", 0.36), outline("heart", 0.18)
    key(m, cookie(carve(cut_out(out, 0.055, 0.035), cut_out(inn - [0, 0.0], 0.2), k=0.02), 0.42))


@recipe("key_star")
def key_star(m):
    star = cut_out(outline("star", 0.38, 5, 0.52), 0.05, 0.035)
    key(m, cookie(carve(star, can((0, 0, 0), 0.085, 0.2, 0, (0, 0, 1)), k=0.02), 0.42), placed(cookie(ball((0, 0, 0), (0.07, 0.07, 0.05)), 0.09), (0, 0, 0)))


@recipe("key_clover")
def key_clover(m):
    leaves = [ring((np.sin(a) * 0.19, np.cos(a) * 0.19, 0), 0.105, 0.058, (0, 0, 1)) for a in np.radians([0, 120, 240])]
    key(m, cookie(join(*leaves, can((0, 0, 0), 0.10, 0.055, 0.03, (0, 0, 1)), k=0.03), 0.42))


@recipe("key_cog")
def key_cog(m):
    cog = cut_out(outline("gear", 0.36, 8, 0.76), 0.055, 0.025)
    holes = [can((np.sin(a) * 0.165, np.cos(a) * 0.165, 0), 0.062, 0.2, 0, (0, 0, 1)) for a in np.radians([0, 72, 144, 216, 288])]
    key(m, cookie(carve(cog, *holes, k=0.015), 0.42, 0.028))
