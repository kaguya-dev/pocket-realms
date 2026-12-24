"""Things to wear from the snow globes, bought with gems. Built like everything else in extras.py and hats.py."""
import numpy as np
from extras import cape_weights, cloth, cookie, CREAM, GOLD, INK, key, RED
from face import front, oval, reach, skull, X, Y
from hats import dome, on_head
from model import recipe
from shapes import *


def lump(f, c, r, h=0.03, keep=0.7):
    """A small shape around c, at most r away from it."""
    c, r = np.array(c, float), np.broadcast_to(np.array(r, float), (3,))
    return mesh(f, c - r, c + r, h, keep)


def bead(c, r, h=None):
    return lump(ball(c, r), c, np.max(r) * 1.1, h or np.max(r) * 0.55, 0.8)


def brick(half_x, half_y, half_z, bevel=0.012):
    """A block with soft edges, facing +z."""
    return slab([(-half_x, -half_y), (half_x, -half_y), (half_x, half_y), (-half_x, half_y)], half_z, bevel)


def spot_on(f, deg, y, off=0.0, far=1.2):
    """A point of a shape around the y axis, and the way it faces: 0 = front, 90 = the toy's left."""
    a = np.radians(deg); d, c = np.array([np.sin(a), 0, np.cos(a)]), np.array([0, y, 0])
    low, high = 0.0, far
    for _ in range(24):
        mid = (low + high) / 2
        low, high = (mid, high) if f((c + d * mid)[None])[0] < 0 else (low, mid)
    p = (c + d * low)[None]
    n = slope(f, p)[0]
    return p[0] + n * off, n


def under_hair(yaw, off):
    """A strap dives under the hair behind the ears; on a bald head it is still there."""
    return np.interp(abs(yaw - 180), [84, 96], [0.012, off])


# --- Forest ---------------------------------------------------------------------------------------------

@recipe("hat_mushroom")
def mushroom(m):
    roof = lambda p: ball((0, 0.05, 0), (0.82, 0.60, 0.82))(p)
    cap = both(roof, lambda p: -0.055 + 0.20 * np.clip(0.8 - np.hypot(p[:, 0], p[:, 2]), 0, 1) - p[:, 1], k=0.06)
    on_head(m, mesh(cap, (-0.95, -0.1, -0.95), (0.95, 0.7, 0.95), 0.060, 0.6), "e2483f", "hat", shade=(0.80, 1.08), shine=0.25)
    # Gills and the ring of the stem, seen from below.
    v, n, i = lathe([(0.46, -0.045), (0.50, -0.04), (0.515, 0.005), (0.62, -0.005), (0.72, -0.025), (0.76, -0.02)], 48, 60)
    on_head(m, (v, n, i), CREAM, line=0.7, shade=0.90 + 0.10 * np.cos(np.arctan2(v[:, 0], v[:, 2]) * 24))
    for deg, y, r in ((8, 0.38, 0.155), (68, 0.24, 0.115), (118, 0.42, 0.14), (178, 0.27, 0.15), (232, 0.45, 0.115), (292, 0.26, 0.135), (335, 0.17, 0.085), (40, 0.55, 0.075)):
        p, _ = spot_on(cap, deg, y)
        on_head(m, lump(both(grow(cap, 0.022), ball(p, r), k=0.03), p, r + 0.03, 0.027, 0.6), "fff6e2", line=0.45, shade=(0.94, 1.05))


@recipe("neck_leaves")
def leaf_collar(m):
    side = [(np.sin(q * np.pi) ** 0.8 * 0.082 * (1 + 0.10 * np.cos(q * 31)), 0.135 - 0.27 * q) for q in np.linspace(0, 1, 13)]
    leaf_ = np.array(side + [(-x, y) for x, y in side[-2:0:-1]])[::-1]
    for row, (count, r, y, size, tilt) in enumerate(((12, 0.468, 1.080, 1.12, 0.62), (10, 0.365, 1.185, 1.0, 1.25))):
        for k in range(count):
            a = 2 * np.pi * (k + 0.5 * row) / count
            d = np.array([np.sin(a), 0, np.cos(a)])
            tone = [0.80, 1.0, 1.20][(k * 2 + row) % 3]
            at = d * r * [1, 1, 0.98] + [0, y, 0.01]
            lean = 9 * (-1) ** k
            m.add(facing(slab(leaf_ * size, 0.014, 0.012, 0.022), at, d + [0, tilt, 0], lean), "e08a35", "neck", "chest", shade=(tone * 0.88, tone * 1.06), line=0.7, sway=0.03)
            m.add(facing(slab(np.array([(-0.006, -0.12), (0.006, -0.12), (0.009, 0.10), (-0.009, 0.10)]) * size, 0.036, 0.002), at, d + [0, tilt, 0], lean), "e08a35", "neck", "chest", line=0, shade=tone * 0.66, sway=0.03)
    # A pair of acorns where it closes.
    for s in (-1, 1):
        c = np.array([s * 0.07, 1.035, 0.455])
        m.add(lump(ball(c, (0.052, 0.066, 0.052)), c, 0.08, 0.032), "c98a4a", bone="chest", line=0.6, shine=0.5, sway=0.05)
        cap = both(ball(c + [0, 0.028, 0], (0.064, 0.050, 0.064)), lambda p: c[1] + 0.022 - p[:, 1], k=0.01)
        m.add(lump(cap, c + [0, 0.04, 0], 0.08, 0.032), "7d4c2a", bone="chest", line=0.6, sway=0.05)
        m.add(tube([c + [0, 0.07, 0], (0, 1.165, 0.41)], [0.012, 0.012], 5, 4), "7d4c2a", bone="chest", line=0.4)


@recipe("back_snail")
def snail(m):
    """The shell coils beside the spine, so both sides show a spiral."""
    c, big, thick = np.array([0, 0.97, -0.64]), 0.33, 0.215
    turns = 2.35
    def coil(p):
        """0..1 across each turn of the spiral, from one groove to the next."""
        r, a = np.hypot(p[:, 1] - c[1], p[:, 2] - c[2]) / big, np.arctan2(p[:, 1] - c[1], p[:, 2] - c[2]) / (2 * np.pi)
        return (r ** 0.85 * turns - a) % 1
    round_ = ball(c, (thick, big, big))
    shell_ = bumpy(round_, lambda p: 0.052 * (np.sqrt(np.clip(4 * coil(p) * (1 - coil(p)), 0, 1)) - 0.6) * np.clip(np.abs(p[:, 0]) / 0.09, 0, 1))
    v, n, i = mesh(shell_, c - [0.3, 0.42, 0.42], c + [0.3, 0.42, 0.42], 0.032, 0.6)
    q = coil(v)
    flat = np.clip(np.abs(v[:, 0]) / 0.08, 0, 1)
    band = np.interp(np.minimum(q, 1 - q), [0, 0.12, 0.5], [0.78, 0.96, 1.16])
    m.add((v, n, i), "d98a4a", "back", "chest", shade=(band * flat + 1.05 * (1 - flat)) * np.interp(v[:, 1], [0.65, 1.3], [0.90, 1.05]), shine=0.4)
    u = np.linspace(0.16, turns * 0.93, 46)
    far = (u / turns) ** (1 / 0.85)
    for s in (-1, 1):
        line = np.stack([s * (thick * np.sqrt(1 - far ** 2) - 0.018), c[1] + np.sin(2 * np.pi * u) * far * big, c[2] + np.cos(2 * np.pi * u) * far * big], 1)
        m.add(tube(line, [0.012, 0.021, 0.016], 6), "7a4526", bone="chest", line=0.0, shade=1.0)
    # Cream stripes over the outer edge.
    for deg in range(-150, 100, 25):
        a = np.radians(deg); d = np.array([0, np.sin(a), -np.cos(a)])
        stripe = [c + d * big * np.cos(b) * 1.035 + [np.sin(b) * thick * 1.035, 0, 0] for b in np.radians(np.linspace(-34, 34, 7))]
        m.add(tube(stripe, [0.008, 0.017, 0.008], 5), "fbe3b4", bone="chest", line=0.0, shade=1.0)
    m.add(mesh(ring((0, 1.165, -0.42), 0.115, 0.036, (0, 0.55, 0.85)), (-0.2, 1.0, -0.65), (0.2, 1.4, -0.25), 0.036, 0.7), "fbe3b4", bone="chest", line=0.7)


@recipe("horns_sprout")
def sprout(m):
    soft = lambda v: np.clip((v[:, 1] - 2.15) / 0.5, 0, 1) ** 1.3 * 0.22
    m.add(tube([(0.0, 2.10, 0.0), (0.015, 2.26, 0.01), (-0.01, 2.40, 0.0), (0.0, 2.50, 0.0)], [0.036, 0.028, 0.026], 7, 9), "6fb544", "extra", shade=(0.75, 1.0), line=0.7, sway=soft)
    for s, size, lift in ((1, 1.0, 26), (-1, 0.80, 38)):
        blade = lump(ball((0.19, 0, 0), (0.20, 0.026, 0.125)), (0.19, 0, 0), (0.22, 0.05, 0.15), 0.040, 0.8)
        v = blade[0] + np.stack([0 * blade[0][:, 0], np.abs(blade[0][:, 2]) * 0.40 - blade[0][:, 0] ** 2 * 0.55, 0 * blade[0][:, 0]], 1)      # folded along its middle, tip drooping
        tone = np.where(np.abs(blade[0][:, 2]) < 0.02, 0.78, 1.05)
        leaf_ = placed(soften(v, blade[2], 80), turn=(0, 0, lift), scale=size)
        leaf_ = leaf_ if s > 0 else flipped(leaf_)
        m.add((leaf_[0] + [0, 2.495, 0], *leaf_[1:]), "6fb544", "extra", shade=tone if len(tone) == len(leaf_[0]) else 1.0, line=0.8, sway=soft)


@recipe("key_acorn")
def key_acorn(m):
    nut = cut_out([(np.sin(a) * 0.235, -0.02 + np.cos(a) * (0.12 if np.cos(a) > 0 else 0.33)) for a in np.linspace(0, 2 * np.pi, 30)[:-1]], 0.052, 0.034)
    cap = cut_out([(-0.30, 0.02), (-0.285, 0.13), (-0.19, 0.225), (-0.05, 0.262), (-0.045, 0.35), (0.045, 0.35), (0.05, 0.262), (0.19, 0.225), (0.285, 0.13), (0.30, 0.02), (0.26, -0.03), (-0.26, -0.03)], 0.078, 0.034)
    cross = lambda p: 0.011 * (np.abs(np.sin((p[:, 0] + p[:, 1]) * 26)) + np.abs(np.sin((p[:, 0] - p[:, 1]) * 26)) - 1.2)
    key(m, cookie(carve(nut, can((0, -0.16, 0), 0.07, 0.2, 0, (0, 0, 1)), k=0.02), 0.42, 0.034), cookie(bumpy(cap, cross), 0.42, 0.030, 0.8))


