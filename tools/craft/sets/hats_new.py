"""Everything worn on top of the head. Horns are in hats_new_horns.py, the tools in hats_new_kit.py."""
from hats_new_kit import *
from shapes import _len
import hats_new_horns
around_ = lambda p: np.arctan2(p[:, 0], p[:, 2])
flat_ = lambda p: np.hypot(p[:, 0], p[:, 2])

@piece("hat_knight", 1600)
def knight(m):
    """A tin helmet, open in front, its visor pushed up; a tuft of red yarn on top. No hair inside."""
    skin = grow(HEAD, .062); mid = np.array([0, 1.60, 0])
    window = lambda p: polygon(np.array([(-.375, 1.0), (.375, 1.0), (.395, 1.50), (.33, 1.76), (.18, 1.86), (0, 1.885), (-.18, 1.86), (-.33, 1.76), (-.395, 1.50)]), p[:, :2])
    tin = carve(both(skin, lambda p: 1.33 - .10 * np.clip(-p[:, 2] * 2, 0, 1) - p[:, 1], k=.03), lambda p: np.maximum(window(p), .10 - p[:, 2]), k=.015)
    bare(m, mesh(tin, (-.62, 1.12, -.62), (.62, 2.3, .62), .080, .34), "tin", "A9B7C4", shade("A9B7C4", .80, 1.06), snug=.03)
    edge = np.array([(-.39, 1.36), (-.40, 1.50), (-.335, 1.765), (-.18, 1.868), (0, 1.893), (.18, 1.868), (.335, 1.765), (.40, 1.50), (.39, 1.36)]); q = curve(np.c_[edge, np.full(9, .5)], 17)
    for _ in range(6): d = skin(q); q[:, 2] -= d * 1.0
    bare(m, tube(q, [.027], 5), "brass", GOLD, snug=.03)
    bare(m, tube([hit(skin, np.array([[0, np.sin(a), np.cos(a)]]), mid)[0] + np.array([0, np.sin(a), np.cos(a)]) * .012 for a in np.radians(np.linspace(40, 168, 10))], [.030, .042, .030], 6), "brass", GOLD)
    # the visor
    v, i = [], []; cols = np.radians(np.linspace(-68, 68, 11))
    for layer in (0, -.022):
        for r, y in ((.585, 1.885), (.640, 1.965), (.655, 2.05), (.610, 2.12)):
            for a in cols: v.append((np.sin(a) * (r + layer), y - .10 * (1 - np.cos(a)) + (0 if layer else 0), np.cos(a) * (r + layer) * .98 + .015))
    n = len(v) // 2; w = len(cols)
    for r in range(3):
        for k in range(w - 1):
            a, b = r * w + k, r * w + k + 1; i += [(a, b, a + w), (b, b + w, a + w), (a + n, a + w + n, b + n), (b + n, a + w + n, b + w + n)]
    for k in range(w - 1): a, b, c, d = k, k + 1, 3 * w + k, 3 * w + k + 1; i += [(a, a + n, b), (b, a + n, b + n), (c, d, c + n), (d, d + n, c + n)]
    bare(m, soften(np.array(v), np.array(i), 45), "tin", "C3CFD9", shade("C3CFD9", .86, 1.05))
    for x in (-1, 1):
        for k in range(3): p = pt(x * (13 + 15 * k), .652, 2.008 - .10 * (1 - np.cos(np.radians(13 + 15 * k)))); bare(m, facing(placed(dot(.02, .008, 6), scale=(1, 2.3, 1)), p + [0, 0, .015], pt(x * (13 + 15 * k), 1, .02)), "clay", "3A3448")
        p, nn = hit(skin, np.array([[x, .30, .12]]) / 1.05, mid)[0], (x, .15, .1); pin(m, .080, p + np.array([x * .012, 0, 0]), nn, "E2A23A", .035, mat="brass", sides=10, seat=False)
    for k, (z, y, h) in enumerate(((.20, 2.20, .25), (.08, 2.25, .31), (-.05, 2.27, .34), (-.18, 2.25, .33), (-.31, 2.17, .30), (-.42, 2.05, .25))):      # a comb of yarn tufts
        bare(m, placed(egg((0, h * .42, 0), (.085, h * .62, .105), 7, 4), (0, y - .02, z), (-32 - 14 * k + 20, 0, 5 * (-1) ** k)), "plush", "D9403A", shade("D9403A", .82, 1.12))

@piece("hat_barbarian", 1600)
def bear(m):
    """A stuffed bear that holds on with both arms."""
    F = "9A6238"; f = join(grow(dome, .080), ball((0, .26, -.03), (.57, .42, .57)), k=.06); f = bumpy(f, lambda p: -.018 * np.exp(-(p[:, 0] / .03) ** 2) * (p[:, 1] > .3))
    put(m, wrap(f, 8, 28, -12), "plush", F)
    for s in (-1, 1):
        put(m, egg((s * .43, .63, -.04), (.165, .165, .085), 10, 5, (0, s * 14, -s * 28)), "plush", F)
        put(m, egg((s * .436, .635, .012), (.100, .100, .055), 10, 4, (0, s * 14, -s * 28)), "felt", "EBC79A")
        arm = join(lock([(s * .55, .24, -.10), (s * .655, .10, .06), (s * .60, .055, .28)], [.10, .105, .10], steps=6), ball((s * .52, .06, .38), (.115, .10, .11)), k=.04)
        put(m, mesh(arm, np.array([s * .60, .14, .14]) - [.24, .24, .38], np.array([s * .60, .14, .14]) + [.24, .24, .38], .078, .62), "plush", F)
        put(m, patch(arm, np.array([s * .55, .055, .485]), circle(.060, 8), .010, rings=()), "felt", "EBC79A")
        p, nn = spot(f, s * 23, .46); put(m, facing(egg((0, 0, 0), (.052, .060, .030), 10, 4), p, nn), "ceramic", INK, lambda v: np.tile(rgb(INK), (len(v), 1)))
        put(m, facing(dot(.017, .008, 6), p + nn * .026 + [.014, .022, 0], nn), "ceramic", "FFFFFF")
    muz = join(ball((0, .315, .555), (.185, .135, .15)), ball((0, .27, .54), (.15, .11, .13)), k=.03)
    put(m, mesh(muz, (-.22, .12, .36), (.22, .5, .75), .070, .7), "felt", "EBC79A"); put(m, egg((0, .385, .685), (.068, .046, .042), 10, 5), "ceramic", INK, lambda v: np.tile(rgb(INK), (len(v), 1)))
    q = [(0, .33, .70), (0, .295, .708), (0, .262, .698)]; put(m, tube(q, [.009], 4), "felt", INK)
    put(m, patch(f, (62, .36), np.array([(-.09, -.08), (.09, -.09), (.08, .09), (-.10, .08)]), .012), "felt", "C9553C")
    a = np.array([(-.09, -.08), (.09, -.09), (.08, .09), (-.10, .08)]); p, nn = spot(f, 62, .36); x, y = basis(nn)
    e = np.array([a[k] + (a[(k + 1) % 4] - a[k]) * t for k in range(4) for t in (.2, .5, .8)]); w = p + e[:, :1] * x + e[:, 1:] * y; w = w - f(w)[:, None] * slope(f, w)
    put(m, sew(w + nn * .010, slope(f, w), .05, .009, 1), "felt", CREAM)

