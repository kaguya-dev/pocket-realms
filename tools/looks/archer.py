"""The Archer's bows and the rubber band ball.
Bows sit in the left hand: limbs along z, the string on the +y side (toward the toy), shots leave toward -y.
The string itself is alive, so the game draws it (see archer_bow.gd); its ends are TIPS there."""
import numpy as np
from charms import DROP, HANG, RIGID
from extras import CREAM, GOLD, RED
from face import oval
from model import recipe
from shapes import *


def both_ways(points):
    """A line from the lower tip through the grip to the upper one."""
    up = [np.array([0, y, z]) for z, y in points]
    return [p * [1, 1, -1] for p in up[::-1]] + up[1:]


# (height, how far toward the toy)
RUBBER = [(0.0, -0.050), (0.20, -0.075), (0.42, -0.020), (0.62, 0.120), (0.74, 0.290), (0.83, 0.300)]
HANGER = [(0.0, -0.110), (0.20, -0.070), (0.42, 0.040), (0.62, 0.170), (0.72, 0.270)]


def on(line, z):
    return np.interp(z, [p[0] for p in line], [p[1] for p in line])


def around(m, limb, z, r, thick, color, slot="fixed", **more):
    """A ring around a limb, square to it."""
    side, z = np.sign(z), abs(z)
    lean = (on(limb, z + 0.05) - on(limb, z - 0.05)) / 0.10
    y = on(limb, z)
    a = np.linspace(0, 2 * np.pi, 21)
    across = np.array([0, 1, -lean * side]) / np.hypot(1, lean)
    loop = [np.array([0, y, side * z]) + np.cos(k) * r * np.array([1, 0, 0]) + np.sin(k) * r * across for k in a]
    m.add(tube(loop, [thick, thick], 7, up=(0, 0, 1)), color, slot, **{**dict(line=0.5), **more, **RIGID})


@recipe("weapon_rubber_bow")
def rubber_bow(m):
    """Bendy plastic with a taped grip and a knob at each end for the band."""
    m.add(tube(both_ways(RUBBER), [0.040, 0.062, 0.082, 0.092, 0.082, 0.092, 0.082, 0.062, 0.040], 10, 56, 0.62, (0, 1, 0)), "ff8a5c", "gear", line=0.85, shine=0.55, shade=(0.88, 1.1), **RIGID)
    for s in (-1, 1):
        # A cuff where the limb leaves the grip, two bands painted around it, and the knob.
        m.add(mesh(ring((0, -0.072, s * 0.205), 0.074, 0.026, (0, 0.15 * s, 1)), (-0.12, -0.19, s * 0.205 - 0.06), (0.12, 0.05, s * 0.205 + 0.06), 0.022, 0.6), CREAM, line=0.6, **RIGID)
        for z, r in ((0.42, 0.076), (0.50, 0.074)):
            m.add(placed(tube([(np.cos(a) * r, on(RUBBER, z) + np.sin(a) * r * 0.70, s * z) for a in np.linspace(0, 2 * np.pi, 21)], [0.016, 0.016], 6, up=(0, 0, 1))), CREAM, line=0, shine=0.4, **RIGID)
        m.add(mesh(ball((0, 0.300, s * 0.855), 0.072), (-0.09, 0.21, s * 0.855 - 0.09), (0.09, 0.39, s * 0.855 + 0.09), 0.026, 0.7), RED, line=0.8, shine=0.8, **RIGID)
    for k in range(5):
        z = (k - 2) * 0.066
        m.add(mesh(ring((0, -0.055 - 0.0 * z, z), 0.066, 0.034, (0.0, 0.18, 1)), (-0.13, -0.18, z - 0.06), (0.13, 0.07, z + 0.06), 0.024, 0.55), "5a4a8c", "extra", line=0.55, **RIGID)
    # The rest the dart lies on.
    m.add(mesh(box((0.075, -0.075, 0.175), (0.050, 0.036, 0.020), 0.016), (0.0, -0.13, 0.13), (0.15, -0.02, 0.22), 0.020, 0.6), CREAM, line=0.55, **RIGID)


