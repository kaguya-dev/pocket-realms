"""Every hair style and beard, cut for the stuffed head: a few big soft masses with deep grooves, like the doll's own hair.
Each style also has a "_hat" version (flat above the brim line) and a "_crown" version (gathered inside an open crown).
One light colour, because players dye it; the tint only darkens grooves and tips. Ties are parts of their own."""
from piece import *
from shapes import thin
from face import reach
BASE, TIE = "F1E4D3", "FF6B8A"
at = lambda yaw, pitch, off=0.0: reach(yaw, pitch, off, HEAD)
brim = lambda p: 1.80 + .18 * p[:, 2]                   # where hats sit
def cap(thick=.075, front=1.95, side=1.50, back=1.27, sideburn=1.48, k=.05, nape=.9):
    """A stuffed layer on the head. The numbers are how low it reaches."""
    def edge(p):
        a = np.degrees(np.arctan2(np.abs(p[:, 0]), p[:, 2]))
        return (np.interp(a, [0, 38, 58, 78, 100, 125, 180], [front, front - .02, sideburn + .14, sideburn, side, back + .05, back]) - p[:, 1]) * .8
    return both(lambda p: HEAD(p) - thick * np.interp(p[:, 1], [1.2, 1.75], [nape, 1]), edge, k=k)
def combed(count, deep=.016, twist=0.0, turn=0.0):
    """Fat lobes with sharp seams between them, running down from the crown."""
    def by(p):
        a = np.arctan2(p[:, 0], p[:, 2] + .05) + twist * p[:, 1] + turn
        return deep * (np.abs(np.sin(a * count / 2)) * 2 - 1.2) * np.clip(np.hypot(p[:, 0], p[:, 2]) * 4 - .4, 0, 1)
    return by
def gathered(c, count, deep=.013):
    """Seams that all run to where the hair is tied, at c."""
    d = np.array(c, float) - [0, 1.70, 0]; d /= np.linalg.norm(d); x = np.cross(d, (0, .3, 1) if abs(d[1]) > .7 else (0, 1, 0)); x /= np.linalg.norm(x); y = np.cross(d, x)
    def by(p):
        q = p - [0, 1.70, 0]; a, b = q @ x, q @ y
        return deep * (np.abs(np.sin(np.arctan2(a, b) * count / 2)) * 2 - 1.2) * np.clip(np.hypot(a, b) * 5 - .5, 0, 1)
    return by
def strand(*spots, fat, steps=11): return lock([at(*s) for s in spots], fat, steps=steps)
def scrunchie(c, r, axis, fat=.042):
    """A gathered band of cloth around a tail."""
    a = np.linspace(-np.pi / 2, 1.5 * np.pi, 7); v, n, i = lathe([(r + np.cos(x) * fat, np.sin(x) * fat * 1.25) for x in a], 12, 80)
    y = np.array(axis, float) / np.linalg.norm(axis); x = np.cross(y, (0, .31, 1)); x /= np.linalg.norm(x); R = np.stack([x, y, np.cross(x, y)], 1)
    s = 1 + .10 * np.cos(np.arctan2(v[:, 0], v[:, 2]) * 6)[:, None]
    return (v * s) @ R.T + c, n @ R.T, i
def shaded(f, v, n):
    deep = np.clip(f(v + n * .055) / .055, 0, 1)        # low in seams, where the shape is near again
    k = np.interp(v[:, 1], [.8, 1.3, 1.9, 2.3], [.84, .92, .98, 1.0]) * (.60 + .40 * deep)
    return rgb(BASE) * k[:, None] ** np.array([.9, 1.05, 1.2])
def sculpt(m, f, low, high, h, goal, mat="hair", more=None, bone="head"):
    v, _, whole = mesh(f, low, high, h); count = goal * 1.2
    while True:
        if len(whole) > count: v, whole = thin(v, whole, int(count))
        i = whole[(HEAD(v)[whole] > -.045).any(1)]      # what lies inside the head is never seen
        if len(i) <= goal: break
        count = min(count, len(whole)) * min(.98, goal / len(i))
    used, i = np.unique(i, return_inverse=True); v = v[used]; i = i.reshape(-1, 3)
    n = slope(f, v, h * .3); c = shaded(f, v, n) * (more(v)[:, None] if more else 1); m.add((v, n, i), mat, BASE, bone, tint=lambda _: c)
def draped(low, high, most=1.0):
    """Hair that reaches the body moves with the chest there, so that it never swings into it."""
    def w(v): c = most * step(high, low, v[:, 1]); return {"head": 1 - c, "chest": c}
    return w