# --- Haunted ----------------------------------------------------------------------------------------------

@recipe("hat_pumpkin")
def pumpkin(m):
    around_ = lambda p: np.arctan2(p[:, 0], p[:, 2])
    ribs = lambda p: 0.042 * (np.abs(np.cos(around_(p) * 5)) ** 0.7 - 0.75) * np.clip(np.hypot(p[:, 0], p[:, 2]) * 3, 0, 1)
    body = bumpy(ball((0, 0.13, 0), (0.655, 0.45, 0.655)), ribs)
    zigzag = lambda p: -0.030 + 0.060 * (2 / np.pi) * np.arcsin(np.sin(around_(p) * 10)) - p[:, 1]
    lid = both(body, zigzag, k=0.015)
    v, n, i = mesh(lid, (-0.75, -0.1, -0.75), (0.75, 0.62, 0.75), 0.044, 0.5)
    groove = np.abs(np.cos(np.arctan2(v[:, 0], v[:, 2]) * 5)) ** 0.5
    on_head(m, (v, n, i), "f08a2c", "hat", shade=np.interp(v[:, 1], [0, 0.5], [0.90, 1.06]) * (0.80 + 0.22 * groove))
    stem = lock([(0, 0.50, 0), (0.01, 0.64, 0.0), (0.07, 0.76, -0.02), (0.17, 0.80, -0.03)], [0.095, 0.058, 0.052, 0.060], steps=10)
    on_head(m, mesh(stem, (-0.15, 0.42, -0.15), (0.28, 0.92, 0.15), 0.036, 0.8), "5f8f3a", shade=(0.75, 1.1))
    curl = [(-0.05 - 0.30 * q, 0.60 + 0.05 * np.sin(q * 3) + 0.045 * np.sin(q * 20), 0.10 + 0.06 * np.cos(q * 20)) for q in np.linspace(0, 1, 26)]
    on_head(m, tube(curl, [0.016, 0.010], 5), "7fb04a", line=0.5, sway=0.05)
    # A carved face, lit from inside.
    for s in (-1, 1):
        p, nn = spot_on(body, s * 21, 0.355, 0.004)
        on_head(m, facing(slab(np.array([(-0.072, -0.05), (0.072, -0.05), (s * -0.02, 0.075)]), 0.014, 0.006), p, nn), "ffe58a", shine=1.8, shade=1.0, line=0.55)
    grin = [(-0.21, 0.045), (-0.13, -0.02), (-0.095, 0.01), (-0.06, -0.045), (0.0, -0.05), (0.03, -0.012), (0.07, -0.045), (0.13, -0.02), (0.21, 0.045), (0.10, 0.030), (0.065, 0.0), (0.03, 0.022), (-0.03, 0.022), (-0.10, 0.030)]
    p, nn = spot_on(body, 0, 0.225, 0.0)
    v, n, i = slab(np.array(grin), 0.014, 0.004)
    v = np.stack([v[:, 0], v[:, 1], v[:, 2] - v[:, 0] ** 2 * 0.85], 1)       # follows the round front
    on_head(m, facing((v, n, i), p, nn), "ffe58a", shine=1.8, shade=1.0, line=0.55)


@recipe("face_bat_glasses")
def bat_glasses(m):
    wing = [(0.0, 0.028), (0.045, 0.050), (0.075, 0.115), (0.125, 0.105), (0.20, 0.135), (0.30, 0.150), (0.405, 0.235), (0.43, 0.10), (0.405, 0.005), (0.355, 0.030), (0.325, -0.075), (0.270, -0.095), (0.215, -0.160), (0.165, -0.115), (0.10, -0.120), (0.065, -0.045), (0.0, -0.020)]
    wing = np.array(wing)
    outside = lambda p: polygon(wing, np.stack([np.abs(p[:, 0]), p[:, 1] - Y], 1))
    hole = lambda p: np.hypot((np.abs(p[:, 0]) - X) / 1.0, (p[:, 1] - Y) / 1.02) - 0.094
    # Close to the face in the middle; the tips spread away from it like real wings.
    at = np.linspace(0, 0.26, 14)
    deep = np.array([front(max(x, 0.07), Y, 0.034)[2] for x in at])
    bent = lambda x: np.where(np.abs(x) < 0.26, np.interp(np.abs(x), at, deep), deep[-1] - (np.abs(x) - 0.26) * 0.55)
    f = both(outside, lambda p: np.abs(p[:, 2] - bent(p[:, 0])) - 0.013, lambda p: -hole(p), k=0.004)
    m.add(mesh(f, (-0.52, 1.42, 0.2), (0.52, 1.92, 0.62), 0.020, 0.5), "6a4a9c", "worn", line=0.5, shade=(0.86, 1.12), shine=0.45)
    for s in (-1, 1):
        # A bead along the edge keeps the points of the wings crisp.
        ends = np.array(list(wing) + [wing[0]])
        edge = [(s * x, Y + y, float(bent(x))) for a, b in zip(ends[:-2], ends[1:-1]) for x, y in (a + (b - a) * q for q in (0, 0.34, 0.67))]
        m.add(tube(edge, [0.011, 0.011], 5, up=(0, 0, 1)), "6a4a9c", "worn", line=0.5, shade=1.12, shine=0.5)
        ring_ = np.array([front(s * X + x, Y + y, 0.050) for x, y in oval(0.097, 0.099, 22)])
        m.add(tube(np.vstack([ring_, ring_[:2]]), [0.013, 0.013], 6, up=(0, 0, 1)), "6a4a9c", "worn", line=0, shade=1.35, shine=0.6)
        m.add(tube([(s * X - 0.045, Y + 0.02, 0.492), (s * X - 0.010, Y + 0.06, 0.492)], [0.008, 0.008], 5), "ffffff", line=0, shine=1.2, shade=1.0)
        m.add(tube([(s * 0.36, Y + 0.05, float(bent(0.36))), (s * 0.470, Y + 0.04, 0.16), (s * 0.488, Y + 0.0, 0.05), (s * 0.485, Y - 0.03, -0.03)], [0.016, 0.016], 6, 8), "6a4a9c", "worn", line=0.4)
        ear = slab(np.array([(-0.022, -0.02), (0.024, -0.02), (s * 0.012, 0.055)]), 0.012, 0.005)
        m.add(facing(ear, front(s * 0.032, Y + 0.052, 0.040), (0, 0.1, 1)), "6a4a9c", "worn", line=0.4)


def hanging(width, hem, back=(-0.13, -0.33, -0.37, -0.36), curl=0.10, cols=36, rows=14, top=1.225, off=0.0):
    """Cloth from the shoulders down the back. width and hem are functions of 0..1 down and -1..1 across."""
    v, tri = [], []
    for r in range(rows + 1):
        t = r / rows
        for k in range(cols + 1):
            u = 2 * k / cols - 1
            y = top + (hem(u) - top) * t
            z = np.interp(top - y, [0, 0.16, 0.45, 1.1], back) + curl * u * u * np.clip(1.15 - t, 0, 1) + 0.022 * np.sin(u * 15) * t
            v.append((u * width(t), y, z + off))
    for r in range(rows):
        for k in range(cols):
            a, b = r * (cols + 1) + k, (r + 1) * (cols + 1) + k
            tri += [(a, a + 1, b), (a + 1, b + 1, b)]
    return np.array(v), np.array(tri)


wide_cape = lambda t: np.interp(t, [0, 0.15, 0.5, 1], [0.27, 0.38, 0.43, 0.46])
in_wind = lambda p: np.clip((1.05 - p[:, 1]) / 0.95, 0, 1) ** 1.4


@recipe("cape_bat")
def bat_cape(m):
    """Five scallops between six bones, like the wings of a bat, and a collar that means business."""
    fold = lambda u: np.abs(np.sin((u + 1) * np.pi * 2.5))
    hem = lambda u: 0.13 + 0.17 * fold(u) ** 0.8
    v, t = hanging(wide_cape, hem, cols=50)
    q, n, i = cloth(v, t)
    m.add((q, n, i), "4a3a6e", "cape", cape_weights, shade=np.interp(q[:, 1], [0.1, 1.2], [0.80, 1.10]), sway=in_wind)
    v, t = hanging(lambda s: wide_cape(s) * 0.955, lambda u: hem(u * 0.955) + 0.035, cols=36, rows=10, off=0.026)
    q, n, i = soften(v, t[:, ::-1], 180)
    m.add((q, n, i), "c23b52", bone=cape_weights, shade=np.interp(q[:, 1], [0.1, 1.2], [0.85, 1.0]), line=0, sway=in_wind)
    for k in range(6):
        u = -1 + 2 * k / 5
        rib = [(u * wide_cape(s) * 0.985, 1.225 + (0.13 - 1.225) * s, np.interp((1.225 - 0.13) * s, [0, 0.16, 0.45, 1.1], (-0.13, -0.33, -0.37, -0.36)) + 0.10 * u * u * (1.15 - s) + 0.022 * np.sin(u * 15) * s - 0.016) for s in np.linspace(0.06, 1.0, 12)]
        m.add(tube(rib, [0.012, 0.022, 0.016], 6), "4a3a6e", "cape", cape_weights, shade=1.35, line=0.5, sway=in_wind)
    # The collar stands up beside the cheeks.
    v, t = [], []
    for r in range(4):
        for k in range(25):
            a = np.radians(np.interp(k, [0, 24], [58, 302])); up = r / 3
            tall = 0.13 + 0.13 * np.exp(-((np.abs(np.degrees(a) - 180) - 92) / 26) ** 2)
            w = 0.30 + 0.16 * up
            v.append((np.sin(a) * w * 1.06, 1.20 + tall * up, np.cos(a) * w * 0.95 - 0.02))
    for r in range(3):
        for k in range(24):
            a, b = r * 25 + k, (r + 1) * 25 + k
            t += [(a, a + 1, b), (a + 1, b + 1, b)]
    m.add(cloth(np.array(v), np.array(t)), "4a3a6e", "cape", "chest", shade=(0.85, 1.2))
    for s in (-1, 1):
        c = np.array([s * 0.10, 1.150, 0.345])
        m.add(facing(slab(outline("circle", 0.042, steps=12), 0.018, 0.012, 0.006), c, (s * 0.2, -0.1, 1)), GOLD, bone="chest", line=0.5, shine=0.9)
    m.add(tube([(-0.10, 1.150, 0.35), (0, 1.115, 0.375), (0.10, 1.150, 0.35)], [0.014, 0.014], 6, 8), GOLD, bone="chest", line=0.4, shine=0.8)


