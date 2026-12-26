"""Shapes of the Sandbox Desert: corduroy dunes, fluted sand towers, clay, lolly sticks, wooden blocks and brass pins."""
from scene_forest_kit import *
from shapes import _len
SAND, DAMP, DARK, CLAY, CORAL, SUN, TEAL, INK, STICKC, SHELL, BLUSH, BRASS, WATER = "E9B972", "D9975A", "A5643F", "C4603F", "EB674A", "F7BC3C", "22A093", "43305A", "E3B67C", "F6E3C2", "F6AE94", "E2A83C", "4FC4BC"
THREAD, OAK, PINE = "FFE9C8", "B4733F", "D79A58"
def leaf(m, me, shade=1.0, mat="felt"): return add(m, me, mat, "FFFFFF", shade if callable(shade) else (lambda v: np.ones(len(v)) * shade))
def split(me, mask):
    """Two meshes from one: the triangles where mask(middles) is true, and the rest."""
    v, n, i = me; k = mask(v[i].mean(1)); out = []
    for q in (k, ~k): u, b = np.unique(i[q], return_inverse=True); out.append((v[u], n[u], b.reshape(-1, 3)))
    return out
def bead(c, r, n=5, tall=1.0): return placed(rev([(0, -r * tall), (r, 0), (0, r * tall)], n, 170), c)
def disc_(rx, ry, n=8): a = np.arange(n) * TAU / n; return fan(np.c_[np.cos(a) * rx, np.sin(a) * ry, np.zeros(n)], (0, 0, .02), (0, 0, 1))
def flutes(n, deep): return lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, 1 - deep), 0)

def dune(m, c, rx, rz, h, ribs=8, along=5, yaw=0.0, color=SAND, lean=.25, ridge=.045, mat="felt"):
    """A cushion of corduroy: ribs side by side over a soft hill whose crest leans to one side."""
    x = np.linspace(-1, 1, 2 * ribs + 1) * .995; t = np.linspace(-1, 1, along + 1); X = np.repeat(x[:, None], along + 1, 1); Z = t[None] * np.sqrt(1 - x * x)[:, None]; R = np.clip(1 - X ** 2 - Z ** 2, 0, 1)
    up = (np.arange(2 * ribs + 1) % 2)[:, None] * np.ones_like(X); Y = h * R ** .75 * (1 + lean * X) + ridge * up * np.clip(R * 5, .15, 1); wave = .05 * np.sin(Z * 4 + 1)
    v = np.stack([(X + wave) * rx, Y - .03, Z * rz], -1).reshape(-1, 3); n = along + 1; tri = []
    for i in range(2 * ribs):
        for k in range(along): a = i * n + k; tri += [(a, a + 1, a + n + 1), (a, a + n + 1, a + n)]
    me = soften(v, np.array(tri), 40); s = (.72 + .28 * up).reshape(-1) * (.86 + .14 * R.reshape(-1) ** .5); key = {tuple(np.round(p, 4)): q for p, q in zip(v, s)}; sh = np.array([key[tuple(np.round(p, 4))] for p in me[0]])
    return add(m, placed(me, c, (0, yaw, 0)), mat, color, lambda _: sh)
def tower(m, c, wide, narrow, tall, color=DAMP, teeth=6, ribs=6, turn=0.0, plain=False, mat="clay"):
    """What comes out of a bucket: fluted sides, a thick rim and teeth on it."""
    w = flutes(ribs, .10); n = ribs * 2; c = np.array(c, float); mid = wide + (narrow - wide) * .5
    P = [(wide, 0, w), (narrow * 1.02, tall * .84, w), (narrow * 1.16, tall * .87, None), (narrow * 1.16, tall, None), (narrow * .84, tall, None), (0, tall * .97, None)]
    if plain: P = [(wide, 0, None), (narrow, tall * .84, None), (narrow * 1.16, tall * .87, None), (narrow * 1.16, tall, None), (0, tall, None)]
    me = skin([loop(r, y, n, q, turn=turn) for r, y, q in P], 40); rim = lambda v: np.where(np.hypot(v[:, 0], v[:, 2]) < narrow * .95, np.where(v[:, 1] > tall * .95, .62, 1), 1)
    groove = lambda v: np.where((v[:, 1] < tall * .86) & (np.round((np.arctan2(v[:, 0], v[:, 2]) - turn) * n / TAU).astype(int) % 2 != 0), .80, 1.0) if not plain else 1.0
    s = (.66 + .34 * step(-.1 * tall, tall * .9, me[0][:, 1])) * rim(me[0]) * groove(me[0]); add(m, placed(me, c), mat, color, lambda _: s)
    e = TAU * narrow / teeth * .56; out = [placed(brick((e, narrow * .34, narrow * .28), (0, tall + narrow * .15, narrow * 1.0), 0), c, (0, np.degrees(TAU * k / teeth + turn), 0)) for k in range(teeth)]
    return add(m, merged(out), mat, color, lambda v: np.full(len(v), 1.08))
