"""Charms, which dangle from the belt, and the weapons with their trims.
Charms hang down from the origin and face +z."""
import numpy as np
from extras import bow, CREAM, GOLD, RED
from face import oval
from kaykit import item
from model import recipe
from outfits import facing_dots, gem
from shapes import *

DROP = np.array([0, -0.235, 0.0])
loose = lambda v: np.clip(-v[:, 1] * 0.5, 0, 0.16)
HANG = dict(bone="hips", sway=loose)


def solid(m, f, reach_, color, h=0.026, slot="fixed", keep=0.7, **more):
    m.add(placed(mesh(f, (-reach_,) * 3, (reach_,) * 3, h, keep), DROP), color, slot, **{**HANG, **more})


def flat(m, poly, half_, bevel, color, z=0.0, slot="fixed", turn=0, **more):
    m.add(placed(placed(slab(poly, half_, bevel), (0, 0, z)), DROP, (0, turn, 0)), color, slot, **{**HANG, **more})


@recipe("charm_hook")
def hook(m):
    """The loop every charm hangs on."""
    m.add(mesh(ring((0, 0.0, 0), 0.042, 0.017, (1, 0, 0)), (-0.03, -0.07, -0.07), (0.03, 0.07, 0.07), 0.018, 0.7), GOLD, "trim", line=0.55, shine=0.8, **HANG)
    m.add(mesh(ring((0, -0.070, 0), 0.036, 0.014, (0, 0, 1)), (-0.07, -0.13, -0.03), (0.07, 0, 0.03), 0.017, 0.7), GOLD, "trim", line=0.55, shine=0.8, **HANG)


@recipe("charm_lucky_coin")
def lucky_coin(m):
    m.add(placed(lathe([(0, -0.024), (0.128, -0.024), (0.140, -0.012), (0.140, 0.012), (0.128, 0.024), (0.112, 0.024), (0.106, 0.012), (0, 0.012)], 26, 35), DROP, (90, 0, 0)), "ffcb3d", line=0.8, shine=0.95, **HANG)
    flat(m, outline("star", 0.080, 5, 0.52), 0.026, 0.008, "ffe48a", shine=0.9, line=0)
    flat(m, outline("star", 0.080, 5, 0.52), 0.036, 0.008, "e8a321", line=0)


@recipe("charm_spare_spring")
def spare_spring(m):
    t = np.linspace(0, 1, 88); a = t * 2 * np.pi * 3.75
    r = 0.092 - 0.0 * t
    coil = np.stack([np.cos(a) * r, 0.015 - 0.285 * t + DROP[1] + 0.135, np.sin(a) * r], 1)
    m.add(tube(coil, [0.021, 0.021], 7), "b9c8da", line=0.7, shine=0.95, **HANG)
    for y in (0.150, -0.150):
        m.add(placed(lathe([(0, -0.016), (0.112, -0.016), (0.118, 0), (0.112, 0.016), (0, 0.016)], 18, 35), DROP + [0, y, 0]), "ff7a5c", line=0.7, shine=0.5, **HANG)


@recipe("charm_ruby_gear")
def ruby_gear(m):
    cog = carve(cut_out(outline("gear", 0.150, 8, 0.76), 0.032, 0.012), can((0, 0, 0), 0.070, 0.1, 0, (0, 0, 1)), k=0.01)
    solid(m, cog, 0.165, "e23a55", 0.020, line=0.8, shine=0.8)
    flat(m, outline("circle", 0.072, steps=8), 0.044, 0.034, "ff8fa0", shine=1.25, line=0)


@recipe("charm_tiny_top")
def tiny_top(m):
    rows = [((0, -0.175), (0.022, -0.145), (0.085, -0.055), "ffd04f"), ((0.085, -0.055), (0.142, 0.005), (0.146, 0.022), "4aa8e8"), ((0.146, 0.022), (0.130, 0.050), (0.055, 0.075), "ff6f73"), ((0.055, 0.075), (0.026, 0.085), (0.024, 0.140), "ffd04f")]
    for *spots, color in rows:
        m.add(placed(lathe(curve([(r, y, 0) for r, y in spots], 5)[:, :2], 20, 50), DROP), color, line=0.8, shine=0.7, **HANG)
    m.add(placed(lathe([(0, 0.13), (0.034, 0.135), (0.034, 0.155), (0, 0.162)], 12), DROP), RED, line=0.6, **HANG)