@recipe("back_ghost")
def ghost(m):
    """Floats over one shoulder and never lets go."""
    c = np.array([0.76, 1.74, -0.52])
    tail = lock([c - [0, 0.05, 0], c - [0.02, 0.27, 0.02], c - [0.13, 0.42, -0.03], c - [0.27, 0.47, -0.10], c - [0.38, 0.40, -0.14]], [0.195, 0.165, 0.110, 0.060, 0.018], steps=16)
    arms = [lock([c + [s * 0.15, -0.09, 0.08], c + [s * 0.235, -0.03, 0.14], c + [s * 0.255, 0.045, 0.17]], [0.055, 0.046, 0.036], steps=6) for s in (-1, 1)]
    body = join(ball(c + [0, 0.02, 0], (0.215, 0.225, 0.205)), tail, *arms, k=0.05)
    free = lambda q: 0.18 + np.clip((c[1] - q[:, 1]) * 0.5, 0, 0.3)
    m.add(mesh(body, c - [0.5, 0.62, 0.32], c + [0.36, 0.32, 0.32], 0.045, 0.68), "f2eeff", "back", "chest", shade=(0.80, 1.04), shine=1.12, sway=free)
    def on(x, y):
        return np.array([c[0] + x, c[1] + y, c[2] + 0.205 * np.sqrt(max(1 - (x / 0.215) ** 2 - ((y - 0.02) / 0.225) ** 2, 0.05)) + 0.004])
    for s in (-1, 1):
        m.add(facing(slab(oval(0.030, 0.045, 12), 0.008, 0.004, 0.004), on(s * 0.075, 0.055), (s * 0.35, 0.15, 1)), INK, bone="chest", line=0, shade=1.0, sway=0.18)
        m.add(facing(slab(oval(0.009, 0.013, 7), 0.013, 0.002), on(s * 0.075 + 0.010, 0.072), (s * 0.35, 0.15, 1)), "ffffff", bone="chest", line=0, shine=1.3, shade=1.0, sway=0.18)
        m.add(facing(slab(oval(0.030, 0.017, 10), 0.005, 0.002), on(s * 0.130, 0.0), (s * 0.65, 0.0, 1)), "ff9fc0", bone="chest", line=0, shade=1.0, sway=0.18)
    m.add(facing(slab(oval(0.026, 0.032, 12), 0.008, 0.004), on(0, -0.015), (0, -0.05, 1)), "7a2f52", bone="chest", line=0, shade=1.0, sway=0.18)


@recipe("horns_candles")
def candles(m):
    for s, tall in ((1, 0.33), (-1, 0.24)):
        at = dict(by=(s * 0.205, 2.075, -0.01), turn=(0, 0, -s * 9))
        wax = join(can((0, tall / 2, 0), 0.075, tall / 2, 0.022), *[pill((np.sin(a) * 0.066, tall - 0.02, np.cos(a) * 0.066), (np.sin(a) * 0.076, tall - d, np.cos(a) * 0.076), 0.020, 0.026) for a, d in ((0.3, 0.13), (2.0, 0.19), (3.6, 0.10), (5.1, 0.16))], can((0, 0.012, 0), 0.115, 0.022, 0.018), k=0.02)
        m.add(placed(mesh(wax, (-0.13, -0.03, -0.13), (0.13, tall + 0.03, 0.13), 0.030, 0.7), **at), "f6e7c4", "extra", shade=(0.84, 1.06), line=0.8)
        m.add(placed(tube([(0, tall, 0), (0.004, tall + 0.045, 0)], [0.008, 0.008], 5), **at), INK, line=0.3)
        flame = lock([(0, tall + 0.055, 0), (0.004, tall + 0.10, 0), (-0.008, tall + 0.185, 0)], [0.036, 0.044, 0.006], steps=7)
        m.add(placed(lump(flame, (0, tall + 0.11, 0), (0.06, 0.10, 0.06), 0.024, 0.8), **at), "ffb43d", shine=1.95, shade=(1.1, 0.9), line=0.5, sway=0.10)
        m.add(placed(lump(ball((0, tall + 0.082, 0.026), (0.020, 0.030, 0.022)), (0, tall + 0.082, 0.026), 0.036, 0.018), **at), "fff3b0", shine=1.95, shade=1.0, line=0, sway=0.10)


# --- Future -------------------------------------------------------------------------------------------------

@recipe("hat_dish")
def dish(m):
    shell_ = both(join(grow(dome, 0.078), ball((0, 0.20, 0), (0.50, 0.33, 0.50)), k=0.05), lambda p: 0.0 - p[:, 1], k=0.03)
    on_head(m, mesh(shell_, (-0.62, -0.05, -0.62), (0.62, 0.62, 0.62), 0.054, 0.6), "5f86c4", "hat", shade=(0.88, 1.08), shine=0.4)
    on_head(m, lathe([(0.52, -0.035), (0.575, -0.03), (0.59, 0.02), (0.575, 0.07), (0.52, 0.075)], 36, 50), "eef3fa", line=0.8, shine=0.5)
    for deg in range(0, 360, 45):
        a = np.radians(deg); d = np.array([np.sin(a), 0, np.cos(a)])
        on_head(m, facing(slab(outline("circle", 0.026, steps=9), 0.012, 0.006), d * 0.588 + [0, 0.02, 0], d), "5be0ff" if deg % 90 else "ff6b8a", shine=1.8, shade=1.0, line=0)
    # The dish listens to something up on the left.
    on_head(m, lathe([(0, 0.50), (0.12, 0.50), (0.10, 0.555), (0.045, 0.58), (0.040, 0.70), (0, 0.70)], 14, 50), "eef3fa", line=0.8, shine=0.4)
    at = dict(by=(0.0, 0.70, 0.0), turn=(38, 0, -26))
    on_head(m, placed(lathe([(0, 0.0), (0.12, 0.015), (0.26, 0.075), (0.365, 0.175), (0.378, 0.190), (0.360, 0.200), (0.25, 0.108), (0.12, 0.050), (0, 0.036)], 30, 42), **at), "eef3fa", shade=(0.84, 1.06), shine=0.3)
    on_head(m, placed(lathe([(0.180, 0.0755), (0.190, 0.0835), (0.222, 0.1015), (0.232, 0.1035)], 30, 60), **at), "5f86c4", "hat", line=0)
    on_head(m, placed(tube([(0, 0.03, 0), (0, 0.27, 0)], [0.017, 0.013], 6), **at), "8b98ab", line=0.5, shine=0.6)
    on_head(m, placed(bead((0, 0.30, 0), 0.048), **at), "ff5f6d", shine=1.7, shade=1.0, line=0.6)


@recipe("face_visor")
def visor(m):
    """A dark screen with two pixel eyes on it."""
    side = lambda p: np.degrees(np.arctan2(np.abs(p[:, 0]), p[:, 2]))
    band = lambda half_, wide: (lambda p: np.maximum(np.abs(p[:, 1] - Y) - half_ + 0.0006 * np.maximum(side(p) - 35, 0), (side(p) - wide) * 0.008))
    screen = both(grow(skull, 0.050), band(0.105, 66), lambda p: 0.02 - p[:, 2], k=0.02)
    m.add(mesh(screen, (-0.56, 1.45, 0.0), (0.56, 1.8, 0.6), 0.034, 0.62), "241b3a", line=0.5, shade=(0.85, 1.25), shine=0.95)
    for s in (-1, 1):
        rail = [reach(yaw, np.degrees(np.arctan2(Y + s * 0.108 - 1.74, 0.47)) * (1 - max(yaw - 40, 0) * 0.004 if yaw > 0 else 1 - max(-yaw - 40, 0) * 0.004), 0.050 + (0.030 * np.exp(-(yaw / 9) ** 2) if s < 0 else 0)) for yaw in range(-70, 71, 5)]
        m.add(tube(rail, [0.021, 0.021], 6), "39d5f0", "worn", line=0.45, shade=1.0, shine=0.7)
        cap = reach(s * 80, -8, 0.045)
        m.add(facing(slab(oval(0.105, 0.125, 18, power=4), 0.040, 0.020), cap, (s, 0, 0.12)), "39d5f0", "worn", line=0.7, shade=(0.8, 1.0), shine=0.6)
        m.add(facing(slab(oval(0.040, 0.040, 12), 0.048, 0.010), cap, (s, 0, 0.12)), "fff2a8", line=0, shade=1.0, shine=1.7)
        # Happy eyes made of little squares.
        for dx, dy in ((-2, -1), (-1, 0), (0, 1), (1, 0), (2, -1), (-2, 0), (2, 0), (-1, 1), (1, 1)):
            p = front(s * X + dx * 0.036, Y + dy * 0.036, 0.0545)
            m.add(facing(brick(0.0155, 0.0155, 0.005, 0.002), p, slope(skull, p[None])[0]), "39d5f0", "worn", line=0, shade=1.15, shine=1.85)
    m.add(tube([reach(yaw, -8 + 2 * np.cos(np.radians(yaw)), under_hair(yaw, 0.064)) for yaw in range(84, 277, 12)], [0.024, 0.024], 6, flat=0.6), "241b3a", line=0.4)


@recipe("neck_headphones")
def headphones(m):
    """Resting around the neck, still playing."""
    band = [(np.sin(a) * 0.385, 1.215 + 0.045 * np.cos(a), np.cos(a) * 0.345 - 0.02) for a in np.radians(np.linspace(62, 298, 25))]
    m.add(tube(band, [0.040, 0.046, 0.040], 8, flat=0.75), "3a78d6", "neck", "chest", shade=(0.9, 1.1), shine=0.5)
    m.add(tube([p + np.array([0, -0.030, 0]) for p in np.array(band)[5:20]], [0.034, 0.034], 6), "2c2440", bone="chest", line=0.5)
    for s in (-1, 1):
        c, n = np.array([s * 0.290, 1.120, 0.270]), np.array([s * 0.52, -0.10, 0.85])
        n = n / np.linalg.norm(n)
        turn = lambda piece, by=0.0: facing(piece, c + n * by, n)
        cup = placed(lathe([(0, -0.055), (0.115, -0.055), (0.140, -0.030), (0.140, 0.020), (0.118, 0.052), (0.070, 0.060), (0, 0.060)], 22, 45), turn=(90, 0, 0))
        m.add(turn(cup), "3a78d6", "neck", "chest", shade=(0.88, 1.08), shine=0.5)
        m.add(turn(mesh(ring((0, 0, -0.06), 0.095, 0.042, (0, 0, 1)), (-0.15, -0.15, -0.11), (0.15, 0.15, 0.0), 0.040, 0.7)), "2c2440", bone="chest", line=0.7)
        m.add(turn(placed(lathe([(0.062, 0.058), (0.066, 0.070), (0.090, 0.066), (0.094, 0.052)], 20, 50), turn=(90, 0, 0))), "7ff0ff", bone="chest", line=0, shine=1.85, shade=1.0)
        m.add(turn(slab(np.array([(-0.018, 0.028), (-0.018, -0.028), (0.030, 0.0)]), 0.008, 0.003), 0.064), CREAM, bone="chest", line=0, shine=1.2, shade=1.0)


