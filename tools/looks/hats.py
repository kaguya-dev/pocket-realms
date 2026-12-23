"""Hats, horns and ears. Hats are made upright around the origin, then set on the head."""
import numpy as np
from face import MID, reach, skull
from kaykit import Hero
from model import recipe, KNIGHT
from shapes import *

SEAT = dict(by=(0, 1.80, 0.0), turn=(-10.2, 0, 0))      # the same line where "_hat" hair ends
CREAM, GOLD, RED = "f7ead0", "ffc93d", "e2484c"

_m = euler(SEAT["turn"])
dome = lambda p: skull(p @ _m.T + np.array(SEAT["by"]))         # the skull, seen from the hat


def on_head(m, piece, *look, **more):
    m.add(placed(piece, **SEAT), *look, **more)


@recipe("hat_knight")
def helmet(m):
    part = KNIGHT.part("Knight_Helmet")
    part["v"] = (part["v"] - [0, 1.7, 0]) * [1.03, 1.04, 1.04] + [0, 1.69, 0]
    m.raw(part, {(3, 0): "hat", (7, 0): "hat"}, shine={(3, 0): 0.3, (7, 0): 0.3})


@recipe("hat_barbarian")
def bear(m):
    m.raw(Hero("Barbarian").part("Barbarian_Hat"), {(7, 0): "hat"})


@recipe("hat_mage")
def wizard(m):
    part = Hero("Mage").part("Mage_Hat")
    part["v"] = (part["v"] - [0, 1.8, 0]) * [1.06, 1.0, 1.06] + [0, 1.83, 0]
    m.raw(part, {(1, 1): "hat"}, sway=lambda v: np.clip((v[:, 1] - 2.25) / 0.6, 0, 1) ** 1.5 * 0.28)


def wavy_brim(inner, outer, thick, rise, wave=0.0, sides=40, waves=3, edge=0.0):
    """A brim with thickness; rise lifts the sides."""
    prof = [(inner, -thick), (outer - thick, -thick), (outer, 0), (outer - thick, thick), (inner, thick)]
    v, n, i = lathe(prof, sides, 50)
    a, r = np.arctan2(v[:, 0], v[:, 2]), np.hypot(v[:, 0], v[:, 2])
    t = np.clip((r - inner) / (outer - inner), 0, 1)
    v = v + np.stack([0 * a, t ** 2 * (rise * np.sin(a) ** 2 + edge + wave * np.sin(a * waves + 0.7)), 0 * a], 1)
    return soften(v, i, 50)


@recipe("hat_top_hat")
def top_hat(m):
    dark = "4a3a63"
    on_head(m, wavy_brim(0.40, 0.73, 0.026, 0.13, edge=-0.02), dark, "hat", shade=(0.95, 1.05))
    on_head(m, lathe([(0.49, 0.0), (0.475, 0.10), (0.455, 0.35), (0.49, 0.66), (0.515, 0.72), (0.50, 0.755), (0.45, 0.765), (0.0, 0.755)], 32, 42), dark, "hat", shade=(0.88, 1.1))
    on_head(m, lathe([(0.49, 0.03), (0.512, 0.045), (0.498, 0.175), (0.47, 0.19)], 32, 60), RED)
    card = slab([(-0.09, -0.12), (0.09, -0.12), (0.09, 0.12), (-0.09, 0.12)], 0.012, 0.01)
    on_head(m, placed(card, (0.33, 0.21, 0.385), (-8, 38, -12)), CREAM, line=0.6)
    on_head(m, placed(slab(outline("heart", 0.052), 0.008, 0.004), (0.341, 0.215, 0.398), (-8, 38, -12)), RED, line=0)