@recipe("charm_loaded_die")
def loaded_die(m):
    turn = (14, 28, 9)
    m.add(placed(mesh(box((0, 0, 0), (0.115,) * 3, 0.034), (-0.13,) * 3, (0.13,) * 3, 0.030, 0.6), DROP, turn), "fff6e6", line=0.85, shine=0.4, shade=(0.88, 1.05), **HANG)
    spin = euler(turn)
    faces = [((0, 0, 1), 6), ((0, 0, -1), 6), ((1, 0, 0), 5), ((-1, 0, 0), 6), ((0, 1, 0), 3), ((0, -1, 0), 1)]
    for normal, count in faces:
        z = np.array(normal, float); x = np.array([0, 0, -1.0]) if normal[0] else np.array([1.0, 0, 0]); y = np.cross(z, x)
        for dx, dy in facing_dots(count):
            spot = z * 0.1155 + x * dx * 0.056 + y * dy * 0.056
            m.add(facing(slab(oval(0.0215, 0.0215, 9), 0.004, 0.002), spin @ spot + DROP, spin @ z), "d9364f" if count == 1 else "33234a", line=0, **HANG)


@recipe("charm_marble_heart")
def marble_heart(m):
    heart = cut_out(outline("heart", 0.150), 0.060, 0.056)
    v, n, i = mesh(heart, (-0.17,) * 3, (0.17,) * 3, 0.024, 0.8)
    swirl = np.sin(v[:, 0] * 26 + np.sin(v[:, 1] * 22) * 1.6)
    color = np.where(swirl[:, None] > 0.35, np.array([1.0, 0.93, 0.95]), np.where(swirl[:, None] < -0.55, np.array([0.72, 0.36, 0.72]), np.array([1.0, 0.50, 0.64])))
    m.add(placed((v, n, i), DROP), color, line=0.85, shine=0.95, shade=(0.9, 1.1), **HANG)


@recipe("charm_1")
def charm_1(m):
    """A little bow."""
    bow(m, (0, -0.045, 0.035), 0.46, "ff7f9f", "trim", "hips", line=0.5, tails=True, sway=0.02)


@recipe("charm_2")
def charm_2(m):
    """Beads on the chain."""
    for s in (-1, 1):
        for k in range(3):
            p = np.array([s * (0.045 + 0.034 * k), -0.115 - 0.055 * k - 0.016 * k * k, 0.0]) + [s * 0.055, 0, 0]
            m.add(mesh(ball(p, 0.021), p - 0.026, p + 0.026, 0.018, 0.8), GOLD, "trim", line=0.45, shine=0.9, **HANG)


@recipe("charm_3")
def charm_3(m):
    """A ring of light."""
    m.add(placed(tube([(np.sin(a) * 0.205, np.cos(a) * 0.205, 0) for a in np.linspace(0, 2 * np.pi, 33)], [0.011, 0.011], 5), DROP), "ffe58a", line=0.35, shine=1.95, shade=1.0, **HANG)
    for a in np.radians([45, 135, 225, 315]):
        m.add(placed(slab(outline("star", 0.042, 4, 0.4), 0.012, 0.006), DROP + [np.sin(a) * 0.205, np.cos(a) * 0.205, 0]), "fff6cf", line=0.35, shine=1.95, shade=1.0, **HANG)


# --- Weapons -------------------------------------------------------------------------------------------

