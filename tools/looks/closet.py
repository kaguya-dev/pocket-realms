"""The second collection: five pieces everybody has, and two more from each of the first five snow globes."""
import numpy as np
from extras import cookie, CREAM, GOLD, INK, key, RED
from face import reach
from hair import combed, scalp, strand, style, tie
from hats import on_head
from model import recipe
from shapes import *
from worlds import bead, lump, spot_on


# --- For everybody ---------------------------------------------------------------------------------------

@recipe("horns_cat")
def cat(m):
    for s in (-1, 1):
        outer = both(ball((0, 0.10, 0), (0.185, 0.30, 0.085)), lambda p: np.abs(p[:, 0]) * 0.86 + p[:, 1] * 0.5 - 0.165, k=0.03)
        ear = mesh(carve(outer, ball((0, 0.08, 0.085), (0.105, 0.17, 0.05)), k=0.02), (-0.2, -0.2, -0.1), (0.2, 0.42, 0.1), 0.034, 0.8)
        inner = mesh(both(ball((0, 0.07, 0.022), (0.115, 0.19, 0.03)), lambda p: np.abs(p[:, 0]) * 0.86 + p[:, 1] * 0.5 - 0.125, k=0.02), (-0.13, -0.15, -0.02), (0.13, 0.28, 0.07), 0.030, 0.8)
        spot = dict(by=(s * 0.275, 2.13, -0.01), turn=(-4, s * 14, -s * 20))
        m.add(placed(ear, **spot), "5a4a66", "extra", shade=(0.88, 1.12))
        m.add(placed(inner, **spot), "ff9fb4", line=0)


@recipe("horns_party")
def party(m):
    seat = dict(by=(0, 2.13, 0), turn=(-7, 0, -10))
    v, n, i = lathe([(0.0, 0.0), (0.27, 0.0), (0.275, 0.03), (0.02, 0.56), (0.0, 0.57)], 36, 40)
    a = np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi)
    m.add(placed((v, n, i), **seat), "4fa8ff", "extra", shade=(0.92, 1.08), shine=0.3)
    for k in range(3):          # ribbons winding up the cone
        t = np.linspace(0.03, 0.94, 22)
        w = 2 * np.pi * (k / 3 + t * 0.8)
        r = 0.275 * (1 - t) + 0.02 * t + 0.004
        path = np.stack([np.sin(w) * r, 0.03 + t * 0.53, np.cos(w) * r], 1)
        m.add(placed(tube(path, [0.030, 0.012], 6), **seat), ["ffd04f", "ff7eb0", "fff6e2"][k], line=0, shade=1.0)
    rng = np.random.default_rng(3)
    tuft = [ball(np.array([0, 0.60, 0]) + d / np.linalg.norm(d) * 0.045, 0.055) for d in rng.normal(size=(14, 3))]
    m.add(placed(mesh(join(*tuft, k=0.01), (-0.15, 0.45, -0.15), (0.15, 0.75, 0.15), 0.030, 0.8), **seat), "ffd04f", line=0.8)


@recipe("neck_medal")
def medal(m):
    for s in (-1, 1):
        m.add(tube([(s * 0.05, 0.93, 0.415), (s * 0.15, 1.08, 0.375), (s * 0.265, 1.225, 0.23), (s * 0.24, 1.27, 0.02), (s * 0.06, 1.27, -0.20)], [0.048, 0.048], 6, 16, 0.35, up=(s * 0.5, 0, 1)), "e2484c" , "neck", "chest", line=0.7)
        m.add(tube([(s * 0.05, 0.935, 0.436), (s * 0.15, 1.085, 0.396), (s * 0.262, 1.232, 0.25)], [0.013, 0.013], 5, 9, 0.5, up=(s * 0.5, 0, 1)), "fff6e2", bone="chest", line=0)
    disc = join(can((0, 0, 0), 0.150, 0.030, 0.018, (0, 0, 1)), ring((0, 0, 0.022), 0.128, 0.020, (0, 0, 1)), k=0.01)
    seat = dict(by=(0, 0.835, 0.440), turn=(-6, 0, 0))
    m.add(placed(mesh(disc, (-0.18, -0.18, -0.06), (0.18, 0.18, 0.07), 0.026, 0.8), **seat), GOLD, bone="chest", shine=1.0, sway=0.04)
    m.add(placed(placed(slab(outline("star", 0.092, 5, 0.5), 0.018, 0.006, 0.006), (0, 0, 0.036)), **seat), "fff0a8", bone="chest", line=0.5, shine=0.9, sway=0.04)


