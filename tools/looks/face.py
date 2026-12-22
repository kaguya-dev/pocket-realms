"""The shared bald head, and the faces that go on it."""
import numpy as np
from model import recipe
from shapes import *

INK = "2a1a35"
MID = np.array([0, 1.74, 0])            # rays for hair start here

_side = curve([(0, 1.12, 0), (0.17, 1.135, 0), (0.33, 1.23, 0), (0.44, 1.40, 0), (0.462, 1.60, 0), (0.455, 1.82, 0), (0.41, 2.02, 0), (0.29, 2.16, 0), (0.12, 2.212, 0), (0, 2.215, 0)], 40)[:, :2]
skull = turned(np.clip(_side, [0, 0], None))
_ear = twin(ball((0.475, 1.50, -0.015), (0.075, 0.115, 0.085)))
_nose = ball((0, 1.505, 0.468), (0.075, 0.058, 0.062))
whole = join(join(skull, _ear, k=0.03), _nose, k=0.035)


def reach(yaw, pitch, off=0.0, shape=None):
    """A point on the skull in a direction: yaw 0 = front, 90 = the toy's left (+x); pitch 90 = up."""
    yaw, pitch = np.radians(yaw), np.radians(pitch)
    d = np.array([np.sin(yaw) * np.cos(pitch), np.sin(pitch), np.cos(yaw) * np.cos(pitch)])
    low, high = 0.0, 1.2
    f = shape or skull
    for _ in range(26):
        mid = (low + high) / 2
        low, high = (mid, high) if f((MID + d * mid)[None])[0] < 0 else (low, mid)
    return MID + d * (low + off)


def front(x, y, off=0.0):
    """The spot on the face at x, y."""
    low, high = 0.0, 1.0
    for _ in range(24):
        mid = (low + high) / 2
        low, high = (mid, high) if skull(np.array([[x, y, mid]]))[0] < 0 else (low, mid)
    p = np.array([[x, y, low]])
    return p[0] + slope(skull, p)[0] * off


def decal(poly, c=(0, 0), rise=0.02, dome=0.012, base=0.0):
    """A soft pad in the outline's shape, laid onto the face. rise: how far it stands out."""
    poly = np.array(poly, float)
    rings = [(0.45, rise + dome * 0.75), (0.8, rise + dome * 0.3), (0.95, rise * 0.8), (1.0, rise * 0.35), (1.0, -0.015)]
    v = [front(c[0], c[1], base + rise + dome)]
    for s, off in rings:
        v += [front(c[0] + x * s, c[1] + y * s, base + off) for x, y in poly]
    n, tri = len(poly), [(0, 1 + k, 1 + (k + 1) % len(poly)) for k in range(len(poly))]
    for r in range(len(rings) - 1):
        for k in range(n):
            a, b = 1 + r * n + k, 1 + r * n + (k + 1) % n
            tri += [(a, a + n, b), (b, a + n, b + n)]
    return soften(np.array(v), np.array(tri), 62.0)


def oval(rx, ry, steps=18, tilt=0.0, power=2.0):
    t = np.linspace(0, 2 * np.pi, steps, endpoint=False)
    p = np.stack([np.sign(np.cos(t)) * np.abs(np.cos(t)) ** (2 / power) * rx, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** (2 / power) * ry], -1)
    c, s = np.cos(np.radians(tilt)), np.sin(np.radians(tilt))
    return p @ np.array([[c, s], [-s, c]])


def stroke(points, radii, rise=0.004, steps=12, flat=0.6, sides=8):
    """A fat pen line on the face."""
    pts = np.array([front(x, y, rise) for x, y in curve([(x, y, 0) for x, y in points], steps)[:, :2]])
    return tube(pts, radii, sides, flat=flat, up=(0, 1, 0), crease=70)


@recipe("head")
def head(m):
    v, n, i = mesh(whole, (-0.6, 1.1, -0.55), (0.6, 2.25, 0.6), 0.052)
    m.add((v, n, i), slot="skin", shade=np.interp(v[:, 1], [1.12, 1.35, 1.7, 2.2], [0.86, 0.95, 1.0, 1.04]))