tail_ = lambda a, up: up * np.clip(-np.cos(a), 0, 1) ** 3         # room for a ponytail under the back of a brim
def on_brim(m, lift, wide):
    """A hatband that rises and falls with the brim it lies on."""
    return bent(m, lambda v: v + np.c_[0 * v[:, 0], lift(around_(v), np.clip((flat_(v) - .5) / wide, 0, 1)) * np.interp(v[:, 1], [.04, .15], [1, .5]), 0 * v[:, 0]])

@piece("hat_mage", 1600)
def wizard(m):
    """A tall felt hat that has been sat on more than once, with a tin star on a thread."""
    C = "5A4BA6"; lift = lambda a, t: t ** 1.3 * (.25 * np.clip(np.cos(a), 0, 1) ** 1.3 + .035 * np.sin(a * 3 + .8) - .02) + .03 * t * np.sin(a) ** 2 + t * tail_(a, .10)
    put(m, brim(.50, .86, lift, .026, 34), "felt", C, shade(C, .82, 1.05))
    path = curve([(0, -.02, 0), (0, .24, 0), (-.03, .50, -.03), (.03, .74, -.09), (.20, .93, -.12), (.42, .92, -.08), (.50, .78, -.05)], 14)
    r = np.interp(np.linspace(0, 1, 14), [0, .1, .25, .42, .58, .72, .86, 1], [.585, .565, .44, .32, .225, .15, .095, .045]); r[4] += .035; r[5] -= .022; r[6] += .028; r[7] -= .014; r[9] += .018
    cone = tube(path, r, 20, crease=100)
    put(m, cone, "felt", C, shade(C, .86, 1.12))
    put(m, on_brim(lathe([(.575, .015), (.602, .04), (.570, .135), (.535, .15)], 30, 60), lift, .36), "felt", "2F9C95")
    b = np.array([.02, .21, .515]); put(m, facing(slab(star(.125, .55), .018, .010), b, (0, .50, 1), 6), "brass", GOLD)
    tip = path[-1]; put(m, tube([tip, tip + [.01, -.10, .0]], [.008], 4), "felt", CREAM); put(m, placed(slab(star(.095, .55), .016, .008), tip + [.012, -.18, 0], (0, -20, 8)), "brass", GOLD)
    for at, d, s, roll in (((.31, .38, .19), (.75, .5, .5), .062, 10), ((-.22, .47, .26), (-.6, .4, .75), .078, -12), ((-.33, .30, -.18), (-.8, .5, -.4), .06, 20), ((.12, .55, -.27), (.3, .4, -.9), .07, 0)):
        near = lock(path, r, steps=14); put(m, patch(near, np.array(at) , star(s), .012, roll, rings=()), "felt", "F6D36B")

@piece("hat_top_hat", 1600)
def top_hat(m):
    """Slightly crushed; the card up the sleeve lives in the ribbon."""
    C = "54407A"; put(m, brim(.50, .79, lambda a, t: t ** 1.5 * (.17 * np.sin(a) ** 2 + .17 * np.clip(np.cos(a), 0, 1) - .015) + t * tail_(a, .045), .028, 34), "felt", C, shade(C, .82, 1.05))
    def crush(v):
        t = np.clip(v[:, 1] / .85, 0, 1); a = around_(v); v[:, [0, 2]] *= (1 + .035 * t * np.sin(a * 2 + .6))[:, None]
        v[:, 1] += -.055 * t ** 2 * np.sin(a + .4) * (flat_(v) / .5) - .05 * np.exp(-((v[:, 0] - .1) ** 2 + (v[:, 2] - .05) ** 2) / .05) * (t > .9); v[:, 0] += .10 * t ** 2; v[:, 1] -= .028 * np.sin(np.pi * t) * np.cos(a - 1.2); return v
    prof = [(.565, 0), (.550, .10), (.515, .25), (.500, .42), (.520, .60), (.565, .76), (.572, .80), (.545, .83), (.40, .82), (0, .81)]
    put(m, bent(lathe(prof, 30, 180), crush, 65), "felt", C, shade(C, .84, 1.14))
    rib = bent(lathe([(.545, .015), (.586, .04), (.562, .17), (.53, .185)], 32, 60), crush); put(m, rib, "felt", RED)
    c = pt(38, .600, .235); d = pt(38, 1, .05)
    put(m, facing(slab([(-.115, -.16), (.115, -.16), (.115, .16), (-.115, .16)], .010, .012), c, d, -14), "paper", "FFF6E4"); x = d / np.linalg.norm(d)
    put(m, facing(slab(heart(.078), .010, .006), c + x * .010 + [0, .02, 0], d, -14), "felt", RED)
    pin(m, .062, pt(-30, .585, .105), pt(-30, 1, .1), GOLD, .035); pin(m, .050, pt(-46, .585, .100), pt(-46, 1, .1), "3FA7A0", .035, 30); ledge(m, "felt", C, (0, 2.60), (.22, 2.56), (-.22, 2.56))

