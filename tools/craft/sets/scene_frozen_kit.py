"""Shapes of Frozen Music Box: cotton snow, felt firs, bobble hats, glass. Snow is never plain white: cream on top, pale blue below."""
from scene_haunted_kit import rows_at, candle, THREAD
from scene_forest_kit import *
from shapes import _len
COT, COTLOW, ICE, PALE, DEEP, NAVY, RED, BRASS, IVORY, BARK, PINE, LAMP, WARM, LILAC, BLUE, MINT, INK = "EFEFF3", "A9C0E2", "8FC6E8", "C3E2F1", "5E9FD6", "41548F", "C9475C", "F0B447", "F4E8D4", "8E6B70", "3F8C8B", "FFD27A", "FFB04E", "9C8CDC", "5C9FDC", "55AE9A", "2A2F56"
def cot(m, me, lo, hi, mat="knit", low=COTLOW, high=COT):
    """Cotton: blue in its folds, cream where the light is. Of "knit", because white felt and plush on a tree take the palette's colour."""
    a, b = rgb(low), rgb(high); return m.add(me, mat, "FFFFFF", tint=lambda v: a + (b - a) * step(lo, hi, v[:, 1])[:, None])
def frost(m, me, lo, hi, low=DEEP, high=PALE, mat="glass"): return cot(m, me, lo, hi, mat, low, high)
def leaf(m, me, shade, mat="felt"): return add(m, me, mat, "FFFFFF", shade if callable(shade) else (lambda v: np.ones(len(v)) * shade))
def puffs(n, deep=.10, up=.0): return lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, 1 - deep), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 0.0, up))
def drift(m, R, h=.26, n=9, c=(0, 0, 0), squash=(1, 1), rows=2):
    w = puffs(n, .08); p = [(R, 0, w), (R * .95, h * .5, w), (R * .72, h * .92, None), (0, h, None)] if rows > 1 else [(R, 0, w), (R * .78, h * .8, None), (0, h, None)]
    cot(m, placed(skin([loop(r, y, 2 * n if q else n, q, squash) for r, y, q in p], 120), c), c[1] - h * .5, c[1] + h * .9)
def dot(r, n=7, squash=1.0): a = np.arange(n) * TAU / n; return fan(np.c_[np.cos(a) * r, np.sin(a) * r * squash, np.zeros(n)], (0, 0, r * .25), (0, 0, 1))
def orb(r, sides=7, tall=1.0): return rev([(0, -r * tall), (.80 * r, -.60 * r * tall), (r, 0), (.80 * r, .60 * r * tall), (0, r * tall)] if sides > 6 else [(0, -r * tall), (.92 * r, -.38 * r * tall), (.92 * r, .38 * r * tall), (0, r * tall)], sides, 170)
def bauble(m, c, r, color, sides=7, shine=True, band=None):
    """A glass ball with its brass cap and one clean glint."""
    c = np.array(c, float); a = rgb(color); m.add(placed(orb(r, sides), c), "glass", "FFFFFF", tint=lambda v: np.clip(a * (.68 + .42 * step(c[1] - r, c[1] + r, v[:, 1]))[:, None], 0, 1)); add(m, placed(rev([(r * .26, r * .90), (r * .24, r * 1.18), (0, r * 1.2)], 5, 60), c), "brass", BRASS)
    if band: add(m, placed(rev([(r * 1.0, -r * .16), (r * 1.035, 0), (r * 1.0, r * .16)], sides * 2, 100), c), "felt", band)
    if shine: z = np.array([-.45, .55, .70]); z /= np.linalg.norm(z); add(m, facing(dot(r * .20, 6, .62), c + z * r * .985, z, 25), "clay", "F4F7FC")
def flakes(R, wide, both=False):
    """A six-armed flake, flat, towards +z."""
    out = []
    for k in range(3): a = k * TAU / 6; d = np.array([np.sin(a), np.cos(a), 0]) * R; out.append(ribbon([-d, d], (0, 0, 1), wide))
    for k in range(6):
        a = k * TAU / 6; d = lambda t, r: np.array([np.sin(a + t), np.cos(a + t), 0]) * R * r; out.append(ribbon([d(-.42, .86), d(0, .52), d(.42, .86)], (0, 0, 1), wide * .85))
    me = merged(out); return both_sides(me) if both else me
