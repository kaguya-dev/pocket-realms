"""Shapes of Dicey Heights: dice, cards, pawns and dominoes as somebody made them on a kitchen table: dipped in paint, drawn by hand, a little crooked.
Our own four signs (key, star, cog, button) stand where other games have suits."""
from scene_forest_kit import *
from shapes import _len
from foes_forest_kit import cut
IVORY, FELTG, NAVY, PLUM, BRASS, PINE, OAK, SKY, MOSS, INK, PRIMER, LEATHER = "F6E6C6", "3F8F6A", "3B5C9A", "8E4684", "E6A83C", "C98A56", "6E4131", "74BCD2", "3F8F5E", "3A2440", "A9A6B8", "AE6B42"
PIPS = [[], [(0, 0)], [(-1, 1), (1, -1)], [(-1, 1), (0, 0), (1, -1)], [(-1, -1), (-1, 1), (1, -1), (1, 1)], [(-1, -1), (-1, 1), (0, 0), (1, -1), (1, 1)], [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]]
Y0 = lambda lo, hi, d=.72: (lambda v: d + (1 - d) * step(lo, hi, v[:, 1]))
def ring_of(n, r, turn=0.0): a = np.arange(n) * TAU / n + turn; return np.c_[np.cos(a) * r, np.sin(a) * r]
def flat(poly, z=0.0, dome=0.0): p = np.asarray(poly, float); return fan(np.c_[p, np.full(len(p), z)], (*p.mean(0), z + dome), (0, 0, 1))
def strip(pts, wide, z=0.0): p = np.asarray(pts, float); return ribbon(np.c_[p, np.full(len(p), z)], (0, 0, 1), wide)
def sign(kind, r):
    """Key, star, cog, button, looking along +z. Returns (mesh, small light parts or None)."""
    k = kind % 4
    if k == 0: return merged([flat(ring_of(7, r * .44) + [s * r * .40, r * .48]) for s in (-1, 1)] + [strip([(0, r * .4), (0, -r)], r * .26), strip([(0, -r * .82), (r * .52, -r * .82)], r * .24)]), merged([flat(ring_of(5, r * .17) + [s * r * .42, r * .48], r * .03) for s in (-1, 1)])
    if k == 1: return flat(outline("star", r * 1.05, 5, .5)), None
    if k == 2: return flat(outline("star", r, 8, .74)), flat(ring_of(6, r * .32), r * .03)
    return flat(ring_of(10, r * .92)), merged([flat(ring_of(4, r * .17) + [x * r * .28, y * r * .28], r * .03) for x in (-1, 1) for y in (-1, 1)])
def put_sign(m, kind, r, by, turn, color, light=IVORY, mat="wood"):
    a, b = sign(kind, r); add(m, placed(a, by, turn), mat, color)
    if b is not None: add(m, placed(b, by, turn), mat, light)
FACES = {1: (-90, 0, 0), 2: (0, 0, 0), 3: (0, 90, 0), 4: (0, -90, 0), 5: (0, 180, 0), 6: (90, 0, 0)}
def die(m, s, c, turn=(0, 0, 0), color=IVORY, ink=INK, show=(1, 2, 3, 4, 5), n=6, numbers=None, mat="wood"):
    """A wooden die; show: which faces get pips (6 lies on the ground)."""
    c = np.array(c, float); g = lambda q: placed(q, c, turn); add(m, g(brick((s, s, s), cut=s * .10)), mat, color, Y0(c[1] - s / 2, c[1] + s * .4)); out = []
    for f in show:
        k = (numbers or {}).get(f, f); r = s * (.15 if k == 1 else .10)
        out += [g(placed(flat(ring_of(n, r) + np.array(q) * s * .26, s * .507), turn=FACES[f])) for q in PIPS[k]]
    add(m, merged(out), mat, ink)
def card_poly(w, h, r=.12, n=2):
    r *= w; out = []
    for x, y, a0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        for k in range(n): a = np.radians(a0 + 90 * k / (n - 1)); out.append((x * (w / 2 - r) + np.cos(a) * r, y * (h / 2 - r) + np.sin(a) * r))
    return np.array(out)
def card(m, w, c, turn, kind, color, back=NAVY, frame=None, both=True, h=None, thick=.03, big=.30, backmat="wood", small=False):
    """Cardboard, w wide and 1.45 times as tall; sign in front, pattern behind."""
    h = h or w * 1.45; P = card_poly(w, h); g = lambda q: placed(q, c, turn); t = w * thick; add(m, g(plate(P, t)), "wood", IVORY)
    if frame: add(m, g(flat(card_poly(w * .86, h * .90), t + w * .006)), backmat, frame); add(m, g(flat(card_poly(w * .72, h * .80), t + w * .012)), "wood", IVORY)
    a, b = sign(kind, w * big); up = lambda q: g(placed(q, (0, 0, t + w * .02))); add(m, up(a), "wood", color)
    if b is not None: add(m, up(b), "wood", IVORY)
    if small: add(m, merged([g(placed(flat(outline("star", w * .09, 4, .55)), (x * w * .33, -x * h * .37, t + w * .02))) for x in (-1, 1)]), "wood", color)
    if both: add(m, g(placed(flat(card_poly(w * .84, h * .88)), (0, 0, -t - w * .006), (0, 180, 0))), "wood", back); add(m, g(placed(flat([(0, w * .3), (-w * .24, 0), (0, -w * .3), (w * .24, 0)]), (0, 0, -t - w * .014), (0, 180, 0))), "wood", BRASS)