# --- Eyes -------------------------------------------------------------------------------------

X, Y = 0.185, 1.625
GLINT = dict(color="ffffff", line=0, shade=1.0, shine=1.25)


def both_eyes(f):
    for side in (-1, 1):
        f(side, X * side)


@recipe("eyes_dots")
def dots(m):
    def eye(side, x):
        m.add(decal(oval(0.062, 0.088), (x, Y)), INK, line=0, shine=0.0)
        m.add(decal(oval(0.021, 0.026, 10), (x + 0.02, Y + 0.035), 0.036, 0.006), **GLINT)
    both_eyes(eye)


@recipe("eyes_round")
def round_eyes(m):
    def eye(side, x):
        m.add(decal(oval(0.105, 0.115, 22), (x, Y), 0.016), "fffaf0", line=0.45, shade=1.0)
        m.add(decal(oval(0.056, 0.066), (x - side * 0.018, Y - 0.004), 0.036, 0.008), INK, line=0, shine=0.0)
        m.add(decal(oval(0.021, 0.024, 10), (x - side * 0.018 + 0.02, Y + 0.026), 0.052, 0.005), **GLINT)
    both_eyes(eye)


@recipe("eyes_sleepy")
def sleepy(m):
    def eye(side, x):
        m.add(decal(oval(0.074, 0.078), (x, Y - 0.012)), INK, line=0, shine=0.0)
        m.add(decal(oval(0.018, 0.02, 10), (x + 0.022, Y - 0.03), 0.034, 0.006), **GLINT)
        lid = [(px, max(py, 0.0)) for px, py in oval(0.092, 0.088, 22)]
        m.add(decal(np.array(lid) - [0, 0.012], (x, Y + 0.012), 0.036, 0.004), slot="skin", shade=0.93, line=0)
        m.add(stroke([(x - 0.094, Y - 0.004), (x, Y + 0.004), (x + 0.094, Y - 0.004)], [0.009, 0.014, 0.009], 0.034), INK, line=0)
    both_eyes(eye)


@recipe("eyes_sharp")
def sharp(m):
    def eye(side, x):
        almond = oval(0.088, 0.066, 20) * [1, 1]
        almond[:, 1] += np.where(almond[:, 1] > 0, almond[:, 0] * side * 0.28, 0)
        m.add(decal(almond, (x, Y), 0.016), "fffaf0", line=0, shade=1.0)
        m.add(decal(oval(0.042, 0.062), (x - side * 0.012, Y), 0.03, 0.008), INK, line=0, shine=0.0)
        m.add(decal(oval(0.016, 0.018, 10), (x - side * 0.012 + 0.016, Y + 0.022), 0.045, 0.005), **GLINT)
        m.add(stroke([(x - side * 0.092, Y + 0.012), (x - side * 0.02, Y + 0.062), (x + side * 0.07, Y + 0.082), (x + side * 0.128, Y + 0.105)], [0.010, 0.019, 0.019, 0.005], 0.022), INK, line=0)
    both_eyes(eye)


@recipe("eyes_sparkle")
def sparkle(m):
    def eye(side, x):
        m.add(decal(oval(0.094, 0.115, 22), (x, Y), 0.018), INK, line=0)
        m.add(decal(oval(0.072, 0.078, 20), (x, Y - 0.022), 0.03, 0.006), "3fb6d8", line=0, shade=(1.25, 0.6), shine=1.1)
        m.add(decal(oval(0.036, 0.046), (x, Y - 0.006), 0.04, 0.004), INK, line=0)
        m.add(decal(oval(0.032, 0.036, 12), (x + 0.03, Y + 0.042), 0.047, 0.006), **GLINT)
        m.add(decal(oval(0.015, 0.016, 8), (x - 0.034, Y - 0.05), 0.045, 0.004), **GLINT)
        for k in (0, 1):
            m.add(stroke([(x + side * (0.078 - k * 0.02), Y + 0.066 + k * 0.03), (x + side * (0.125 - k * 0.028), Y + 0.092 + k * 0.034)], [0.013, 0.005], 0.018, 5), INK, line=0)
    both_eyes(eye)