@recipe("weapon_hanger_bow")
def hanger_bow(m):
    """A padded coat hanger. Its hook makes a fine sight."""
    wide = [0.052, 0.084, 0.108, 0.116, 0.098, 0.116, 0.108, 0.084, 0.052]
    m.add(tube(both_ways(HANGER), wide, 12, 60, 1.0), "f29ac0", "gear", line=0.85, shine=0.25, shade=(0.86, 1.1), **RIGID)
    for s in (-1, 1):
        for z, r in ((0.17, 0.112), (0.33, 0.118), (0.49, 0.112)):
            around(m, HANGER, s * z, r, 0.016, CREAM, line=0.3)
        m.add(mesh(ball((0, 0.275, s * 0.735), 0.066), (-0.09, 0.19, s * 0.735 - 0.09), (0.09, 0.37, s * 0.735 + 0.09), 0.026, 0.7), GOLD, "trim", line=0.8, shine=0.9, **RIGID)
    hook = [(0, -0.16, 0), (0, -0.30, 0), (0, -0.37, 0.05), (0, -0.40, 0.15), (0, -0.50, 0.215), (0, -0.60, 0.15), (0, -0.605, 0.04), (0, -0.565, -0.02)]
    m.add(tube(hook, [0.030, 0.030], 9, 34), "c9d4e2", line=0.75, shine=0.95, **RIGID)
    m.add(mesh(ball((0, -0.565, -0.02), 0.040), (-0.05, -0.62, -0.07), (0.05, -0.51, 0.03), 0.020, 0.7), "c9d4e2", line=0.7, shine=0.9, **RIGID)
    # A ribbon where the hook leaves the padding.
    for s in (-1, 1):
        m.add(mesh(ball((0, -0.225, s * 0.085), (0.036, 0.055, 0.082)), (-0.05, -0.30, s * 0.085 - 0.10), (0.05, -0.15, s * 0.085 + 0.10), 0.022, 0.6), "6a4fb0", "extra", line=0.6, **RIGID)
    m.add(mesh(ball((0, -0.225, 0), 0.046), (-0.06, -0.29, -0.06), (0.06, -0.16, 0.06), 0.020, 0.7), "6a4fb0", "extra", line=0.6, **RIGID)


# ring heights and their radius; badge: (how far to the front, size); lights along the limbs
TRIMS = {
    "rubber_bow": dict(line=RUBBER, ring=[(0.60, 0.092)], badge=(-0.095, 0.115), lights=[0.33, 0.50, 0.68], front=0.075),
    "hanger_bow": dict(line=HANGER, ring=[(0.60, 0.098)], badge=(-0.110, 0.100), lights=[0.25, 0.41, 0.57], front=0.120),
}


def trim_1(m, name):
    """Polished rings near the tips."""
    t = TRIMS[name]
    for z, r in t["ring"]:
        for s in (-1, 1):
            around(m, t["line"], s * z, r, 0.027, "dfe7f0", "trim", line=0.6, shine=0.9)


def trim_2(m, name):
    """A golden target on both sides of the grip."""
    y, size = TRIMS[name]["badge"]
    for s in (-1, 1):
        for r, deep, color, slot in ((size, 0.105, GOLD, "trim"), (size * 0.66, 0.122, CREAM, "fixed"), (size * 0.36, 0.136, RED, "fixed")):
            m.add(facing(slab(oval(r, r, 14), 0.014, 0.008), (s * deep, y, 0), (s, 0, 0)), color, slot, line=0.5 if r == size else 0, shine=0.9, **RIGID)


def trim_3(m, name):
    """Little lights along the limbs."""
    t = TRIMS[name]
    for z in t["lights"]:
        for s in (-1, 1):
            for side in (-1, 1):
                m.add(facing(slab(outline("star", 0.046, 4, 0.45), 0.014, 0.008, 0.004), (side * t["front"] * 1.02, on(t["line"], z), s * z), (side, 0, 0)), "bff6ff", line=0.3, shine=1.95, shade=1.0, **RIGID)


for name in TRIMS:
    for part, f in (("_1", trim_1), ("_2", trim_2), ("_3", trim_3)):
        recipe("weapon_" + name + part, name)(f)


@recipe("charm_band_ball")
def band_ball(m):
    """Rubber bands wound around rubber bands."""
    m.add(placed(mesh(ball((0, 0, 0), 0.118), (-0.13,) * 3, (0.13,) * 3, 0.030, 0.6), DROP), "e8564f", line=1.3, shine=0.3, **HANG)
    for k, (axis, color) in enumerate([((1, 0.2, 0.1), "ffc93d"), ((0.1, 1, 0.3), "4aa8e8"), ((0.7, 0.7, -0.4), "6fcf6a"), ((-0.7, 0.6, 0.5), "ff8fb8"), ((0.3, -0.4, 1), "fff0d8"), ((0.9, -0.5, 0.5), "ff8a5c")]):
        m.add(placed(mesh(ring((0, 0, 0), 0.118 + 0.002 * k, 0.017, axis), (-0.15,) * 3, (0.15,) * 3, 0.022, 0.8), DROP), color, line=0, shine=0.35, **HANG)