@recipe("key_moon")
def key_moon(m):
    moon = carve(can((0, 0, 0), 0.36, 0.055, 0.032, (0, 0, 1)), can((0.150, 0.085, 0), 0.265, 0.2, 0, (0, 0, 1)), k=0.02)
    star = cut_out(outline("star", 0.150, 5, 0.5) + [0.175, 0.115], 0.050, 0.020)
    stem = pill((0.0, -0.02, 0), (0.12, 0.07, 0), 0.040)
    key(m, cookie(join(moon, stem, k=0.02), 0.42), cookie(star, 0.40, 0.024))


@style("puffs", low=(-1.0, 0.75, -0.75), high=(1.0, 2.75, 0.72), h=0.038)
def puffs(hat):
    low = hat is True           # under a brim they sit behind the ears
    cap = bumpy(scalp(0.055, 1.96, 1.58, 1.36, 1.53), combed(17, 0.008))
    part = [strand((s * 3, 62, 0.04), (s * 24, 44, 0.06), (s * 46, 24, 0.05), (s * 58, 2, 0.03), fat=[0.06, 0.09, 0.075, 0.015]) for s in (-1, 1)]
    rng = np.random.default_rng(8)
    c = np.array([0.56, 1.33, -0.24] if low else [0.60, 2.13, -0.10])
    dots = rng.normal(size=(26, 3)); dots /= np.linalg.norm(dots, axis=1)[:, None]
    puff = twin(join(ball(c, 0.20), *[ball(c + d * 0.155, 0.085) for d in dots], k=0.012))
    ties = [tie((s * 0.43, 1.43, -0.20) if low else (s * 0.445, 1.985, -0.09), 0.085, (1, s * (-0.7 if low else 0.85), 0)) for s in (-1, 1)]
    return join(join(cap, *part, k=0.04), puff, k=0.015), *ties


# --- Forest ----------------------------------------------------------------------------------------------

@recipe("hat_acorn")
def acorn_hat(m):
    roof = ball((0, 0.02, 0), (0.70, 0.50, 0.70))
    scales = lambda p: 0.030 * (np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + p[:, 1] * 11)) * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 - p[:, 1] * 11))) ** 0.5 * np.clip(np.hypot(p[:, 0], p[:, 2]) * 3 - 0.3, 0, 1)
    cap = both(bumpy(roof, scales), lambda p: -0.050 - p[:, 1], k=0.07)
    v, n, i = mesh(cap, (-0.8, -0.1, -0.8), (0.8, 0.62, 0.8), 0.040, 0.6)
    raised = np.clip(scales(v) / 0.030, 0, 1)
    on_head(m, (v, n, i), "9a5f34", "hat", shade=(0.72 + 0.40 * raised) * np.interp(v[:, 1], [0, 0.5], [0.92, 1.06]))
    v, n, i = lathe([(0.47, -0.045), (0.56, -0.075), (0.66, -0.06), (0.69, -0.01), (0.66, 0.03)], 44, 60)
    on_head(m, (v, n, i), "7d4a28", "hat", shade=0.85)
    stem = lock([(0, 0.46, 0), (0.0, 0.60, 0.0), (0.05, 0.71, -0.01), (0.13, 0.76, -0.02)], [0.075, 0.050, 0.046, 0.056], steps=10)
    on_head(m, mesh(stem, (-0.12, 0.40, -0.12), (0.24, 0.86, 0.12), 0.034, 0.8), "6d4426", shade=(0.8, 1.15))
    leaf = lump(ball((0, 0, 0), (0.21, 0.024, 0.105)), (0, 0, 0), (0.23, 0.05, 0.13), 0.034, 0.8)
    q = leaf[0] + np.stack([0 * leaf[0][:, 0], np.abs(leaf[0][:, 2]) * 0.4 - leaf[0][:, 0] ** 2 * 0.9, 0 * leaf[0][:, 0]], 1)
    on_head(m, placed(soften(q, leaf[2], 80), (-0.19, 0.56, 0.05), (0, 24, -8)), "7fc04a", line=0.8, shade=1.0, sway=0.04)


