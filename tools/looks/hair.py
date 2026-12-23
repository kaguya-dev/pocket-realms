"""Hair. Every style also gets a "_hat" version that lies flat under a brim, and a "_crown" version
that is gathered inside an open crown."""
import numpy as np
from face import MID, reach, skull
from model import recipe
from shapes import *

LOW, HIGH = (-0.85, 0.75, -1.05), (0.85, 2.75, 0.72)
STYLES = {}


def scalp(thick=0.055, front=1.93, side=1.56, back=1.30, sideburn=1.50, k=0.018):
    """A layer of hair on the skull. The numbers are how low it reaches."""
    def edge(p):
        around = np.degrees(np.arctan2(np.abs(p[:, 0]), p[:, 2]))
        low = np.interp(around, [0, 38, 58, 78, 100, 125, 180], [front, front - 0.02, sideburn + 0.12, sideburn, side, back + 0.05, back])
        return (low - p[:, 1]) * 0.8
    return both(grow(skull, thick), edge, k=k)


def strand(*spots, fat, flat=None):
    """A lock lying on the skull: spots are (yaw, pitch, height above the skin)."""
    pts = [reach(*s) for s in spots]
    return lock(pts, fat, steps=12, flat=flat)


def combed(count, deep=0.010, twist=0.0):
    """Grooves running down from the crown."""
    def by(p):
        a = np.arctan2(p[:, 0], p[:, 2] + 0.05) + twist * p[:, 1]
        away = np.clip(np.hypot(p[:, 0], p[:, 2]) * 4 - 0.4, 0, 1)
        return deep * (np.abs(np.sin(a * count / 2)) * 2 - 1.2) * away
    return by


def loose(v):
    """Locks that hang free move a little; hair on the skull does not."""
    away = np.clip((skull(v) - 0.12) / 0.35, 0, 1)
    hangs = np.clip((1.25 - v[:, 1]) / 0.5, 0, 1)
    return 0.30 * np.maximum(away, hangs) ** 1.3


def in_crown(p):
    """The room a crown leaves: a well inside its band, and open space under it."""
    q = (p - [0, 1.80, 0]) @ euler((-10.2, 0, 0))
    return np.minimum(np.hypot(q[:, 0], q[:, 2]) - 0.535, q[:, 1] - 0.085)


def style(name, h=0.036, keep=0.6, low=LOW, high=HIGH):
    def keep_it(f):
        STYLES[name] = f
        recipe("hair_" + name, f, False, h, keep, low, high)(grown)
        recipe("hair_" + name + "_hat", f, True, h, keep, low, high)(grown)
        recipe("hair_" + name + "_crown", f, "crown", h, keep, low, high)(grown)
        return f
    return keep_it


def grown(m, f, hat, h, keep, low, high):
    shape, *extra = f(hat) if f.__code__.co_argcount else f()
    if hat == "crown":
        shape = both(shape, in_crown, k=0.02)
        extra = [e for e in extra if e[2] or e[0][0][:, 1].min() > 2.1]
    elif hat:
        # Nothing above the hat's edge, and thin where the band sits.
        edge = lambda p: p[:, 1] - 1.80 - 0.18 * p[:, 2]
        near = lambda p: skull(p) - 0.050 - 3.5 * np.maximum(1.62 - p[:, 1], 0)
        if f.__name__ != "mohawk":       # a little hairline peeks out under the brim, so nobody looks bald
            wave = lambda p: 0.030 * np.abs(np.sin(p[:, 0] * 13 + 0.6))
            peek = both(bumpy(grow(skull, 0.032), wave), lambda p: 1.815 + 0.022 * np.sin(p[:, 0] * 13 + 0.6) - p[:, 1], lambda p: 0.10 - p[:, 2], k=0.015)
            shape = join(shape, peek, k=0.02)
        shape = both(shape, edge, near, k=0.02)
        extra = [e for e in extra if e[2]]
    v, n, i = mesh(shape, low, high, h, keep)
    if len(v):
        # Darker at the tips and in the grooves, lighter where light would hit the crown.
        bright = np.interp(v[:, 1], [1.0, 1.5, 2.0, 2.3], [0.80, 0.92, 1.0, 1.08]) + 0.05 * n[:, 1]
        m.add((v, n, i), slot="hair", shade=bright, sway=loose)
    for piece, look, _ in extra:
        m.add(piece, sway=loose, **look)


