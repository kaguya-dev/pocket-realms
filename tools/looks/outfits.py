"""The five armours. Each replaces the clothes on the upper body; _1 to _3 are added by rarity."""
import numpy as np
from extras import bow, CREAM, GOLD
from face import oval
from kaykit import Hero
from model import BONES, body_weights, mix, recipe, rgb
from shapes import *

WOOD, LEATHER = "b9794a", "7d4326"
_line = curve([(0, 0.42, 0), (0.30, 0.42, 0), (0.392, 0.50, 0), (0.392, 0.66, 0), (0.385, 0.82, 0), (0.355, 0.98, 0), (0.30, 1.12, 0), (0.22, 1.235, 0), (0, 1.25, 0)], 34)[:, :2]
FLAT = 0.90                         # bodies are a little flatter than round
_round_torso = turned(np.clip(_line, [0, 0], None))
torso = lambda p: _round_torso(p * [1, 1, 1 / FLAT]) * FLAT
HANDS = {side: Hero("Mage").part(f"Mage_Arm{side}") for side in ("Left", "Right")}


def around(deg, y, off=0.0, f=None):
    """A point on the body and the way it faces: 0 = front, 90 = the toy's left."""
    a = np.radians(deg); d = np.array([np.sin(a), 0, np.cos(a)]); c = np.array([0, y, 0])
    f, low, high = f or torso, 0.0, 1.0
    for _ in range(24):
        mid = (low + high) / 2
        low, high = (mid, high) if f((c + d * mid)[None])[0] < 0 else (low, mid)
    p = (c + d * low)[None]
    n = slope(f, p)[0]
    return p[0] + n * off, n


def body_mesh(f, h=0.045, keep=0.6, low=0.2):
    return mesh(f, (-0.62, low, -0.62), (0.62, 1.45, 0.62), h, keep)


def hands(m, color=None, slot="skin"):
    for side in ("Left", "Right"):
        part = HANDS[side]
        cell = np.floor(part["uv"] * [8, 4]).astype(int)
        skin = (cell[:, 0] == 7) & (cell[:, 1] == 2)
        tris = part["i"][skin[part["i"][:, 0]]]
        used, back = np.unique(tris, return_inverse=True)
        w = np.zeros((len(used), len(BONES)))
        np.add.at(w, (np.arange(len(used))[:, None], part["b"][used]), part["w"][used])
        m.add((part["v"][used], part["n"][used], back.reshape(-1, 3)), color or "f6c39f", slot, w, shade=(0.92, 1.04))


def sleeve(m, color, slot, to=0.72, r=(0.112, 0.108, 0.105), shade=(0.86, 1.06), start=0.13, line=1.0, h=0.044):
    f = lock([(start, 1.105, 0), ((start + to) / 2, 1.107, 0), (to, 1.107, 0)], r, steps=8)
    f = both(f, lambda p: p[:, 0] - to, k=0.02)
    piece = mesh(f, (0.0, 0.8, -0.35), (to + 0.05, 1.4, 0.35), h, 0.6)
    for part in (piece, flipped(piece)):
        m.add(part, color, slot, "body", shade=shade, line=line)


def cuff(m, x, r, wide, color, slot="fixed", shine=0.0, round=0.025, line=0.8):
    piece = mesh(can((x, 1.107, 0), r, wide, round, (1, 0, 0)), (x - wide - 0.02, 1.107 - r - 0.02, -r - 0.02), (x + wide + 0.02, 1.107 + r + 0.02, r + 0.02), 0.036, 0.6)
    for part in (piece, flipped(piece)):
        m.add(part, color, slot, "body", shine=shine, line=line)


def hips(m):
    """Trousers above the legs."""
    m.add(mesh(box((0, 0.475, 0), (0.30, 0.12, 0.24), 0.10), (-0.35, 0.3, -0.3), (0.35, 0.65, 0.3), 0.06, 0.6), "6d5a7a", "legs", mix_hips, shade=0.85)


def mix_hips(v):
    low = np.clip((0.50 - v[:, 1]) / 0.2, 0, 1) * 0.4
    side = np.clip(v[:, 0] / 0.15, -1, 1)
    return mix(v, hips=1 - low, upperleg_l=low * (0.5 + side / 2), upperleg_r=low * (0.5 - side / 2))


def belt(m, y, color, off=0.02, high=0.045, slot="fixed", f=None, shine=0.0, tilt=0.0):
    base = f or torso
    band = both(grow(base, off + 0.028), lambda p: np.abs(p[:, 1] - y - tilt * p[:, 0]) - high, k=0.02)
    band = carve(band, grow(base, off - 0.03))
    m.add(body_mesh(band, 0.040, 0.5), color, slot, "body", shade=(0.88, 1.06), shine=shine, line=0.9)


def buckle(m, spot, normal, size=0.085, slot="trim", color=GOLD):
    ring_ = mesh(carve(box((0, 0, 0), (size, size * 0.86, 0.022), 0.02), box((0, 0, 0), (size * 0.56, size * 0.44, 0.1), 0.012)), (-0.12, -0.12, -0.04), (0.12, 0.12, 0.04), 0.024, 0.7)
    m.add(facing(ring_, spot, normal), color, slot, "body", shine=0.9, line=0.6)
    m.add(facing(slab([(-0.012, -0.05), (0.012, -0.05), (0.012, 0.05), (-0.012, 0.05)], 0.012, 0.004), spot + normal * 0.012, normal, 90), color, slot, "body", shade=0.85, line=0.3)


def stitch(m, a, b, r=0.0125, color=CREAM, slot="fixed", bone="body", line=0.3, sway=0.0):
    m.add(tube([np.array(a), np.array(b)], [r, r], 5, flat=0.7), color, slot, bone, line=line, shade=1.0, sway=sway)


def disc(m, spot, normal, r, color, slot="fixed", shine=0.6, holes=2, roll=0.0, bone="body", line=0.45, sides=12, thick=0.018, shade=1.0, sway=0.0):
    """A sewing button."""
    rim = outline("circle", r, steps=sides)
    v = np.concatenate([np.column_stack([rim * q, np.full(sides, z)]) for q, z in ((1.0, -thick), (1.0, thick * 0.4), (0.76, thick))] + [np.array([[0, 0, thick]])])
    tri = [t for a in range(2) for k in range(sides) for b in [(k + 1) % sides] for t in ((a * sides + k, a * sides + b, (a + 1) * sides + k), (a * sides + b, (a + 1) * sides + b, (a + 1) * sides + k))]
    tri += [(3 * sides, 2 * sides + k, 2 * sides + (k + 1) % sides) for k in range(sides)]
    m.add(facing(soften(v, np.array(tri), 75), spot, normal), color, slot, bone, shine=shine, line=line, shade=shade, sway=sway)
    for k in range(holes):
        a = np.radians(roll + 360 * k / holes)
        at = np.array([np.cos(a) * r * 0.30, np.sin(a) * r * 0.30, thick + 0.0015])
        m.add(facing(placed((np.array([(0.0, 0, 0)] + [(np.cos(t) * r * 0.16, np.sin(t) * r * 0.16, 0) for t in np.linspace(0, 2 * np.pi, 7)[:-1]]), np.tile([0.0, 0, 1], (7, 1)), np.array([(0, 1 + j, 1 + (j + 1) % 6) for j in range(6)])), at), spot, normal), "2e1c38", "fixed", bone, line=0, shade=1.0, sway=sway)