def hang(base, tail, k=.04):
    """Hair with a tail; hats press only on the hair, not on the tail."""
    f = join(base, tail, k=k); f.base, f.tail = base, tail; return f
def fitted(cut):
    def by(f, *more):
        return join(cut(f.base, *more), f.tail, k=.03) if hasattr(f, "tail") else cut(f, *more)
    return by
@fitted
def in_crown(f):
    """Close to the head where the band sits, loose in the middle and under it."""
    def room(p):
        q = (p - [0, 1.80, 0]) @ euler((-10.2, 0, 0)); r = np.hypot(q[:, 0], q[:, 2])
        return np.minimum(np.minimum(HEAD(p) - .056, r - .37), (HEAD(p) - .056) * .7 + (q[:, 1] - .02) * .7)
    return both(f, room, k=.02)
@fitted
def under_hat(f, peek=True):
    """Flat from the brim line up, full again below it; a thin layer goes on under the hat so that nobody looks bald."""
    flat = lambda p: HEAD(p) - .013 - 1.0 * np.maximum(brim(p) - .07 - p[:, 1], 0)
    if peek: f = join(f, both(grow(HEAD, .016), lambda p: brim(p) - .05 + .02 * np.sin(p[:, 0] * 13 + .6) - p[:, 1]), k=.02)
    return both(f, flat, lambda p: p[:, 1] - brim(p) - .17, k=.02)
def style(name, low=(-.8, .95, -.85), high=(.8, 2.6, .75), h=.034, goal=2700, small=1900, mat="hair", peek=True, more=None, bone="head"):
    def keep(f):
        for end, hat in (("", False), ("_hat", True), ("_crown", "crown")):
            def make(m, hat=hat):
                shape, *ties = f(hat); top = high
                if hat == "crown": shape = in_crown(shape)
                elif hat: shape = under_hat(shape, peek); top = (high[0], 2.15, high[2])
                ties = [t for t, stays in ties if stays or not hat]
                sculpt(m, shape, low, top, h, (small if hat else goal), mat, more, bone)
                for t in ties: m.add(t, "knit", TIE, "head")
            piece("hair_" + name + end, 2200 if hat else 3500)(make)
        return f
    return keep

@style("short")
def short(hat):
    top = bumpy(cap(.080, 1.98, 1.66, 1.44, 1.56, nape=.55), combed(11, .015, .25))
    fringe = [strand((-44, 70, .04), (-20, 50, .085), (6, 35, .075), (24, 27, .04), fat=[.09, .125, .105, .045]),
              strand((-56, 58, .04), (-42, 38, .065), (-30, 26, .045), fat=[.09, .11, .05]),
              strand((20, 66, .04), (40, 42, .075), (56, 22, .045), fat=[.09, .115, .05])]
    tuft = [strand((150, 82, .03), (170, 76, .15), (120, 80, .24), fat=[.09, .085, .035]), strand((200, 70, .03), (215, 58, .14), (225, 46, .15), fat=[.09, .08, .035])]
    return (join(top, *fringe, *tuft, k=.045),)
@style("swept")
def swept(hat):
    top = bumpy(cap(.070, 1.99, 1.60, 1.34, 1.54, nape=.7), combed(12, .014))
    roll = join(ball((.03, 2.13, .22), (.41, .20, .30)), ball((.16, 2.20, .26), (.27, .19, .25)), k=.10)       # a big stuffed roll, combed back and to one side
    roll = bumpy(roll, lambda p: .024 * (np.abs(np.sin((p[:, 0] + .35 * (p[:, 2] - .3)) * 14)) * 2 - 1.2) * step(-.25, .05, p[:, 2]))
    tail = [strand((180 + x, 30, .04), (180 + x, 4, .06), (180 + x, -18, .06), (180 + x * 1.1, -32, .13), fat=[.08, .11, .105, .035]) for x in (-46, 0, 46)]
    return (join(top, roll, *tail, k=.05),)
@style("bob", goal=3300, small=2100, h=.032)
def bob(hat):
    """The approved doll's own hair; only its side locks curl back below the cheek, out of the way of raised arms."""
    S = lambda f: faces.squash(f, 1.05, .955, 1.03)
    top = S(bumpy(faces.scalp(.085, 1.95, 1.42, 1.24, 1.42, .05), faces.combed(14, .016)))
    fringe = S(join(*[faces.strand(*p, fat=[.10, .12, .055]) for p in (((-34, 78, .05), (-32, 46, .080), (-24, 30, .060)), ((8, 78, .05), (4, 48, .085), (2, 32, .062)), ((44, 76, .05), (37, 46, .080), (29, 30, .058)))], k=.045))
    sides = twin(lock([(.40, 1.80, .06), (.50, 1.57, .05), (.485, 1.38, -.05), (.43, 1.23, -.15)], [.12, .125, .115, .05], steps=12))
    back = lock([(0, 1.9, -.36), (0, 1.55, -.47), (0, 1.28, -.42)], [.22, .24, .12], steps=10)
    return (join(top, fringe, sides, back, k=.05),)