@piece("hat_beanie", 1600)
def beanie(m):
    """Knitted by somebody who worries about you, and mended by them too."""
    C = "35A39B"; f = join(grow(dome, .080), ball((0, .33, -.05), (.47, .34, .48)), k=.10); rib = lambda v: 1 - .26 * (np.round(around_(v) / (2 * np.pi) * 44) % 2)
    g = bumpy(f, lambda p: .013 * np.cos(around_(p) * 22) * np.clip(flat_(p) * 5, 0, 1)); v, n, i = wrap(g, 8, 44, -2)
    def stripes(q): c = shade(C, .92, 1.1, rib)(q); k = np.isin(np.arange(len(q)) // 44, (4, 5)); c[k] = rgb(CREAM) * rib(q)[k][:, None]; return c
    put(m, (v, n, i), "knit", C, stripes)
    put(m, bent(lathe([(.50, -.05), (.590, -.055), (.622, .015), (.612, .085), (.555, .115)], 44, 180), lambda q: q * (1 + .022 * (rib(q) > .9))[:, None] ** [1, 0, 1], 180), "knit", C, shade(C, .98, 1.18, rib))
    put(m, fluff((0, .82, -.05), .175, .062), "plush", CREAM)
    put(m, patch(turned([(0, -.05), (.60, -.05), (.625, .015), (.61, .09), (0, .09)]), (34, .022), heart(.085, 12), .016, rings=()), "felt", RED)
    p, nn = round_(g, .52, 4, -50, -22, .012); put(m, sew(p, nn, .13, .013, 1), "felt", "F2A03A")

@piece("hat_crown", 1600)
def crown(m):
    """Cut out of gold paper with blunt scissors, taped at the back."""
    n, teeth = 36, 9; high = [.44, .37, .41, .36, .42, .38, .40, .36, .40]; C = "F5BE35"; v, i = [], []
    for r0 in (0, -.020):
        for row in range(4):
            for k in range(n):
                a = 2 * np.pi * k / n; h = high[(k // 4) % 9]; top = {0: h, 1: .27, 2: .155, 3: .27}[k % 4]; y = [0, .055, .14, top][row]; r = .578 + r0 + y * .13 + (.018 if k % 4 == 0 and row == 3 else 0); v.append((np.sin(a) * r, y, np.cos(a) * r))
    for wall in (0, 1):
        for row in range(3):
            for k in range(n):
                a, b = wall * 4 * n + row * n + k, wall * 4 * n + row * n + (k + 1) % n; t = [(a, b, a + n), (b, b + n, a + n)]; i += t if wall == 0 else [q[::-1] for q in t]
    for k in range(n): a, b = 3 * n + k, 3 * n + (k + 1) % n; i += [(a, b, a + 4 * n), (b, b + 4 * n, a + 4 * n)]
    seat = (0, .135, 0); put(m, placed(soften(np.array(v), np.array(i), 30), seat), "paper", C, shade(C, .90, 1.10))
    put(m, placed(lathe([(.583, .012), (.592, .014), (.600, .070), (.590, .072)], 36, 60), seat), "paper", RED)
    for k in range(teeth):
        d = pt(40 * k, 1, 0); r = .578 + .19 * .13; col = ["E0483F", "3E8FD0", "58B368"][k % 3]
        put(m, facing(dot(.062, .034, 9) if k % 2 else slab(star(.074, .6), .016, .008), d * r + [0, .335, 0], d + [0, -.13, 0]), "plastic", col)
        put(m, egg(d * (.578 + high[k] * .13 + .012) + [0, .135 + high[k] + .015, 0], .040, 6, 4), "plush", CREAM)
    put(m, facing(slab([(-.05, -.12), (.05, -.12), (.05, .12), (-.05, .12)], .006, .002), pt(172, .606, .25), pt(172, 1, -.13), 7), "paper", "F9EFD8")

@piece("hat_cap", 1600)
def cap(m):
    """Six stuffed panels and a paddle for the breeze. The propeller (spin_cap) stands on (0, .70, 0) of the seat."""
    f = join(grow(dome, .082), ball((0, .22, -.01), (.56, .36, .56)), k=.05); f = bumpy(f, lambda p: .026 * np.abs(np.sin(around_(p) * 3)) ** .7 * np.clip(flat_(p) * 4, 0, 1) - .016)
    v, n, i = wrap(f, 8, 36, -9); col = np.arange(36)
    for k in range(6):
        t = np.array([q for r in range(9) for c in range(6) for a in [r * 36 + k * 6 + c] for b in [r * 36 + (k * 6 + c + 1) % 36] for q in ((a, b, a + 36), (b, b + 36, a + 36))])
        C = "3C7FD0" if k % 2 == 0 else "F7C948"; put(m, (v, n, t), "felt", C, shade(C, .90, 1.06, lambda q: .80 + .24 * np.abs(np.sin(around_(q) * 3)) ** .5))
    a = np.linspace(-52, 52, 13); inn = [pt(d, .55, .03) for d in a]; out = [pt(d, .55, .03) + np.array([0, .05 * np.cos(np.radians(d * 1.6)), .36 * np.cos(np.radians(d * 1.73)) ** .75]) for d in a]
    V, T = [], []
    for s in (.022, -.022):
        for t in (0, .5, .92, 1): V += [p + (q - p) * t + [0, (s if t < 1 else s * .3) + .05 * t * (1 - t), 0] for p, q in zip(inn, out)]
    for r in range(3):
        for k in range(12): x, y = r * 13 + k, r * 13 + k + 1; T += [(x, x + 13, y), (y, x + 13, y + 13), (x + 52, y + 52, x + 65), (y + 52, y + 65, x + 65)]
    for k in range(12): x, y = 39 + k, 40 + k; T += [(x, x + 52, y), (y, x + 52, y + 52)]
    put(m, soften(np.array(V), np.array(T), 60), "felt", RED, shade(RED, .9, 1.06))
    p = np.array([p + (q - p) * .80 + [0, .032, 0] for p, q in zip(inn, out)])[1:-1]; put(m, sew(p, np.tile([0, 1., .1], (11, 1)), .055, .011), "felt", CREAM)
    put(m, lathe([(.10, .50), (.105, .545), (.07, .575), (.026, .585), (.022, .68), (0, .69)], 10, 50), "wood", "E2B06A")

@piece("spin_cap", 700)
def propeller(m):
    """Turns on its own around the origin. Two painted ice-cream sticks and a button."""
    side = [(-.02, -.030), (.10, -.045), (.24, -.082), (.36, -.085), (.425, -.045), (.435, 0), (.425, .045), (.36, .085), (.24, .082), (.10, .045), (-.02, .030)]; blade = slab(np.array(side) - [.2, 0], .014, .008)
    for turn, C in ((0, "FFD24D"), (180, "F0703F")):
        v, n, i = placed(placed(blade, (.2, 0, 0)), turn=(-66, 0, 0)); c = shade(C, .95, 1.05)((v, n, i)[0]); c[v[:, 0] > .40] = rgb("FFF6E2")
        v, n, i = placed((v, n, i), turn=(0, turn, 0)); m.add((v, n, i), "wood", C, "", tint=lambda _, c=c: c)
    b, h = button(.075, .04, 12); up = dict(by=(0, .008, 0), turn=(-90, 0, 0)); m.add(placed(b, **up), "plastic", RED); m.add(placed(h, **up), "plastic", INK); m.add(lathe([(0, -.05), (.035, -.045), (.04, 0)], 8), "wood", "E2B06A")

@piece("hat_straw", 1600)
def straw(m):
    """Coiled straw, turned up in front; somebody put a daisy in it."""
    C = "E9BE62"; lift = lambda a, t: t ** 1.4 * (.27 * np.clip(np.cos(a), 0, 1) ** 1.2 - .05 + .035 * np.sin(a * 4 + .5)) + t * tail_(a, .10); q = [.94, .91, .84, .76, .68, .60]
    prof = [(.50, -.02), (.90, -.024)] + [(r, .004 + .018 * (k % 2)) for k, r in enumerate(q)]
    def f(v): a, r = around_(v), flat_(v); t = np.clip((r - .5) / .44, 0, 1); v[:, 1] += lift(a, t); v[:, [0, 2]] *= np.where(r > .925, 1 + .030 * np.sin(a * 17), 1)[:, None]; return v
    ringy = lambda k: lambda v: .84 + .22 * (k(v) % 2)
    b = lathe(prof, 32, 180); key = np.round(np.interp(flat_(b[0]), sorted(q), np.arange(6))[...]).astype(int); s = bent(b, f, 180)
    r0 = flat_(b[0]); lookup = {tuple(np.round(p, 4)): k for p, k in zip(f(b[0].copy()), key)}
    tone = np.array([.84 + .24 * (lookup.get(tuple(np.round(p, 4)), 0) % 2) for p in s[0]]); put(m, s, "wood", C, lambda v: rgb(C) * tone[:, None])
    line = curve([(.585, .0, 0), (.555, .16, 0), (.515, .32, 0), (.42, .46, 0), (.24, .525, 0), (0, .54, 0)], 10)[:, :2]; crown_ = lathe([(max(r + (.012 if k % 2 else 0), 0) if k < 9 else 0, y) for k, (r, y) in enumerate(line)], 30, 180)
    near = lambda v: np.argmin(np.abs(np.hypot(flat_(v), v[:, 1])[:, None] * 0 + np.abs(v[:, 1][:, None] - line[:, 1]) + np.abs(flat_(v)[:, None] - line[:, 0])), 1); put(m, crown_, "wood", C, shade(C, .96, 1.08, lambda v: .86 + .22 * (near(v) % 2)))
    put(m, on_brim(lathe([(.570, .034), (.606, .055), (.588, .13), (.55, .145)], 30, 60), lift, .44), "felt", RED)
    for s in (-1, 1): put(m, tube([(.58, .08, -.17), (.69, .07 + s * .03, -.25), (.77, -.02 + s * .07, -.28 - s * .07)], [.035, .065, .055], 6, 5, .3, (0, 0, 1)), "felt", RED)
    p, d = pt(40, .605, .215), pt(40, 1, .35)
    petals = merged([placed(egg((0, .088, .01), (.040, .066, .018), 6, 3), turn=(0, 0, 45 * k)) for k in range(8)]); put(m, facing(petals, p, d), "felt", "FFFAF0"); pin(m, .052, p + d / np.linalg.norm(d) * .015, d, GOLD, .032, sides=8)

@piece("hat_chef", 1600)
def chef(m):
    """Puffed up like good dough, with a wooden spoon behind the band."""
    C = "FBF4E6"; pleat = lambda v: .88 + .14 * (np.round(around_(v) / 2 / np.pi * 40) % 2)
    put(m, lathe([(.50, -.03), (.575, -.03), (.588, 0), (.565, .24), (.52, .27)], 40, 70), "felt", C, shade(C, .92, 1.0, pleat))
    a = np.linspace(0, 2 * np.pi, 8)[:-1]; puffs = [ball((np.sin(t) * .37 + .03, .52 + .04 * np.sin(t * 2 + 1) - .05 * np.sin(t), np.cos(t) * .37), (.29, .235, .29)) for t in a]
    put(m, mesh(join(*puffs, ball((.02, .66, 0), (.38, .24, .38)), can((0, .30, 0), .545, .16, .05), k=.05), (-.75, .1, -.8), (.8, 1.0, .8), .085, .50), "felt", C, shade(C, .84, 1.04))
    p, d = pt(-48, .60, .13), pt(-48, 1, 0); up = lambda q, *k, **o: put(m, facing(placed(q, turn=(0, 0, 14)), p, d), *k, **o)
    up(tube([(0, -.20, .015), (0, .10, .03), (0, .38, .11)], [.030, .024, .030], 6, 5), "wood", "C98D52"); up(placed(egg((0, 0, 0), (.095, .135, .040), 10, 6), (0, .47, .15), (-14, 0, 0)), "wood", "D79B5E"); up(placed(egg((0, 0, 0), (.062, .095, .012), 8, 4), (0, .475, .185), (-14, 0, 0)), "wood", "A46C3A")
    band = turned([(0, -.03), (.585, -.03), (.565, .25), (0, .25)]); put(m, patch(band, (18, .11), circle(.092, 10, .080), .012, rings=()), "felt", "F3D9A8"); put(m, patch(band, (18, .115), circle(.045, 8), .034, rings=()), "felt", "F2A324")
    q, nn = round_(band, .005, 26, off=.006); put(m, sew(q, nn, .06, .010), "felt", RED)

def spots(m, f, rows, mat, color, lift=.022, n=10):
    for deg, y, r in rows: put(m, patch(f, (deg, y), circle(r, n), lift, rings=(.6,)), mat, color)

@piece("hat_mushroom", 1600)
def mushroom(m):
    """A fat felt toadstool; a little one grows on it."""
    C = "DE3F38"; rise = lambda z: .30 * np.clip(z, 0, 1) ** 1.2 + .07 * step(.25, .55, -z); f = both(ball((0, .09, -.02), (.78, .58, .78)), lambda p: -.06 + rise(p[:, 2]) - p[:, 1], k=.07)
    put(m, wrap(f, 9, 34, -11, c=(0, .16, 0), hem=.92), "felt", C, shade(C, .80, 1.06)); up = lambda v: v + np.c_[0 * v[:, 0], rise(v[:, 2]) * np.clip((flat_(v) - .5) * 5, 0, 1), 0 * v[:, 0]]
    put(m, bent(lathe([(.50, -.04), (.53, -.095), (.545, -.055), (.62, -.075), (.735, -.082)], 40, 180), up), "felt", CREAM, lambda q: rgb(CREAM) * (.80 + .20 * (np.round(around_(q) / 2 / np.pi * 40) % 2))[:, None])
    spots(m, f, ((6, .40, .140), (66, .26, .115), (112, .43, .14), (176, .28, .15), (232, .44, .115), (292, .24, .135), (326, .50, .085)), "felt", "FFF6E2", .024)
    p, nn = spot(f, 38, .52); at = dict(by=p, turn=(24, 0, -20)); put(m, placed(lathe([(.060, -.05), (.048, .06), (.050, .15)], 8, 180), **at), "felt", CREAM)
    put(m, placed(lathe([(.03, .115), (.135, .12), (.150, .15), (.125, .215), (.07, .255), (0, .268)], 12, 100), **at), "felt", "F08A3C"); put(m, placed(placed(dot(.035, .014, 6), (0, .235, .085), (-52, 0, 0)), **at), "felt", "FFF6E2")

@piece("hat_acorn", 1600)
def acorn(m):
    """Felt scales sewn on in rows, a twig on top, and a caterpillar that came with it."""
    C = "B06F3A"; f = both(ball((0, .03, -.01), (.67, .52, .67)), lambda p: -.05 - p[:, 1], k=.08); put(m, wrap(f, 6, 26, -8, hem=.86), "felt", "8A5532", shade("8A5532", .8, 1.0))
    V, N, I, T = [], [], [], []; b = 0
    for row, (count, y0) in enumerate(((15, .035), (14, .155), (12, .275), (9, .385), (6, .475))):
        for k in range(count):
            deg = 360 * (k + .5 * (row % 2)) / count; p, nn = spot(f, deg, y0); x, up = basis(nn); w = np.pi * flat_(p[None])[0] / count * 1.12; h = .098
            q = [(-w, .06, 0), (-w, -.02, .020), (-w * .6, -.072, .030), (0, -.098, .036), (w * .6, -.072, .030), (w, -.02, .020), (w, .06, 0), (0, .075, .008), (0, -.02, .040)]
            v = np.array([p + x * a + up * c for a, c, _ in q]); 
            for _ in range(2): v = v - f(v)[:, None] * slope(f, v, .02)
            g = slope(f, v, .02); v = v + g * np.array([z for *_, z in q])[:, None]; side = np.array([a / w for a, *_ in q])[:, None]; low = np.array([c / h for _, c, _ in q])[:, None]
            g = g + x * side * .35 + up * low * .35; V.append(v); N.append(g / _len(g)[:, None]); I += [(b + 8, b + j, b + (j + 1) % 8) for j in range(8)]; T += [(.86 + .11 * ((k * 2 + row) % 3)) * (1.0 + .16 * (z > .035) - .12 * (z < .01)) for *_, z in q]; b += 9
    put(m, (np.concatenate(V), np.concatenate(N), np.array(I)), "felt", C, lambda v: rgb(C) * np.array(T)[:, None])
    put(m, tube(curve([(0, .48, 0), (0, .62, 0), (.05, .74, -.01), (.15, .79, -.02)], 7), [.078, .052, .050, .064], 7), "wood", "6D4426")
    put(m, placed(leaf(.40, .125, .35, .55), (-.03, .575, .04), (0, 150, 0)), "felt", "7FC04A")
    q = [(.40, .420, .26), (.46, .455, .29), (.50, .395, .345), (.54, .30, .38), (.575, .235, .415)]
    for k, p in enumerate(q): put(m, egg(np.array(p) + [.02, .035, .02], .062 if k else .078, 8, 5), "plush", "F2C53A" if k % 2 else "8FD04A")
    c = np.array(q[0]) + [.02, .035, .02]
    for s in (-1, 1): put(m, egg(c + pt(33 + 26 * s, .066, .028), .018, 5, 4), "ceramic", INK)

@piece("hat_pumpkin", 1600)
def pumpkin(m):
    """Ten stuffed slices pulled in with string, lit from inside."""
    C = "EE862B"; g = lambda p: np.abs(np.cos(around_(p) * 5)); f0 = ball((0, .13, 0), (.665, .46, .665)); f = both(bumpy(f0, lambda p: .062 * (g(p) ** .7 - .8) * np.clip(flat_(p) * 3, 0, 1)), lambda p: -.05 - p[:, 1], k=.05)
    put(m, wrap(f, 9, 40, -13, hem=.88), "felt", C, shade(C, .86, 1.05, lambda v: .74 + .28 * g(v) ** .5))
    put(m, tube(curve([(0, .52, 0), (.01, .66, 0), (.07, .78, -.02), (.19, .82, -.03)], 7), [.11, .064, .056, .072], 7), "felt", "5F8F3A")
    put(m, placed(leaf(.42, .155, .3, .6), (.03, .585, .02), (0, 20, 0)), "felt", "7FB04A"); q = np.linspace(0, 1, 17); put(m, tube(np.c_[-.06 - .34 * q, .62 + .05 * np.sin(q * 3) + .05 * np.sin(q * 18), .10 + .07 * np.cos(q * 18)], [.020, .012], 4), "felt", "7FB04A")
    for s in (-1, 1): put(m, patch(f0, (s * 21, .345), [(-.085, -.055), (.085, -.055), (s * -.02, .09)], .012, rings=(.5,)), "glow", "FFD65A")
    grin = [(-.23, .05), (-.15, -.02), (-.10, .012), (-.065, -.055), (0, -.06), (.03, -.012), (.075, -.055), (.15, -.02), (.23, .05), (.11, .036), (.07, .002), (.03, .030), (-.03, .030), (-.11, .036)]
    put(m, patch(f0, (0, .20), grin, .012, rings=(.5,)), "glow", "FFD65A")

@piece("hat_cauldron", 1600)
def cauldron(m):
    """It boils over, and somebody in there likes it."""
    C = "56557A"; put(m, lathe([(.46, -.05), (.57, -.045), (.665, .06), (.680, .17), (.645, .30), (.565, .375), (.610, .405), (.620, .44), (.585, .47), (.47, .45)], 28, 75), "tin", C, shade(C, .80, 1.12))
    for s in (-1, 1): a = np.radians(np.linspace(-60, 240, 11)); put(m, tube(np.c_[np.cos(a) * .10 + s * .715, np.sin(a) * .11 + .25, 0 * a], [.032], 6, up=(0, 0, 1)), "brass", GOLD)
    brew = [ball((0, .42, 0), (.60, .10, .60))]
    for deg, low, r in ((24, .13, .078), (54, .26, .062), (-36, .20, .072), (150, .18, .078), (215, .27, .060)): brew.append(lock([pt(deg, .40, .46), pt(deg, .59, .485), pt(deg, .685, .36), pt(deg, .70, low)], [.08, r * .9, r * .8, r], steps=7))
    f = join(*brew, ball((.0, .50, .04), (.25, .13, .21)), *[ball((s * .125, .60, .14), .082) for s in (-1, 1)], ball((-.24, .47, -.2), .13), ball((.22, .47, -.24), .10), k=.035); G = "86DB45"
    put(m, mesh(f, (-.8, .05, -.8), (.8, .75, .8), .078, .36), "plastic", G, lambda v: rgb(G) * np.interp(v[:, 1], [.1, .45, .62], [.86, .96, 1.10])[:, None])
    for s in (-1, 1): d = np.array([s * .25, .35, 1]); c = np.array([s * .125, .60, .14]); put(m, facing(dot(.062, .026, 9), c + d / _len(d) * .074, d), "ceramic", "FFFFFF"); put(m, facing(dot(.030, .012, 7), c + d / _len(d) * .098, d), "ceramic", INK)
    put(m, tube([(-.10, .535, .238), (0, .505, .268), (.10, .535, .238)], [.011], 4, 6), "ceramic", INK)
    for p, r in (((-.27, .66, -.12), .055), ((-.19, .77, -.10), .035), ((.26, .63, -.22), .045)): put(m, egg(p, r, 8, 5), "plastic", "B9F27C")

@piece("hat_dish", 1600)
def dish(m):
    """A tin bowl, a string of party lights and the lid of a biscuit box. It hears far-off places."""
    C = "4F7FC8"; f = join(grow(dome, .080), ball((0, .22, 0), (.56, .37, .56)), k=.05); put(m, wrap(f, 6, 28, -6), "tin", C, shade(C, .86, 1.1))
    put(m, lathe([(.54, -.045), (.600, -.035), (.615, .02), (.600, .075), (.56, .085)], 32, 70), "felt", "F4F1E6")
    for k in range(10): put(m, facing(dot(.036, .034, 7), pt(36 * k, .608, .02), pt(36 * k, 1, 0)), "glow", ["5BE0FF", "FF6B8A", "FFD65A"][k % 3])
    put(m, lathe([(.15, .54), (.125, .60), (.055, .625), (.045, .74), (0, .74)], 10, 50), "brass", GOLD)
    at = dict(by=(0, .74, 0), turn=(40, 0, -26)); n = 28; wave = lambda v: np.c_[v[:, 0], v[:, 1] + .016 * np.cos(around_(v) * 14) * (flat_(v) > .36), v[:, 2]]
    put(m, placed(bent(lathe([(0, -.03), (.14, -.012), (.29, .058), (.385, .155), (.425, .185), (.420, .205), (.375, .185), (.275, .090), (.13, .025), (0, .008)], n, 180), wave, 75), **at), "tin", "E9EEF4", shade("E9EEF4", .84, 1.04))
    put(m, placed(tube([(0, 0, 0), (0, .30, 0)], [.022, .016], 6), **at), "brass", GOLD); put(m, placed(egg((0, .34, 0), .068, 10, 6), **at), "glow", "FF5F6D")

@piece("hat_penguin", 1600)
def penguin(m):
    """A stuffed penguin in its own knitted scarf."""
    C = "3D4C80"; f = both(join(ball((0, .12, -.01), (.60, .56, .61)), grow(dome, .07), k=.05), lambda p: -.06 - p[:, 1], k=.05); put(m, wrap(f, 9, 30, -14), "plush", C)
    a = np.linspace(0, 2 * np.pi, 24, endpoint=False); mask = np.c_[.31 * np.sin(a) * (1 + .06 * np.cos(2 * a)), .225 * np.cos(a) - .06 * np.exp(-(np.sin(a) / .28) ** 2) * (np.cos(a) > 0)]
    put(m, patch(f, (0, .345), mask, .018, rings=(.55,)), "felt", "FDFAF2")
    for s in (-1, 1):
        p, nn = spot(f, s * 14, .40, .022); put(m, facing(egg((0, 0, 0), (.046, .058, .024), 9, 4), p, nn), "ceramic", INK); put(m, facing(dot(.016, .008, 5), p + nn * .020 + [.012, .022, 0], nn), "ceramic", "FFFFFF")
        put(m, patch(f, (s * 25, .29), circle(.044, 8, .030), .026, rings=()), "felt", "FFB0B8")
        put(m, placed(egg((0, -.15, 0), (.115, .23, .050), 9, 6), (s * .585, .28, -.02), (0, s * 90, s * 64)), "plush", C)
    p, nn = spot(f, 0, .30); put(m, facing(placed(lathe([(.105, -.02), (.090, .06), (.045, .15), (0, .175)], 8, 100), turn=(90, 0, 0), scale=(1, .72, 1)), p, nn), "felt", "FFA53D")
    for k, (x, z) in enumerate(((-.13, 0), (.02, .03), (.14, -.02))): put(m, tube([(0, .65, 0), (x * .5, .78, z), (x, .85 + .03 * k, z * 1.5)], [.048, .036, .008], 6, 5), "plush", C)
    S = "E2503F"; put(m, lathe([(.50, -.05), (.610, -.05), (.650, .005), (.635, .07), (.57, .10)], 32, 180), "knit", S, lambda v: rgb(S) * (.80 + .24 * (np.round(around_(v) / 2 / np.pi * 32) % 2))[:, None])
    put(m, placed(slab([(-.075, -.17), (.075, -.17), (.065, .10), (-.065, .10)], .024, .012), pt(48, .705, -.075), (-24, 48, 8)), "knit", S); put(m, placed(slab([(-.077, -.02), (.077, -.02), (.077, .02), (-.077, .02)], .028, .006), pt(48, .742, -.155), (-24, 48, 8)), "knit", CREAM)

@piece("hat_igloo", 1600)
def igloo(m):
    """Built of sugar cubes, and somebody lives here."""
    C = "DCEBF8"; f = ball((0, .02, 0), (.645, .60, .645)); V, I, S = [], [], []; b = 0; levels = [-.055, .115, .275, .415, .52]
    for row, count in enumerate((11, 11, 9, 7)):
        for k in range(count):
            if row == 0 and k == 0: continue                        # the porch stands here
            shift = 0 if row != 1 else .5; q = []
            for t in (0, .14, .86, 1):
                for u in (0, .12, .88, 1):
                    deg = 360 * (k - .5 + shift + u) / count; y = levels[row] + (levels[row + 1] - levels[row]) * t; edge = u in (0, 1) or t in (0, 1); q.append((deg, y, edge))
            d = np.array([pt(a, 1, 0) for a, *_ in q]); c = np.array([[0, y, 0] for _, y, _ in q]); p = np.concatenate([hit(f, d[j:j + 1], c[j]) for j in range(16)]); p += slope(f, p) * np.array([-.036 if e else .012 for *_, e in q])[:, None]
            V.append(p); S += [.74 if e else 1.0 + .05 * ((k * 3 + row) % 2) for *_, e in q]; I += [t for r in range(3) for j in range(3) for t in ((b + r * 4 + j, b + r * 4 + j + 1, b + r * 4 + j + 4), (b + r * 4 + j + 1, b + r * 4 + j + 5, b + r * 4 + j + 4))]; b += 16
    V, S = np.concatenate(V), np.array(S); blue = rgb("8FB6E6"); tone = {tuple(np.round(p, 5)): s for p, s in zip(V, S)}
    def ice(v): s = np.array([tone.get(tuple(np.round(p, 5)), 1) for p in v]); return np.where(s[:, None] < .8, blue, rgb(C) * s[:, None])
    put(m, soften(V, np.array(I), 85), "clay", C, ice)
    porch = join(*[pill(pt(0, 0, 0) + [x, y, .52], np.array([x, y, .73]), .068) for x, y in [(np.cos(a) * .185, .10 + np.sin(a) * .185) for a in np.radians(np.linspace(0, 180, 7))] + [(-.185, .0), (.185, .0)]], k=.02)
    put(m, mesh(porch, (-.3, -.08, .44), (.3, .42, .83), .062, .62), "clay", C, shade("CFE2F6", .92, 1.04)); door = [(np.cos(a) * .15, .09 + np.sin(a) * .15) for a in np.radians(np.linspace(0, 180, 8))] + [(-.15, -.08), (.15, -.08)]
    put(m, placed(slab(np.array(door) - [0, .05], .01, .002), (0, .05, .66)), "felt", "2B3560")
    for s in (-1, 1): put(m, placed(egg((0, 0, 0), (.036, .046, .016), 8, 4), (s * .058, .125, .678)), "glow", "FFE9A0"); put(m, placed(disc(.018, 7), (s * .052, .120, .696)), "clay", INK)
    put(m, placed(lathe([(.034, 0), (0, .05)], 6, 60), (0, .070, .672), (90, 0, 0)), "felt", "FFA53D")
    snow = lambda p: ball((0, .50, 0), (.42, .165, .42))(p) - .03 * np.sin(around_(p) * 5) * np.clip(flat_(p) * 4, 0, 1); put(m, wrap(snow, 3, 20, -4, (0, .50, 0)), "felt", "FFFFFF")
    put(m, tube([(.10, .62, -.02), (.12, .92, -.03)], [.013], 5), "felt", "A5623C"); fl = [(0, .10), (.23, .0), (0, -.10)]; put(m, placed(slab(np.array(fl) - [.07, 0], .010, .003), (.20, .84, -.03), (0, 12, -4)), "felt", RED)

@piece("hat_sandcastle", 1600)
def sandcastle(m):
    """Out of a bucket, with shells and a paper flag on a toothpick."""
    C = "EFCB80"; grain = lambda v: 1 + .035 * np.sin(v[:, 0] * 71 + v[:, 1] * 53) * np.sin(v[:, 2] * 67 + 2); teeth_ = []
    def tower(x, z, r, low, high, sides, teeth, tone=1.0):
        put(m, placed(lathe([(r * 1.07, low), (r * 1.03, low + .05), (r * .95, high - .07), (r * 1.09, high - .045), (r * 1.09, high), (0, high)], sides, 45), (x, 0, z)), "clay", C, shade(C, .82 * tone, 1.04 * tone, grain))
        for k in range(teeth): d = pt(360 * (k + .5) / teeth, 1, 0); b = placed(block(np.pi * r / teeth * .62, .042, r * .10 + .012), turn=(0, 360 * (k + .5) / teeth, 0)); teeth_.append(placed(b, d * r * .96 + [x, high + .036, z]))
    tower(0, 0, .570, -.055, .34, 28, 12); tower(0, 0, .325, .30, .63, 18, 7, 1.04)
    for s in (-1, 1): tower(s * .50, .15, .150, -.03, .52, 12, 5, .97)
    put(m, merged(teeth_), "clay", C, lambda v: rgb(C) * np.full((len(v), 1), 1.05))
    f = turned([(0, -.1), (.60, -.1), (.545, .30), (0, .30)]); arch = lambda s: [(-.10 * s, -.13 * s), (.10 * s, -.13 * s), (.10 * s, .04 * s), (.07 * s, .10 * s), (0, .13 * s), (-.07 * s, .10 * s), (-.10 * s, .04 * s)]
    put(m, patch(f, (0, .10), arch(1.12), .016, rings=()), "wood", "7A4A30")
    up = can((0, .45, 0), .318, .2)
    for d in (-26, 26): put(m, patch(up, (d, .45), arch(.42), .012, rings=()), "wood", "7A4A30")
    fan = [(np.sin(b) * .078, np.cos(b) * .078 * (1 + .10 * np.cos(b * 8))) for b in np.radians(np.linspace(105, -105, 11))] + [(0, -.055)]
    for deg, col in ((22, "FF8F7A"), (-22, "FFF6EA"), (95, "FFF6EA"), (150, "FF8F7A"), (210, "7FD0E4"), (-95, "7FD0E4")): put(m, patch(f, (deg, .15), fan, .026, rings=()), "ceramic", col)
    put(m, tube([(0, .60, 0), (0, 1.04, 0)], [.016], 5), "wood", "A5623C"); fl = [(0, .115), (.30, .0), (0, -.115)]
    put(m, bent(placed(slab(np.array(fl) - [.09, 0], .008, .002), (.10, .92, 0)), lambda v: v + np.c_[0 * v[:, 0], 0 * v[:, 0], .05 * np.sin(v[:, 0] * 14)]), "paper", RED); ledge(m, "clay", C, (0, 2.43), (.22, 2.43), (-.22, 2.43))

@piece("hat_die", 1600)
def die_hat(m):
    """A lucky die, stuffed and sewn, worn a little askew. The six is on top, of course."""
    C, half = "F6E9CC", np.array([.575, .43, .575]); at = dict(by=(0, .405, -.01), turn=(-4, 14, 7))
    def f(p): q = p / half; fat = .030 * np.prod(np.clip(1 - np.sort(np.abs(q), 1)[:, :2] ** 2, 0, 1), 1); return box((0, 0, 0), half, .13)(p) - fat
    v, n, i = mesh(f, -half - .05, half + .05, .110, .72); low = (n[:, 1] < -.5) & (flat_(v) < .555); v[low, 1] += .26      # tucked up inside: room for hair
    put(m, placed(bent((v, n, i), lambda q: q, 65), **at), "felt", C, shade(C, .86, 1.05))
    PIPS = {2: [(-1, 1), (1, -1)], 3: [(-1, 1), (0, 0), (1, -1)], 4: [(-1, -1), (-1, 1), (1, -1), (1, 1)], 5: [(-1, -1), (-1, 1), (0, 0), (1, -1), (1, 1)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}
    for number, n in ((5, (0, 0, 1)), (6, (0, 1, .0001)), (2, (0, 0, -1)), (3, (1, 0, 0)), (4, (-1, 0, 0))):
        n = np.array(n, float); x, y = basis(n)
        for a, b in PIPS[number]:
            p = n * np.abs(n @ half) + x * a * .27 + y * b * (.27 if n[1] > .5 else .215); p = p - f(p[None])[0] * slope(f, p[None])[0]
            put(m, placed(facing(lathe_dot, p, slope(f, p[None])[0]), **at), "felt", RED if number in (6, 5) else "3A4F9A")
    e = [np.array([s * half[0], y, half[2]]) for s in (-1, 1) for y in np.linspace(-.24, .27, 5)] + [np.array([x, half[1], half[2]]) for x in np.linspace(-.36, .36, 7)]; e = np.array(e)
    for _ in range(4): e = e - f(e)[:, None] * slope(f, e, .02)
    g = slope(f, e, .02); out = []
    for k, (p, n_) in enumerate(zip(e, g)): d = np.array([1., 0, 0]) if k < 10 else np.array([0, 0, 1.]); out.append(sew([p - d * .001, p + d * .001], [n_, n_], .11, .013)); out[-1] = (out[-1][0][:5], out[-1][1][:5], out[-1][2][:4])
    put(m, placed(merged(out), **at), "felt", "2F9C95")
lathe_dot = dot(.092, .026, 9)

@piece("hat_book", 1600)
def book_hat(m):
    """Somebody only wanted to keep the page, so it lies there open, like a roof."""
    TEAL, PAPER = "26878F", "FBEFD2"; ridge, eave = np.array([0, .64]), np.array([.70, .13]); L = np.linalg.norm(eave - ridge); along = (eave - ridge) / L; deep, tilt = .56, np.degrees(np.arctan2(along[1], along[0]))
    gable = np.array([(0, .565), (.655, .105), (.60, -.065), (-.60, -.065), (-.655, .105)])[::-1]; v, n, i = placed(slab(gable - [0, .2], deep, .012), (0, .2, 0)); put(m, (v, n, i[~(v[i][:, :, 1] < -.04).all(1)]), "paper", PAPER, shade(PAPER, .88, 1.02), snug=0)
    put(m, cavity(.60, -.065, deep - .012), "paper", "C9B48E", snug=.02)
    lines = []
    for z in (-1, 1):
        for s in (-1, 1):
            for k in range(1, 6):
                a = ridge + [0, -.075 - k * .085]; b = a + along * min(.62 / along[0], (a[1] + .03) / -along[1]); d = np.array([-along[1], along[0]]) * .008
                if b[0] - a[0] > .08: q = np.array([(s * (x[0] + t * d[0]), x[1] + t * d[1], z * (deep + .003)) for x in (a, b) for t in (-1, 1)]); lines.append((q, np.tile([0, 0, float(z)], (4, 1)), np.array([(0, 2, 1), (1, 2, 3)]) if s * z > 0 else np.array([(0, 1, 2), (1, 3, 2)])))
    v, n, i = merged(lines); i = np.array([t if np.cross(v[t[1]] - v[t[0]], v[t[2]] - v[t[0]]) @ n[t[0]] > 0 else t[::-1] for t in i]); put(m, (v, n, i), "paper", "C9A874", lambda q: np.tile(rgb("C9A874"), (len(q), 1)))
    r = .06; w, h = L / 2 + .02, deep + .065; board = [(w - r, -h), (w, -h + r), (w, h - r), (w - r, h), (-w, h), (-w, -h)]
    for s in (-1, 1):
        mid = (ridge + eave) / 2 + np.array([-along[1], along[0]]) * .014; lay = lambda q, s=s, mid=mid: placed(q, (s * mid[0], mid[1], 0), (0, 0, s * tilt)); face = lambda q, x, z, up=.034, turn=0, s=s, lay=lay: lay(placed(placed(q, turn=(0, 0, turn)), (s * x, up, z), (-90, 0, 0)))
        b = np.array(board) * [s, 1]; put(m, lay(placed(slab(b, .032, .016, .012), turn=(-90, 0, 0))), "leather", TEAL, shade(TEAL, .88, 1.10))
        for z in (-1, 1): c = np.array([(0, 0), (-.17, 0), (0, .17)]) * [s, z]; g = c.mean(0); put(m, face(slab(c - g, .010, .005), w - .006 + s * g[0] , z * (h - .006) - g[1] , .030), "brass", GOLD)
        put(m, face(slab(star(.165, .55), .016, .008), .02, 0, .040, -90 * s), "brass", GOLD)
        for z in (-1, 1): put(m, face(slab([(-.24, -.016), (.24, -.016), (.24, .016), (-.24, .016)], .006, .003), .0, z * .40, .040), "brass", GOLD)
    put(m, placed(lathe([(0, -h), (.082, -h + .004), (.090, -h + .02), (.090, h - .02), (.082, h - .004), (0, h)], 12, 45), (0, ridge[1] - .006, 0), (90, 0, 0)), "leather", TEAL)
    for z in (-.36, 0, .36): put(m, placed(lathe([(.086, -.034), (.104, -.026), (.104, .026), (.086, .034)], 12, 45), (0, ridge[1] - .006, z), (90, 0, 0)), "brass", GOLD)
    rib = [(.10, .60, h - .02), (.12, .56, h + .045), (.15, .40, h + .055), (.13, .26, h + .06), (.17, .16, h + .085)]; put(m, tube(rib, [.050], 6, 8, .22, (1, 0, 0)), "felt", RED)
    c = np.array(rib[-1]) + [0, -.03, 0]; put(m, egg(c, (.055, .055, .045), 8, 5), "felt", GOLD); put(m, lathe_at(c), "felt", GOLD); ledge(m, "leather", TEAL, (0, 2.52), (.22, 2.34), (-.22, 2.34))
lathe_at = lambda c: placed(lathe([(.030, 0), (.062, -.11), (0, -.10)][::-1], 8, 60), c)
DYES = {"hat_igloo": {"DCEBF8": "hat", "CFE2F6": "hat"}, "hat_acorn": {"B06F3A": "hat", "8A5532": "hat"}, "hat_cap": {"3C7FD0": "hat", "F7C948": "fixed"}, "hat_mage": {"5A4BA6": "hat"}, "hat_knight": {"tin": "hat"}, "hat_cauldron": {"56557A": "hat"}, "hat_dish": {"4F7FC8": "hat"}, "hat_book": {"26878F": "hat", "FBEFD2": "fixed"}}