@recipe("hat_beanie")
def beanie(m):
    ribs = lambda p: 0.011 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 13)) * np.clip(np.hypot(p[:, 0], p[:, 2]) * 4, 0, 1)
    cap = both(bumpy(join(grow(dome, 0.075), ball((0, 0.33, -0.03), (0.40, 0.32, 0.42)), k=0.1), ribs), lambda p: 0.10 - p[:, 1], k=0.02)
    on_head(m, mesh(cap, (-0.6, 0.0, -0.6), (0.6, 0.75, 0.6), 0.044, 0.6), "3aa6a0", "hat", shade=(0.88, 1.08))
    cuff = bumpy(turned([(0.44, -0.02), (0.475, -0.02), (0.475, 0.12), (0.44, 0.12)], round=0.058), lambda p: 0.014 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 13)))
    on_head(m, mesh(cuff, (-0.62, -0.15, -0.62), (0.62, 0.25, 0.62), 0.046, 0.7), "3aa6a0", "hat", shade=(1.12, 1.28))
    fluff = bumpy(ball((0, 0.72, -0.03), 0.145), lambda p: 0.018 * np.sin(p[:, 0] * 48) * np.sin(p[:, 1] * 48) * np.sin(p[:, 2] * 48 + 1))
    on_head(m, mesh(fluff, (-0.2, 0.5, -0.25), (0.2, 0.92, 0.2), 0.036, 0.8), CREAM, sway=0.07)


@recipe("hat_crown")
def crown(m):
    points, teeth, v, tri = 9, 2, [], []
    n = points * teeth
    for wall, r in ((0, 0.575), (1, 0.552)):
        for row, h in ((0, 0.0), (1, 0.13), (2, None)):
            for k in range(n):
                a = 2 * np.pi * k / n
                y = h if h is not None else (0.36 if k % 2 == 0 else 0.16)
                flare = r + y * 0.10
                v.append((np.sin(a) * flare, y, np.cos(a) * flare))
    for wall in (0, 1):
        for row in (0, 1):
            for k in range(n):
                a, b = wall * 3 * n + row * n + k, wall * 3 * n + row * n + (k + 1) % n
                f = [(a, b, a + n), (b, b + n, a + n)]
                tri += f if wall == 0 else [t[::-1] for t in f]
    for k in range(n):
        for row, flip in ((0, True), (2, False)):
            a, b = row * n + k, row * n + (k + 1) % n
            f = [(a, b, a + 3 * n), (b, b + 3 * n, a + 3 * n)]
            tri += [t[::-1] for t in f] if flip else f
    body = placed(soften(np.array(v), np.array(tri), 25), (0, 0.10, 0))
    on_head(m, body, "ffd04f", "hat", shade=(0.95, 1.08))
    for k in range(points):
        a = 2 * np.pi * k / points
        dot = slab(outline("circle", 0.040, steps=14), 0.012, 0.008)
        d = np.array([np.sin(a), 0, np.cos(a)])
        on_head(m, facing(dot, d * 0.588 + [0, 0.185, 0], d + [0, -0.1, 0]), [RED, "4aa8e8", "6fcf6a"][k % 3], line=0.3)
        on_head(m, placed(mesh(ball((0, 0, 0), 0.034), (-0.04,) * 3, (0.04,) * 3, 0.026), d * 0.612 + [0, 0.475, 0]), CREAM, line=0.7)


@recipe("hat_cap")
def cap(m):
    crown_ = join(grow(dome, 0.068), ball((0, 0.22, 0), (0.50, 0.32, 0.50)), k=0.05)
    rows, sides = 11, 48
    v = np.zeros((rows * (sides + 1), 3))
    for r in range(rows):
        up = np.radians(90 * r / (rows - 1)) if r else 0
        for k in range(sides + 1):
            a = 2 * np.pi * (k - 4) / sides
            d = np.array([np.sin(a) * np.cos(up), np.sin(up), np.cos(a) * np.cos(up)])
            low, high = 0.0, 1.0
            for _ in range(18):
                mid = (low + high) / 2
                low, high = (mid, high) if crown_((d * mid)[None])[0] < 0 else (low, mid)
            v[r * (sides + 1) + k] = d * low
    n = slope(crown_, v, 0.01)
    v[:sides + 1, 1] -= 0.02
    for k in range(6):            # six panels with crisp seams, each darker along its edges
        cols = np.arange(k * 8, k * 8 + 9)
        spots = (np.arange(rows)[:, None] * (sides + 1) + cols).ravel()
        tri = [t for r in range(rows - 1) for c in range(8) for t in ((r * 9 + c, r * 9 + c + 1, (r + 1) * 9 + c), (r * 9 + c + 1, (r + 1) * 9 + c + 1, (r + 1) * 9 + c))]
        edge = np.tile(np.abs(np.arange(9) - 4) == 4, rows)
        on_head(m, (v[spots], n[spots], np.array(tri)), *(("3f86e0", "hat") if k % 2 == 0 else ("ffd24d", "fixed")), shade=np.interp(v[spots][:, 1], [0, 0.55], [0.92, 1.06]) - 0.10 * edge)
    peak = both(ball((0, 0.05, 0.42), (0.40, 0.055, 0.42)), lambda p: 0.40 - p[:, 2], k=0.02)
    pv, pn, pi = mesh(peak, (-0.45, -0.05, 0.35), (0.45, 0.15, 0.9), 0.032)
    pv = pv - np.stack([0 * pv[:, 0], 0.5 * pv[:, 0] ** 2 + 0.03, 0 * pv[:, 0]], 1)
    on_head(m, (pv, pn, pi), "3f86e0", "hat", shade=0.86)
    on_head(m, lathe([(0.0, 0.52), (0.045, 0.52), (0.045, 0.555), (0.018, 0.565), (0.018, 0.70), (0.0, 0.70)], 12), RED)