PAWN = [(.27, 0), (.30, .05), (.25, .12), (.155, .25), (.105, .46), (.10, .57), (.19, .60), (.18, .655), (.10, .675)]
def pawn(m, t, color, c=(0, 0, 0), sides=9, mat="wood", ring_=BRASS, bare=True, head=5):
    """Turned wood, dipped head first in paint: the foot stays bare, the edge of the paint runs."""
    c = np.array(c, float); g = lambda q: placed(q, c); P = [(r * t, y * t) for r, y in PAWN]; body = rev(P, sides, 80); lim = .205 * t
    lo = rev(P[:4], sides, 80); hi = rev(P[3:], sides, 80); drip = rev([(.262 * t, .118 * t), (.175 * t, .25 * t)], sides, 80, wave=lambda a: (1, np.where(np.arange(sides) % 3 == 0, -.012 * t, .012 * t)))
    if bare: add(m, g(lo), "wood", PINE, Y0(c[1], c[1] + .2 * t)); add(m, g(hi), mat, color, Y0(c[1], c[1] + t * .55)); add(m, g(drip), mat, color, lambda v: np.full(len(v), .85))
    else: add(m, g(body), mat, color, Y0(c[1], c[1] + t * .55))
    a = [(0, .655), (.13, .69), (.195, .79), (.175, .91), (.085, .985), (0, 1.0)] if head > 4 else [(.10, .66), (.19, .78), (.13, .95), (0, 1.0)]; add(m, g(rev([(r * t, y * t) for r, y in a], sides, 120)), mat, color)
    if ring_: add(m, g(rev([(.10 * t, .592 * t), (.20 * t, .60 * t), (.195 * t, .655 * t), (.10 * t, .672 * t)], sides, 50)), "wood", ring_)
def domino(m, t, c, turn, hi, lo, color=IVORY, both=False, n=6):
    g = lambda q: placed(q, c, turn); add(m, g(brick((t * .5, t, t * .16), cut=t * .03)), "wood", color); z = t * .082; q = []
    for k, s in ((hi, 1), (lo, -1)): q += [flat(ring_of(n, t * .047) + np.array(p) * t * .135 + [0, s * t * .25], z) for p in PIPS[k]]
    q = merged(q + [strip([(-t * .21, 0), (t * .21, 0)], t * .025, z)]); add(m, g(q), "wood", INK)
    if both: add(m, g(placed(q, turn=(0, 180, 0))), "wood", INK)
def jigsaw(m, w, c, turn, color, knobs=(1, -1, 1, -1), half=.09, mat="wood", n=6):
    """One piece, w across; knobs: right, top, left, bottom (1 out, -1 in, 0 straight)."""
    out = []
    for s, k in enumerate(knobs):
        R = np.array([[np.cos(s * TAU / 4), np.sin(s * TAU / 4)], [-np.sin(s * TAU / 4), np.cos(s * TAU / 4)]]); p = [(w / 2, -w / 2)]
        if k: a = np.linspace(-2.45, 2.45, n); p += [(w / 2 + k * w * (.13 + .14 * np.cos(q)), w * .16 * np.sin(q)) for q in a]
        out.append(np.array(p) @ R)
    P = np.concatenate(out); add(m, placed(solid(P, w * half), c, turn), mat, color)
def solid(P, half):
    """As plate(), but for outlines with bays: cut into triangles by ears."""
    n = len(P); idx = list(range(n)); tri = []; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); guard = 0
    while len(idx) > 3 and guard < 999:
        guard += 1
        for j in range(len(idx)):
            a, b, c = idx[j - 1], idx[j], idx[(j + 1) % len(idx)]
            if cr(P[a], P[b], P[c]) <= 1e-9 or any(min(cr(P[a], P[b], P[q]), cr(P[b], P[c], P[q]), cr(P[c], P[a], P[q])) > -1e-9 for q in idx if q not in (a, b, c)): continue
            tri.append((a, b, c)); idx.pop(j); break
    t = np.array(tri + [tuple(idx)]); v = np.r_[np.c_[P, np.full(n, half)], np.c_[P, np.full(n, -half)]]; k = np.arange(n); j = np.roll(k, -1)
    return soften(v, np.r_[t, t[:, ::-1] + n, np.c_[k + n, j + n, j], np.c_[k + n, j, k]], 40)
def mini_foot(m, r, c=(0, 0, 0), top=MOSS, sides=10, mat="wood"):
    add(m, placed(rev([(r, 0), (r, .13 * r), (r * .9, .22 * r)], sides, 40), c), "wood", INK); add(m, placed(rev([(r * .92, .20 * r), (r * .5, .29 * r), (0, .31 * r)], sides, 100), c), mat, top)
