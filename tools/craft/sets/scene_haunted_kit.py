"""Shapes of Haunted Hollow: stuffed pumpkins with carved light, witch hats, wax, crooked wood."""
from scene_forest_kit import *
from shapes import _len
IRON, PLUM, BARK, BONE, SLATE, PUMPKIN, FLAME, GHOST, LILAC, NIGHT, ROOF, VINE = "564B80", "6F4F86", "80597C", "F3E6D8", "9F96C6", "F5812C", "FFC94F", "7DF0B4", "A583E0", "33265A", "3F8590", "6FAE62"
THREAD = "FFE9C8"

def rows_at(rows, crease=80.0):
    """rows: (radius, centre, points, wave, tilt in degrees round x and z, turn). Loops that may lean and wander."""
    out = []
    for r, c, n, wave, tilt, turn in rows:
        q = loop(r, 0, n, wave, turn=turn); out.append(q @ euler((tilt[0], 0, tilt[1])).T + np.array(c, float))
    return skin(out, crease)
def lobes(n, deep, per=2):
    """n soft ribs; the first point of each lies in the fold."""
    return lambda a: (np.where(np.round(a * n * per / TAU).astype(int) % per == 0, 1 - deep, 1.0), 0)

# --- Pumpkins: ribs of stuffed felt with a stitched fold ------------------------------------------------
def gourd_at(a, v, r, ribs, squash=.80):
    """The skin at angle a (0 = front) and height angle v."""
    out = np.cos(v) * r * (.90 + .10 * np.abs(np.cos(a * ribs / 2))); return np.stack([np.sin(a) * out, np.sin(v) * r * squash - .10 * r * np.exp(-(np.pi / 2 - np.abs(v)) ** 2 * 6) * np.sign(v), np.cos(a) * out], -1)
def gourd(m, r, c, ribs=8, color=PUMPKIN, rows=5, per=2, yaw=0.0, stem=True, mat="felt", floor=None, stitched=False, squash=.80, tint=True, light=False):
    c = np.array(c, float); n = ribs * per; a = (np.arange(n) + .5) * TAU / n if per == 2 else np.arange(n) * TAU / n; a = a
    a = np.arange(n) * TAU / n; vs = np.linspace(-np.pi / 2, np.pi / 2, rows + 1); L = [gourd_at(a, np.full(n, v), r, ribs, squash) if abs(abs(v) - np.pi / 2) > .01 else gourd_at(np.zeros(1), np.array([v]), r, ribs, squash) for v in vs]
    me = placed(skin(L, 150), c, (0, yaw, 0)); fold = lambda v: np.abs(np.cos((np.arctan2(v[:, 0] - c[0], v[:, 2] - c[2]) - np.radians(yaw)) * ribs / 2)); lo, hi = c[1] - r * squash, c[1] + r * squash
    f = lambda v: (.62 + .38 * step(lo, hi - r * .3, v[:, 1])) * (.80 + .20 * step(.0, .75, fold(v)))
    if floor is not None: v = me[0].copy(); v[:, 1] = np.maximum(v[:, 1], floor); me = (v, me[1], me[2])
    add(m, me, mat, color, f)
    if stitched:                                                   # a row of thread down some folds
        out = []
        for k in range(1, ribs, 2):
            for v0 in (.05, .45, .85): p = gourd_at(np.full(2, (k + 0) * TAU / ribs + np.pi / ribs) + np.array([-.055, .055]), np.full(2, v0), r * 1.012, ribs, squash); q = p.mean(0); out.append(placed(ribbon(p, q / np.linalg.norm(q), r * .035), c, (0, yaw, 0)))
        add(m, merged(out), "wood", THREAD)
    if stem: s = r; add(m, placed(tube([(0, squash * .84 * s, 0), (.03 * s, squash * s + .10 * s, 0), (.18 * s, squash * s + .30 * s, .04 * s), (.40 * s, squash * s + .30 * s, .06 * s)], [.15 * s, .10 * s, .085 * s, .10 * s], 4 if light else 6, crease=100), c, (0, yaw, 0)), "wood", VINE, grade(c[1] + r * .7, c[1] + r * 1.1, .7))
def patch(cols, r, ribs, c, yaw, lift, squash=.80, k=3):
    """A patch on the pumpkin's skin from columns (x, low, high) of its flat drawing; follows the ribs."""
    v, t = [], []
    for x, lo, hi in cols: v += [(x, lo + (hi - lo) * j / (k - 1)) for j in range(k)]
    v = np.array(v, float); p = gourd_at(v[:, 0] * .80, v[:, 1] * .75, r * lift, ribs, squash)
    for i in range(len(cols) - 1):
        for j in range(k - 1): a = i * k + j; t += [(a, a + k, a + k + 1), (a, a + k + 1, a + 1)]
    n = p / _len(p)[:, None]; return placed((p, n, np.array(t)), c, (0, yaw, 0))