def parted(low_=-18):
    return [strand((s * 3, 72, .04), (s * 26, 47, .085), (s * 50, 24, .075), (s * 66, 0, .07), (s * 74, low_, .06), fat=[.08, .125, .12, .105, .06]) for s in (-1, 1)]
@style("long", low=(-.85, .7, -.9), goal=3100, small=2100, bone=draped(1.02, 1.30))
def long(hat):
    top = bumpy(cap(.080, 1.97, 1.42, 1.25, 1.46), combed(12, .015))
    fall = twin(join(lock([(.13, 1.84, -.32), (.15, 1.52, -.46), (.18, 1.36, -.47), (.20, 1.26, -.45)], [.18, .175, .125, .06]),       # much shorter in the middle: the biggest key turns there
                     lock([(.40, 1.80, -.20), (.46, 1.44, -.30), (.43, 1.14, -.435), (.38, .92, -.44)], [.17, .175, .130, .06]), k=.045))
    sides = twin(lock([(.42, 1.80, .04), (.515, 1.55, .03), (.500, 1.38, -.08), (.44, 1.23, -.25)], [.11, .12, .11, .06]))
    return (join(top, *parted(), fall, sides, k=.045),)
@style("long_tucked", low=(-.85, .7, -.8), goal=3100, small=2100, bone=draped(1.02, 1.30))
def long_tucked(hat):
    top = bumpy(cap(.080, 1.97, 1.42, 1.25, 1.46), combed(12, .015))
    front = [lock([(s * .43, 1.72, .0), (s * .465, 1.54, .13), (s * .34, 1.41, .355), (s * .215, 1.23, .445), (s * .17, 1.09, .475)], [.12, .105, .085, .08, .04], steps=16) for s in (-1, 1)]
    nape = [lock([(s * x, 1.90, -.34), (s * x * 1.1, 1.56, -.45), (s * x, 1.31, -.39)], [.19, .19, .10], steps=10) for s, x in ((-1, .20), (1, .20))]        # goes into the cape's collar
    return (join(top, *parted(), *front, *nape, k=.045),)
@style("ponytail", low=(-.75, .75, -1.32))
def ponytail(hat):
    c = np.array([0, 1.46, -.50] if hat else [0, 2.05, -.555])          # tied low under a hat or crown
    top = bumpy(cap(.062, 1.96, 1.60, 1.36, 1.52, nape=.7), gathered(c, 13))
    path = [(0, 1.46, -.40), (0, 1.49, -.62), (0, 1.44, -.80), (0, 1.35, -.94), (0, 1.35, -1.07)] if hat else [(0, 1.96, -.40), (0, 2.12, -.70), (0, 1.84, -.95), (0, 1.46, -.92), (0, 1.18, -1.04)]
    tail = bumpy(lock(path, [.075, .135, .155, .115, .035] if hat else [.075, .165, .21, .175, .045], steps=16), lambda p: .020 * (np.abs(np.cos(p[:, 0] * 17)) * 2 - 1.2) * step(-.62, -.78, p[:, 2]))
    fringe = [strand((-34, 68, .04), (-4, 47, .085), (24, 32, .07), (46, 14, .045), (56, -4, .03), fat=[.08, .125, .115, .075, .035]), strand((-36, 62, .03), (-50, 34, .065), (-62, 8, .04), fat=[.08, .105, .04])]
    return hang(join(top, *fringe, k=.04), tail), (scrunchie(c, .125, (0, .1 if hat else .55, -1), .05), True)
@style("bun", high=(.8, 2.95, .75))
def bun(hat):
    top = bumpy(cap(.062, 1.96, 1.60, 1.36, 1.52, nape=.7), combed(13, .015))
    knot = bumpy(ball((0, 2.47, -.15), (.245, .215, .245)), lambda p: .022 * (np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2] + .15) * 1.5 + p[:, 1] * 9)) * 2 - 1.2))
    wisps = [strand((s * 14, 66, .03), (s * 38, 42, .07), (s * 58, 14, .05), (s * 66, -12, .04), fat=[.08, .11, .085, .035]) for s in (-1, 1)]
    return join(join(top, *wisps, k=.04), knot, k=.02), (scrunchie((0, 2.275, -.13), .150, (0, 1, -.05), .046), False)