def tier(m, y, R, h, n=8, turn=0.0, snow=True, low=.70, top=.10, cover=.70, droop=.12):
    """One felt skirt of a fir with cotton on its shoulders."""
    w = puffs(n, .20, h * droop); mid = y + h * .5
    leaf(m, skin([loop(R * .42, y + h * .16, n, turn=turn), loop(R, y, 2 * n, w, turn=turn), loop(R * .52, mid, n, turn=turn), loop(R * top, y + h, max(n // 2, 4), turn=turn)] , 100), lambda v: low + (1 - low) * step(y, y + h * .7, v[:, 1]))
    if snow: q = puffs(n, .26, h * .10); g = lambda r: y + h * .5 * (R - r) / (R * .48); cot(m, skin([loop(R * cover, g(R * cover) + h * .015, 2 * n, q, turn=turn), loop(R * cover * .93, g(R * cover * .86) + h * .11, n, turn=turn), loop(R * top * 1.3, y + h * 1.03, max(n // 2, 4), turn=turn)], 120), y + h * .05, y + h * .45)
def trunk(m, r, h, sides=6): add(m, rev([(r * 1.35, -.1), (r, h * .4), (r * .9, h)], sides, 80), "wood", BARK, grade(-.1, h, .66))
def pompom(m, c, r, kind="small", color=None, turn=(10, 20, 0)):
    me, d = pom(np.array(c, float), r, kind, .16, 1.0, turn, .90, under=-1.1); add(m, me, "knit", color or IVORY, lambda v: d)
def beanie(m, c, r, color=None, h=1.35, ribs=8, cuff=IVORY, bob=IVORY, lean=(0, 0), slouch=.0, bobble="small", low=.64, stitch=None):
    """A knitted bobble hat, as a crown or a roof; color None takes the palette's. Returns where the bobble sits."""
    c = np.array(c, float); L = np.array([lean[0], 0, lean[1]]); at = lambda t: c + (0, h * r * t, 0) + L * t * t; w = lambda a: (np.where(np.round(a * ribs * 2 / TAU).astype(int) % 2 == 0, 1.0, .91), 0); n = ribs * 2
    P = [(1.02, .12, n, w), (1.10 + slouch * .3, .36, n, w), (.98 + slouch * .3, .62, n, w), (.62, .88, n, w), (0, 1.0, 1, None)]
    me = rows_at([(q * r, at(t), k, u, (0, 0), 0) for q, t, k, u in P], 100); f = lambda v: (low + (1 - low) * step(c[1], c[1] + h * r * .8, v[:, 1])); add(m, me, "knit", color or "FFFFFF", f) if color else leaf(m, me, f)
    if cuff: k = lambda a: (np.where(np.round(a * n / TAU).astype(int) % 2 == 0, 1.0, .94), 0); add(m, rows_at([(r * .82, c + (0, .0, 0), ribs, None, (0, 0), 0), (r * 1.13, c + (0, r * .02, 0), n, k, (0, 0), 0), (r * 1.17, c + (0, r * .22, 0), n, k, (0, 0), 0), (r * 1.02, c + (0, r * .36, 0), n, k, (0, 0), 0)], 100), "knit", cuff, lambda v: .72 + .28 * step(c[1] - .1 * r, c[1] + .3 * r, v[:, 1]))
    if stitch: add(m, merged([ribbon([c + np.array([np.sin(a), 0, np.cos(a)]) * r * (1.13 + slouch * .3) + (0, h * r * y, 0) for a, y in ((q - .10, .44), (q, .36), (q + .10, .44))], (np.sin(q), 0, np.cos(q)), r * .07) for q in (np.arange(ribs) + .5) * TAU / ribs]), "wood", stitch)
    p = at(1.0) + (0, r * .16, 0)
    if bob: pompom(m, p, r * .34, bobble, bob)
    return p
def crystal(m, c, r, h, turn=(0, 0, 0), color=ICE, high=PALE, sides=6):
    c = np.array(c, float); me = rev([(r * .75, 0), (r, h * .20), (r * .74, h * .74), (0, h)], sides, 25); frost(m, placed(me, c, turn), c[1] - h * .1, c[1] + h * .95, color, high)
def gift(m, c, s, paper, tie, yaw=0.0, bow=True, cut=.05):
    s = np.array(s if np.ndim(s) else (s, s, s), float); g = lambda q: placed(q, c, (0, yaw, 0)); y = lambda q: grade(c[1], c[1] + s[1], .78)(q)
    add(m, g(brick(s, (0, s[1] / 2, 0), cut * s[0])), "paper", paper, y); add(m, g(merged([brick((s[0] * .17, s[1] * 1.03, s[2] * 1.03), (0, s[1] / 2, 0), 0), brick((s[0] * 1.03, s[1] * 1.031, s[2] * .17), (0, s[1] / 2, 0), 0)])), "felt", tie)
    if bow: add(m, g(merged([placed(rev([(0, 0), (.13 * s[0], .13 * s[0]), (.10 * s[0], .27 * s[0]), (0, .30 * s[0])], 5, 100, squash=(1, .6)), (0, s[1] * 1.02, 0), (0, 0, q)) for q in (-58, 58)])), "felt", tie)
def star(R, half, inner=.50):
    o = outline("star", R, 5, inner); f = fan(np.c_[o, np.zeros(len(o))], (0, 0, half), None); return merged([f, placed(f, turn=(0, 180, 0))])
def window(m, c, turn, w, h, frame=BRASS, sill=True):
    g = lambda q: placed(q, c, turn); P = lambda w, h, z: placed(plate(np.r_[[(-w / 2, -h / 2), (w / 2, -h / 2)], np.c_[np.cos(np.linspace(0, np.pi, 5)) * w / 2, h / 2 - w * .3 + np.sin(np.linspace(0, np.pi, 5)) * w * .4]], .05), (0, 0, z))
    add(m, g(P(w + .16, h + .15, 0)), "brass", frame); add(m, g(P(w, h, .03)), "glow", LAMP); add(m, g(merged([ribbon([(0, -h / 2, .092), (0, h * .55, .092)], (0, 0, 1), .045), ribbon([(-w / 2, .02, .092), (w / 2, .02, .092)], (0, 0, 1), .045)])), "wood", "9A5A3C")
    if sill: p = np.array(c, float); cot(m, g(placed(rev([(w * .72, 0), (w * .66, .10), (0, .15)], 8, 120, squash=(1, .34)), (0, -h / 2 - .10, .10))), p[1] - h * .65, p[1] - h * .5)
def glasswall(m, prof_r, y0, y1, c, sides=12, courses=5):
    """A round wall of frosted glass bricks: light and dark rings in turn."""
    c = np.array(c, float); rows = []; dy = (y1 - y0) / courses
    for k in range(courses): r = prof_r * (1.05 if k == 0 else 1.0); rows += [(r, y0 + k * dy), (r, y0 + (k + 1) * dy)]
    me = placed(rev([(prof_r * 1.0, y0 + k * dy) for k in range(courses + 1)], sides, 60), c); me, col = dyed(me, lambda q: np.where((np.floor((q[:, 1] - c[1] - y0) / dy) + np.floor((np.arctan2(q[:, 0] - c[0], q[:, 2] - c[2]) / TAU + 1) * sides)) [:, None] % 2 < 1, rgb("9FD0EA"), rgb("B9DFF0"))); add(m, me, "glass", col, lambda v: .72 + .28 * step(c[1] + y0, c[1] + y1, v[:, 1]))
def tower(m, c, r, tall, hat_, lean=(0, 0), lit=True, sides=12, courses=5, two=True):
    c = np.array(c, float); glasswall(m, r, 0, tall, c, sides, courses); add(m, placed(rev([(r * 1.0, tall - .04), (r * 1.16, tall + .02), (r * 1.16, tall + .14), (r * .9, tall + .16)], sides, 50), c), "brass", BRASS)
    beanie(m, c + (0, tall + .12, 0), r * 1.08, hat_, 1.55, 7, lean=lean, bobble="small", stitch=IVORY)
    if lit:
        for a, h in (((-.42, .70), (.48, .42)) if two else ((0, .60),)): window(m, c + (np.sin(a) * r * .96, tall * h, np.cos(a) * r * .96), (0, np.degrees(a), 0), r * .42, r * .74)