@style("short")
def short():
    cap = bumpy(scalp(0.055, 1.98, 1.60, 1.36, 1.56), combed(13, 0.009))
    fringe = [strand((-32, 58, 0.05), (-5, 46, 0.075), (14, 33, 0.06), (30, 20, 0.035), fat=[0.07, 0.115, 0.095, 0.02]),
              strand((-40, 52, 0.04), (-22, 36, 0.065), (-6, 24, 0.055), (8, 15, 0.04), fat=[0.07, 0.10, 0.08, 0.015]),
              strand((-34, 50, 0.03), (-42, 30, 0.05), (-46, 14, 0.045), (-40, 2, 0.03), fat=[0.08, 0.095, 0.07, 0.015]),
              strand((10, 55, 0.04), (34, 38, 0.06), (50, 18, 0.045), (54, 2, 0.03), fat=[0.08, 0.10, 0.075, 0.015])]
    crown = [strand((x, 84, 0.02), (x + 20, 70, 0.075), (x + 34, 54, 0.05), fat=[0.05, 0.075, 0.012]) for x in (125, 185, 245)]
    return (join(cap, *fringe, *crown, k=0.035),)


@style("swept")
def swept():
    cap = bumpy(scalp(0.06, 1.95, 1.60, 1.34, 1.55), combed(15, 0.008))
    waves = [strand((x, 24 - abs(x) * 0.12, 0.02), (x * 0.95, 42, 0.12), (x * 0.9, 66, 0.12), (x * 0.4 + 180 * 0, 88, 0.06), fat=[0.035, 0.095, 0.10, 0.05]) for x in (-46, -24, 0, 24, 46)]
    tail = [strand((180 + x, 60, 0.06), (180 + x, 25, 0.07), (180 + x, -10, 0.06), (180 + x * 1.1, -32, 0.10), fat=[0.08, 0.10, 0.09, 0.012]) for x in (-44, -15, 15, 44)]
    return (join(cap, *waves, *tail, k=0.045),)


@style("bob")
def bob():
    around = lambda p: np.degrees(np.arctan2(np.abs(p[:, 0]), p[:, 2]))
    bell = join(grow(skull, 0.075), ball((0, 1.50, -0.06), (0.60, 0.40, 0.55)), k=0.12)
    edge = lambda p: (np.interp(around(p), [0, 40, 50, 180], [1.80, 1.79, 1.19, 1.17]) - p[:, 1]) * 0.7
    bell = both(bell, edge, k=0.05)
    bell = carve(bell, both(box((0, 1.40, 0.62), (0.37, 0.415, 0.42), 0.10)), k=0.05)
    return (bumpy(bell, combed(17, 0.011)),)


def over_ears():
    """A lock down each side, over the tips of the ears."""
    return [lock([(s * 0.46, 1.84, 0.02), (s * 0.52, 1.60, 0.02), (s * 0.525, 1.40, -0.02), (s * 0.50, 1.18, -0.10), (s * 0.45, 0.98, -0.18)], [0.06, 0.12, 0.125, 0.10, 0.015]) for s in (-1, 1)]


@style("long", low=(-0.85, 0.55, -0.85))
def long():
    cap = scalp(0.07, 1.96, 1.40, 1.25, 1.45)
    part = [strand((s * 4, 62, 0.05), (s * 26, 44, 0.075), (s * 46, 22, 0.065), (s * 60, -4, 0.06), (s * 64, -32, 0.08), fat=[0.07, 0.115, 0.11, 0.085, 0.015]) for s in (-1, 1)]
    fall = [lock([(x, 1.80, -0.36 + abs(x) * 0.25), (x * 1.12, 1.40, -0.44 + abs(x) * 0.28), (x * 1.18, 1.05, -0.47 + abs(x) * 0.3), (x * 1.02, 0.72 + abs(x) * 0.15, -0.44 + abs(x) * 0.25)], [0.15, 0.155, 0.13, 0.025]) for x in (-0.42, -0.22, 0.0, 0.22, 0.42)]
    return (join(bumpy(cap, combed(15, 0.008)), *part, *fall, *over_ears(), k=0.05),)