def gem(m, spot, normal, r, color, slot="fixed", glow=1.6, bone="body", poly=None, line=0.5):
    m.add(facing(slab(poly if poly is not None else outline("circle", r, steps=8), r * 0.42, r * 0.38, r * 0.12), spot, normal), color, slot, bone, shine=glow, line=line, shade=(0.9, 1.15))


def shoulder(v):
    """Rides on the shoulder: half of the arm's swing, so it stays the right way up."""
    left = np.clip(0.5 + v[:, 0] * 20, 0, 1)
    return mix(v, chest=0.62, upperarm_l=0.38 * left, upperarm_r=0.38 * (1 - left))


# --- Felt Vest: thick, hand-stitched, over a linen shirt ---------------------------------------------

def _vest():
    coat = both(grow(torso, 0.052), lambda p: 0.47 - p[:, 1] - 0.10 * p[:, 0] ** 2, lambda p: p[:, 1] - 1.215, k=0.03)
    arms = twin(can((0.40, 1.10, 0), 0.165, 0.16, 0.05, (1, 0, 0)))
    v_neck = cut_out([(-0.020, 0.40), (0.020, 0.40), (0.020, 0.88), (0.17, 1.36), (-0.17, 1.36), (-0.020, 0.88)], 0.5, 0)
    return carve(coat, arms, both(v_neck, lambda p: 0.02 - p[:, 2]), grow(torso, -0.02), k=0.03)


@recipe("armor_felt_vest")
def felt_vest(m):
    hips(m); hands(m)
    m.add(body_mesh(both(grow(torso, 0.008), lambda p: 0.40 - p[:, 1]), 0.055, 0.5), "f1e3c4", "top", "body", shade=(0.80, 1.0))
    sleeve(m, "f1e3c4", "top", 0.70, (0.118, 0.122, 0.128), (0.86, 1.02))
    cuff(m, 0.70, 0.118, 0.035, "e2cfa6", "top")
    vest = _vest()
    m.add(body_mesh(vest, 0.040, 0.6), "6a9a5b", "gear", "body", shade=(0.84, 1.05))
    # Blanket stitches all along the edges.
    for deg in range(12, 349, 14):
        y = 0.47 + 0.10 * (0.39 * np.sin(np.radians(deg))) ** 2
        (a, _), (b, _) = around(deg, y + 0.02, 0.062), around(deg, y + 0.085, 0.060)
        stitch(m, a, b)
    for s in (-1, 1):
        for y in np.arange(0.56, 1.13, 0.085):
            x = 0.035 if y < 0.88 else 0.035 + (y - 0.88) * 0.32
            deg = np.degrees(np.arctan2(x + 0.012, 0.36)); wide = np.degrees(np.arctan2(x + 0.075, 0.36))
            stitch(m, around(s * deg, y, 0.060)[0], around(s * wide, y - 0.015, 0.060)[0])
        for k in range(9):          # around the armholes
            a = np.radians(-60 + 300 * k / 8 + 0)
            y, z = 1.10 + np.sin(a) * 0.19, np.cos(a) * 0.19
            if y > 1.17 or y < 0.88: continue
            p, n = around(s * np.degrees(np.arctan2(0.30, z)), y, 0.056)
            stitch(m, p, p + np.array([-s * 0.02, (y - 1.10) * 0.28, z * 0.28]))
    # Toggles, a pocket and a crooked heart patch.
    for y in (0.62, 0.78):
        p, n = around(0, y, 0.078)
        m.add(mesh(pill(p + [-0.055, 0.008, 0], p + [0.055, -0.008, 0], 0.024), p - 0.1, p + 0.1, 0.022, 0.7), WOOD, "trim", "body", line=0.6, shade=(0.8, 1.05), shine=0.3)
        for s in (-1, 1):
            stitch(m, p + [s * 0.03, 0, 0.004], around(s * 17, y, 0.062)[0], 0.011, LEATHER)
    p, n = around(-38, 0.66, 0.058)
    pocket = slab([(-0.085, 0.07), (-0.08, -0.05), (-0.045, -0.085), (0.045, -0.085), (0.08, -0.05), (0.085, 0.07)][::1], 0.018, 0.012)
    m.add(facing(pocket, p, n), "6a9a5b", "gear", "body", shade=(0.70, 0.80), line=0.55)
    p, n = around(33, 0.98, 0.060)
    m.add(facing(slab(outline("heart", 0.075), 0.016, 0.01, 0.006), p, n, -10), "e8636b", "fixed", "body", line=0.5)
    for a in np.radians([30, 100, 160, 215, 270, 325]):
        t = facing((np.array([[np.cos(a) * 0.052, np.sin(a) * 0.052, 0.022], [np.cos(a) * 0.088, np.sin(a) * 0.088, 0.010]]), np.zeros((2, 3)) + [0, 0, 1], np.zeros((0, 3), int)), p, n, -10)[0]
        stitch(m, t[0], t[1], 0.009)


@recipe("armor_felt_vest_1")
def felt_1(m):
    """A trimmed collar and embroidered flowers."""
    collar = both(grow(torso, 0.092), lambda p: 1.10 + 0.02 - p[:, 1] - 0.42 * p[:, 2], lambda p: p[:, 1] - 1.235, carve(lambda p: 0 * p[:, 0] - 1, both(cut_out([(-0.09, 1.0), (0.09, 1.0), (0.30, 1.5), (-0.30, 1.5)], 0.5), lambda p: 0.0 - p[:, 2])), k=0.025)
    m.add(body_mesh(collar, 0.036, 0.7), CREAM, "trim", "body", shade=(0.9, 1.05), line=0.8)
    for deg, y, r in ((-30, 0.99, 0.046), (150, 0.62, 0.050), (205, 0.62, 0.050), (178, 0.66, 0.060), (68, 0.60, 0.044)):
        p, n = around(deg, y, 0.062)
        for k in range(5):
            a = np.radians(72 * k + 18)
            m.add(facing(placed(slab(outline("circle", r * 0.52, steps=9), 0.010, 0.006), (np.cos(a) * r * 0.75, np.sin(a) * r * 0.75, 0)), p, n), "fff3d6", "trim", "body", line=0.3)
        m.add(facing(slab(outline("circle", r * 0.42, steps=9), 0.018, 0.006), p, n), "ffb43d", "fixed", "body", line=0)


def fluffy(path, r, amount=0.018):
    f = lock(path, [r, r], steps=len(path) * 2)
    return bumpy(f, lambda p: amount * np.sin(p[:, 0] * 44) * np.sin(p[:, 1] * 44) * np.sin(p[:, 2] * 44 + 1))