@recipe("eyes_button")
def buttons(m):
    def eye(side, x):
        rim = oval(0.096, 0.096, 22)
        m.add(decal(rim, (x, Y), 0.034, 0.0), "4a3560", line=0.5, shine=0.5)
        m.add(decal(rim * 0.72, (x, Y), 0.030, 0.0, 0.008), "33234a", line=0)
        for a in range(4):
            hx, hy = np.cos(np.pi / 4 + a * np.pi / 2) * 0.030, np.sin(np.pi / 4 + a * np.pi / 2) * 0.030
            m.add(decal(oval(0.0125, 0.0125, 8), (x + hx, Y + hy), 0.040, 0.002), "f7e6c2", line=0)
        for s in (-1, 1):
            m.add(stroke([(x - 0.028, Y - 0.028 * s), (x + 0.028, Y + 0.028 * s)], [0.0085, 0.0085], 0.040, 4), "f7e6c2", line=0)
    both_eyes(eye)


# --- Moods: brows and a mouth -----------------------------------------------------------------

def brow(m, side, inner, outer, arch=0.02, fat=0.026):
    (xi, yi), (xo, yo) = inner, outer
    mid = ((xi + xo) / 2, (yi + yo) / 2 + arch)
    m.add(stroke([(side * xi, yi), (side * mid[0], mid[1]), (side * xo, yo)], [fat * 0.75, fat, fat * 0.45], 0.012, 10, 0.75), slot="hair", shade=0.82, line=0.35)


def smile(m, points, fat=0.013):
    m.add(stroke(points, [fat * 0.6, fat, fat, fat * 0.6], 0.003, 14), "8a3b45", line=0)


def blush(m):
    for side in (-1, 1):
        m.add(decal(oval(0.066, 0.042, 16), (side * 0.305, 1.485), 0.003, 0.004), "ff8f86", slot="skin", shade=0.88, line=0)


@recipe("mood_calm")
def calm(m):
    for side in (-1, 1): brow(m, side, (0.105, 1.775), (0.275, 1.765), 0.022)
    smile(m, [(-0.085, 1.395), (-0.03, 1.378), (0.03, 1.378), (0.085, 1.395)])


@recipe("mood_happy")
def happy(m):
    for side in (-1, 1): brow(m, side, (0.105, 1.795), (0.285, 1.785), 0.045)
    blush(m)
    mouth = [(-0.115, 0.03), (-0.06, 0.018), (0, 0.014), (0.06, 0.018), (0.115, 0.03), (0.10, -0.02), (0.065, -0.062), (0.02, -0.08), (-0.02, -0.08), (-0.065, -0.062), (-0.10, -0.02)][::-1]
    m.add(decal(mouth, (0, 1.392), 0.006, 0.0), "7c2438", line=0, shade=1.0)
    m.add(decal(oval(0.055, 0.026, 12), (0, 1.336), 0.011, 0.004), "ff8a94", line=0)
    m.add(decal([(-0.082, 0.012), (0.082, 0.012), (0.07, -0.012), (-0.07, -0.012)][::-1], (0, 1.397), 0.012, 0.0), "fffaf0", line=0, shade=1.0)


@recipe("mood_grumpy")
def grumpy(m):
    for side in (-1, 1): brow(m, side, (0.075, 1.715), (0.28, 1.800), 0.012, 0.031)
    smile(m, [(-0.085, 1.355), (-0.035, 1.388), (0.035, 1.388), (0.085, 1.355)], 0.015)