@style("long_tucked", low=(-0.85, 0.75, -0.85))
def long_tucked():
    """Long hair drawn over the shoulders, so there is room for things on the back."""
    cap = scalp(0.07, 1.96, 1.40, 1.27, 1.45)
    part = [strand((s * 4, 62, 0.05), (s * 26, 44, 0.075), (s * 46, 22, 0.065), (s * 60, -4, 0.06), (s * 64, -32, 0.08), fat=[0.07, 0.115, 0.11, 0.085, 0.015]) for s in (-1, 1)]
    front = [lock([(s * 0.44, 1.62, -0.10), (s * 0.50, 1.36, 0.02), (s * 0.43, 1.16, 0.20), (s * 0.33, 0.98, 0.37), (s * 0.30, 0.84, 0.42)], [0.10, 0.135, 0.12, 0.095, 0.015], steps=18) for s in (-1, 1)]
    return (join(bumpy(cap, combed(15, 0.008)), *part, *front, k=0.05),)


def tie(c, r, axis, color="fixed"):
    return (soften_ring(c, r, axis), dict(color="ff6b8a", slot="extra", shade=1.0), True)


def soften_ring(c, r, axis):
    return mesh(ring(c, r, 0.032, axis), np.array(c) - r - 0.05, np.array(c) + r + 0.05, 0.03, 0.8)


@style("ponytail", low=(-0.7, 0.7, -1.2))
def ponytail(hat):
    down = 0.33 if hat is True else 0.0         # tied lower to clear a brim
    cap = bumpy(scalp(0.055, 1.95, 1.60, 1.36, 1.55), combed(17, 0.008))
    tail = lock([(0, 1.86 - down, -0.42), (0, 1.90 - down, -0.66), (0, 1.62 - down * 0.8, -0.84), (0, 1.30 - down * 0.6, -0.80), (0, 1.05 - down * 0.5, -0.90)], [0.07, 0.14, 0.175, 0.135, 0.015], steps=18)
    side = [lock([(s * 0.05, 1.80 - down, -0.66), (s * 0.12, 1.5 - down * 0.8, -0.82), (s * 0.09, 1.22 - down * 0.6, -0.80)], [0.08, 0.11, 0.02]) for s in (-1, 1)]
    fringe = strand((-30, 56, 0.04), (0, 44, 0.07), (24, 30, 0.055), (44, 10, 0.04), (50, -8, 0.03), fat=[0.07, 0.10, 0.09, 0.05, 0.012])
    other = strand((-26, 54, 0.03), (-42, 32, 0.05), (-52, 8, 0.04), (-52, -8, 0.03), fat=[0.07, 0.085, 0.055, 0.012])
    return join(cap, tail, *side, fringe, other, k=0.04), tie((0, 1.875 - down, -0.53), 0.085, (0, 0.15, 1))


@style("bun", high=(0.85, 2.85, 0.72))
def bun():
    cap = bumpy(scalp(0.055, 1.95, 1.58, 1.34, 1.53), combed(19, 0.008))
    knot = bumpy(ball((0, 2.42, -0.16), (0.205, 0.19, 0.205)), lambda p: 0.014 * np.sin(np.arctan2(p[:, 0], p[:, 2] + 0.16) * 3 + p[:, 1] * 22))
    wisps = [strand((s * 30, 40, 0.03), (s * 50, 16, 0.045), (s * 60, -10, 0.045), (s * 56, -26, 0.05), fat=[0.05, 0.06, 0.04, 0.01]) for s in (-1, 1)]
    piece, look, _ = tie((0, 2.265, -0.14), 0.115, (0, 1, 0))
    return join(join(cap, *wisps, k=0.035), knot, k=0.02), (piece, look, False)