@recipe("armor_felt_vest_2")
def felt_2(m):
    """A fluffy hem and collar, and round shoulder pads."""
    hem = [around(d, 0.50, 0.055)[0] for d in range(6, 355, 16)]
    m.add(body_mesh(fluffy(hem, 0.052), 0.034, 0.6), CREAM, "fixed", "body", shade=(0.86, 1.03), line=0.8)
    pad = mesh(both(ball((0.33, 1.135, 0), (0.150, 0.125, 0.165)), lambda p: 1.10 - p[:, 1], k=0.03), (0.1, 1.0, -0.25), (0.55, 1.35, 0.25), 0.038, 0.7)
    for part in (pad, flipped(pad)):
        m.add(part, "6a9a5b", "gear", shoulder, shade=(0.95, 1.2))
    rim = mesh(bumpy(lambda p: ring((0.335, 1.115, 0), 0.155, 0.030)(p), lambda p: 0.006 * np.sin(np.arctan2(p[:, 2], p[:, 0] - 0.335) * 14)), (0.1, 1.0, -0.25), (0.6, 1.2, 0.25), 0.030, 0.6)
    for part in (rim, flipped(rim)):
        m.add(part, GOLD, "trim", shoulder, line=0.6, shine=0.7)


@recipe("armor_felt_vest_3")
def felt_3(m):
    """Glowing embroidered stars."""
    star = outline("star", 1.0, 5, 0.48)
    for deg, y, r in ((-24, 1.0, 0.0), (180, 0.92, 0.115), (140, 0.80, 0.065), (220, 0.80, 0.065), (152, 1.02, 0.050), (208, 1.02, 0.050), (75, 0.78, 0.075), (-75, 0.78, 0.075)):
        if r:
            p, n = around(deg, y, 0.058)
            m.add(facing(slab(star * r, 0.016, 0.008, 0.008), p, n, 8), "ffe58a", "fixed", "body", shine=1.9, line=0.4, shade=1.0)
    for s in (-1, 1):
        gem(m, np.array([s * 0.33, 1.262, 0.0]), np.array([s * 0.1, 1, 0.0]), 0.052, "ffd24d", glow=1.7, bone=shoulder)


# --- Button Mail: a long coat of overlapping buttons ----------------------------------------------------

BUTTONS = [("gear", 1.0), ("gear", 1.16), ("gear", 0.86), ("trim", 1.0), ("ff8f86", 1), ("7cc7e8", 1), ("ffe08a", 1), ("fbf1df", 1)]
mail = lambda p: join(torso, turned(np.clip(curve([(0, 0.34, 0), (0.36, 0.34, 0), (0.425, 0.40, 0), (0.41, 0.55, 0), (0.36, 0.70, 0), (0, 0.74, 0)], 16)[:, :2], [0, 0], None)), k=0.05)(p)


def coat_weights(v):
    w = body_weights(v)
    low = np.clip((0.52 - v[:, 1]) / 0.2, 0, 1) * 0.55
    side = np.clip(v[:, 0] / 0.25, -1, 1)
    legs = mix(v, hips=1 - low, upperleg_l=low * (0.5 + side / 2), upperleg_r=low * (0.5 - side / 2))
    t = np.clip((v[:, 1] - 0.5) / 0.15, 0, 1)[:, None]
    return w * t + legs * (1 - t)


@recipe("armor_button_mail")
def button_mail(m):
    rng = np.random.default_rng(11)
    hands(m)
    sleeve(m, "f1e3c4", "top", 0.70, (0.10, 0.108, 0.116), (0.86, 1.02), start=0.3)
    cuff(m, 0.70, 0.118, 0.035, "e2cfa6", "top")
    m.add(mesh(mail, (-0.5, 0.3, -0.5), (0.5, 1.3, 0.5), 0.055, 0.6), "8a6a4f", "gear", coat_weights, shade=(0.55, 0.66))
    sleeve(m, "8a6a4f", "gear", 0.46, (0.12, 0.135, 0.140), (0.55, 0.66))
    def sew(p, n, r):
        kind, tone = BUTTONS[rng.choice(len(BUTTONS), p=[0.27, 0.21, 0.20, 0.12, 0.05, 0.05, 0.05, 0.05])]
        color, slot = ("c49a6c", kind) if kind in ("gear", "trim") else (kind, "fixed")
        disc(m, p, n + [0, 0.22, 0], r, color, slot, 0.75, 2, rng.uniform(0, 180), coat_weights, shade=tone, sides=9)
    for row, y in enumerate((0.405, 0.525, 0.725, 0.845, 0.965, 1.07)):
        r = 0.082
        around_len = 2 * np.pi * (np.linalg.norm(around(90, y, 0, mail)[0][[0, 2]]) + 0.02)
        count = int(around_len / (r * 1.72))
        for k in range(count):
            deg = 360 * (k + 0.5 * (row % 2)) / count
            if y > 1.0 and 58 < (deg % 180) < 122: continue
            sew(*around(deg, y, 0.012, mail), r)
    for x in (0.30, 0.41):
        for k in range(7):
            a = np.radians(360 * (k + 0.5 * (x > 0.35)) / 7)
            for s in (-1, 1):
                n = np.array([0, np.sin(a), np.cos(a)])
                sew(np.array([s * x, 1.107, 0]) + n * 0.140, n + [s * 0.25, 0, 0], 0.066)
    belt(m, 0.625, LEATHER, 0.012, 0.042, f=mail)
    p, n = around(0, 0.625, 0.055, mail)
    disc(m, p, n, 0.095, "f0c14a", "trim", 0.9, 4, 45, thick=0.024, sides=16, line=0.7)
    m.add(mesh(ring((0, 1.165, 0.0), 0.235, 0.055), (-0.35, 1.05, -0.35), (0.35, 1.3, 0.35), 0.042, 0.7), "f1e3c4", "top", "chest", shade=(0.85, 1.05))


@recipe("armor_button_mail_1")
def mail_1(m):
    """One huge button on each shoulder, and thread over the chest."""
    for s in (-1, 1):
        disc(m, np.array([s * 0.345, 1.245, 0.0]), np.array([s * 0.35, 1, 0.0]), 0.165, "dfe7f0", "trim", 0.9, 4, 45, shoulder, thick=0.034, sides=18, line=0.85)
    for k, (a, b) in enumerate(((-24, 24), (24, -24))):
        path = [around(a + (b - a) * t, 0.75 + 0.27 * t, 0.052)[0] for t in np.linspace(0, 1, 7)]
        m.add(tube(path, [0.019, 0.019], 6), "ff6f73", "fixed", "body", line=0.45)