@recipe("back_jetpack")
def jetpack(m):
    m.add(mesh(box((0, 0.93, -0.435), (0.115, 0.20, 0.085), 0.045), (-0.14, 0.70, -0.55), (0.14, 1.16, -0.33), 0.042, 0.6), "8b98ab", bone="chest", shade=(0.85, 1.05), shine=0.45)
    burn = lambda v: np.clip((0.62 - v[:, 1]) * 1.3, 0, 0.35)
    for s in (-1, 1):
        x, z = s * 0.185, -0.53
        m.add(placed(lathe(np.vstack([[(0, 0.64), (0.095, 0.64)], curve([(0.120, 0.67, 0), (0.138, 0.78, 0), (0.138, 1.02, 0), (0.125, 1.10, 0)], 9)[:, :2], [(0, 1.10)]]), 20, 45), (x, 0, z)), "ff6b4a", "back", "chest", shade=(0.86, 1.06), shine=0.6)
        m.add(placed(lathe(curve([(0.127, 1.095, 0), (0.110, 1.175, 0), (0.055, 1.265, 0), (0.0, 1.30, 0)], 9)[:, :2], 20, 50), (x, 0, z)), "f3f6fb", bone="chest", shade=(0.9, 1.05), shine=0.6)
        m.add(placed(lathe([(0.134, 0.80), (0.146, 0.805), (0.146, 0.855), (0.134, 0.86)], 20, 50), (x, 0, z)), "f3f6fb", bone="chest", line=0.5, shine=0.5)
        m.add(placed(lathe([(0.055, 0.655), (0.070, 0.64), (0.108, 0.555), (0.095, 0.55), (0.055, 0.62)], 18, 50), (x, 0, z)), "6b7688", bone="chest", line=0.8, shine=0.6)
        fin = slab(np.array([(0, 0.0), (0.11, -0.10), (0.11, -0.19), (0.0, -0.13)]), 0.016, 0.010)
        m.add(placed(fin if s > 0 else flipped(fin), (x + s * 0.125, 0.87, z)), "f3f6fb", bone="chest", line=0.7)
        for r, tall, color, off in ((0.078, 0.27, "ff8a2c", 0.0), (0.048, 0.185, "ffe27a", 0.004)):
            flame = lock([(x, 0.565, z), (x, 0.50, z), (x, 0.57 - tall, z)], [r * 0.85, r, 0.010], steps=7)
            m.add(mesh(flame, (x - 0.1, 0.26, z - 0.1), (x + 0.1, 0.66, z + 0.1), 0.036, 0.8) if off == 0 else mesh(move(flame, (0, 0, -0.045)), (x - 0.1, 0.32, z - 0.15), (x + 0.1, 0.66, z + 0.05), 0.032, 0.8), color, bone="chest", shine=1.9, shade=(1.0, 0.95), line=0.5 if off == 0 else 0, sway=burn)
    m.add(facing(slab(outline("star", 0.075, 5, 0.52), 0.014, 0.008, 0.006), (0, 0.99, -0.522), (0, 0, -1)), "ffd24d", bone="chest", line=0.5, shine=0.9)


@recipe("key_bolt")
def key_bolt(m):
    bolt = np.array([(0.03, 0.10), (0.20, 0.215), (0.185, 0.085), (0.43, 0.14), (0.215, -0.075), (0.235, 0.035), (0.03, -0.09)])
    f = lambda p: np.minimum(polygon(bolt, p[:, :2]), polygon(-bolt, p[:, :2]))
    piece = lambda p: np.maximum(f(p) + 0.0, np.abs(p[:, 2]) - 0.052) - 0.014
    key(m, cookie(join(piece, can((0, 0, 0), 0.115, 0.066, 0.03, (0, 0, 1)), k=0.03), 0.47, 0.028, 0.75))


# --- Frozen ---------------------------------------------------------------------------------------------------

@recipe("hat_igloo")
def igloo(m):
    around_ = lambda p: np.degrees(np.arctan2(p[:, 0], p[:, 2]))
    rows, count = 0.145, 9
    def seams(p):
        """Grooves between blocks of snow."""
        row = np.floor((p[:, 1] + 0.02) / rows)
        level = np.abs((p[:, 1] + 0.02) / rows - np.round((p[:, 1] + 0.02) / rows)) * rows
        flat = np.hypot(p[:, 0], p[:, 2])
        q = around_(p) / 360 * count + 0.5 * (row % 2)
        post = np.abs(q - np.round(q)) * 2 * np.pi * flat / count
        return -0.026 * np.exp(-(np.minimum(level, np.where(p[:, 1] < 0.50, post, 9)) / 0.017) ** 2)
    round_ = ball((0, 0.02, 0), (0.64, 0.60, 0.64))
    porch = can((0, 0.13, 0.60), 0.215, 0.13, 0.03, (0, 0, 1))
    hollow = can((0, 0.12, 0.70), 0.135, 0.17, 0.0, (0, 0, 1))
    base = lambda p: -0.03 - p[:, 1]
    house = carve(both(join(bumpy(round_, seams), porch, k=0.02), base, k=0.02), hollow, k=0.015)
    v, n, i = mesh(house, (-0.75, -0.08, -0.75), (0.75, 0.70, 0.82), 0.036, 0.55)
    deep = np.where((v[:, 2] > 0.5) & (np.abs(v[:, 0]) < 0.24), 0, seams(v) / -0.026)       # blue shade between the blocks
    on_head(m, (v, n, i), "c3dcf3", "hat", shade=np.interp(v[:, 1], [0, 0.6], [0.92, 1.06]) * (1 - 0.30 * deep), shine=0.1)
    on_head(m, placed(slab(oval(0.132, 0.132, 18), 0.006, 0.002), (0, 0.12, 0.555)), "2b3560", line=0, shade=1.0)
    # Somebody lives here.
    for s in (-1, 1):
        on_head(m, placed(slab(oval(0.026, 0.034, 12), 0.006, 0.003), (s * 0.045, 0.145, 0.567)), "fff3b8", line=0, shine=1.8, shade=1.0)
        on_head(m, placed(slab(oval(0.011, 0.016, 8), 0.006, 0.002), (s * 0.041, 0.142, 0.573)), INK, line=0, shade=1.0)
    on_head(m, placed(slab(np.array([(-0.028, 0.012), (0.0, -0.026), (0.028, 0.012)]), 0.012, 0.004), (0, 0.098, 0.572)), "ffb43d", line=0, shade=1.0)
    snow = join(ball((0, 0.61, 0), (0.20, 0.050, 0.20)), ball((0.12, 0.58, 0.10), (0.11, 0.045, 0.10)), k=0.05)
    on_head(m, mesh(snow, (-0.26, 0.5, -0.26), (0.28, 0.70, 0.26), 0.044, 0.7), "ffffff", line=0.7, shade=(0.94, 1.05))


@recipe("cape_frost")
def frost_cape(m):
    teeth = lambda u: np.abs(((u + 1) * 3.5) % 1 * 2 - 1)
    hem = lambda u: 0.13 + 0.15 * teeth(u) + 0.03 * np.sin(u * 9)
    v, t = hanging(wide_cape, hem, cols=56)
    q, n, i = cloth(v, t)
    m.add((q, n, i), "7fc4ee", "cape", cape_weights, shade=np.interp(q[:, 1], [0.12, 0.45, 1.2], [1.32, 1.02, 0.92]), sway=in_wind)
    # Icicles hang from the points.
    for k in range(7):
        u = -1 + (k + 0.5) / 3.5
        y = hem(u) + 0.03
        x, z = u * wide_cape(1.0), -0.36 + 0.10 * u * u * 0.15 + 0.022 * np.sin(u * 15)
        ice = placed(lathe([(0, -0.155), (0.018, -0.10), (0.036, -0.02), (0.030, 0.03), (0, 0.045)], 7, 30), (x, y, z))
        m.add(ice, "e8f8ff", bone=cape_weights, line=0.6, shine=0.95, shade=(1.0, 0.92), sway=in_wind)
    fluff = lock([(np.sin(a) * 0.345, 1.195 + 0.045 * np.cos(a) ** 2, np.cos(a) * 0.30 - 0.02) for a in np.radians(np.linspace(28, 332, 17))], [0.072, 0.092, 0.072], steps=26)
    fluff = bumpy(fluff, lambda p: 0.015 * np.sin(p[:, 0] * 46) * np.sin(p[:, 1] * 46) * np.sin(p[:, 2] * 46 + 1))
    m.add(mesh(fluff, (-0.48, 1.05, -0.45), (0.48, 1.38, 0.38), 0.044, 0.6), "ffffff", bone="chest", shade=(0.84, 1.03))
    # A snowflake sewn on the back.
    c = np.array([0, 0.60, -0.405])
    for turn in (0, 60, 120):
        m.add(placed(brick(0.016, 0.17, 0.009, 0.004), c, (0, 180, turn)), "ffffff", bone=cape_weights, line=0.4, shine=0.7, shade=1.0, sway=in_wind)
    for k in range(6):
        a = np.radians(60 * k)
        for lean in (-48, 48):
            tip = c + [np.sin(a) * 0.115, np.cos(a) * 0.115, 0]
            twig = placed(brick(0.012, 0.045, 0.009, 0.004), (0, 0.040, 0))
            m.add(placed(twig, tip, (0, 0, -60 * k + lean)), "ffffff", bone=cape_weights, line=0.4, shine=0.7, shade=1.0, sway=in_wind)
    c = np.array([0, 1.135, 0.375])
    m.add(facing(slab(outline("star", 0.070, 6, 0.62), 0.020, 0.014, 0.006), c, (0, -0.05, 1)), "bfeaff", bone="chest", line=0.6, shine=0.95)