@recipe("back_ladybug")
def ladybug(m):
    c = np.array([0, 0.96, -0.36])
    dome_ = both(ball(c, (0.40, 0.44, 0.34)), lambda p: p[:, 2] + 0.33, k=0.04)
    split = lambda p: -0.030 * np.exp(-(p[:, 0] / 0.020) ** 2)
    shell_ = bumpy(dome_, split)
    m.add(mesh(shell_, c - [0.46, 0.5, 0.4], c + [0.46, 0.5, 0.1], 0.038, 0.6), "e8402f", "back", "chest", shade=(0.82, 1.08), shine=0.8)
    m.add(tube([c + [0, np.sin(a) * 0.442, -np.cos(a) * 0.342] for a in np.radians(np.linspace(-80, 74, 16))], [0.013, 0.013], 5), INK, bone="chest", line=0, shade=1.0)
    for x, y, r in ((0.17, 0.17, 0.085), (0.25, -0.07, 0.075), (0.13, -0.24, 0.070)):
        for s in (-1, 1):
            d = np.array([s * x / 0.40, y / 0.44, 0]); d[2] = -np.sqrt(max(1 - d @ d, 0))
            p = c + d * [0.40, 0.44, 0.34]
            m.add(lump(both(grow(dome_, 0.012), ball(p, r), k=0.01), p, r + 0.03, 0.026, 0.7), "2f2038", bone="chest", line=0, shine=0.5, shade=1.0)
    head_ = bead(c + [0, 0.45, -0.10], (0.17, 0.12, 0.13), 0.034)
    m.add(head_, "2f2038", bone="chest", shine=0.6)
    for s in (-1, 1):
        m.add(bead(c + [s * 0.085, 0.485, -0.205], 0.036, 0.020), "ffffff", bone="chest", line=0)
        m.add(tube([c + [s * 0.06, 0.54, -0.10], c + [s * 0.12, 0.66, -0.14], c + [s * 0.19, 0.70, -0.18]], [0.014, 0.012], 5, 7), "2f2038", bone="chest", line=0.4, sway=0.1)
        m.add(bead(c + [s * 0.20, 0.71, -0.185], 0.030, 0.018), "2f2038", bone="chest", line=0.5, sway=0.1)


# --- Haunted ----------------------------------------------------------------------------------------------

@recipe("hat_cauldron")
def cauldron(m):
    pot = both(ball((0, 0.12, 0), (0.67, 0.44, 0.67)), lambda p: -0.045 - p[:, 1], lambda p: p[:, 1] - 0.42, k=0.05)
    on_head(m, mesh(pot, (-0.75, -0.1, -0.75), (0.75, 0.5, 0.75), 0.046, 0.6), "4b4a63", "hat", shade=(0.82, 1.10), shine=0.6)
    on_head(m, mesh(ring((0, 0.43, 0), 0.50, 0.058), (-0.6, 0.35, -0.6), (0.6, 0.52, 0.6), 0.036, 0.7), "5d5c78", "hat", shine=0.6)
    for s in (-1, 1):
        on_head(m, mesh(ring((s * 0.70, 0.24, 0), 0.105, 0.030, (0, 0, 1)), (s * 0.70 - 0.16, 0.08, -0.05), (s * 0.70 + 0.16, 0.4, 0.05), 0.026, 0.8), GOLD, shine=0.9, line=0.8)
    # The brew boils over on two sides.
    brew = [ball((0, 0.43, 0), (0.47, 0.085, 0.47))]
    for deg, low, r in ((22, 0.16, 0.070), (48, 0.28, 0.055), (-38, 0.21, 0.065), (150, 0.20, 0.070), (215, 0.28, 0.055)):
        a = np.radians(deg); d = np.array([np.sin(a), 0, np.cos(a)])
        brew.append(lock([d * 0.40 + [0, 0.46, 0], d * 0.565 + [0, 0.475, 0], d * 0.655 + [0, 0.36, 0], d * 0.685 + [0, low, 0]], [0.07, r * 0.9, r * 0.8, r], steps=9))
    for x, z, r in ((0.12, 0.15, 0.12), (-0.18, 0.02, 0.15), (0.16, -0.17, 0.10), (-0.05, -0.25, 0.08), (-0.10, 0.27, 0.07)):
        brew.append(ball((x, 0.49, z), r))
    v, n, i = mesh(join(*brew, k=0.03), (-0.8, 0.05, -0.8), (0.8, 0.7, 0.8), 0.038, 0.6)
    on_head(m, (v, n, i), "8ee04a", shade=np.interp(v[:, 1], [0.1, 0.6], [0.88, 1.10]), shine=1.25, line=0.8)
    on_head(m, bead((0.05, 0.76, 0.05), 0.050, 0.026), "b6f07a", shine=1.3, line=0.7, sway=0.12)
    on_head(m, bead((-0.13, 0.87, 0.02), 0.032, 0.020), "b6f07a", shine=1.3, line=0.7, sway=0.18)