def eye_cols(side, grow=0.0, n=5):
    """A slanted, rounded triangle: wide below, pointing up and out: cheeky, not cruel."""
    x = np.linspace(-1, 1, n); out = []
    for q in x: w = np.sqrt(max(1 - q * q, 0)); out.append((side * (.44 - .30 * q * side * side) if side < 0 else side * (.44 + .30 * q), .16 - grow - .05 * w, .20 + grow + (.44 + .14 * q) * w))
    out = [(cx * (1 + 0) + np.sign(cx - side * .44) * grow * (abs(abs(q) - 1) < .01), lo, hi) for (cx, lo, hi), q in zip(out, x)]
    return sorted(out)
def grin_cols(grow=0.0, n=13, teeth=True):
    x = np.linspace(-.86, .86, n); out = []
    for k, q in enumerate(x):
        w = 1 - (q / .86) ** 2; hi = -.10 - .26 * w; lo = -.10 - .72 * w ** .8 if w > 0 else -.10
        if teeth and not grow: hi -= .17 * (abs(q + .30) < .08 or abs(q - .43) < .08) ; lo += .17 * (abs(q - .02) < .08)
        out.append((q * (1 + grow * .9), lo - grow, hi + grow))
    return out
def carved(m, r, c, ribs=8, yaw=0.0, glow="FFB73A", rim="8A3A22", n=13, teeth=True, squash=.80, eyes=5, k=3):
    """The lit face, with the pumpkin's darker flesh round it."""
    nose = lambda g: [(-.09 - g, -.02 - g, .0 + g * .2), (0, -.03 - g, .15 + g), (.09 + g, -.02 - g, .0 + g * .2)]
    all_ = lambda g, lift, t: merged([patch(q, r, ribs, c, yaw, lift, squash, k) for q in (eye_cols(1, g, eyes), eye_cols(-1, g, eyes), nose(g), grin_cols(g, n, t))])
    add(m, all_(.055, 1.022, False), "wood", rim); add(m, all_(0, 1.040, teeth), "glow", glow)

# --- Witch hats ---------------------------------------------------------------------------------------------
def hat(m, pos, R, h, flop, color, sides=10, brim=1.0, band=None, turn=0.0, wrinkle=.05, stitched=True, square=False, low=.66, mat="felt"):
    """A pointed felt roof that sags and flops over. flop: where the tip goes. brim: how far it stands out, 0 = none."""
    pos = np.array(pos, float); flop = np.array(flop, float); at = lambda t: pos + np.array([0, h * t * (1 - .10 * t * t), 0]) + flop * t ** 2.2; sq = (lambda a: (1 / np.maximum(np.abs(np.cos(a + turn)), np.abs(np.sin(a + turn))) ** .82, 0)) if square else None
    hem = (lambda a: ((sq(a)[0] if sq else 1.0) * 1.0, R * .07 * np.sin(a * 3 + 1))); rows = []
    prof = [(.98 * R * (1 + .16 * brim), -.05, hem), (1.02 * R * (1 + .16 * brim), .015, hem)] if brim else [(1.0 * R, 0, sq)]
    prof += [(.84 * R, .10, sq), (.60 * R, .30, sq), (.60 * R * (1 + wrinkle), .36, None), (.37 * R, .60, None), (.38 * R * (1 + wrinkle), .66, None), (.15 * R, .90, None), (0, 1.0, None)]
    for k, (r, t, w) in enumerate(prof): rows.append((r, at(max(t, 0)) + np.array([0, min(t, 0) * h, 0]), sides if r else 1, w, (0, 0), turn))
    me = rows_at(rows, 100); add(m, me, mat, color, lambda v: low + (1 - low) * step(pos[1] - .1 * h, pos[1] + h * .75, v[:, 1]))
    under = rows_at([(.55 * R, at(0) + (0, .02 * h, 0), sides, sq, (0, 0), turn), rows[0]], 100); add(m, under, mat, color, lambda v: np.full(len(v), .5))
    if band: k = .16; add(m, rows_at([(.80 * R * 1.03, at(.13), sides, sq, (0, 0), turn), (.70 * R * 1.05, at(.235), sides, sq, (0, 0), turn)], 100), "wood", band)
    if stitched and not square:
        out = []
        for k in range(sides):
            a = (k + .5) * TAU / sides + turn; o = np.array([np.sin(a), .55, np.cos(a)]); o /= np.linalg.norm(o); s = np.array([np.cos(a), 0, -np.sin(a)]); p = np.array([np.sin(a), 0, np.cos(a)]) * R * (1 + .10 * brim) * .965 + at(.055) + o * R * .045 + (0, R * .07 * np.sin((a - turn) * 3 + 1) * .7, 0); out.append(ribbon([p - s * R * .13, p + s * R * .13], o, R * .05))
        add(m, merged(out), "wood", THREAD)
    return at(1.0)