@recipe("spin_cap")
def propeller(m):
    """Turns on its own around the origin."""
    m.add(lathe([(0, -0.03), (0.045, -0.025), (0.05, 0.0), (0.03, 0.035), (0, 0.045)], 12), RED)
    blade = mesh(lambda p: ball((0.20, 0, 0), (0.19, 0.022, 0.075))(p @ euler((22, 0, 0))), (-0.02, -0.06, -0.1), (0.42, 0.06, 0.1), 0.03)
    for turn, color in ((0, "ffd24d"), (180, "ff7a5c")):
        m.add(placed(blade, turn=(0, turn, 0)), color, line=0.8)


@recipe("hat_straw")
def straw(m):
    v, n, i = wavy_brim(0.40, 0.98, 0.024, 0.04, 0.035, 48, 5, edge=-0.10)
    r = np.hypot(v[:, 0], v[:, 2])
    on_head(m, (v, n, i), "eec66b", "hat", shade=0.93 + 0.12 * (np.round(r * 14) % 2) + 0.05 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 24))
    line = curve([(0.505, 0.0, 0), (0.485, 0.16, 0), (0.44, 0.31, 0), (0.32, 0.42, 0), (0.15, 0.462, 0), (0.0, 0.47, 0)], 16)[:, :2]
    prof = [(max(r + (0.008 if k % 2 else 0), 0) if k < 15 else 0, y) for k, (r, y) in enumerate(line)]
    cv, cn, ci = lathe(prof, 32, 60)
    on_head(m, (cv, cn, ci), "eec66b", "hat", shade=np.interp(cv[:, 1], [0, 0.5], [0.94, 1.1]) + 0.05 * (np.round(cv[:, 1] * 26) % 2))
    on_head(m, lathe([(0.50, 0.0), (0.528, 0.015), (0.512, 0.115), (0.48, 0.125)], 32, 60), RED, "extra")
    for s in (-1, 1):
        on_head(m, tube([(0.50, 0.07, -0.13), (0.62, 0.05 + s * 0.02, -0.2), (0.70, -0.02 + s * 0.06, -0.22 - s * 0.06)], [0.03, 0.055, 0.05], 8, 8, 0.3, up=(0, 0, 1)), RED, "extra", line=0.7)


@recipe("hat_chef")
def chef(m):
    pleats = lambda p: 0.012 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9))
    band = bumpy(turned([(0, 0.0), (0.485, 0.0), (0.465, 0.30), (0, 0.30)], round=0.03), pleats)
    on_head(m, mesh(band, (-0.6, -0.06, -0.6), (0.6, 0.36, 0.6), 0.040, 0.6), "fbf3e4", "hat", shade=(0.86, 0.98))
    puffs = [ball((np.sin(a) * 0.33, 0.55 + 0.035 * np.sin(a * 3), np.cos(a) * 0.33), (0.27, 0.235, 0.27)) for a in np.linspace(0, 2 * np.pi, 7)[:-1]]
    on_head(m, mesh(join(*puffs, ball((0, 0.66, 0), (0.33, 0.24, 0.33)), k=0.045), (-0.75, 0.2, -0.75), (0.75, 1.0, 0.75), 0.054, 0.7), "fbf3e4", "hat", shade=(0.88, 1.06))