@recipe("key_ghost")
def key_ghost(m):
    a = np.linspace(0, np.pi, 18)
    top = [(np.cos(q) * 0.27, 0.09 + np.sin(q) * 0.27) for q in a]
    hem = [(-0.27 + 0.54 * q, -0.27 - 0.055 * np.cos(q * 6 * np.pi)) for q in np.linspace(0, 1, 25)]
    body = cut_out(np.array(top + hem), 0.055, 0.032)
    holes = [move(can((0, 0, 0), 0.052, 0.2, 0, (0, 0, 1)), (s * 0.10, 0.11, 0)) for s in (-1, 1)] + [can((0, -0.045, 0), 0.050, 0.2, 0, (0, 0, 1))]
    arms = [pill((s * 0.24, -0.02, 0), (s * 0.36, 0.09, 0), 0.052, 0.042) for s in (-1, 1)]
    key(m, cookie(carve(join(body, *arms, k=0.03), *holes, k=0.012), 0.44, 0.026))


# --- Future -----------------------------------------------------------------------------------------------

@recipe("horns_halo")
def halo(m):
    """Two rings of light floating over the head, and the little lamp that throws them."""
    float_ = lambda v: np.full(len(v), 0.10)
    m.add(placed(mesh(ring((0, 0, 0), 0.40, 0.036), (-0.46, -0.06, -0.46), (0.46, 0.06, 0.46), 0.032, 0.8), (0, 2.47, -0.02), (10, 0, -6)), "4fe8ff", "extra", shine=1.8, shade=1.0, line=0.7, sway=float_)
    m.add(placed(mesh(ring((0, 0, 0), 0.25, 0.022), (-0.3, -0.05, -0.3), (0.3, 0.05, 0.3), 0.024, 0.8), (0, 2.60, -0.02), (-8, 0, 9)), "ff7ee0", shine=1.8, shade=1.0, line=0.6, sway=float_)
    m.add(placed(lathe([(0, 0), (0.105, 0.0), (0.10, 0.045), (0.055, 0.075), (0.0, 0.08)], 20), (0, 2.18, 0)), "d7dfee", shine=0.7, line=0.7)
    m.add(bead((0, 2.27, 0), 0.036, 0.020), "4fe8ff", "extra", shine=1.8, line=0.4)


@recipe("back_battery")
def battery(m):
    c = np.array([0, 0.93, -0.52])
    m.add(placed(lathe([(0, -0.37), (0.20, -0.37), (0.235, -0.33), (0.235, 0.30), (0.20, 0.34), (0, 0.34)], 32, 45), c), "3f4a66", "back", "chest", shade=(0.86, 1.08), shine=0.5)
    for y, h in ((-0.335, 0.055), (0.285, 0.055)):
        m.add(placed(lathe([(0.20, y - h), (0.262, y - h + 0.02), (0.262, y + h - 0.02), (0.20, y + h)], 32, 40), c), "ffb03d", bone="chest", shine=0.6, line=0.8)
    m.add(placed(lathe([(0, 0.33), (0.105, 0.33), (0.105, 0.40), (0.085, 0.42), (0, 0.42)], 24, 45), c), "d7dfee", bone="chest", shine=0.9)
    for k in range(4):          # full bars, seen from behind
        y = -0.19 + k * 0.125
        bar = [(np.sin(a) * 0.243, y, -np.cos(a) * 0.243) for a in np.radians(np.linspace(-48, 48, 9))]
        m.add(placed(tube(bar, [0.016, 0.016], 8, None, 2.7), c), ["5cf0a0", "5cf0a0", "8ff58a", "d8f56a"][k], bone="chest", shine=1.7, shade=1.0, line=0.45)
    bolt = np.array([(0.02, 0.10), (-0.065, -0.012), (-0.012, -0.012), (-0.03, -0.10), (0.065, 0.022), (0.012, 0.022)])
    for s in (-1, 1):
        m.add(facing(slab(bolt * 1.25, 0.014, 0.004), c + [s * 0.236, 0.0, 0.02], (s, 0, 0.05)), "ffe27a", bone="chest", shine=1.3, line=0.5, shade=1.0)