@style("curly", h=.036, goal=3200, small=2100, mat="plush")
def curly(hat):
    rng = np.random.default_rng(5); balls = []
    for pitch, count, r, open_ in ((86, 1, .23, 0), (52, 6, .205, 0), (18, 8, .19, 55), (-12, 8, .165, 70)):
        for k in range(count):
            yaw = 360 * (k + (.5 if pitch == 18 else 0)) / count; near = min(yaw, 360 - yaw)
            if near >= open_: balls.append(ball(at(yaw + rng.uniform(-4, 4), pitch, .055), r * rng.uniform(.95, 1.07)))
    return (join(cap(.08, 1.95, 1.48, 1.30, 1.50), *balls, k=.025),)
@style("mohawk", low=(-.65, 1.2, -.9), high=(.65, 3.0, .75), peek=False, goal=2300, small=1100, more=lambda v: np.interp(HEAD(v), [.03, .07], [.78, 1]))
def mohawk(hat):
    row = []
    for pitch, tall in ((50, .24), (68, .36), (88, .42), (110, .40), (132, .34), (154, .24)):
        yaw, up = (0, pitch) if pitch <= 90 else (180, 180 - pitch); a = at(yaw, up, -.03); d = a - [0, 1.74, 0]; d = d / np.linalg.norm(d) + [0, .45, 0]; b = a + d / np.linalg.norm(d) * tall + [0, 0, -.06]
        row.append(lock([a, (a + b) / 2 + [0, 0, .02], b], [.17, .15, .065], steps=7, flat=((1, 0, 0), .85)))
    return (join(cap(.024, 1.97, 1.56, 1.35, 1.54, .02, 1), join(*row, k=.03), k=.04),)
@style("spiky", low=(-1.0, 1.05, -1.0), high=(1.0, 2.9, .85), goal=2900)
def spiky(hat):
    spikes = []
    for yaw, pitch, tall, fat, drop in [(0, 78, .36, .21, -.02), (68, 56, .36, .20, -.04), (-68, 56, .36, .20, -.04), (180, 66, .36, .20, .02), (128, 34, .34, .19, .06), (-128, 34, .34, .19, .06),
                                        (180, 22, .34, .19, .10), (95, 14, .24, .16, .13), (-95, 14, .24, .16, .13), (150, -6, .24, .15, .14), (-150, -6, .24, .15, .14)]:
        a, b = at(yaw, pitch, -.05), at(yaw, pitch, tall); b = b - [0, drop, .05]; spikes.append(lock([a, (a + b) / 2 + [0, .03, 0], b], [fat, fat * .72, .055], steps=5))
    fringe = [strand((x + 6, 60, .05), (x, 42, .10), (x - 10, 27 - abs(x) * .06, .075), fat=[.13, .125, .045]) for x in (-44, -4, 36)]
    return (join(bumpy(cap(.07, 1.96, 1.58, 1.38, 1.53, nape=.7), combed(11)), *spikes, *fringe, k=.04),)
@style("pigtails", low=(-1.15, .62, -.9), high=(1.15, 2.6, .75), goal=3000, small=1890)
def pigtails(hat):
    d = .36 if hat else 0; b = -d * .55
    top = bumpy(cap(.070, 1.97, 1.53, 1.32, 1.50), lambda p: combed(12, .013)(p) - .022 * np.exp(-(p[:, 0] / .03) ** 2) * step(2.0, 2.1, p[:, 1]))
    part = [strand((s * 7, 70, .04), (s * 27, 46, .08), (s * 50, 25, .065), (s * 64, 4, .035), fat=[.08, .12, .105, .04]) for s in (-1, 1)]
    tail = twin(bumpy(lock([(.46, 1.84 - d, -.10 + b), (.72, 1.86 - d, -.12 + b), (.86, 1.58 - d, -.10 + b), (.80, 1.28 - d * .8, -.06 + b), (.90, 1.08 - d * .6, -.03 + b)], [.07, .15, .185, .15, .04], steps=14), lambda p: .018 * (np.abs(np.cos((p[:, 2] - b + .1) * 17)) * 2 - 1.2) * step(.64, .76, p[:, 0])))
    return (hang(join(top, *part, k=.04), tail), *[(scrunchie((s * .585, 1.85 - d, -.11 + b), .085, (s, .1, 0)), True) for s in (-1, 1)])