RIGID = dict(bone="root")
# rings: (height, radius); badge and runes: (x, y, size) on both faces of the blade.
WEAPONS = {
    "sword_1handed": dict(metal=[(3, 1)], wrap=[(5, 1)], rings=[(-0.135, 0.062), (0.125, 0.062)], end=-0.37, badge=(0, 0.215, 0.085), runes=[(0, 0.50, 0.045), (0, 0.72, 0.040), (0, 0.93, 0.034)]),
    "sword_2handed": dict(metal=[(3, 1)], wrap=[(2, 2)], rings=[(-0.17, 0.075), (0.10, 0.075)], end=-0.40, badge=(0, 0.40, 0.120), runes=[(0, 0.78, 0.055), (0, 1.08, 0.050), (0, 1.38, 0.045)]),
    "axe_1handed": dict(metal=[(3, 1)], wrap=[(2, 2)], rings=[(-0.10, 0.066), (0.30, 0.070)], end=-0.27, badge=(-0.02, 0.66, 0.080), runes=[(-0.24, 0.66, 0.050), (-0.40, 0.66, 0.050)]),
    "axe_2handed": dict(metal=[(3, 1)], wrap=[(2, 2)], rings=[(-0.09, 0.085), (0.56, 0.085)], end=-0.43, badge=(0, 0.88, 0.115), runes=[(-0.34, 0.88, 0.060), (0.34, 0.88, 0.060)]),
    "dagger": dict(metal=[(3, 1)], wrap=[(6, 1)], rings=[(-0.115, 0.056), (0.115, 0.056)], end=-0.22, badge=(0, 0.20, 0.070), runes=[(0, 0.42, 0.036), (0, 0.60, 0.032)]),
    "wand": dict(metal=[(5, 1)], wrap=[(2, 2)], rings=[(-0.145, 0.072), (0.145, 0.072)], end=-0.27, badge=None, runes=[]),
    "staff": dict(metal=[(6, 2)], wrap=[(2, 2)], rings=[(-0.175, 0.082), (0.175, 0.082)], end=-0.62, badge=(0, 0.70, 0.085), runes=[]),
}


def pick(cells, slot):
    return {c: slot for c in cells}


def weapon(m, name):
    w = WEAPONS[name]
    m.raw(item(name), {**pick(w["metal"], "gear"), **pick(w["wrap"], "extra")}, line=0.8)


def thick_at(name, x, y):
    v = item(name)["v"]
    d = np.hypot(v[:, 0] - x, v[:, 1] - y)
    return np.abs(v[np.argsort(d)[:10], 2]).max()


def weapon_1(m, name):
    """Polished rings and a tassel."""
    w = WEAPONS[name]
    for y, r in w["rings"]:
        m.add(mesh(ring((0, y, 0), r, 0.024), (-0.13, y - 0.04, -0.13), (0.13, y + 0.04, 0.13), 0.022, 0.6), "dfe7f0", "trim", line=0.6, shine=0.9, **RIGID)
    y = w["end"] + 0.02
    for s in (-1, 1):
        path = [(0, y, 0), (s * 0.03, y - 0.09, 0.012), (s * 0.055, y - 0.21, 0.0)]
        m.add(tube(path, [0.022, 0.036, 0.042], 6, 7, 0.28, up=(0, 0, 1)), "ff7f9f", "trim", line=0.6, sway=lambda v: np.clip((y - v[:, 1]) * 2.2, 0, 0.5), **RIGID)


def weapon_2(m, name):
    """A golden badge; wands wear a star."""
    w = WEAPONS[name]
    if w["badge"]:
        x, y, size = w["badge"]
        z = thick_at(name, x, y)
        for s in (-1, 1):
            m.add(placed(slab(outline("star", size, 8, 0.72), 0.022, 0.014, 0.004), (x, y, s * z), (0, 0 if s > 0 else 180, 0)), GOLD, "trim", line=0.55, shine=0.95, **RIGID)
            m.add(placed(slab(oval(size * 0.42, size * 0.42, 10), 0.040, 0.014, 0.006), (x, y, s * z), (0, 0 if s > 0 else 180, 0)), RED, "fixed", line=0, shine=0.95, **RIGID)
    else:
        m.add(placed(mesh(cut_out(outline("star", 0.150, 5, 0.52), 0.035, 0.026), (-0.17, -0.17, -0.05), (0.17, 0.17, 0.05), 0.024, 0.7), (0.06, 0.74, 0)), GOLD, "trim", line=0.8, shine=0.9, **RIGID)