# --- Frozen -----------------------------------------------------------------------------------------------

@recipe("hat_penguin")
def penguin(m):
    hood = both(ball((0, 0.10, -0.01), (0.60, 0.55, 0.61)), lambda p: -0.040 - p[:, 1], k=0.05)
    on_head(m, mesh(hood, (-0.7, -0.1, -0.7), (0.7, 0.72, 0.7), 0.046, 0.6), "3c4a78", "hat", shade=(0.86, 1.08), shine=0.15)
    face_ = join(ball((0.135, 0.33, 0.42), (0.175, 0.19, 0.18)), ball((-0.135, 0.33, 0.42), (0.175, 0.19, 0.18)), ball((0, 0.20, 0.47), (0.26, 0.13, 0.15)), k=0.04)
    on_head(m, mesh(both(grow(hood, 0.018), face_, k=0.012), (-0.4, 0.0, 0.2), (0.4, 0.6, 0.7), 0.030, 0.7), "fdfaf2", line=0.4, shade=(0.95, 1.05))
    for s in (-1, 1):
        p, nn = spot_on(hood, s * 15, 0.36, 0.018)
        on_head(m, lump(ball(p, (0.046, 0.058, 0.030)), p, 0.07, 0.020), INK, line=0, shine=0.9)
        on_head(m, bead(p + nn * 0.026 + [0.014, 0.020, 0], 0.014, 0.010), "ffffff", line=0, shade=1.0)
        q, _ = spot_on(hood, s * 27, 0.255, 0.016)
        on_head(m, lump(ball(q, (0.045, 0.028, 0.030)), q, 0.055, 0.020), "ffb0b8", line=0)
        wing = mesh(ball((0, -0.15, 0), (0.105, 0.21, 0.045)), (-0.12, -0.38, -0.06), (0.12, 0.08, 0.06), 0.034, 0.8)
        on_head(m, placed(wing, (s * 0.585, 0.21, -0.02), (0, s * 90, s * 26)), "3c4a78", "hat", shade=(0.86, 1.05), sway=0.10)
    p, nn = spot_on(hood, 0, 0.275, 0.0)
    beak = join(pill(p, p + nn * 0.13 + [0, -0.015, 0], 0.070, 0.022), k=0)
    on_head(m, mesh(beak, p - 0.16, p + 0.2, 0.024, 0.8), "ffa53d", shine=0.4, line=0.7)
    tuft = [lock([(0, 0.62, 0), (x * 0.5, 0.74, z), (x, 0.80 + 0.03 * k, z * 1.5)], [0.045, 0.034, 0.010], steps=7) for k, (x, z) in enumerate(((-0.12, 0.0), (0.02, 0.03), (0.13, -0.02)))]
    on_head(m, mesh(join(*tuft, k=0.02), (-0.2, 0.55, -0.1), (0.22, 0.95, 0.12), 0.026, 0.8), "3c4a78", "hat", sway=0.06)


@recipe("face_carrot")
def carrot(m):
    base = np.array([0, 1.515, 0.475])
    tip = base + [0.03, -0.045, 0.40]
    rings_ = lambda p: 0.006 * np.sin((p[:, 2] - 0.4) * 62)
    nose = bumpy(join(pill(base, tip, 0.088, 0.018), ball(base, (0.10, 0.092, 0.07)), k=0.03), rings_)
    v, n, i = mesh(nose, (-0.14, 1.38, 0.38), (0.14, 1.64, 0.94), 0.024, 0.8)
    m.add((v, n, i), "ff8a2f", "worn", shade=np.interp(v[:, 2], [0.45, 0.9], [0.96, 1.08]) + 6 * rings_(v), shine=0.25)