def flag(m, c, tall, color, long=.55, turn=0.0, bend=.10):
    c = np.array(c, float); q = lambda me: placed(me, c, (0, turn, 0)); add(m, q(stick((0, 0, 0), (0, tall, 0), .022 + tall * .012, 4)), "wood", SHELL); w = tall * .36; L = tall * long
    v = np.array([(0, tall * .97, 0), (0, tall * .97 - w, 0), (L * .5, tall * .97 - w * .16, bend * tall), (L * .5, tall * .97 - w * .78, bend * tall), (L, tall * .97 - w * .5, 0)]); t = np.array([(0, 1, 3), (0, 3, 2), (2, 3, 4)])
    add(m, q(both_sides(soften(v, t, 90))), "felt", color); return add(m, q(bead((0, tall, 0), .035 + tall * .025)), "brass", BRASS)
def star(r, half, dome=1.6, inner=.55, n=5):
    """A stuffed star along z."""
    o = outline("star", r, n, inner); k = len(o); a = np.arange(k); b = np.roll(a, -1); v = np.r_[np.c_[o, np.full(k, half * .3)], np.c_[o, np.full(k, -half * .3)], [(0, 0, half * dome), (0, 0, -half * dome)]]
    t = np.r_[np.c_[np.full(k, 2 * k), a, b], np.c_[np.full(k, 2 * k + 1), b + k, a + k], np.c_[a, a + k, b + k], np.c_[a, b + k, b]]; q = v[t]; w = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); bad = (w * (q.mean(1) * (1, 1, 3))).sum(1) < 0; t[bad] = t[bad][:, ::-1]; return soften(v, t, 60)
def pail(m, r, tall, color, badge, c=(0, 0, 0), turn=(0, 0, 0), sides=12, sand=True, inside=None):
    """A bucket standing upright, with a fat rim and a painted belt."""
    g = lambda q: placed(q, c, turn); f = lambda v, lo=.72: np.full(len(v), 1.0)
    P = lambda *q: rev([(a * r, b * tall) for a, b in q], sides, 45); shade = lambda lo, hi: (lambda me: (lambda _: .72 + .28 * step(-.1 * tall, tall * .9, me[0][:, 1])))(P((.70, 0), (1, 1)))
    a = P((.0, 0), (.70, 0), (.79, .32)); add(m, g(a), "plastic", color, lambda _: .74 + .18 * step(0, .32 * tall, a[0][:, 1])); b = P((.80, .32), (.90, .62)); add(m, g(b), "plastic", badge)
    d = P((.90, .62), (.98, .90), (1.12, .93), (1.12, 1.03), (.95, 1.03), (.90, .92)); add(m, g(d), "plastic", color, lambda _: np.where(d[0][:, 1] > .91 * tall, 1.06, .95)); e = P((.92, .92), (.50, 1.03), (0, 1.09)); add(m, g(e), "felt", SAND)
    return add(m, g(merged([bead((s * r * 1.12, tall * .93, 0), r * .13, 6) for s in (-1, 1)])), "brass", BRASS)
def handle(m, r, thick, c, lean, color, turn=(0, 0, 0), n=9):
    a = np.linspace(0, np.pi, n); p = np.c_[np.cos(a) * r, np.sin(a) * r, 0 * a] @ euler((lean, 0, 0)).T; return add(m, placed(tube(p, [thick], 5, crease=100), c, turn), "wood", color)
def spade(m, c, tall, color, turn=(0, 0, 0), cut=True):
    """A toy spade, blade down; c is its tip."""
    w = tall * .17; g = lambda q: placed(q, c, turn); a = np.linspace(np.pi, TAU, 6); blade = np.r_[np.c_[np.cos(a) * w * .86, tall * .11 + np.sin(a) * tall * .11], [(w * .95, tall * .34), (w * .30, tall * .39), (-w * .30, tall * .39), (-w * .95, tall * .34)]]
    add(m, g(plate(blade, w * .13, w * .10)), "plastic", color, lambda v: np.full(len(v), .96)); add(m, g(merged([brick((w * .26, tall * .28, w * .42), (x * w, tall * .22, 0), 0) for x in (0, -.72, .72)])), "plastic", color, lambda v: np.full(len(v), 1.14))
    add(m, g(stick((0, tall * .34, 0), (0, tall * .84, 0), w * .19, 6)), "wood", SHELL); add(m, g(merged([stick((0, tall * .78, 0), (s * tall * .10, tall * .93, 0), w * .14, 5) for s in (-1, 1)] + [stick((-tall * .15, tall * .94, 0), (tall * .15, tall * .94, 0), w * .18, 6)])), "plastic", color)