def weapon_3(m, name):
    """Runes of light."""
    w = WEAPONS[name]
    for x, y, size in w["runes"]:
        z = thick_at(name, x, y)
        for s in (-1, 1):
            m.add(placed(slab(outline("star", size, 4, 0.45), 0.014, 0.008, 0.004), (x, y, s * z), (0, 0 if s > 0 else 180, 0)), "bff6ff", line=0.3, shine=1.95, shade=1.0, **RIGID)
    if w["badge"]:
        x, y, size = w["badge"]
        z = thick_at(name, x, y)
        for s in (-1, 1):
            m.add(placed(slab(oval(size * 0.44, size * 0.44, 10), 0.047, 0.014, 0.006), (x, y, s * z), (0, 0 if s > 0 else 180, 0)), "7fe9ff", line=0, shine=1.95, **RIGID)
    if not w["runes"]:
        c = np.array([0.06, 0.74, 0]) if name == "wand" else np.array([0.0, 1.02, 0])
        r = 0.21 if name == "wand" else 0.33
        for k, a in enumerate(np.radians([20, 140, 260])):
            p = c + np.array([np.sin(a) * r, np.cos(a) * r * 0.8, 0.05 * (-1) ** k])
            for turn in (0, 90):
                m.add(placed(slab(outline("star", 0.050, 4, 0.4), 0.010, 0.005), p, (0, turn, 0)), "bff6ff", line=0.4, shine=1.95, shade=1.0, sway=0.10, **RIGID)


for name in WEAPONS:
    for part, f in (("", weapon), ("_1", weapon_1), ("_2", weapon_2), ("_3", weapon_3)):
        recipe("weapon_" + name + part, name)(f)


@recipe("weapon_ruler_greatsword")
def ruler(m):
    """Centimetre marks for the Ruler Greatsword."""
    v = item("sword_2handed")["v"]
    for k in range(11):
        y = 0.70 + k * 0.092
        near = v[np.abs(v[:, 1] - y) < 0.35]
        long_ = k % 5 == 0
        for s in (-1, 1):
            z = thick_at("sword_2handed", 0.0, y)
            m.add(placed(slab([(-0.10 if long_ else -0.05, -0.010), (0.0, -0.010), (0.0, 0.010), (-0.10 if long_ else -0.05, 0.010)], 0.010, 0.002), (0.145, y, s * z * 0.60)), "3b2140", line=0, **RIGID)


@recipe("weapon_crayon_staff")
def crayon(m):
    """The staff with a fat crayon instead of its crystal."""
    part = item("staff")
    cell = np.floor(part["uv"] * [8, 4]).astype(int)
    crystal = (cell[:, 0] == 6) & (part["v"][:, 1] > 0.5)
    m.raw(part, {(2, 2): "extra"}, line=0.8, tris=np.where(~crystal[part["i"]].any(1))[0])
    at = dict(by=(0.0, 0.98, 0))
    m.add(placed(lathe([(0, -0.30), (0.122, -0.30), (0.130, -0.285), (0.130, 0.20), (0.114, 0.215), (0.050, 0.385), (0.034, 0.40), (0, 0.403)], 16, 35), **at), "ff6fae", "gear", line=0.9, shine=0.4, **RIGID)
    m.add(placed(lathe([(0.131, -0.22), (0.139, -0.215), (0.139, 0.135), (0.131, 0.14)], 16, 35), **at), "fbf1df", line=0.4, **RIGID)
    for y in (-0.185, 0.105):
        m.add(placed(lathe([(0.138, y - 0.018), (0.144, y - 0.015), (0.144, y + 0.015), (0.138, y + 0.018)], 16, 35), **at), "3b2140", line=0, **RIGID)