@recipe("mood_surprised")
def surprised(m):
    for side in (-1, 1): brow(m, side, (0.115, 1.835), (0.275, 1.825), 0.04)
    m.add(decal(oval(0.046, 0.058, 18), (0, 1.378), 0.008, 0.0), "7c2438", line=0)
    m.add(decal(oval(0.028, 0.018, 10), (0, 1.350), 0.012, 0.003), "ff8a94", line=0)


@recipe("mood_cheeky")
def cheeky(m):
    brow(m, -1, (0.10, 1.745), (0.28, 1.775), 0.012)
    brow(m, 1, (0.105, 1.810), (0.285, 1.815), 0.045)
    blush(m)
    smile(m, [(-0.08, 1.380), (-0.02, 1.368), (0.06, 1.385), (0.115, 1.425)], 0.014)
    tongue = [(-0.034, 0.02), (0.034, 0.03), (0.036, -0.02), (0.02, -0.046), (-0.006, -0.05), (-0.03, -0.034)][::-1]
    m.add(decal(tongue, (0.035, 1.352), 0.014, 0.01), "ff7f8e", line=0.3)


# --- Beards ------------------------------------------------------------------------------------

def bearded(m, f, h=0.034, low=1.0, keep=0.6, shade=(0.82, 1.0)):
    m.add(mesh(f, (-0.55, low, -0.1), (0.55, 1.75, 0.72), h, keep), slot="hair", shade=shade)


def jaw(thick, top=1.425, back=0.02):
    """A beard-shaped layer on the lower face, open around the mouth."""
    layer = both(grow(skull, thick), lambda p: p[:, 1] - top - np.clip(np.abs(p[:, 0]) - 0.24, 0, 1) * 0.75, half((0, 0, back), (0, 0, -1)), k=0.03)
    return layer


_mouth_gap = ball((0, 1.385, 0.47), (0.125, 0.048, 0.2))


def curls(p):
    return 0.010 * np.sin(p[:, 0] * 34) * np.sin(p[:, 1] * 26 + 1)


@recipe("beard_stubble")
def stubble(m):
    f = carve(jaw(0.008), _mouth_gap, k=0.02)
    v, n, i = mesh(f, (-0.5, 1.05, 0), (0.5, 1.72, 0.6), 0.04, 0.6)
    m.add((v, n, i), slot="hair", shade=(1.25, 1.35), line=0)


def moustache_shape(size=1.0):
    wing = lock([(0.0, 1.440, 0.505), (0.09, 1.432, 0.500), (0.18, 1.405, 0.455), (0.255, 1.440, 0.40)], [0.034 * size, 0.047 * size, 0.034 * size, 0.008])
    return twin(wing)


@recipe("beard_moustache")
def moustache(m):
    bearded(m, moustache_shape(1.12), 0.024)


@recipe("beard_goatee")
def goatee(m):
    tuft = lock([(0, 1.335, 0.42), (0, 1.27, 0.46), (0, 1.18, 0.475), (0, 1.10, 0.50)], [0.085, 0.092, 0.062, 0.012])
    bearded(m, tuft, 0.024)
    bearded(m, moustache_shape(0.8), 0.022)


@recipe("beard_full")
def full(m):
    f = join(jaw(0.055), ball((0, 1.26, 0.33), (0.30, 0.16, 0.20)), k=0.08)
    f = join(carve(bumpy(f, curls), _mouth_gap, k=0.04), moustache_shape(1.0), k=0.012)
    bearded(m, f, 0.034)


@recipe("beard_long")
def long_beard(m):
    locks = [lock([(x, 1.33, 0.36), (x * 1.05, 1.12, 0.50), (x * 0.75, 0.92, 0.50 - abs(x) * 0.2), (x * 0.35, 0.80 + abs(x) * 0.5, 0.47)], [0.12, 0.125, 0.085, 0.02]) for x in (-0.2, 0.0, 0.2)]
    f = join(jaw(0.055), *locks, k=0.05)
    f = join(carve(bumpy(f, curls), _mouth_gap, k=0.04), moustache_shape(1.05), k=0.012)
    bearded(m, f, 0.036, 0.7)