# --- Horns and ears ------------------------------------------------------------------------------

@recipe("horns_ram")
def ram(m):
    pts = []
    for t in np.linspace(0, 1, 14):
        a, r = np.radians(-95 - 390 * t), 0.235 * (1 - 0.60 * t)
        pts.append((0.42 + 0.10 * min(t * 4, 1) + 0.13 * t, 1.70 - 0.02 * t - r * np.sin(a), -0.14 + r * np.cos(a)))
    horn = lock(pts, [0.092, 0.090, 0.078, 0.055, 0.016], steps=30)
    path = curve(pts, 60)
    def ridges(p):
        near = np.argmin(((p[:, None] - path[None]) ** 2).sum(-1), 1)
        return 0.009 * np.sin(near * 1.25)
    v, n, i = mesh(bumpy(horn, ridges), (0.25, 1.35, -0.55), (0.85, 2.1, 0.3), 0.026, 0.6)
    near = np.argmin(((v[:, None] - path[None]) ** 2).sum(-1), 1)
    look = dict(color="e9d3a8", slot="extra", shade=1.0 - near / 60 * 0.28 + 0.05 * np.sin(near * 1.25))
    m.add((v, n, i), **look)
    m.add(flipped((v, n, i)), **look)


@recipe("horns_antlers")
def antlers(m):
    a = lock([(0.20, 2.10, -0.02), (0.36, 2.34, -0.06), (0.58, 2.48, -0.06), (0.66, 2.74, -0.02)], [0.060, 0.056, 0.048, 0.030])
    b = pill((0.36, 2.34, -0.06), (0.32, 2.58, 0.02), 0.046, 0.028)
    c = pill((0.56, 2.47, -0.06), (0.76, 2.50, 0.02), 0.042, 0.026)
    v, n, i = mesh(join(a, b, c, k=0.04), (0.1, 1.95, -0.2), (0.85, 2.85, 0.15), 0.036, 0.8)
    for part in ((v, n, i), flipped((v, n, i))):
        m.add(part, "a86f45", "extra", shade=np.interp(v[:, 1], [2.1, 2.75], [0.85, 1.35]))


@recipe("horns_bunny")
def bunny(m):
    for side in (1, -1):
        turn = (-6, 0, -13 * side) if side == 1 else (6, 0, 20)
        ear = mesh(carve(ball((0, 0.36, 0), (0.125, 0.40, 0.070)), ball((0, 0.37, 0.085), (0.075, 0.31, 0.05)), k=0.02), (-0.16, -0.06, -0.1), (0.16, 0.8, 0.12), 0.036)
        inner = mesh(ball((0, 0.37, 0.025), (0.082, 0.31, 0.035)), (-0.1, 0.04, -0.02), (0.1, 0.7, 0.08), 0.036)
        soft = lambda v: np.clip((v[:, 1] - 2.15) / 0.7, 0, 1) ** 1.5 * 0.24
        m.add(placed(ear, (side * 0.18, 2.06, -0.02), turn), CREAM, "extra", shade=(0.9, 1.04), sway=soft)
        m.add(placed(inner, (side * 0.18, 2.06, -0.02), turn), "ff9fb4", line=0, sway=soft)


@recipe("horns_antenna")
def antenna(m):
    for side in (-1, 1):
        t = np.linspace(0, 1, 46)
        coil = np.stack([side * (0.14 + 0.20 * t) + 0.030 * np.cos(t * 44), 2.12 + 0.46 * t, 0.03 + 0.030 * np.sin(t * 44)], 1)
        m.add(tube(coil, [0.013, 0.013], 6), "c9d3e0", line=0.45, shine=0.6, sway=lambda v: np.clip((v[:, 1] - 2.12) / 0.5, 0, 1) ** 1.5 * 0.35)
        m.add(mesh(ball((side * 0.35, 2.64, 0.03), 0.088), (side * 0.35 - 0.1, 2.54, -0.07), (side * 0.35 + 0.1, 2.74, 0.13), 0.036), RED, "extra", shine=0.8, sway=0.35)