@recipe("back_music_box")
def music_box(m):
    c = np.array([0, 0.845, -0.525])
    m.add(mesh(box(c, (0.255, 0.165, 0.150), 0.040), c - [0.28, 0.19, 0.17], c + [0.28, 0.19, 0.17], 0.052, 0.55), "6fb3e0", "back", "chest", shade=(0.84, 1.04), shine=0.3)
    for y in (-0.150, 0.150):
        band = both(grow(box(c, (0.255, 0.165, 0.150), 0.040), 0.013), lambda p, y=y: np.abs(p[:, 1] - c[1] - y * 0.86) - 0.020, k=0.008)
        m.add(mesh(band, c - [0.29, 0.19, 0.19], c + [0.29, 0.19, 0.19], 0.036, 0.5), GOLD, bone="chest", line=0.5, shine=0.9)
    for s, x in ((-1, -0.165), (1, 0.165)):
        m.add(facing(slab(outline("star", 0.050, 6, 0.55), 0.010, 0.005), c + [x, 0, -0.152], (0, 0, -1)), "ffffff", bone="chest", line=0.4, shine=0.6, shade=1.0)
    # A round stage with a dancer.
    top = c + [0, 0.165, 0]
    m.add(placed(lathe([(0, 0.0), (0.135, 0.0), (0.140, 0.022), (0.120, 0.034), (0, 0.034)], 24, 45), top), GOLD, bone="chest", line=0.6, shine=0.9)
    free = 0.03
    m.add(placed(tube([(0, 0.03, 0), (0, 0.115, 0)], [0.012, 0.014], 6), top), "ffd9c2", bone="chest", line=0.5, sway=free)
    v, n, i = lathe([(0.0, 0.112), (0.120, 0.100), (0.128, 0.110), (0.050, 0.145), (0, 0.148)], 28, 60)
    v = v + np.stack([0 * v[:, 0], 0.012 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 7) * np.hypot(v[:, 0], v[:, 2]) * 8, 0 * v[:, 0]], 1)
    m.add(placed((v, n, i), top), "ff9fc8", bone="chest", line=0.6, sway=free)
    m.add(placed(lathe([(0, 0.13), (0.034, 0.135), (0.030, 0.175), (0.038, 0.205), (0, 0.222)], 12, 50), top), "ff9fc8", bone="chest", line=0.6, shade=1.05, sway=free)
    for s in (-1, 1):
        m.add(placed(tube([(s * 0.034, 0.200, 0), (s * 0.072, 0.250, 0.0), (s * 0.018, 0.325, 0)], [0.011, 0.009], 5, 8), top), "ffd9c2", bone="chest", line=0.45, sway=free)
    m.add(placed(bead((0, 0.255, 0), 0.040), top), "ffd9c2", bone="chest", line=0.6, sway=free)
    m.add(placed(lump(join(ball((0, 0.268, -0.008), (0.043, 0.036, 0.040)), ball((0, 0.308, -0.012), 0.021)), (0, 0.285, 0), 0.06, 0.022), top), "7a4a30", bone="chest", line=0.5, sway=free)
    # The crank on its side.
    hub = c + [0.255, -0.02, 0]
    m.add(tube([hub, hub + [0.055, 0, 0], hub + [0.060, 0.085, 0.0], hub + [0.10, 0.088, 0]], [0.017, 0.017], 7), GOLD, bone="chest", line=0.5, shine=0.9)
    m.add(bead(hub + [0.115, 0.088, 0], 0.035), RED, bone="chest", line=0.6, shine=0.6)


@recipe("horns_earmuffs")
def earmuffs(m):
    for s in (-1, 1):
        c = np.array([s * 0.555, 1.535, 0.0])
        fluff = bumpy(ball(c, (0.120, 0.185, 0.185)), lambda p: 0.016 * np.sin(p[:, 0] * 44) * np.sin(p[:, 1] * 44) * np.sin(p[:, 2] * 44 + 1))
        m.add(lump(fluff, c, (0.16, 0.22, 0.22), 0.034, 0.6), "ff8fb4", "extra", shade=(0.84, 1.08))
        m.add(facing(slab(outline("circle", 0.082, steps=16), 0.024, 0.014, 0.010), c + [s * 0.112, 0, 0], (s, 0, 0)), "ffffff", line=0.5, shine=0.5)
        m.add(facing(slab(outline("star", 0.052, 6, 0.5), 0.010, 0.004), c + [s * 0.140, 0, 0], (s, 0, 0)), "7fc4ee", line=0, shine=0.6, shade=1.0)


@recipe("horns_earmuffs_band")
def earmuffs_band(m):
    """Stays away under a hat."""
    arc = [(np.sin(a) * 0.575, 1.56 + np.cos(a) * 0.80, 0.0) for a in np.radians(np.linspace(-82, 82, 27))]
    m.add(tube(arc, [0.030, 0.036, 0.030], 8, flat=1.0), "ffffff", shade=(0.88, 1.04), line=0.8, shine=0.4)


@recipe("key_snowflake")
def key_snowflake(m):
    arms = []
    for k in range(6):
        a = np.radians(60 * k)
        d, side = np.array([np.sin(a), np.cos(a), 0]), np.array([np.cos(a), -np.sin(a), 0])
        arms.append(pill(d * 0.05, d * 0.375, 0.040, 0.034))
        for s in (-1, 1):
            arms.append(pill(d * 0.215, d * 0.300 + side * s * 0.092, 0.031, 0.026))
    key(m, cookie(join(*arms, can((0, 0, 0), 0.115, 0.055, 0.03, (0, 0, 1)), k=0.018), 0.44, 0.031, 0.7))


# --- Desert -----------------------------------------------------------------------------------------------------

SAND = "f0cd84"


def tower(m, c, r, low, high, teeth, slot="hat", tone=1.0):
    """A round sand tower with battlements."""
    on_head(m, placed(lathe([(0, low), (r * 1.06, low), (r * 1.02, low + 0.04), (r * 0.95, high - 0.05), (r * 1.07, high - 0.035), (r * 1.07, high), (r * 0.84, high), (r * 0.84, high - 0.03), (0, high - 0.03)], max(14, teeth * 3), 42), (c[0], 0, c[1])), SAND, slot, shade=(0.86 * tone, 1.05 * tone))
    for k in range(teeth):
        a = 2 * np.pi * (k + 0.5) / teeth
        d = np.array([np.sin(a), 0, np.cos(a)])
        on_head(m, facing(brick(np.pi * r * 0.52 / teeth * 1.15, 0.036, r * 0.115, 0.012), d * r * 0.955 + [c[0], high + 0.028, c[1]], d), SAND, slot, line=0.8, shade=1.07 * tone)


@recipe("hat_sandcastle")
def sandcastle(m):
    # The shape a bucket leaves, with the marks of its rim.
    tower(m, (0, 0), 0.545, -0.03, 0.34, 11)
    tower(m, (0, 0), 0.315, 0.28, 0.64, 7, tone=1.03)
    for s in (-1, 1):
        tower(m, (s * 0.46, 0.13), 0.135, 0.0, 0.50, 5, tone=0.97)
    p = np.array([0, 0.11, 0.555])
    arch = np.array([(-0.085, -0.13), (0.085, -0.13), (0.085, 0.03), (0.06, 0.085), (0.0, 0.11), (-0.06, 0.085), (-0.085, 0.03)])
    on_head(m, placed(slab(arch, 0.012, 0.006), p), "7a4a30", line=0.6, shade=(0.8, 1.0))
    for x in (-0.13, 0.13):
        on_head(m, facing(slab(np.array([(-0.022, -0.045), (0.022, -0.045), (0.022, 0.030), (0, 0.055), (-0.022, 0.030)]), 0.010, 0.004), (x, 0.47, np.sqrt(0.305 ** 2 - x * x)), (x * 3, 0, 1)), "7a4a30", line=0.4, shade=1.0)
    # Shells pressed into the wall, and a flag made of paper.
    for deg, color in ((40, "ff9f8a"), (-40, "fff3e0"), (118, "fff3e0"), (180, "ff9f8a"), (-118, "8fd8e8")):
        a = np.radians(deg); d = np.array([np.sin(a), 0, np.cos(a)])
        fan = np.array([(np.sin(b) * 0.062, np.cos(b) * 0.062 * (1 + 0.10 * np.cos(b * 8))) for b in np.radians(np.linspace(105, -105, 13))] + [(0, -0.045)])
        on_head(m, facing(slab(fan, 0.016, 0.010, 0.008), d * 0.548 + [0, 0.17, 0], d), color, line=0.5, shade=(0.85, 1.05))
    on_head(m, tube([(0, 0.58, 0), (0, 1.00, 0)], [0.014, 0.014], 6), "a5623c", line=0.5)
    v, t = [], []
    for k in range(9):
        q = k / 8
        for y in (-1, 1):
            v.append((0.012 + 0.25 * q, 0.895 + y * 0.085 * (1 - q), 0.025 * np.sin(q * 6)))
    for k in range(8):
        t += [(2 * k, 2 * k + 2, 2 * k + 1), (2 * k + 1, 2 * k + 2, 2 * k + 3)]
    on_head(m, cloth(np.array(v), np.array(t)), RED, line=0.7, shade=1.0, sway=lambda q: np.clip(q[:, 0], 0, 0.3) * 0.5)


@recipe("face_snorkel")
def snorkel(m):
    """A diving mask; the glass is tinted by the shader."""
    rim = np.array([front(x, Y + 0.004 + y, 0.040) for x, y in oval(0.345, 0.150, 40, power=4.2)])
    m.add(tube(np.vstack([rim, rim[:2]]), [0.034, 0.034], 8, up=(0, 0, 1)), "ff7a3c", "worn", line=0.7, shade=(0.88, 1.06), shine=0.45)
    nose = both(ball((0, 1.535, 0.470), (0.086, 0.108, 0.082)), lambda p: 0.40 - p[:, 2])
    m.add(mesh(nose, (-0.18, 1.40, 0.35), (0.18, 1.66, 0.60), 0.026, 1.0), "ff7a3c", "worn", line=0.6, shade=(0.82, 1.0), shine=0.2)
    for x in (-0.24, 0.10):
        m.add(tube([front(x, Y + 0.035, 0.052), front(x + 0.05, Y + 0.095, 0.052)], [0.009, 0.009], 5), "ffffff", line=0, shine=1.3, shade=1.0)
    m.add(tube([reach(yaw, -6 + 3 * np.cos(np.radians(yaw)), 0.012) for yaw in range(46, 315, 12)], [0.028, 0.028], 6, flat=0.55), "3b3350", line=0.45)


@recipe("face_snorkel_tube")
def snorkel_tube(m):
    """Stays away under a wide brim."""
    path = [(-0.10, 1.325, 0.505), (-0.24, 1.300, 0.475), (-0.42, 1.345, 0.34), (-0.565, 1.47, 0.14), (-0.590, 1.70, 0.08), (-0.590, 2.02, 0.04), (-0.575, 2.24, 0.0)]
    m.add(tube(path, [0.040, 0.044, 0.044], 9, 30), "ff7a3c", "worn", shade=(0.85, 1.05), shine=0.45)
    m.add(placed(lathe([(0.046, -0.055), (0.062, -0.05), (0.062, 0.05), (0.046, 0.055), (0.034, 0.045), (0.034, 0.0), (0, 0.0)], 14, 45), (-0.573, 2.255, -0.002), (4, 0, -3)), "fff3e0", line=0.7, shine=0.4)
    m.add(facing(slab(oval(0.062, 0.036, 14), 0.016, 0.010), (-0.075, 1.330, 0.512), (-0.15, -0.05, 1)), "3b3350", line=0.6)