# --- Wax and iron -----------------------------------------------------------------------------------------------
def candle(m, c, h, r=.11, sides=7, wax=BONE, flame=1.0, light=False):
    c = np.array(c, float); g = lambda q: placed(q, c)
    if light: add(m, g(rev([(r * 1.35, 0), (r, .06), (r * 1.08, h * .97), (0, h)], 5, 80)), "clay", wax, lambda v: .72 + .28 * step(c[1], c[1] + h, v[:, 1])); s = r / .11; return add(m, g(rev([(0, h), (.050 * s, h + .09 * s), (0, h + .27 * s)], 5, 120)), "glow", "FFB93C")
    add(m, g(rev([(r * 1.45, 0), (r * 1.12, .05), (r, h * .85), (r * 1.10, h * .97), (r * .8, h), (0, h - .03)], sides, 80)), "clay", wax, lambda v: .72 + .28 * step(c[1], c[1] + h, v[:, 1]))
    a = .7; p = np.array([np.sin(a), 0, np.cos(a)]) * r * 1.0; add(m, g(tube([p + (0, h * .95, 0), p * 1.06 + (0, h * .62, 0)], [r * .30, r * .38], 4)), "clay", wax)
    s = r / .11 * flame; add(m, g(rev([(0, h), (.052 * s, h + .075 * s), (.034 * s, h + .15 * s), (0, h + .27 * s)], 6, 100)), "glow", "FFB93C", lambda v: np.ones(len(v)))
def crescent(R, n=9, thin=.52, a0=.28, a1=1.72):
    a = np.linspace(a0, a1, n) * np.pi; out = np.c_[np.cos(a), np.sin(a)] * R; t = (np.linspace(0, 1, n)); inner = out * (1 - (1 - thin) * np.sin(t * np.pi))[:, None] + np.c_[.10 * R * np.sin(t * np.pi), 0 * t]; return out, inner
def moon_plate(R, half, n=9, thin=.52):
    """A flat crescent along z: both faces and the edge."""
    o, i = crescent(R, n, thin); v = np.concatenate([np.c_[q, np.full(n, z)] for z in (half, -half) for q in (o, i)]); t = []
    for k in range(n - 1):
        O, I, P, J = k, k + n, k + 2 * n, k + 3 * n; t += [(O, O + 1, I + 1), (O, I + 1, I), (P, J + 1, P + 1), (P, J, J + 1), (O, P, P + 1), (O, P + 1, O + 1), (I, I + 1, J + 1), (I, J + 1, J)]
    return soften(v, np.array(t), 50)
def slate(m, w, h, d, c, turn, color, round_top=True, n=7, mat="felt", piping=None):
    """A headstone: really a stuffed cushion set on end."""
    a = np.linspace(0, np.pi, n); top = np.c_[np.cos(a) * w / 2, h + np.sin(a) * w * .42] if round_top else np.array([(w / 2, h), (w / 2 * .8, h + .10 * w), (-w / 2 * .2, h - .05 * w), (-w / 2, h + .06 * w)])
    p = np.r_[[(-w / 2 * .96, 0), (w / 2 * .96, 0)], top]; g = lambda q: placed(q, c, turn); far = p - np.array([0, h * .55]); q = p - far / np.maximum(_len(far), 1e-6)[:, None] * w * .09; n_ = len(p); z = lambda a, k: np.c_[a, np.full(n_, k)]
    v = np.concatenate([z(q, -d / 2), z(p, -d * .22), z(p, d * .22), z(q, d / 2), [[0, h * .55, -d / 2 - .03 * w], [0, h * .55, d / 2 + .03 * w]]]); k = np.arange(n_); j = np.roll(k, -1); t = []
    for r in range(3): t += [np.c_[k + r * n_, j + r * n_, j + r * n_ + n_], np.c_[k + r * n_, j + r * n_ + n_, k + r * n_ + n_]]
    t += [np.c_[np.full(n_, 4 * n_), j, k], np.c_[np.full(n_, 4 * n_ + 1), k + 3 * n_, j + 3 * n_]]; y0 = c[1]
    add(m, g(soften(v, np.concatenate(t), 62)), mat, color, lambda u: .68 + .32 * step(y0, y0 + h * 1.2, u[:, 1]))
    if piping: e = z(p * 1.012, 0); add(m, g(tube(e[1:].tolist() + [e[0].tolist()], [w * .035], 3, crease=100)), "wood", piping)
def plank_wall(m, size, c, turn, color, line, rows=4):
    """A block of boards with a few painted joints on the faces."""
    add(m, brick(size, c, .06, turn), "wood", color, lambda v: .74 + .26 * step(c[1] - size[1] / 2, c[1] + size[1] / 2, v[:, 1])); out = []; w, h, d = np.array(size) / 2
    for k in range(1, rows):
        y = -h + 2 * h * k / rows
        for s in (1, -1): out += [ribbon([(-w * .97 * s, y, (d + .006) * s), (w * .97 * s, y, (d + .006) * s)], (0, 0, s), .035), ribbon([((w + .006) * s, y, d * .97 * s), ((w + .006) * s, y, -d * .97 * s)], (s, 0, 0), .035)]
    add(m, placed(merged(out), c, turn), "wood", line)