@style("puffs", low=(-.95, 1.0, -.85), high=(.95, 2.75, .75), goal=3000, small=1890)
def puffs(hat):
    """Two round buns: high on the head, or behind the ears under a hat or crown."""
    c, t, axis = ((.535, 1.38, -.27), (.455, 1.47, -.215), (.75, -.45, -.5)) if hat else ((.545, 2.26, -.10), (.405, 2.115, -.09), (.70, .72, -.05)); c = np.array(c)
    top = bumpy(cap(.070, 1.97, 1.55, 1.33, 1.51, nape=.8), lambda p: combed(12, .013)(p) - .022 * np.exp(-(p[:, 0] / .03) ** 2) * step(2.0, 2.1, p[:, 1]))
    part = [strand((s * 7, 70, .04), (s * 27, 46, .08), (s * 50, 25, .065), (s * 64, 4, .035), fat=[.08, .12, .105, .04]) for s in (-1, 1)]
    bun = twin(bumpy(ball(c, .185 if hat else .215), lambda p: .013 * (np.abs(np.sin(np.arctan2(p[:, 0] - c[0], p[:, 2] - c[2]) * 1.5 + (p[:, 1] - c[1]) * 8)) * 2 - 1.2)))
    return (hang(join(top, *part, k=.04), bun, .02), *[(scrunchie((s * t[0], t[1], t[2]), .115 if hat else .125, (s * axis[0], axis[1], axis[2])), True) for s in (-1, 1)])

# --- Beards: a pad of the same stuffed hair; the painted mouth (y 1.37 to 1.40) stays free under the moustache ----
def on_face(x, y, off=0.0):
    low, high = 0., 1.
    for _ in range(22): mid = (low + high) / 2; low, high = (mid, high) if HEAD(np.array([[x, y, mid]]))[0] < 0 else (low, mid)
    p = np.array([[x, y, low]]); return p[0] + slope(HEAD, p)[0] * off
def moustache(s=1.0): return twin(lock([on_face(.010, 1.452, .010), on_face(.090, 1.450, .020), on_face(.180, 1.424, .016), on_face(.255, 1.462, .008)], [.036 * s, .050 * s, .040 * s, .014], steps=9))
def jaw(thick, top=1.41):
    """A stuffed layer on the lower face that runs out thin toward the ears."""
    layer = lambda p: HEAD(p) - thick * np.interp(p[:, 2], [.16, .37], [-.4, 1])
    return both(layer, lambda p: p[:, 1] - top - np.clip(np.abs(p[:, 0]) - .28, 0, .13) * .5, half((0, 0, .05), (0, 0, -1)), k=.035)
chest = join(can((0, .93, .02), .43, .24, .08), move(ring((0, 0, 0), .215, .115), (0, 1.155, .015), (8, 0, 0)), k=.04)      # room for scarves and buttons
lobes = lambda p: .015 * (np.abs(np.sin(p[:, 0] * 13 + np.pi / 2)) * 2 - 1.2) * step(1.40, 1.28, p[:, 1])
gap = ball((0, 1.385, .48), (.100, .034, .16))
def beard(m, f, h, goal, low=1.0, bone="head"): sculpt(m, f, (-.6, low, -.05), (.6, 1.8, .75), h, goal, bone=bone)
@piece("beard_moustache", 700)
def b1(m): beard(m, moustache(1.1), .020, 420)
@piece("beard_goatee", 700)
def b2(m): beard(m, bumpy(lock([on_face(0, 1.325, .0), (0, 1.25, .445), (0, 1.16, .47), (0, 1.07, .51)], [.075, .105, .080, .022]), lambda p: .005 * (np.abs(np.cos(p[:, 0] * 38)) * 2 - 1.2)), .020, 330); beard(m, moustache(.95), .020, 360)
@piece("beard_full", 700)
def b3(m): beard(m, join(carve(bumpy(join(jaw(.065), ball((0, 1.24, .37), (.32, .16, .21)), k=.08), lobes), gap, chest, k=.03), moustache(1.05), k=.012), .030, 690)
@piece("beard_long", 700)
def b4(m):
    locks = [lock([(0, 1.28, .32), (0, 1.13, .47), (0, 1.01, .53), (0, .91, .55)], [.24, .215, .145, .05]), twin(lock([(.20, 1.30, .31), (.21, 1.16, .43), (.15, 1.04, .49)], [.13, .12, .05]))]
    beard(m, join(carve(bumpy(join(jaw(.065), *locks, k=.05), lobes), gap, chest, k=.03), moustache(1.05), k=.012), .030, 690, .78, draped(.95, 1.25, .7))