@recipe("neck_float")
def duck_float(m):
    """A swimming ring that ran out of pool."""
    tilt = euler((7, 0, 0))
    ring_ = lambda p: ring((0, 0, 0), 0.430, 0.128)((p - [0, 1.165, 0.0]) @ tilt * [1, 1, 1.04])
    v, n, i = mesh(ring_, (-0.62, 0.95, -0.62), (0.62, 1.38, 0.62), 0.058, 0.7)
    a = np.degrees(np.arctan2(v[:, 0], v[:, 2]))
    m.add((v, n, i), "ffd23f", "neck", "chest", shade=np.interp(v[:, 1], [1.0, 1.3], [0.84, 1.05]) * np.where(np.abs((a + 15) % 60 - 30) < 11, 1.16, 1.0), shine=0.55)
    # The duck looks where you look, but a little to the side so your smile stays free.
    way = np.radians(47)
    d = np.array([np.sin(way), 0, np.cos(way)])
    c = d * 0.545 + [0, 1.340, 0]
    neck = lock([d * 0.50 + [0, 1.18, 0], d * 0.555 + [0, 1.27, 0], c], [0.090, 0.075, 0.080], steps=8)
    m.add(lump(join(ball(c, (0.120, 0.112, 0.120)), neck, k=0.03), c - [0, 0.09, 0], (0.18, 0.26, 0.18), 0.040, 0.75), "ffd23f", "neck", "chest", shade=(0.86, 1.08), shine=0.55)
    side = np.array([d[2], 0, -d[0]])
    beak = lump(join(ball(c + d * 0.130 + [0, -0.018, 0], (0.056, 0.020, 0.056)), ball(c + d * 0.120 + [0, -0.036, 0], (0.044, 0.016, 0.044)), k=0.008), c + d * 0.13, 0.085, 0.024, 0.8)
    m.add(beak, "ff8a2c", bone="chest", line=0.6, shine=0.4)
    for s in (-1, 1):
        e = c + d * 0.078 + side * s * 0.076 + [0, 0.028, 0]
        m.add(facing(slab(oval(0.019, 0.025, 10), 0.010, 0.004, 0.004), e, d + side * s * 0.9), INK, bone="chest", line=0, shade=1.0)
        m.add(facing(slab(oval(0.007, 0.008, 6), 0.0145, 0.002), e + [0, 0.008, 0] , d + side * s * 0.9), "ffffff", bone="chest", line=0, shine=1.3, shade=1.0)
    curl = lock([c + [0, 0.10, 0], c + [0, 0.155, 0] - d * 0.02, c + [0, 0.165, 0] - d * 0.065], [0.030, 0.024, 0.008], steps=6)
    m.add(lump(curl, c + [0, 0.13, 0], 0.11, 0.024, 0.8), "ffd23f", "neck", "chest", line=0.6)


@recipe("back_spade")
def spade(m):
    """A spade and a rake, crossed for the great dig."""
    def tool(s, z, pieces):
        """pieces are made upright, with the head on top."""
        for piece, look in pieces:
            m.add(placed(piece, (0, 0.98, z), (0, 180, s * 38)), bone="chest", **look)
    stick = tube([(0, -0.52, 0), (0, 0.46, 0)], [0.028, 0.028], 8)
    grip = tube([(-0.075, -0.53, 0), (0.075, -0.53, 0)], [0.027, 0.027], 8)
    wood = dict(color="c9854a", shade=(0.85, 1.05), line=0.7)
    blade = np.array([(-0.125, 0.40), (-0.140, 0.62), (-0.115, 0.72), (0.0, 0.80), (0.115, 0.72), (0.140, 0.62), (0.125, 0.40), (0.05, 0.365), (-0.05, 0.365)])[::-1]
    v, n, i = slab(blade - [0, 0.58], 0.018, 0.012, 0.0)
    v = v + np.stack([0 * v[:, 0], 0 * v[:, 0] + 0.58, -v[:, 0] ** 2 * 1.6], 1)
    tool(1, -0.455, [(stick, wood), (grip, dict(color="4aa8e8", line=0.7, shine=0.4)), (soften(v, i, 50), dict(color="ff5f4a", slot="back", shade=(0.88, 1.08), shine=0.55)), (placed(brick(0.014, 0.12, 0.016, 0.006), (0, 0.53, 0.012)), dict(color="ff5f4a", slot="back", shade=0.80, line=0.3))])
    head = [(placed(brick(0.170, 0.030, 0.026, 0.012), (0, 0.475, 0)), dict(color="ff5f4a", slot="back", shine=0.55, line=0.8))]
    for x in np.linspace(-0.145, 0.145, 5):
        head.append((tube([(x, 0.48, 0), (x, 0.60, 0.0), (x, 0.655, 0.045)], [0.021, 0.021, 0.014], 6, 6), dict(color="ff5f4a", slot="back", shine=0.55, line=0.6)))
    tool(-1, -0.525, [(stick, wood), (grip, dict(color="4aa8e8", line=0.7, shine=0.4)), *head])


@recipe("horns_cactus")
def cactus(m):
    for s, size in ((1, 1.0), (-1, 0.80)):
        at = dict(by=(s * 0.225, 2.055, -0.02), turn=(0, 0, -s * 14), scale=size)
        arm = lock([(0.03, 0.17, 0), (0.135, 0.185, 0), (0.150, 0.225, 0), (0.150, 0.315, 0)], [0.044, 0.046, 0.046, 0.042], steps=9)
        f = join(pill((0, 0.0, 0), (0, 0.36, 0), 0.088, 0.078), arm, k=0.02)
        ribs = lambda p: 0.007 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 8) * (np.hypot(p[:, 0], p[:, 2]) < 0.115)
        piece = mesh(bumpy(f, ribs), (-0.12, -0.1, -0.12), (0.22, 0.46, 0.12), 0.030, 0.62)
        piece = piece if s > 0 else flipped(piece)
        m.add(placed(piece, **at), "5fae52", "extra", shade=(0.78, 1.08), line=0.85)
        for deg, y in ((0, 0.10), (0, 0.24), (45, 0.17), (-45, 0.16), (-45, 0.30), (45, 0.31), (90, 0.36), (180, 0.12), (180, 0.27), (225, 0.20), (135, 0.33), (-90, 0.10), (-90, 0.25)):
            a = np.radians(deg); d = np.array([np.sin(a) * s, 0, np.cos(a)])
            root = d * 0.082 + [0, y, 0]
            m.add(placed(tube([root, root + d * 0.036 + [0, 0.012, 0]], [0.0075, 0.003], 4), **at), CREAM, line=0, shade=1.0)
    top = np.array([0.225 + np.sin(np.radians(14)) * 0.44, 2.055 + 0.44 * np.cos(np.radians(14)), -0.02])
    for k in range(6):
        petal = lump(ball((0.056, 0, 0), (0.052, 0.016, 0.032)), (0.056, 0, 0), (0.06, 0.03, 0.045), 0.024, 0.9)
        m.add(placed(placed(petal, turn=(0, 0, 28)), top, (0, 60 * k, -14)), "ff7fb0", line=0.45, shade=(0.88, 1.1))
    m.add(bead(top + [0.004, 0.022, 0], 0.028), "ffd24d", line=0.4)


# --- Table ------------------------------------------------------------------------------------------------------

