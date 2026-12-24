#!/usr/bin/env python3
"""The two joke items: a leek to fight with and a towel for the belt. They have a file of their own,
game/assets/looks/eggs_parts.res, which LookParts adds to the others.
   tools/looks/eggs.py            sculpts and packs them
   tools/looks/eggs.py out.png    only a picture"""
import os, subprocess, sys
import numpy as np
from charms import DROP, HANG, RIGID, flat
from extras import CREAM, GOLD, RED
from model import recipe
from shapes import *


def fade(v, low, high, a, b):
    t = np.clip((v[:, 1] - low) / (high - low), 0, 1)[:, None]
    return np.array(a) * (1 - t) + np.array(b) * t


@recipe("weapon_leek")
def leek(m):
    """White at the grip, green at the far end, with three proud leaves."""
    white, pale, green = (0.97, 0.98, 0.90), (0.68, 0.87, 0.52), (0.28, 0.66, 0.34)
    stalk = lathe([(0, -0.34), (0.088, -0.335), (0.108, -0.29), (0.088, -0.20), (0.076, 0.0), (0.078, 0.35), (0.092, 0.62), (0.070, 0.68), (0, 0.70)], 18, 50)
    m.add(stalk, fade(stalk[0], 0.05, 0.62, white, pale), line=0.85, shine=0.25, **RIGID)
    for k in range(7):      # a few short roots
        a = k * 2 * np.pi / 7
        m.add(tube([(np.sin(a) * 0.045, -0.33, np.cos(a) * 0.045), (np.sin(a) * 0.075, -0.39, np.cos(a) * 0.075), (np.sin(a + 0.5) * 0.085, -0.43, np.cos(a + 0.5) * 0.085)], [0.012, 0.010, 0.006], 5), "f3e6c4", line=0.35, **RIGID)
    for side, tall, out, lean in ((-1, 1.12, 0.34, 0.03), (1, 1.20, 0.30, -0.03), (-1, 1.36, 0.10, -0.05), (1, 0.98, 0.40, 0.05)):
        path = [(side * 0.02, 0.48, lean * 0.3), (side * 0.07, 0.72, lean), (side * out * 0.62, tall * 0.84, lean * 1.6), (side * out, tall, lean * 2.2)]
        leaf = tube(path, [0.075, 0.100, 0.082, 0.012], 8, steps=12, flat=0.24, up=(0, 0, 1))
        m.add(leaf, fade(leaf[0], 0.5, 1.0, pale, green), line=0.8, shine=0.2, **RIGID)
    # The market's rubber band takes the colour of how fine it is.
    m.add(lathe([(0.086, 0.36), (0.100, 0.365), (0.100, 0.425), (0.086, 0.43)], 18, 35), "ff6b52", "gear", line=0.5, shine=0.4, **RIGID)


@recipe("weapon_leek_1")
def leek_1(m):
    """A second band and a price tag on a string."""
    m.add(lathe([(0.080, 0.20), (0.094, 0.205), (0.094, 0.245), (0.080, 0.25)], 18, 35), "dfe7f0", "trim", line=0.5, shine=0.9, **RIGID)
    m.add(placed(slab([(-0.055, -0.075), (0.055, -0.075), (0.055, 0.045), (0.0, 0.085), (-0.055, 0.045)], 0.012, 0.004), (0.02, 0.13, 0.110), (6, 0, 12)), CREAM, line=0.5, **RIGID)


@recipe("weapon_leek_2")
def leek_2(m):
    """First prize at the village fair."""
    for s in (-1, 1):
        turn = (0, 0 if s > 0 else 180, 0)
        m.add(placed(slab(outline("star", 0.105, 9, 0.80), 0.020, 0.010), (0, 0.395, s * 0.100), turn), GOLD, "trim", line=0.55, shine=0.95, **RIGID)
        m.add(placed(slab(outline("circle", 0.052, steps=8), 0.032, 0.012, 0.005), (0, 0.395, s * 0.100), turn), RED, line=0, shine=0.8, **RIGID)


@recipe("weapon_leek_3")
def leek_3(m):
    """It glows with freshness."""
    for x, y, size in ((-0.30, 0.86, 0.060), (0.34, 0.90, 0.052), (0.02, 1.52, 0.066)):
        for turn in (0, 90):
            m.add(placed(slab(outline("star", size, 4, 0.4), 0.010, 0.005), (x, y, 0), (0, turn, 0)), "e2ffb0", line=0.35, shine=1.95, shade=1.0, **RIGID)


@recipe("charm_trusty_towel")
def towel(m):
    """A small towel over a ring, striped at the ends."""
    for z, long, tilt in ((0.030, 0.30, 5), (-0.030, 0.24, -5)):
        def cloth(y0, y1, half, color, grow=0.0):
            tall = (y1 - y0) / 2
            poly = [(-half, -tall), (half, -tall), (half, tall), (-half, tall)]
            m.add(placed(placed(slab(poly, 0.020 + grow, 0.004), (0, (y0 + y1) / 2, z)), DROP + [0, 0.12, 0], (tilt, 0, 0)), color, line=0.75 if grow == 0 else 0, **HANG)
        cloth(-long, 0.0, 0.125, "5cc7d6")
        for y in (-long + 0.035, -long + 0.085):
            cloth(y, y + 0.026, 0.127, CREAM, 0.004)
        for k in range(6):      # the fringe
            x = -0.105 + k * 0.042
            m.add(placed(tube([(x, -long, z), (x, -long - 0.035, z)], [0.010, 0.010], 5), DROP + [0, 0.12, 0], (tilt, 0, 0)), CREAM, line=0.35, **HANG)
    m.add(placed(lathe([(0, -0.140), (0.036, -0.138), (0.040, -0.12), (0.040, 0.12), (0.036, 0.138), (0, 0.140)], 14, 40), DROP + [0, 0.115, 0], (0, 0, 90)), "5cc7d6", line=0.75, **HANG)


if __name__ == "__main__":
    import eggs, model      # so that the recipes live in the module the workers know  # noqa: E401
    names = ["weapon_leek", "weapon_leek_1", "weapon_leek_2", "weapon_leek_3", "charm_trusty_towel"]
    model.build(names)
    if sys.argv[1:]:
        from PIL import Image
        from preview import draw
        sets = [(names[:1], -0.6, 1.7), (names[:4], -0.6, 1.7), (names[4:], -0.6, 0.1)]
        shots = [draw(sum((model.MODELS[n].pieces for n in s), []), 340, yaw, -8, low, high) for s, low, high in sets for yaw in (15, 80)]
        shots = [s if isinstance(s, Image.Image) else Image.fromarray(s) for s in shots]
        sheet = Image.new("RGB", (sum(s.width for s in shots), shots[0].height))
        x = 0
        for s in shots:
            sheet.paste(s, (x, 0)); x += s.width
        sheet.save(sys.argv[1])
        sys.exit()
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
    raw = os.path.join(root, "game/assets/looks/parts.raw")
    model.save(raw)
    code = subprocess.call([root + "/tools/run", "--headless", "res://dev/look_bake.tscn", "--", "--autopilot=none", "--into=eggs_parts.res"])
    os.remove(raw)
    sys.exit(code)