# --- Desert -----------------------------------------------------------------------------------------------

@recipe("horns_crab")
def crab(m):
    """Sits on whatever is under it and holds on."""
    c = np.array([0, 2.27, 0.02])
    m.add(bead(c, (0.215, 0.125, 0.165), 0.034), "ff6a45", "extra", shade=(0.84, 1.10), shine=0.5)
    for s in (-1, 1):
        m.add(tube([c + [s * 0.075, 0.09, 0.08], c + [s * 0.085, 0.20, 0.10]], [0.017, 0.017], 6), "ff6a45", "extra", line=0.5)
        m.add(bead(c + [s * 0.085, 0.225, 0.105], 0.050, 0.024), "ffffff", line=0.6, shine=0.5, shade=1.0)
        m.add(bead(c + [s * 0.080, 0.230, 0.146], 0.022, 0.012), INK, line=0, shade=1.0)
        soft = lambda v: np.clip(np.abs(v[:, 0]) - 0.2, 0, 1) * 0.35
        m.add(tube([c + [s * 0.17, 0.02, 0.07], c + [s * 0.31, 0.05, 0.13], c + [s * 0.34, 0.16, 0.14]], [0.034, 0.030], 7, 8), "ff6a45", "extra", line=0.7, sway=soft)
        claw_c = c + [s * 0.345, 0.27, 0.14]
        claw = carve(ball(claw_c, (0.105, 0.125, 0.065)), move(box((0, 0.10, 0), (0.026, 0.11, 0.2)), claw_c, (0, 0, s * 14)), k=0.02)
        m.add(lump(claw, claw_c, 0.15, 0.026, 0.8), "ff5638", "extra", shade=(0.92, 1.10), shine=0.5, sway=0.05)
        for k in range(3):
            z = 0.05 - k * 0.085
            m.add(tube([c + [s * 0.16, -0.03, z], c + [s * 0.29, 0.0, z * 1.4], c + [s * 0.335, -0.13, z * 1.5]], [0.022, 0.012], 6, 8), "e8563a", "extra", line=0.6)
    m.add(tube([c + [x, -0.045 + 6.0 * x * x, 0.162 - 3.0 * x * x] for x in np.linspace(-0.055, 0.055, 7)], [0.010, 0.010], 5), INK, line=0, shade=1.0)


@recipe("back_surfboard")
def surfboard(m):
    t = np.linspace(0, 1, 26)
    half_ = lambda q: 0.255 * np.sin(np.pi * np.clip(q, 0.0, 1)) ** 0.55 * np.interp(q, [0, 0.55, 1], [0.95, 1.0, 0.86])
    side = [(half_(q), -0.70 + 1.45 * q) for q in t]
    edge = np.array(side + [(-x, y) for x, y in side[-2:0:-1]])
    seat = dict(by=(0.02, 1.06, -0.60), turn=(5, 180, 14))
    m.add(placed(slab(edge, 0.036, 0.022, 0.010), **seat), "35c4c0", "back", "chest", shade=(0.90, 1.08), shine=0.6)
    for y0, tint in ((0.16, "fff6e2"), (0.02, "ff8a5c"), (-0.12, "fff6e2")):
        band = [(x, y0 + 0.24 * abs(x) + dy) for x, dy in [(-0.205, -0.045), (0.0, -0.045), (0.205, -0.045), (0.205, 0.045), (0.0, 0.045), (-0.205, 0.045)]]
        q = np.array(band) - [0, y0 + 0.02]
        m.add(placed(placed(slab(q, 0.005, 0.0), (0, y0 + 0.02, 0.048)), **seat), tint, bone="chest", line=0, shade=1.0, shine=0.4)
    m.add(placed(tube([(0, -0.62, 0.05), (0, 0.66, 0.05)], [0.008, 0.008], 5, 12), **seat), "1f7f86", bone="chest", line=0, shade=1.0)
    fin = slab([(-0.09, 0.0), (0.09, 0.0), (0.02, 0.13), (-0.06, 0.16)], 0.012, 0.005)
    m.add(placed(placed(fin, (0, -0.50, 0.04), (90, 0, 90)), **seat), "ff8a5c", bone="chest", line=0.6)