IVORY, NAVY, PLUM = "fff2d8", "3f5f94", "8a4a86"
PIPS = {1: [(0, 0)], 2: [(-1, 1), (1, -1)], 3: [(-1, 1), (0, 0), (1, -1)], 4: [(-1, -1), (-1, 1), (1, -1), (1, 1)],
        5: [(-1, -1), (-1, 1), (0, 0), (1, -1), (1, 1)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}


@recipe("hat_die")
def die_hat(m):
    """A lucky die, worn a little askew. The six is on top, of course."""
    half, at = 0.47, dict(by=(0.0, 0.36, -0.01), turn=(-5, 14, 7))
    cube = box((0, 0, 0), (half, half * 0.9, half), 0.10)
    on_head(m, placed(mesh(cube, (-0.54, -0.54, -0.54), (0.54, 0.54, 0.54), 0.062, 0.5), **at), IVORY, "hat", shade=(0.86, 1.06), shine=0.35)
    for number, n in ((5, (0, 0, 1)), (6, (0, 1, 0.0001)), (2, (0, 0, -1)), (3, (1, 0, 0)), (4, (-1, 0, 0))):
        n = np.array(n, float)
        reach_ = half * (0.9 if n[1] > 0.5 else 1.0)
        turn = facing(slab(outline("circle", 0.088, steps=16), 0.012, 0.006, 0.004), (0, 0, 0), n)
        x = np.cross((0, 1, 0), n); x = x / np.linalg.norm(x); y = np.cross(n, x)
        for a, b in PIPS[number]:
            on_head(m, placed(placed(turn, n * reach_ + x * a * 0.23 + y * b * 0.22), **at), INK, line=0, shade=1.0, shine=0.4)


@recipe("neck_cards")
def card_ruff(m):
    """A whole hand of cards for a collar. Nobody will know which ones are missing."""
    count = 13
    for k in range(count):
        a = 2 * np.pi * (k + 0.5) / count
        d = np.array([np.sin(a), 0, np.cos(a)])
        low = 1.0 - 0.34 * max(np.cos(a), 0) ** 3        # lower in front, so the chin stays free
        n = d * 0.62 * low + [0, 0.80, 0]
        c = d * np.array([0.440, 0, 0.415]) + [0, 1.185 - 0.028 * max(np.cos(a), 0) + 0.010 * (k % 2), 0]
        turn = lambda piece, by=0.0: facing(piece, c + n * by, n)
        m.add(turn(brick(0.100, 0.150, 0.011, 0.007)), IVORY, "neck", "chest", line=0.7, shade=(0.92, 1.05))
        m.add(turn(slab(outline("star", 0.050, 5, 0.5) if k % 2 else outline("circle", 0.040, steps=14), 0.005, 0.002), 0.012), PLUM if k % 2 else NAVY, bone="chest", line=0, shade=1.0)
    m.add(tube([(np.sin(a) * 0.335, 1.185, np.cos(a) * 0.315 - 0.01) for a in np.linspace(0, 2 * np.pi, 27)], [0.044, 0.044], 7), PLUM, bone="chest", line=0.5, shade=(0.88, 1.05))


@recipe("back_hourglass")
def hourglass(m):
    """There is always a little time left in it."""
    c = np.array([0, 0.86, -0.50])
    add = lambda piece, *look, **more: m.add(placed(piece, c, (0, 0, -8)), *look, bone="chest", **more)
    for y in (-0.275, 0.275):
        add(placed(lathe([(0, -0.035), (0.190, -0.035), (0.205, -0.015), (0.205, 0.015), (0.190, 0.035), (0, 0.035)], 24, 45), (0, y, 0)), "c98a56", "back", shade=(0.86, 1.05), shine=0.35)
    for k in range(3):
        a = np.radians(60 + 120 * k)
        x, z = np.sin(a) * 0.165, np.cos(a) * 0.165
        add(tube([(x, -0.26, z), (x, 0.26, z)], [0.018, 0.018], 7), GOLD, line=0.6, shine=0.8)
    add(lathe([(0, -0.245), (0.115, -0.240), (0.138, -0.170), (0.125, -0.090), (0.030, -0.012), (0.030, 0.012), (0.125, 0.090), (0.138, 0.170), (0.115, 0.240), (0, 0.245)], 22, 60), "cdeaf2", shade=(0.94, 1.06), shine=0.7, line=0.7)
    # The sand is a little wider than the glass: the glass is only paint.
    add(lathe([(0.118, -0.240), (0.141, -0.185), (0.1405, -0.150), (0.130, -0.140), (0, -0.140)], 22, 60), "e58fc4", line=0, shade=1.0)
    add(lathe([(0.033, 0.010), (0.100, 0.066), (0.1285, 0.092), (0.139, 0.125), (0, 0.125)], 22, 60), "e58fc4", line=0, shade=1.0)
    add(tube([(0, -0.02, 0), (0, 0.02, 0)], [0.036, 0.036], 10), GOLD, line=0.5, shine=0.8)


@recipe("horns_pencil")
def pencil(m):
    """Behind the ear, for keeping score."""
    at = dict(by=(-0.585, 1.665, -0.02), turn=(77, 0, 9))
    add = lambda piece, *look, **more: m.add(placed(piece, **at), *look, **more)
    add(lathe([(0, -0.30), (0.040, -0.30), (0.046, 0.26), (0.017, 0.355), (0, 0.355)], 6, 20), "ffc53d", "extra", shade=(0.86, 1.08), shine=0.35)
    add(lathe([(0.047, 0.258), (0.019, 0.350), (0, 0.352)], 6, 20), "f0d0a0", line=0, shade=1.0)
    add(lathe([(0.020, 0.342), (0.0, 0.400)], 6, 60), INK, line=0.4, shade=1.0)
    add(lathe([(0.042, -0.355), (0.050, -0.35), (0.050, -0.285), (0.042, -0.28)], 14, 50), "b9c4dc", line=0.5, shine=0.9)
    add(lathe([(0, -0.425), (0.036, -0.42), (0.043, -0.395), (0.043, -0.35), (0, -0.35)], 14, 50), "f28fb0", line=0.7, shade=(0.9, 1.06))


@recipe("key_pawn")
def key_pawn(m):
    """Two pawns, foot to foot."""
    side = [(0.0, 0.03), (0.150, 0.05), (0.155, 0.095), (0.110, 0.130), (0.062, 0.215), (0.056, 0.245), (0.100, 0.262), (0.096, 0.292), (0.0, 0.30)]
    body = np.array(side + [(-x, y) for x, y in side[-2:0:-1]])
    half = lambda s: (lambda p: np.maximum(polygon(body[:: 1 if s > 0 else -1] * [1, s], p[:, :2]), np.abs(p[:, 2]) - 0.050) - 0.012)
    heads = [can((0, s * 0.365, 0), 0.088, 0.060, 0.03, (0, 0, 1)) for s in (-1, 1)]
    f = join(half(1), half(-1), *heads, can((0, 0, 0), 0.115, 0.066, 0.03, (0, 0, 1)), k=0.016)
    key(m, placed(cookie(f, 0.48, 0.029, 0.8), turn=(0, 0, 90)))


# --- Library ----------------------------------------------------------------------------------------------------

TEAL, PAPER, WINE = "2b8a8f", "fbeccb", "b23a55"


@recipe("hat_book")
def book_hat(m):
    """Somebody only wanted to keep the page, so it lies there open, like a roof."""
    ridge, eave = np.array([0.0, 0.600]), np.array([0.660, 0.150])
    along = (eave - ridge) / np.linalg.norm(eave - ridge)
    out = np.array([-along[1], along[0]])
    deep, slope_ = 0.475, np.degrees(np.arctan2(along[1], along[0]))
    # The pages follow the covers; seen from the front they are a gable full of fine lines.
    gable = np.array([(0.0, 0.525), (0.615, 0.125), (0.555, -0.035), (-0.555, -0.035), (-0.615, 0.125)])[::-1]
    pages = lambda p: np.maximum(polygon(gable, p[:, :2]), np.abs(p[:, 2]) - deep) - 0.012
    v, n, i = mesh(carve(pages, grow(dome, 0.012)), (-0.66, -0.06, -0.52), (0.66, 0.58, 0.52), 0.050, 0.42)
    on_head(m, (v, n, i), PAPER, shade=np.interp(v[:, 1], [0, 0.5], [0.90, 1.04]))
    for z in (-1, 1):
        for s in (-1, 1):
            for k in range(1, 5):            # where the sheets lie on each other
                a = ridge + [0, -0.075 - k * 0.096]
                b = a + along * min((0.60 - 0.004 * k) / along[0], (a[1] + 0.022) / -along[1])
                if b[0] - a[0] > 0.08:
                    on_head(m, tube([(s * (a[0] + 0.022), a[1] - 0.012, z * (deep + 0.010)), (s * b[0], b[1], z * (deep + 0.010))], [0.0065, 0.0065], 4), "d9bd8c", line=0, shade=1.0)
    for s in (-1, 1):
        middle = (ridge + eave) / 2 + out * 0.012
        board = placed(brick(np.linalg.norm(eave - ridge) / 2 + 0.018, 0.028, deep + 0.055, 0.016), (0, 0, 0), (0, 0, 0))
        put = lambda piece: placed(piece, (s * middle[0], middle[1], 0), (0, 0, s * slope_))
        on_head(m, put(board), TEAL, "hat", shade=(0.84, 1.06), shine=0.25)
        flat_ = lambda piece, x, z, turn=0.0: put(placed(placed(piece, turn=(0, 0, turn)), (s * x, 0.029, z), (-90, 0, 0)))
        half_ = np.linalg.norm(eave - ridge) / 2 + 0.018
        for z in (-1, 1):                    # brass corners
            corner = np.array([(0, 0), (-0.13, 0), (0, 0.13)]) * [s, z]
            corner = corner if s * z > 0 else corner[::-1]
            on_head(m, flat_(placed(slab(corner - corner.mean(0), 0.010, 0.005), (corner.mean(0)[0], corner.mean(0)[1], 0)), half_ - 0.004, z * (deep + 0.050)), GOLD, line=0.45, shine=0.9, shade=1.0)
        on_head(m, flat_(slab(outline("star", 0.125, 5, 0.5), 0.010, 0.005), 0.0, 0.0, -90 * s), GOLD, line=0.45, shine=0.9, shade=1.0)
        for z in (-1, 1):
            on_head(m, flat_(brick(0.225, 0.011, 0.007, 0.003), 0.0, z * 0.36), GOLD, line=0, shine=0.8, shade=1.0)
    on_head(m, placed(lathe([(0, -deep - 0.055), (0.066, -deep - 0.055), (0.074, -deep - 0.045), (0.074, deep + 0.045), (0.066, deep + 0.055), (0, deep + 0.055)], 16, 45), (0, ridge[1] - 0.004, 0), (90, 0, 0)), TEAL, "hat", shade=(0.9, 1.12), shine=0.25)
    for z in (-0.30, 0.0, 0.30):
        on_head(m, placed(lathe([(0.070, -0.026), (0.084, -0.020), (0.084, 0.020), (0.070, 0.026)], 16, 45), (0, ridge[1] - 0.004, z), (90, 0, 0)), GOLD, line=0.45, shine=0.9)
    # The ribbon still marks the place, at the back.
    v, t = [], []
    for k in range(11):
        q = k / 10
        for side in (-1, 1):
            v.append((0.16 + side * 0.042 + 0.030 * np.sin(q * 5), 0.36 - 0.62 * q, -deep - 0.030 - 0.050 * np.sin(q * 3.1)))
    for k in range(10):
        t += [(2 * k, 2 * k + 1, 2 * k + 2), (2 * k + 1, 2 * k + 3, 2 * k + 2)]
    on_head(m, cloth(np.array(v), np.array(t)), WINE, line=0.6, shade=(0.9, 1.1), sway=lambda q: np.clip(2.1 - q[:, 1], 0, 0.5) * 0.8)


def on_cape(u, t, hem=0.16, off=0.0):
    """A spot on a cape cut like hanging(): u across, t down; off away from the back."""
    def spot(u, t):
        y = 1.225 + (hem - 1.225) * t
        z = np.interp(1.225 - y, [0, 0.16, 0.45, 1.1], (-0.13, -0.33, -0.37, -0.36)) + 0.10 * u * u * np.clip(1.15 - t, 0, 1) + 0.022 * np.sin(u * 15) * t
        return np.array([u * wide_cape(t), y, z])
    p = spot(u, t)
    n = np.cross(spot(u, t + 0.02) - spot(u, t - 0.02), spot(u + 0.02, t) - spot(u - 0.02, t))
    n = n / np.linalg.norm(n)
    return p + (n if n[2] < 0 else -n) * off


@recipe("cape_pages")
def page_cape(m):
    """Loose pages, laid like tiles on a roof. All from different stories."""
    v, t = hanging(lambda s: wide_cape(s) * 0.96, lambda u: 0 * u + 0.24, cols=30, rows=10)
    q, n, i = cloth(v, t)
    m.add((q, n, i), "8a5a4a", bone=cape_weights, shade=np.interp(q[:, 1], [0.1, 1.2], [0.8, 1.0]), sway=in_wind)
    dice = np.random.default_rng(7)
    rows = 5
    for r in range(rows - 1, -1, -1):
        count = 4 + r % 2
        for k in range(count):
            u0, u1 = -1.04 + 2.08 * k / count - 0.03, -1.04 + 2.08 * (k + 1) / count + 0.03
            t0 = 0.035 + r * 0.178
            t1 = t0 + 0.245 + dice.uniform(-0.012, 0.028)
            lean, tone = dice.uniform(-0.055, 0.055), dice.uniform(0.93, 1.06)
            color = {2: "f6cfc4", 8: "cfe3ea", 15: "f3dfa0", 23: "f6cfc4"}.get(r * 5 + k, PAPER)
            def at(a, b, off):
                """a, b: 0..1 across and down this page. The lower edge stands off a little."""
                u = np.clip(u0 + (u1 - u0) * a, -1.06, 1.06)
                return on_cape(u, t0 + (t1 - t0) * b + lean * (a - 0.5), 0.16, 0.016 + 0.030 * b ** 2 + off + 0.004 * (k % 2))
            v, tri = [], []
            cut = dice.random() < 0.35 and r > 0               # a dog-eared corner
            for b in np.linspace(0, 1, 3):
                for a in np.linspace(0, 1, 4):
                    v.append(at(min(a, 0.80) if cut and b == 1 and a == 1 else a, b, 0.0))
            for y in range(2):
                for x in range(3):
                    c = y * 4 + x
                    tri += [(c, c + 1, c + 4), (c + 1, c + 5, c + 4)]
            m.add(cloth(np.array(v), np.array(tri)), color, "cape" if color == PAPER else "fixed", cape_weights, line=0.6, shade=(0.90 * tone, 1.03 * tone), sway=in_wind)
            if dice.random() < 0.25:
                continue                                       # nobody wrote anything here yet
            v, tri = [], []
            for line_ in range(3):                             # writing, too small to read
                low, wide_ = 0.50 + line_ * 0.145, [0.84, 0.84, 0.58][line_]
                steps = np.linspace(0.16, wide_, 4)
                for a in steps:
                    v += [at(a, low, 0.0135), at(a, low + 0.050, 0.0135)]
                for x in range(3):
                    c = line_ * 8 + x * 2
                    tri += [(c, c + 2, c + 1), (c + 1, c + 2, c + 3)]
            m.add(soften(np.array(v), np.array(tri), 180), "b8977c", bone=cape_weights, line=0, shade=1.0, sway=in_wind)
    # Bound at the top, like any good book.
    band = [(np.sin(a) * 0.330, 1.205 + 0.045 * np.cos(a) ** 2, np.cos(a) * 0.290 - 0.02) for a in np.radians(np.linspace(26, 334, 27))]
    m.add(tube(band, [0.040, 0.056, 0.040], 9), WINE, bone="chest", shade=(0.86, 1.08), shine=0.2)
    for a in np.radians((74, 118, 162, 198, 242, 286)):
        c = np.array([np.sin(a) * 0.330, 1.205 + 0.045 * np.cos(a) ** 2, np.cos(a) * 0.290 - 0.02])
        d = np.array([np.cos(a) * 0.330, 0, -np.sin(a) * 0.290]); d = d / np.linalg.norm(d)
        m.add(tube([c - d * 0.017, c + d * 0.017], [0.063, 0.063], 10), GOLD, bone="chest", line=0.4, shine=0.9)
    c = np.array([0, 1.135, 0.375])
    m.add(facing(slab(outline("circle", 0.060, steps=16), 0.018, 0.012, 0.008), c, (0, -0.05, 1)), GOLD, bone="chest", line=0.6, shine=0.95)
    m.add(tube([(-0.13, 1.225, 0.27), (0, 1.140, 0.355), (0.13, 1.225, 0.27)], [0.020, 0.020], 6, 9), WINE, bone="chest", line=0.5)


@recipe("face_reading")
def reading_glasses(m):
    """Half glasses for small print, on a string of beads so they are never lost. They are always lost."""
    low = Y - 0.040
    lens = [(-0.128, 0.034), (-0.112, 0.046), (0.112, 0.046), (0.128, 0.034)] + [(np.cos(a) * 0.130, np.sin(a) * 0.098 + 0.020) for a in np.radians(np.linspace(-8, -172, 13))]
    for s in (-1, 1):
        rim = np.array([front(s * X + x, low + y, 0.052) for x, y in lens])
        m.add(tube(np.vstack([rim, rim[:2]]), [0.0185, 0.0185], 6, up=(0, 0, 1)), WINE, "worn", line=0.45, shine=0.6, shade=(0.92, 1.1))
        m.add(tube([front(s * X - 0.060, low - 0.030, 0.056), front(s * X - 0.020, low + 0.020, 0.056)], [0.008, 0.008], 5), "ffffff", line=0, shine=1.2, shade=1.0)
        hinge = front(s * (X + 0.124), low + 0.040, 0.052)
        m.add(tube([hinge, (s * 0.440, low + 0.055, 0.27), (s * 0.488, Y - 0.005, 0.06), (s * 0.485, Y - 0.05, -0.03)], [0.016, 0.016], 6, 9), WINE, "worn", line=0.4)
        chain = curve([(s * 0.462, low + 0.030, 0.21), (s * 0.505, 1.455, 0.235), (s * 0.500, 1.330, 0.180), (s * 0.440, 1.265, 0.055), (s * 0.375, 1.270, -0.11)], 15)
        for k, p in enumerate(chain):
            big = k % 4 == 2
            m.add(lump(ball(p, 0.027 if big else 0.0165), p, 0.030 if big else 0.02, 0.018 if big else 0.014, 0.9), "4fc0b8" if big else GOLD, line=0.4, shine=0.8)
    m.add(tube([front(-0.066, low + 0.030, 0.050), front(0, low + 0.040, 0.030) + [0, 0, 0.016], front(0.066, low + 0.030, 0.050)], [0.017, 0.017], 6, 8), WINE, "worn", line=0.45, shine=0.6)


@recipe("horns_lamp")
def lamp(m):
    """For reading under the blanket."""
    foot, big = np.array([0.13, 2.130, -0.06]), 1.25
    spot = lambda x, y, z: foot + np.array([x, y, z]) * big
    m.add(placed(lathe([(0, -0.02), (0.112, -0.02), (0.118, 0.018), (0.098, 0.046), (0.040, 0.058), (0.034, 0.090), (0, 0.090)], 20, 45), foot, (-6, 0, -16), 1.1), "2f9a72", "extra", shade=(0.84, 1.08), shine=0.5)
    neck = [spot(0.025, 0.07, 0), spot(0.10, 0.20, -0.055), spot(0.10, 0.38, -0.045), spot(0.02, 0.485, 0.09), spot(-0.045, 0.465, 0.215)]
    m.add(tube(neck, [0.021, 0.021], 8, 22), GOLD, line=0.6, shine=0.9)
    for p in curve(neck, 22)[2:19:2]:
        m.add(bead(p, 0.0295, 0.020), GOLD, line=0.4, shine=0.9)
    head_ = dict(by=spot(-0.052, 0.462, 0.235), turn=(-38, -8, 0), scale=big)
    m.add(placed(lathe([(0.150, -0.110), (0.164, -0.112), (0.168, -0.092), (0.140, -0.010), (0.085, 0.052), (0.046, 0.068), (0.044, 0.098), (0, 0.104)], 24, 48), **head_), "2f9a72", "extra", shade=(0.84, 1.10), shine=0.6)
    m.add(placed(lathe([(0, -0.082), (0.152, -0.098), (0.152, -0.110), (0, -0.090)][::-1], 24, 60), **head_), "ffe9a8", line=0, shine=1.75, shade=1.0)
    m.add(placed(lump(ball((0, -0.098, 0), (0.062, 0.058, 0.062)), (0, -0.098, 0), 0.07, 0.026, 0.9), **head_), "fff6d0", line=0, shine=1.95, shade=1.0)
    # The little chain that switches it.
    top = spot(0.060, 0.385, 0.245)
    for k in range(4):
        m.add(bead(top - [0, 0.030 * k, 0], 0.0125 if k < 3 else 0.021), GOLD, line=0.35, shine=0.9, sway=0.04 * k)


@recipe("back_inkwell")
def inkwell(m):
    """Enough ink for a very long story, and a feather from somebody who was asked nicely."""
    c = np.array([0, 0.835, -0.540])
    add = lambda piece, *look, **more: m.add(placed(piece, c, (0, 22.5, 0)), *look, bone="chest", **more)
    add(lathe([(0, -0.215), (0.205, -0.215), (0.250, -0.185), (0.262, -0.120), (0.250, 0.060), (0.185, 0.135), (0.100, 0.158), (0.094, 0.215), (0, 0.215)], 8, 28), "35509f", "back", shade=(0.78, 1.16), shine=0.95)
    add(placed(lathe([(0.090, 0.180), (0.122, 0.182), (0.130, 0.200), (0.130, 0.232), (0.118, 0.246), (0.078, 0.246), (0.072, 0.222), (0, 0.222)], 20, 45)), GOLD, line=0.7, shine=0.9)
    add(lathe([(0.074, 0.2235), (0, 0.2245)], 18, 60), INK, line=0, shine=0.9, shade=1.0)
    # The label, with a moon on it.
    label = np.array([(-0.118, -0.088), (0.118, -0.088), (0.134, -0.066), (0.134, 0.066), (0.118, 0.088), (-0.118, 0.088), (-0.134, 0.066), (-0.134, -0.066)]) * 0.74
    m.add(facing(slab(label, 0.010, 0.006), c + [0, -0.045, -0.241], (0, 0.03, -1)), PAPER, bone="chest", line=0.55, shade=(0.94, 1.04))
    t = np.radians(np.linspace(55, 305, 14)); r = np.radians(np.linspace(290, 70, 10))
    moon = np.vstack([np.stack([np.cos(t), np.sin(t)], 1) * 0.048, np.stack([np.cos(r) * 0.038 + 0.017, np.sin(r) * 0.040], 1)])
    m.add(facing(slab(moon + [0.022, 0], 0.005, 0.002), c + [0, -0.045, -0.253], (0, 0.03, -1), 20), "35509f", bone="chest", line=0, shade=1.0)
    # One drop that got away.
    drip = join(ball(c + [0.085, 0.120, -0.155], (0.034, 0.046, 0.024)), ball(c + [0.088, 0.070, -0.190], (0.024, 0.034, 0.020)), k=0.03)
    m.add(mesh(drip, c + [0.03, 0.02, -0.23], c + [0.14, 0.19, -0.11], 0.024, 0.8), INK, bone="chest", line=0.3, shine=0.95, shade=(1.0, 1.5))
    # The feather: a curved shaft with two vanes, a few splits in them.
    start = c + [0.0, 0.17, 0.0]
    path = curve([start, start + [0.25, 0.28, -0.035], start + [0.53, 0.57, -0.075], start + [0.70, 0.92, -0.03]], 25)
    free = lambda q: np.clip((q[:, 1] - 1.15) * 0.16, 0, 0.14)
    m.add(tube(path, [0.017, 0.013, 0.006], 6), "fff6e2", bone="chest", line=0.5, sway=free)
    for s in (-1, 1):
        v, tri = [], []
        for k in range(6, 25):
            q = (k - 6) / 18
            d = path[min(k + 1, 24)] - path[k - 1]; d = d / np.linalg.norm(d)
            side_ = np.cross(d, (0.10, 0.05, -1.0)); side_ = side_ / np.linalg.norm(side_)
            wide_ = (0.125 if s > 0 else 0.085) * np.sin(np.pi * np.clip(q * 0.93 + 0.07, 0, 1)) ** 0.62
            wide_ *= 0.50 if (k in (11, 17) and s > 0) or (k == 14 and s < 0) else 1.0
            tip = path[k] + side_ * s * wide_ + d * wide_ * 0.42
            v += [path[k] + [0, 0, 0.004], (path[k] + tip) / 2 + [0, 0, 0.016], tip]
        for k in range(18):
            for x in range(2):
                a = k * 3 + x
                tri += [(a, a + 1, a + 3), (a + 1, a + 4, a + 3)] if s > 0 else [(a, a + 3, a + 1), (a + 1, a + 3, a + 4)]
        v = np.array(v)
        q, n, i = cloth(v, np.array(tri))
        near = np.min(np.linalg.norm(q[:, None] - path[None], axis=2), 1)
        m.add((q, n, i), "f0785a", bone="chest", line=0.65, shade=np.interp(near, [0, 0.12], [0.88, 1.14]) * np.interp(q[:, 1], [1.2, 1.95], [1.12, 0.95]), sway=free)