@recipe("armor_button_mail_2")
def mail_2(m):
    """A ruffled hem, knee guards made of buttons and a heavy collar chain."""
    v, tri, n = [], [], 60
    for h, off in ((0.385, 0.0), (0.33, 0.035), (0.265, 0.075)):
        for k in range(n):
            a = 2 * np.pi * k / n
            r = 0.415 + off + 0.030 * np.sin(a * 12) * (off / 0.075)
            v.append((np.sin(a) * r, h, np.cos(a) * r))
    for row in range(2):
        for k in range(n):
            a, b = row * n + k, row * n + (k + 1) % n
            tri += [(a, a + n, b), (b, a + n, b + n)]
    m.add(soften(np.array(v), np.array(tri), 70), GOLD, "trim", coat_weights, shade=(0.85, 1.05), shine=0.5, sway=0.05)
    for k in range(9):
        deg = -64 + 16 * k
        a = np.radians(deg)
        p = np.array([np.sin(a) * 0.325, 1.155 - 0.12 * np.cos(a * 1.2), np.cos(a) * 0.335 + 0.02])
        disc(m, p, np.array([np.sin(a), 0.35, np.cos(a)]), 0.050, "f0c14a", "trim", 0.9, 0, line=0.5, sides=10, bone="chest")


@recipe("armor_button_mail_3")
def mail_3(m):
    """A glowing jewel button over the heart, more at the back and shoulders."""
    for deg, y, r in ((0, 0.90, 0.115), (180, 0.88, 0.115)):
        p, n = around(deg, y, 0.050)
        disc(m, p, n, r, "f0c14a", "trim", 0.95, 0, line=0.7, sides=18, thick=0.026)
        gem(m, p + n * 0.030, n, r * 0.62, "57e0ff", glow=1.9, poly=outline("circle", r * 0.62, steps=8))
    for s in (-1, 1):
        n = np.array([s * 0.35, 1, 0.0]) / np.hypot(0.35, 1)
        gem(m, np.array([s * 0.345, 1.245, 0.0]) + n * 0.036, n, 0.070, "57e0ff", glow=1.9, bone=shoulder)


# --- Acorn Plate: a polished nut with acorn caps on the shoulders --------------------------------------

def scales(center, axis_up, rows=9, deep=0.012):
    """The cross-hatched skin of an acorn cap."""
    def by(p):
        q = (p - center) @ euler(axis_up)
        a, up = np.arctan2(q[:, 0], q[:, 2]), np.arctan2(q[:, 1], np.hypot(q[:, 0], q[:, 2]))
        return deep * (np.abs(np.sin(a * rows / 2 + up * 5)) + np.abs(np.sin(a * rows / 2 - up * 5)) - 1.1) * np.clip(np.cos(up) * 2.2, 0, 1)
    return by


def acorn_cap(m, at, turn, size, color="9a6236", slot="gear", bone="body", stem=True, tone=0.86):
    f = both(ball((0, 0, 0), (0.235, 0.180, 0.235)), lambda p: -0.015 - p[:, 1], k=0.045)
    v, n, i = mesh(bumpy(f, scales(np.zeros(3), (0, 0, 0), 12)), (-0.28, -0.08, -0.28), (0.28, 0.24, 0.28), 0.030, 0.75)
    q = np.array(v); a, up = np.arctan2(q[:, 0], q[:, 2]), np.arctan2(q[:, 1], np.hypot(q[:, 0], q[:, 2]))
    tone_ = tone * (0.86 + 0.20 * (np.abs(np.sin(a * 6 + up * 5)) + np.abs(np.sin(a * 6 - up * 5)) - 0.6))
    m.add(placed((v, n, i), at, turn, size), color, slot, bone, shade=tone_)
    m.add(placed(mesh(ring((0, -0.015, 0), 0.205, 0.040), (-0.27, -0.08, -0.27), (0.27, 0.06, 0.27), 0.036, 0.7), at, turn, size), color, slot, bone, shade=tone * 1.15, line=0.9)
    if stem:
        m.add(placed(tube([(0, 0.15, 0), (0.01, 0.22, 0.0), (0.04, 0.275, 0.01)], [0.036, 0.028, 0.034], 7, 6), at, turn, size), "6b4326", "fixed", bone, line=0.8)


CAP = lambda s: (s * 0.355, 1.165, 0)
LEAF = [(0, -0.17), (0.035, -0.12), (0.085, -0.115), (0.075, -0.055), (0.125, -0.02), (0.085, 0.03), (0.105, 0.085), (0.05, 0.095), (0.0, 0.155)]
LEAF = np.array(LEAF + [(-x, y) for x, y in LEAF[-2:0:-1]])


def leaf(m, spot, normal, size, color, slot="fixed", roll=0.0, bone="body", shine=0.3, line=0.6):
    m.add(facing(slab(LEAF * size, 0.014, 0.012 * size, 0.010), spot, normal, roll), color, slot, bone, shine=shine, line=line, shade=(0.85, 1.1))
    m.add(facing(slab(np.array([(-0.007, -0.15), (0.007, -0.15), (0.004, 0.11), (-0.004, 0.11)]) * size, 0.027, 0.002), spot, normal, roll), color, slot, bone, line=0, shade=0.7)


nut = join(grow(torso, 0.040), ball((0, 0.86, 0.02), (0.430, 0.34, 0.400)), k=0.08)


