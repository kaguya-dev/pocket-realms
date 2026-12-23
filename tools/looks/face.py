"""The shared bald head and its beards. Eyes, brows, mouths and stubble are painted by the shader."""
import numpy as np
from model import recipe
from shapes import *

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


@recipe("head")
def head(m):
    v, n, i = mesh(whole, (-0.6, 1.1, -0.55), (0.6, 2.25, 0.6), 0.050)
    m.add((v, n, i), slot="face", shade=np.interp(v[:, 1], [1.12, 1.35, 1.7, 2.2], [0.86, 0.95, 1.0, 1.04]))


X, Y = 0.185, 1.625         # where the shader paints the eyes; see look_face.gdshaderinc


# --- Beards ------------------------------------------------------------------------------------

def bearded(m, f, h=0.034, low=1.0, keep=0.6, shade=(0.82, 1.0)):
    m.add(mesh(f, (-0.55, low, -0.1), (0.55, 1.75, 0.72), h, keep), slot="hair", shade=shade)


def jaw(thick, top=1.425, back=0.02):
    """A beard-shaped layer on the lower face, open around the mouth."""
    layer = both(grow(skull, thick), lambda p: p[:, 1] - top - np.clip(np.abs(p[:, 0]) - 0.24, 0, 1) * 0.75, half((0, 0, back), (0, 0, -1)), k=0.03)
    return layer


_mouth_gap = ball((0, 1.385, 0.47), (0.125, 0.048, 0.2))


def curls(p):
    return 0.012 * np.sin(p[:, 0] * 22 + np.sin(p[:, 1] * 9) * 0.8) * np.clip((1.40 - p[:, 1]) * 6, 0, 1)


def moustache_shape(size=1.0):
    wing = lock([(0.0, 1.440, 0.505), (0.09, 1.432, 0.500), (0.18, 1.405, 0.455), (0.255, 1.440, 0.40)], [0.034 * size, 0.047 * size, 0.036 * size, 0.020])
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
    bearded(m, f, 0.030)


@recipe("beard_long")
def long_beard(m):
    locks = [lock([(x, 1.33, 0.36), (x * 1.05, 1.12, 0.50), (x * 0.75, 0.92, 0.50 - abs(x) * 0.2), (x * 0.35, 0.80 + abs(x) * 0.5, 0.47)], [0.12, 0.125, 0.085, 0.02]) for x in (-0.2, 0.0, 0.2)]
    f = join(jaw(0.055), *locks, k=0.05)
    f = join(carve(bumpy(f, curls), _mouth_gap, k=0.04), moustache_shape(1.05), k=0.012)
    bearded(m, f, 0.032, 0.7)