@style("curly", h=0.042, keep=0.55)
def curly():
    rng = np.random.default_rng(5)
    balls = []
    for pitch, count, r in ((84, 1, 0.19), (56, 6, 0.175), (28, 9, 0.165), (2, 9, 0.15), (-20, 8, 0.135)):
        for k in range(count):
            yaw = 360 * (k + (0.5 if pitch in (28, -20) else 0)) / count + rng.uniform(-5, 5)
            front = min(yaw % 360, 360 - yaw % 360)
            if front < {28: 0, 2: 62, -20: 80}.get(pitch, -1): continue
            balls.append(ball(reach(yaw, pitch, 0.055), r * rng.uniform(0.92, 1.08)))
    return (join(scalp(0.07, 1.95, 1.50, 1.32, 1.52), *balls, k=0.022),)


@style("mohawk", high=(0.4, 2.95, 0.72), h=0.036)
def mohawk():
    shaved = scalp(0.018, 1.96, 1.60, 1.38, 1.56, 0.02)
    spikes = []
    for k, (pitch, tall) in enumerate([(38, 0.26), (55, 0.38), (74, 0.46), (95, 0.47), (116, 0.42), (137, 0.34), (158, 0.24)]):
        yaw, up = (0, pitch) if pitch <= 90 else (180, 180 - pitch)
        a, b = reach(yaw, up, -0.02), reach(yaw, up, tall)
        lean = np.array([0, 0.03, -0.10])
        spikes.append(lock([a, (a + b) / 2 + lean * 0.3, b + lean], [0.12, 0.10, 0.015], steps=8, flat=((1, 0, 0), 0.75)))
    return (join(shaved, *spikes, k=0.05),)


@style("spiky", high=(0.95, 2.8, 0.85), low=(-0.95, 1.1, -0.95))
def spiky():
    cap = scalp(0.06, 1.95, 1.58, 1.36, 1.55)
    spikes = []
    for yaw, pitch, tall, fat in [(0, 80, 0.36, 0.15), (60, 66, 0.36, 0.15), (-60, 66, 0.36, 0.15), (120, 62, 0.36, 0.15), (-120, 62, 0.36, 0.15), (180, 56, 0.36, 0.15),
                                  (88, 34, 0.30, 0.13), (-88, 34, 0.30, 0.13), (145, 28, 0.34, 0.14), (-145, 28, 0.34, 0.14), (180, 14, 0.36, 0.15), (105, 6, 0.20, 0.10), (-105, 6, 0.20, 0.10), (150, -14, 0.24, 0.11), (-150, -14, 0.24, 0.11)]:
        a, b = reach(yaw, pitch, -0.04), reach(yaw, pitch, tall * 1.15)
        b = b + (np.array([0.04, 0.07, -0.05]) if pitch > 40 else np.array([0, -0.17, 0]))        # the lower ones droop
        spikes.append(pill(a, b, fat, 0.012))
    fringe = [strand((x + 8, 52, 0.05), (x, 36, 0.10), (x - 8, 20 + abs(x) * 0.1, 0.075), fat=[0.11, 0.10, 0.012]) for x in (-44, -16, 12, 42)]
    return (join(cap, *spikes, *fringe, k=0.03),)


@style("pigtails", low=(-1.05, 0.7, -0.75), high=(1.05, 2.5, 0.72))
def pigtails(hat):
    down = 0.32 if hat is True else 0.0
    cap = bumpy(scalp(0.055, 1.96, 1.58, 1.36, 1.53), combed(17, 0.008))
    part = [strand((s * 3, 62, 0.04), (s * 24, 44, 0.07), (s * 46, 24, 0.055), (s * 58, 2, 0.03), fat=[0.06, 0.10, 0.085, 0.015]) for s in (-1, 1)]
    tail = twin(lock([(0.44, 1.80 - down, -0.12 - down * 0.7), (0.68, 1.80 - down, -0.14 - down * 0.7), (0.78, 1.52 - down, -0.12 - down * 0.7), (0.70, 1.24 - down * 0.8, -0.08 - down * 0.7), (0.78, 1.04 - down * 0.7, -0.05 - down * 0.7)], [0.06, 0.125, 0.15, 0.115, 0.012], steps=16))
    ties = [tie((s * 0.535, 1.805 - down, -0.125 - down * 0.7), 0.075, (1, s * 0.1, 0)) for s in (-1, 1)]
    return join(cap, *part, tail, k=0.04), *ties
