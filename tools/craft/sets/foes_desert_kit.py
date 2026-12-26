"""Shapes for the toys of the Sandbox Desert: stuffed eggs, turned wood, small far-apart eyes. Everything lies where the old shape lay, see *_look.gd."""
from scene_desert_kit import *
from shapes import _len
def el(m, c, r, color, mat="felt", n=12, rows=6, turn=(0, 0, 0), lo=.72):
    """A stuffed egg."""
    r = np.broadcast_to(np.array(r, float), (3,)); a = np.linspace(-np.pi / 2, np.pi / 2, rows + 1); me = rev([(max(np.cos(q), 0) if abs(q) < 1.57 else 0, np.sin(q)) for q in a], n, 170); me = placed(me, c, turn, r); y0, y1 = me[0][:, 1].min(), me[0][:, 1].max(); return add(m, me, mat, color, lambda v: lo + (1 - lo) * step(y0, y0 + (y1 - y0) * .7, v[:, 1]))
def cy(m, r0, r1, h, c, color, mat="wood", n=12, turn=(0, 0, 0), bevel=.12, scale=1.0, lo=.80):
    """A turned disc or bar round its own y axis, around its middle, with soft edges."""
    b = min(bevel * h, .25 * min(r0, r1) if min(r0, r1) > .01 else 0, .03); P = [(0, -h / 2), (r0 - b, -h / 2), (r0, -h / 2 + b), (r1, h / 2 - b), (max(r1 - b, 0), h / 2), (0, h / 2)]; P = P if r1 > .01 else [(0, -h / 2), (r0 - b, -h / 2), (r0, -h / 2 + b), (0, h / 2)]
    me = placed(rev(P, n, 42), c, turn, scale); y0, y1 = me[0][:, 1].min(), me[0][:, 1].max(); return add(m, me, mat, color, lambda v: lo + (1 - lo) * step(y0, y1, v[:, 1]))
def bx(m, size, c, color, mat="wood", cut=.02, turn=(0, 0, 0)): me = brick(size, c, min(cut, min(size) * .35), turn); y0, y1 = me[0][:, 1].min(), me[0][:, 1].max(); return add(m, me, mat, color, lambda v: .82 + .18 * step(y0, y1, v[:, 1]))
def ri(m, R, r, c, color, mat="wood", n=16, k=6, turn=(0, 0, 0), scale=1.0, a0=0.0, a1=TAU):
    a = np.linspace(a0, a1, n + 1); return add(m, placed(tube(np.c_[np.cos(a) * R, 0 * a, np.sin(a) * R], [r], k, crease=120), c, turn, scale), mat, color)
def tb(m, pts, radii, color, mat="felt", n=7, steps=None, lo=.8): me = tube(curve(pts, steps) if steps else pts, radii, n, crease=120); y0, y1 = me[0][:, 1].min(), me[0][:, 1].max(); return add(m, me, mat, color, lambda v: lo + (1 - lo) * step(y0, y1, v[:, 1]))
def blob(m, f, lo_, hi_, h, color, mat="felt", lo=.72, keep=.75): me = mesh(f, lo_, hi_, h, keep); y0, y1 = me[0][:, 1].min(), me[0][:, 1].max(); return add(m, me, mat, color, lambda v: lo + (1 - lo) * step(y0, y0 + (y1 - y0) * .65, v[:, 1]))
def face(m, eyes, r=.06, brow=INK, tilt=14, up=1.9, long=1.5, glint=True, tall=1.35, thick=.42):
    """eyes: [(place, the way it looks)], left one (+x) first. Small ovals; the brows carry the feeling (tilt > 0 = cross)."""
    for (c, z), s in zip(eyes, (1, -1)):
        c, z = np.array(c, float), np.array(z, float) / np.linalg.norm(z); d = lambda a, b, n: rev([(1, -.2), (.8, .5), (0, .72)], n, 160); base = placed(d(0, 0, 10), turn=(90, 0, 0)); add(m, facing((base[0] * (r, r * tall, r * .55), base[1], base[2]), c, z), "ceramic", INK)
        if glint: add(m, facing(placed(disc_(r * .28, r * .32, 6), (r * .30, r * .50, r * .40)), c, z), "wood", "FFF6E6")
        if brow: add(m, facing(placed(tube([(-r * long, 0, 0), (0, r * .28, r * .25), (r * long, 0, 0)], [r * .24, r * thick, r * .24], 5, crease=120), (0, r * up, r * .3), (0, 0, tilt * s)), c, z), "felt", brow)
def smile(m, c, w, z=(0, 0, 1), bend=.35, thick=.02, color=INK): t = np.linspace(-1, 1, 7); return add(m, facing(tube(np.c_[t * w, bend * w * (t * t - 1), 0 * t], [thick * .6, thick, thick * .6], 4, crease=120), c, z), "wood", color)
def cheeks(m, x, y, z, r=.06, color="F59C86", out=.5):
    for s in (1, -1): add(m, facing(disc_(r, r * .7, 9), (s * x, y, z), (s * out, .05, 1)), "felt", color)
def thread(m, f, path, size=.07, wide=.022, color=THREAD, lift=.012): return add(m, dashes(f, path, size, .9, wide, lift), "wood", color)
def button_(m, c, normal, r, color, holes=2):
    g = lambda q: facing((q[0][:, [0, 2, 1]] * (1, -1, 1), q[1][:, [0, 2, 1]] * (1, -1, 1), q[2]), c, normal); add(m, g(rev([(r, 0), (r, r * .24), (r * .8, r * .32), (r * .7, r * .22), (0, r * .20)], 12, 45)), "wood", color); return add(m, facing(merged([placed(disc_(r * .13, r * .13, 6), (x * r * .28, 0, r * .23)) for x in (-1, 1)]), c, normal), "wood", INK)
def pail_down(m, rim, base, tall, color, belt, y=0.0, n=18, mat="plastic"):
    """The bucket upside down: rim below, bottom on top."""
    at = lambda t: rim + (base - rim) * t; P = lambda *q: rev([(r, y + h) for r, h in q], n, 40); f = grade(y - .1, y + tall, .74)
    add(m, P((rim * .9, .06), (rim * 1.10, -.05), (rim * 1.13, .0), (rim * 1.10, .06), (at(.1), .08), (at(.56), tall * .56)), mat, color, f); add(m, P((at(.56) * 1.02, tall * .56), (at(.80) * 1.02, tall * .80)), mat, belt, f); add(m, P((at(.80), tall * .80), (at(.96), tall * .94), (at(1) * 1.05, tall * .96), (at(1) * 1.04, tall * 1.03), (at(1) * .84, tall * 1.03), (at(1) * .80, tall * .98), (0, tall * .98)), mat, color, f)