def crayon(m, color, tall, c=(0, 0, 0), sides=6, sunk=.4):
    c = np.array(c, float); g = lambda q: placed(q, c); add(m, g(rev([(.13, -sunk), (.13, tall * .80)], sides, 40)), "wood", color, grade(-.2, tall * .5, .78)); add(m, g(rev([(.142, tall * .22), (.142, tall * .72)], sides, 40)), "paper", SHELL)
    add(m, g(merged([rev([(.147, tall * y), (.147, tall * (y + .06))], sides, 40) for y in (.27, .61)])), "paper", color); return add(m, g(rev([(.13, tall * .80), (.060, tall * .97), (0, tall)], sides, 50)), "wood", color, lambda v: np.full(len(v), 1.08))
def scallop(r=.15, n=7, h=.05):
    """A shell lying down: a fan of ribs, its hinge at -z."""
    a = np.radians(np.linspace(-68, 68, 2 * n - 1)); up = np.arange(2 * n - 1) % 2 == 0; rim = np.c_[np.sin(a) * r * np.where(up, 1.05, .95), np.where(up, .012, .0), np.cos(a) * r * np.where(up, 1.05, .95)]; mid = np.c_[np.sin(a) * r * .6, np.where(up, h, h * .72), np.cos(a) * r * .6]
    v = np.r_[[(0, h * .5, 0)], mid, rim]; k = np.arange(2 * n - 2); q = 2 * n - 1; t = np.r_[np.c_[np.zeros_like(k), 1 + k, 2 + k], np.c_[1 + k, 1 + k + q, 2 + k + q], np.c_[1 + k, 2 + k + q, 2 + k]]; v[:, 2] -= r * .5
    return soften(v, t, 50), np.r_[[.8], np.where(up, 1, .80), np.where(up, 1, .80)]
def shell(m, c, r, color, normal=(0, 1, 0), n=5, roll=0.0):
    me, s = scallop(r, n); d = {tuple(np.round(p, 5)): q for p, q in zip(np.r_[me[0]], np.ones(len(me[0])))}; z = np.array(normal, float); far = np.abs(np.degrees(np.arctan2(me[0][:, 0], me[0][:, 2] + r * .5)) / (136 / (2 * n - 2))); sh = np.where(np.round(far).astype(int) % 2 == (n - 1) % 2, 1.0, .82)
    up = (me[0][:, [0, 2, 1]] * (1, -1, 1), me[1][:, [0, 2, 1]] * (1, -1, 1), me[2]); return add(m, facing(up, c, z, roll + 180), "clay", color, lambda _: sh)
def pin(m_list, c, d, L=.16, r=.045): c, d = np.array(c, float), np.array(d, float) / np.linalg.norm(d); m_list += [bead(c + d * L, r, 5), stick(c - d * .02, c + d * L, r * .28, 3)]
def bloom(m, c, r, color, normal=(0, 1, 0), n=5):
    """A felt flower with a brass button in the middle."""
    w = lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, .62), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, r * .32, r * .06)); me = skin([loop(0, 0, 1), loop(r, .0, n * 2, w)], 120); v, nn, i = me; i = i[:, ::-1] if (np.cross(v[i[0, 1]] - v[i[0, 0]], v[i[0, 2]] - v[i[0, 0]])[1] < 0) else i
    me = both_sides(soften(v, i, 120)); st = (lambda q: placed((q[0][:, [0, 2, 1]] * (1, -1, 1), q[1][:, [0, 2, 1]] * (1, -1, 1), q[2]), (0, 0, 0))); add(m, facing(st(me), c, normal), "felt", color); return add(m, facing(st(rev([(r * .34, 0), (r * .30, r * .24), (0, r * .30)], 6, 60)), c, normal), "brass", BRASS)
def letters(m, c, turn, size, color, kind="diamond"):
    p = {"diamond": [(0, -1), (.8, 0), (0, 1), (-.8, 0)], "tri": [(-.9, -.75), (.9, -.75), (0, .9)], "square": [(-.7, -.7), (.7, -.7), (.7, .7), (-.7, .7)]}.get(kind); p = np.array(p) if p else (outline("star", 1.0, 5, .5) if kind == "star" else np.c_[np.cos(np.arange(10) * TAU / 10), np.sin(np.arange(10) * TAU / 10)] * .85)
    return add(m, placed(fan(np.c_[p * size, np.zeros(len(p))], (0, 0, .001), (0, 0, 1)), c, turn), "wood", color)