@recipe("armor_acorn_plate")
def acorn_plate(m):
    hips(m)
    hands(m, "8a5a3a", "fixed")
    sleeve(m, "5b4a3c", "top", 0.56, (0.10, 0.108, 0.108), (0.80, 1.0))
    shellf = both(nut, lambda p: 0.60 - p[:, 1], lambda p: p[:, 1] - 1.215, k=0.05)
    v, n, i = body_mesh(shellf, 0.044, 0.6)
    streaks = 0.06 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 14)
    m.add((v, n, i), "c57f3f", "gear", "body", shade=np.interp(v[:, 1], [0.6, 1.2], [0.86, 1.10]) + streaks, shine=0.28)
    ridge = [around(0, y, 0.004, nut)[0] for y in np.linspace(0.64, 1.10, 9)]
    m.add(tube(ridge, [0.012, 0.026, 0.026, 0.012], 7, flat=0.7, up=(1, 0, 0)), "c57f3f", "gear", "body", shade=1.12, line=0.5, shine=0.6)
    # Petal plates around the hips.
    for deg in range(0, 360, 40):
        p, nn = around(deg, 0.505, 0.050)
        petal = slab([(-0.115, 0.095), (-0.135, 0.0), (-0.085, -0.085), (0, -0.125), (0.085, -0.085), (0.135, 0.0), (0.115, 0.095)], 0.022, 0.018, 0.012)
        m.add(facing(petal, p + [0, -0.012 * (deg // 40 % 2), 0], nn + [0, -0.22, 0]), "9a6236", "gear", coat_weights, shade=(0.72, 0.92), line=0.8, shine=0.4)
    belt(m, 0.605, LEATHER, 0.036, 0.040)
    p, nn = around(0, 0.605, 0.078)
    leaf(m, p + [0, 0.0, 0.0], nn, 0.80, "7fa648", "trim", 0, line=0.7, shine=0.7)
    m.add(mesh(ring((0, 1.185, -0.01), 0.265, 0.058), (-0.35, 1.05, -0.36), (0.35, 1.3, 0.34), 0.042, 0.7), "9a6236", "gear", "chest", shade=(0.75, 0.95), shine=0.4)
    for s in (-1, 1):
        acorn_cap(m, CAP(s), (0, 0, -s * 8), 0.98, bone=shoulder)
        acorn_cap(m, (s * 0.635, 1.107, 0), (0, 0, s * 90), 0.63, stem=False)
        # Knee caps follow the lower legs.
        knee = mesh(ball((s * 0.171, 0.285, 0.115), (0.105, 0.095, 0.070)), (s * 0.171 - 0.12, 0.17, 0.02), (s * 0.171 + 0.12, 0.4, 0.2), 0.036, 0.7)
        m.add(knee, "c57f3f", "gear", "lowerleg.l" if s > 0 else "lowerleg.r", shine=0.7, line=0.8)


@recipe("armor_acorn_plate_1")
def plate_1(m):
    """Polished rims."""
    for s in (-1, 1):
        rim = mesh(ring((0, -0.03, 0), 0.222, 0.026), (-0.27, -0.08, -0.27), (0.27, 0.04, 0.27), 0.032, 0.6)
        m.add(placed(rim, CAP(s), (0, 0, -s * 8), 1.02), "dfe7f0", "trim", shoulder, shine=0.9, line=0.6)
        rim = placed(rim, (s * 0.635, 1.107, 0), (0, 0, s * 90), 0.66)
        m.add(rim, "dfe7f0", "trim", "body", shine=0.9, line=0.6)
    band = both(grow(nut, 0.020), lambda p: np.abs(p[:, 1] - 0.665) - 0.022, k=0.01)
    m.add(body_mesh(band, 0.034, 0.5), "dfe7f0", "trim", "body", shine=0.9, line=0.6)
    for deg in range(20, 360, 40):
        p, n = around(deg, 0.50, 0.075)
        m.add(facing(slab(outline("circle", 0.024, steps=8), 0.016, 0.008, 0.004), p, n), "dfe7f0", "trim", coat_weights, shine=0.9, line=0.3)


@recipe("armor_acorn_plate_2")
def plate_2(m):
    """A wreath of oak leaves on the chest and back."""
    for base in (0, 180):
        for s in (-1, 1):
            for k, (deg, y, roll) in enumerate(((10, 0.775, 62), (22, 0.86, 38), (27, 0.965, 10))):
                p, n = around(base + s * deg, y, 0.016, nut)
                leaf(m, p, n, 0.74, "f0c14a", "trim", -s * roll if base == 0 else -s * roll, shine=0.85)
    for s in (-1, 1):
        for turn, z in ((25, 0.10), (-25, -0.10)):
            leaf(m, np.array([s * 0.415, 1.305, z]), np.array([s * 0.45, 1, z * 3.0]), 0.74, "f0c14a", "trim", turn, shoulder, shine=0.85)


@recipe("armor_acorn_plate_3")
def plate_3(m):
    """Glowing amber in the chest, and a sprout on each shoulder."""
    for deg in (0, 180):
        p, n = around(deg, 0.915, 0.020, nut)
        m.add(facing(mesh(ring((0, 0, 0), 0.090, 0.020, (0, 0, 1)), (-0.12, -0.12, -0.03), (0.12, 0.12, 0.03), 0.028, 0.6), p, n), GOLD, "trim", "body", shine=0.9, line=0.6)
        m.add(facing(placed(slab(outline("circle", 0.080, steps=10), 0.032, 0.030, 0.014)), p, n), "ffa62b", "fixed", "body", shine=1.95, line=0.0, shade=(0.8, 1.2))
    for s in (-1, 1):
        at = np.array([s * 0.505, 1.365, 0.012])       # outside the ears
        m.add(tube([at + [-s * 0.04, -0.06, 0], at + [0, 0.0, 0], at + [s * 0.03, 0.06, 0]], [0.018, 0.014, 0.010], 6, 6), "8fd45a", "fixed", shoulder, line=0.6)
        for side in (-1, 1):
            blade = placed(mesh(ball((0.085, 0, 0), (0.085, 0.017, 0.046)), (-0.01, -0.03, -0.06), (0.18, 0.03, 0.06), 0.022, 0.8), at + [s * 0.03, 0.055, 0], (0, side * 90, 0), 1.0)
            blade = (blade[0] + np.stack([0 * blade[0][:, 0], np.abs(blade[0][:, 2] - at[2]) * 0.45, 0 * blade[0][:, 0]], 1), blade[1], blade[2])
            m.add(blade, "a6e86a", "fixed", shoulder, line=0.6, shine=1.35, sway=0.1)


# --- Ribbon Cloak: a light doublet under streaming ribbons --------------------------------------------

def ribbon_strip(path, wide, thick=0.012, sides=8, steps=16, up=(0, 0, 1)):
    return tube(path, wide, sides, steps, thick / np.mean(wide), up=up)


@recipe("armor_ribbon_cloak")
def ribbon_cloak(m):
    hips(m); hands(m)
    coat = both(grow(torso, 0.022), lambda p: 0.44 - p[:, 1] + 0.16 * np.abs(p[:, 0]) - 0.02, k=0.02)
    m.add(body_mesh(coat, 0.048, 0.6), "fbf1df", "top", "body", shade=(0.84, 1.02))
    sleeve(m, "fbf1df", "top", 0.70, (0.118, 0.13, 0.112), (0.86, 1.04))
    cuff(m, 0.70, 0.120, 0.026, "5aa9e0", "gear")
    for y in (0.72, 0.83, 0.94):
        for s in (-1, 1):           # laced front
            stitch(m, around(s * 13, y, 0.030)[0], around(-s * 13, y + 0.07, 0.030)[0], 0.017, "5aa9e0", "gear", line=0.4)
    belt(m, 0.60, "5aa9e0", 0.016, 0.055, "gear")
    # A scalloped capelet over the shoulders.
    v, tri, n, rows = [], [], 80, 7
    for row in range(rows):
        t = row / (rows - 1)
        for k in range(n):
            a = 2 * np.pi * k / n
            open_ = np.clip(1.0 - np.abs(np.angle(np.exp(1j * a))) / 0.35, 0, 1)
            scallop = 0.055 * np.abs(np.sin(a * 8)) * t ** 3
            x = np.sin(a) * np.interp(t, [0, 0.35, 0.7, 1], [0.215, 0.36, 0.475, 0.525])
            z = np.cos(a) * np.interp(t, [0, 0.35, 0.7, 1], [0.225, 0.305, 0.375, 0.415])
            y = np.interp(t, [0, 0.35, 0.7, 1], [1.275, 1.245, 1.115, 0.965]) - scallop + 0.03 * np.sin(a) ** 2 * t + 0.10 * open_ * t
            v.append((x, y, z))
    for row in range(rows - 1):
        for k in range(n):
            a, b = row * n + k, row * n + (k + 1) % n
            tri += [(a, a + n, b), (b, a + n, b + n)]
    v = np.array(v); q = soften(v, np.array(tri), 70)
    lined = np.where(q[0][:, 1] < 1.06, 1.18, 1.0)
    m.add(q, "5aa9e0", "gear", cloak_weights, shade=np.interp(q[0][:, 1], [0.92, 1.27], [0.90, 1.08]), sway=lambda p: np.clip(1.12 - p[:, 1], 0, 1) * 0.35)
    # Long ribbons down the back, light and dark in turn.
    tones = [("gear", 0.82), ("fixed", 1), ("gear", 1.05), ("trim", 1.0), ("gear", 1.05), ("fixed", 1), ("gear", 0.82)]
    for k, (slot, tone) in enumerate(tones):
        a = np.radians(180 + (k - 3) * 17)
        x, z = np.sin(a), np.cos(a)
        long_ = 0.20 + 0.055 * abs(k - 3) + 0.03 * (k % 2)
        path = [(x * 0.36, 1.12, z * 0.345), (x * 0.47, 0.88, z * 0.42), (x * 0.52, 0.58, z * 0.46), (x * 0.60, long_, z * 0.56)]
        side = np.array([np.cos(a), 0, -np.sin(a)])
        strip = ribbon_strip(path, [0.060, 0.074, 0.080, 0.070], 0.012, 8, 15, up=np.cross(side, (0, 1, 0)))
        m.add(strip, "fbf1df" if slot == "fixed" else "5aa9e0", slot, cloak_weights, shade=(tone * 0.88, tone * 1.05), line=0.8, sway=lambda p: np.clip((1.0 - p[:, 1]) / 0.8, 0, 1) ** 1.2 * 1.05)
    p, n = around(-62, 0.60, 0.06)
    bow(m, p, 0.72, "5aa9e0", "gear", "hips", tails=True, turn=(0, -62, 0), sway=0.05)


@recipe("armor_ribbon_cloak_bow")
def cloak_bow(m):
    """The big bow at the collar. Makes room when something else is worn there."""
    bow(m, (0, 1.135, 0.375), 1.25, "ff7f9f", "trim", "chest", tails=True, turn=(-10, 0, 0))


@recipe("armor_ribbon_cloak_bow_3")
def cloak_bow_3(m):
    gem(m, np.array([0, 1.135, 0.462]), np.array([0, 0.1, 1.0]), 0.055, "8af0ff", glow=1.95, bone="chest")


def cloak_weights(v):
    low = np.clip((0.95 - v[:, 1]) / 0.75, 0, 1)
    side = np.clip(v[:, 0] / 0.35, -1, 1)
    leg = 0.30 * low
    w = mix(v, chest=1 - 0.65 * low, hips=0.65 * low - leg, upperleg_l=leg * (0.5 + side / 2), upperleg_r=leg * (0.5 - side / 2))
    arm = np.clip((np.abs(v[:, 0]) - 0.30) / 0.25, 0, 1) * np.clip((v[:, 1] - 0.95) / 0.1, 0, 1) * 0.35
    for name, pick in (("upperarm.l", v[:, 0] > 0), ("upperarm.r", v[:, 0] < 0)):
        w[:, BONES.index(name)] += arm * pick * 0.6
    return w / w.sum(1)[:, None]


@recipe("armor_ribbon_cloak_1")
def cloak_1(m):
    """Arm ribbons and a piped capelet."""
    for s in (-1, 1):
        ring_ = [(s * 0.55, 1.107 + np.sin(a) * 0.128, np.cos(a) * 0.128) for a in np.linspace(0, 2 * np.pi, 19)]
        m.add(tube(ring_, [0.026, 0.026], 6), "ff7f9f", "trim", "body", line=0.6)
        for dz, end in ((-0.05, 0.74), (0.03, 0.82)):
            path = [(s * 0.55, 0.985, dz * 0.6), (s * 0.57, 0.88, dz - 0.03), (s * 0.55, end, dz - 0.05)]
            m.add(ribbon_strip(path, [0.030, 0.045, 0.045], 0.010, 6, 8), "ff7f9f", "trim", "body", line=0.6, sway=lambda p: np.clip((1.0 - p[:, 1]) * 2.6, 0, 0.8))
    edge = []
    for k in range(97):
        a = 2 * np.pi * k / 96
        open_ = np.clip(1.0 - np.abs(np.angle(np.exp(1j * a))) / 0.35, 0, 1)
        edge.append((np.sin(a) * 0.528, 0.965 - 0.055 * np.abs(np.sin(a * 8)) + 0.03 * np.sin(a) ** 2 + 0.10 * open_, np.cos(a) * 0.418))
    m.add(tube(edge, [0.016, 0.016], 5), "ff7f9f", "trim", cloak_weights, line=0.6, sway=lambda p: np.clip(1.12 - p[:, 1], 0, 1) * 0.35)


@recipe("armor_ribbon_cloak_2")
def cloak_2(m):
    """Bows on the shoulders and rosettes on the capelet."""
    for s in (-1, 1):
        bow(m, (s * 0.345, 1.300, 0.02), 0.95, "ff7f9f", "trim", shoulder, turn=(-62, 0, -s * 8))
    for deg in (110, 147, 213, 250):
        a = np.radians(deg)
        p, n = np.array([np.sin(a) * 0.485, 1.09, np.cos(a) * 0.385]), np.array([np.sin(a), 0.5, np.cos(a)])
        for r, c, h in ((0.062, "ff7f9f", 0.010), (0.040, "fbf1df", 0.020), (0.018, "ffd04f", 0.028)):
            m.add(facing(slab(oval(r, r, 14), h, 0.006), p, n), c, "trim" if r > 0.05 else "fixed", cloak_weights, line=0.4 if r > 0.05 else 0, sway=0.02)


@recipe("armor_ribbon_cloak_3")
def cloak_3(m):
    """Glowing ribbon ends and a jewelled bow."""
    for k in range(7):
        a = np.radians(180 + (k - 3) * 17)
        x, z = np.sin(a), np.cos(a)
        long_ = 0.20 + 0.055 * abs(k - 3) + 0.03 * (k % 2)
        star = facing(slab(outline("star", 0.066, 5, 0.5), 0.016, 0.008, 0.006), (x * 0.60, long_ - 0.01, z * 0.575), (x, 0.1, z))
        m.add(star, "fff0a0", "fixed", cloak_weights, shine=1.95, line=0.45, sway=1.05, shade=1.0)
    for s in (-1, 1):
        gem(m, np.array([s * 0.36, 1.355, 0.045]), np.array([s * 0.2, 1, 0.35]), 0.038, "8af0ff", glow=1.95, bone=shoulder)


# --- Patchwork Robe: a real robe, down to the boots --------------------------------------------------------

PATCHES = [("gear", 1.0), ("gear", 0.84), ("gear", 1.14), ("top", 1.0), ("f2b45c", 1), ("e9797b", 1), ("7fbfae", 1), ("f4e3c0", 1)]
ROBE = curve([(0.235, 1.235, 0), (0.33, 1.13, 0), (0.385, 0.95, 0), (0.392, 0.74, 0), (0.395, 0.62, 0), (0.445, 0.48, 0), (0.52, 0.30, 0), (0.580, 0.135, 0)], 24)[:, :2]


def robe_at(deg, y, off=0.0):
    """A spot on the robe: soft folds open toward the hem."""
    a = np.radians(deg)
    r = np.interp(-y, -ROBE[:, 1], ROBE[:, 0])
    fold = np.clip((0.60 - y) / 0.45, 0, 1)
    r = r + 0.026 * fold * np.sin(a * 9) + off
    return np.array([np.sin(a) * r, y, np.cos(a) * r * (0.90 + 0.04 * fold)])


def robe_weights(v):
    """The skirt goes with the legs, a little lazily, so knees push it instead of poking through."""
    w = body_weights(v, ["hips", "spine", "chest", "upperarm.l", "upperarm.r"])
    low = np.clip((0.60 - v[:, 1]) / 0.38, 0, 1)
    side = np.clip(v[:, 0] / 0.42, -1, 1)
    side = np.sign(side) * np.abs(side) ** 0.8
    leg = 0.74 * low
    legs = mix(v, hips=1 - leg, upperleg_l=leg * (0.5 + side / 2), upperleg_r=leg * (0.5 - side / 2))
    t = np.clip((v[:, 1] - 0.55) / 0.12, 0, 1)[:, None]
    return w * t + legs * (1 - t)


def flow(v):
    return np.clip((0.62 - v[:, 1]) / 0.5, 0, 1) ** 1.3 * 0.42


@recipe("armor_patchwork_robe")
def patchwork_robe(m):
    rng = np.random.default_rng(23)
    hands(m)
    rows = [1.235, 1.02, 0.82, 0.625, 0.455, 0.285, 0.135]
    cols = 9
    last = {}
    for r in range(len(rows) - 1):
        shift = 20 if r % 2 else 0
        for c in range(cols):
            choices = [k for k in range(len(PATCHES)) if k not in (last.get((r, c - 1)), last.get((r - 1, c)), last.get((r - 1, (c + 1) % cols)), last.get((r, 0)) if c == cols - 1 else None)]
            weight = np.array([0.20, 0.17, 0.17, 0.14, 0.09, 0.08, 0.08, 0.07])[choices]
            kind = rng.choice(choices, p=weight / weight.sum()); last[(r, c)] = kind
            name, tone = PATCHES[kind]
            slot, color = (name, {"gear": "7d62c4", "top": "4f8fd0"}[name]) if name in ("gear", "top") else ("fixed", name)
            a0, a1, y0, y1 = c * 40 + shift, (c + 1) * 40 + shift, rows[r], rows[r + 1]
            nu, nv = 6, 4
            v = [robe_at(a0 + (a1 - a0) * u / nu, y0 + (y1 - y0) * t / nv) for t in range(nv + 1) for u in range(nu + 1)]
            tri = []
            for t in range(nv):
                for u in range(nu):
                    a, b = t * (nu + 1) + u, t * (nu + 1) + u + 1
                    tri += [(a, a + nu + 1, b), (b, a + nu + 1, b + nu + 1)]
            v = np.array(v)
            e = 1e-3        # normals of the whole robe, so patches do not show as facets
            deg = np.degrees(np.arctan2(v[:, 0], v[:, 2] / 0.92))
            n = []
            for t in range(nv + 1):
                for u in range(nu + 1):
                    d, y = a0 + (a1 - a0) * u / nu, y0 + (y1 - y0) * t / nv
                    du = robe_at(d + 0.5, y) - robe_at(d - 0.5, y); dv = robe_at(d, min(y + 0.01, 1.235)) - robe_at(d, max(y - 0.01, 0.135))
                    k = np.cross(du, dv); n.append(k / np.linalg.norm(k))
            shade = np.interp(v[:, 1], [0.13, 0.62, 1.2], [0.82, 0.98, 1.05]) * tone
            m.add((v, np.array(n), np.array(tri)), color, slot, robe_weights, shade=shade, sway=flow)
            if c % 1 == 0:          # big loving stitches over the seams
                for u in (0.18, 0.5, 0.82):
                    d = a0 + (a1 - a0) * u
                    if r > 0 and rows[r] != 0.625:
                        stitch(m, robe_at(d - 2, y0 + 0.024, 0.006), robe_at(d + 2, y0 - 0.024, 0.006), 0.0105, bone=robe_weights, sway=flow, line=0.25)
                for t in (0.25, 0.7):
                    y = y0 + (y1 - y0) * t
                    stitch(m, robe_at(a0 - 3.4, y + 0.008, 0.006), robe_at(a0 + 3.4, y - 0.008, 0.006), 0.0105, bone=robe_weights, sway=flow, line=0.25)
    hem = [robe_at(d, 0.135, 0.004) for d in np.linspace(0, 360, 73)]
    m.add(tube(hem, [0.026, 0.026], 6), "f4e3c0", "trim", robe_weights, sway=flow, line=0.7)
    # Wide sleeves that open toward the hands.
    line = [(0.13, 0.105), (0.30, 0.122), (0.48, 0.150), (0.62, 0.185), (0.705, 0.205)]
    prof = [(r, x) for x, r in line] + [(0.180, 0.700), (0.10, 0.55)]
    v, n, i = lathe([(r, x) for r, x in prof], 20, 60)
    tone = np.where((np.floor(v[:, 1] / 0.145) + np.floor(np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi) * 5)) % 2 > 0, 1.0, 1.0)
    piece = (np.stack([v[:, 1], 1.107 + v[:, 0] * 1.0 - 0.05 * np.clip((v[:, 1] - 0.3) / 0.4, 0, 1) * (v[:, 0] < 0) , -v[:, 2]], 1), np.stack([n[:, 1], n[:, 0], -n[:, 2]], 1), i)
    det = np.cross(piece[0][i[:, 1]] - piece[0][i[:, 0]], piece[0][i[:, 2]] - piece[0][i[:, 0]])
    if (det * piece[1][i[:, 0]]).sum() < 0: piece = (piece[0], piece[1], i[:, ::-1])
    for part in (piece, flipped(piece)):
        m.add(part, "7d62c4", "gear", "body", shade=(0.80, 1.05), sway=lambda q: np.clip((np.abs(q[:, 0]) - 0.45) * 0.5, 0, 0.1))
    for s in (-1, 1):
        ring_ = [(s * 0.706, 1.107 + np.sin(a) * 0.205 - 0.05 * (np.sin(a) < 0), np.cos(a) * 0.205) for a in np.linspace(0, 2 * np.pi, 25)]
        m.add(tube(ring_, [0.022, 0.022], 6), "f4e3c0", "trim", "body", line=0.7, sway=0.1)
        for (x, a, color) in ((0.42, 35, "f2b45c"), (0.52, 200, "e9797b"), (0.34, 120, "7fbfae")):
            t = np.radians(a); rr = np.interp(x, [q[0] for q in line], [q[1] for q in line])
            nn = np.array([-0.15 * s, np.sin(t), np.cos(t)]); p = np.array([s * x, 1.107 + np.sin(t) * rr, np.cos(t) * rr])
            m.add(facing(slab([(-0.062, -0.055), (0.058, -0.062), (0.064, 0.056), (-0.056, 0.062)], 0.012, 0.008), p, nn, 12), color, "fixed", "body", line=0.4)
    # Cowl and a rope belt with a tassel.
    m.add(mesh(lambda p: ring((0, 0, 0), 0.270, 0.080)(((p - [0, 1.205, -0.015]) @ euler((10, 0, 0))) * [1, 0.85, 1]), (-0.45, 1.05, -0.45), (0.45, 1.4, 0.45), 0.044, 0.7), "7d62c4", "gear", "chest", shade=(0.72, 0.98))
    for dy, ph in ((0.0, 0.0), (0.0, np.pi)):
        rope = [robe_at(d, 0.625 + 0.017 * np.cos(np.radians(d) * 16 + ph), 0.020 + 0.017 * np.sin(np.radians(d) * 16 + ph)) for d in np.linspace(0, 360, 129)]
        m.add(tube(rope, [0.021, 0.021], 5), "f4e3c0", "trim", "hips", line=0.5, shade=0.98 if ph else 1.05)
    knot = robe_at(18, 0.625, 0.045)
    m.add(mesh(ball(knot, 0.050), knot - 0.06, knot + 0.06, 0.030, 0.8), "f4e3c0", "trim", "hips", line=0.7)
    for dx, end in ((-0.03, 0.40), (0.05, 0.34)):
        tip = np.array([knot[0] + dx, end, knot[2] + 0.06])
        loose = lambda p: np.clip((0.62 - p[:, 1]) * 1.5, 0, 0.4)
        m.add(tube([knot, (knot + tip) / 2 + [0, 0, 0.02], tip], [0.017, 0.017], 5, 6), "f4e3c0", "trim", robe_weights, line=0.5, sway=loose)
        m.add(placed(lathe([(0, -0.085), (0.040, -0.080), (0.032, -0.02), (0.020, 0.012), (0, 0.02)], 9), tip), "f4e3c0", "trim", robe_weights, line=0.6, sway=0.4, shade=(0.8, 1.05))


@recipe("armor_patchwork_robe_1")
def robe_1(m):
    """A trimmed front and moon and star patches."""
    for s in (-1, 1):
        path = [robe_at(s * 9, y, 0.008) for y in np.linspace(1.10, 0.15, 20)]
        m.add(tube(path, [0.022, 0.022], 6, flat=0.6), "dfe7f0", "trim", robe_weights, line=0.5, sway=flow)
    t = np.linspace(np.radians(-125), np.radians(125), 14)
    moon = np.concatenate([np.stack([-np.cos(t), np.sin(t)], 1), (np.stack([-np.cos(t) * 0.80 + 0.40, np.sin(t) * 0.80], 1))[::-1]]) * [-1, 1]
    for deg, y, r, shape in ((52, 0.40, 0.085, "star"), (-52, 0.42, 0.085, "moon"), (180, 0.42, 0.105, "moon"), (128, 0.36, 0.075, "star"), (-128, 0.36, 0.075, "star")):
        p = robe_at(deg, y, 0.010); a = np.radians(deg); n = np.array([np.sin(a), 0.28, np.cos(a)])
        poly = outline("star", 1.0, 5, 0.5) if shape == "star" else moon
        piece = mesh(cut_out(poly * r, 0.014, 0.008), (-r - 0.02, -r - 0.02, -0.03), (r + 0.02, r + 0.02, 0.03), 0.018, 0.5)
        m.add(facing(piece, p, n, 12), "dfe7f0", "trim", robe_weights, line=0.45, shine=0.6, sway=flow)


@recipe("armor_patchwork_robe_2")
def robe_2(m):
    """A mantle over the shoulders with golden tassels."""
    v, tri, n, rows = [], [], 64, 6
    for row in range(rows):
        t = row / (rows - 1)
        for k in range(n):
            a = 2 * np.pi * k / n
            points_ = 0.070 * (1 - np.abs(((a / (2 * np.pi) * 8) % 1) * 2 - 1)) * t ** 2
            v.append((np.sin(a) * np.interp(t, [0, 0.4, 1], [0.25, 0.39, 0.500]), np.interp(t, [0, 0.4, 1], [1.262, 1.225, 1.045]) - points_, np.cos(a) * np.interp(t, [0, 0.4, 1], [0.25, 0.335, 0.405])))
    for row in range(rows - 1):
        for k in range(n):
            a, b = row * n + k, row * n + (k + 1) % n
            tri += [(a, a + n, b), (b, a + n, b + n)]
    q = soften(np.array(v), np.array(tri), 70)
    m.add(q, "7d62c4", "gear", cloak_weights, shade=np.interp(q[0][:, 1], [0.97, 1.26], [1.22, 1.0]), sway=lambda p: np.clip(1.12 - p[:, 1], 0, 1) * 0.2)
    rim = [v[(rows - 1) * n + k % n] for k in range(n + 1)]
    m.add(tube(rim, [0.018, 0.018], 5), GOLD, "trim", cloak_weights, line=0.6, shine=0.7)
    for k in range(8):
        tip = np.array(v[(rows - 1) * n + k * 8 + 4])
        m.add(mesh(ball(tip - [0, 0.028, 0], 0.030), tip - [0.04, 0.07, 0.04], tip + 0.03, 0.022, 0.8), GOLD, "trim", cloak_weights, line=0.5, shine=0.8)


@recipe("armor_patchwork_robe_3")
def robe_3(m):
    """Patches that hum with light."""
    for k, (deg, y, r) in enumerate(((22, 0.24, 0.060), (75, 0.27, 0.070), (150, 0.25, 0.060), (-150, 0.25, 0.060), (-75, 0.27, 0.070), (-22, 0.24, 0.060), (90, 0.50, 0.050), (-90, 0.50, 0.050), (180, 0.80, 0.085))):
        p = robe_at(deg, y, 0.012); a = np.radians(deg); n = np.array([np.sin(a), 0.25, np.cos(a)])
        poly = outline("star", r, 4, 0.42) if k % 2 == 0 else outline("circle", r * 0.62, steps=10)
        m.add(facing(slab(poly, 0.014, 0.008, 0.006), p, n), ["8ff3ff", "fff0a0", "ffa9de"][k % 3], "fixed", robe_weights, shine=1.95, line=0.4, sway=flow, shade=1.0)
    gem(m, np.array([0, 1.16, 0.385]), np.array([0, 0.35, 1.0]), 0.070, "8ff3ff", glow=1.95, bone="chest")
    m.add(facing(mesh(ring((0, 0, 0), 0.076, 0.018, (0, 0, 1)), (-0.1, -0.1, -0.03), (0.1, 0.1, 0.03), 0.024, 0.6), (0, 1.16, 0.385), (0, 0.35, 1.0)), GOLD, "trim", "chest", shine=0.9, line=0.6)


def facing_dots(count):
    """Where the pips of a die go."""
    return {1: [(0, 0)], 3: [(-1, -1), (0, 0), (1, 1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}[count]
