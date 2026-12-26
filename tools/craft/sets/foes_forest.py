"""The forest's enemies after the user's choice (version A of the rough sheet): Wind-up Skeleton, Snip, Doodler, Tin Brute.
Other toys: foes_forest_toys, bosses: foes_forest_bosses. Pictures are painted by foes_forest_paint."""
from foes_forest_paint import *
from shapes import _len
NIGHT = "2B1A2C"
def add(m, mesh_, mat, c, bone_="", **k): m.add(mesh_, mat, c, bone_, tone(mesh_, c, **k))
def hand(m, s, t, mat, c, r=.18, n=330, nails=None, **k):
    """A heavy mitt: palm, three thick fingers curled round the grip, a thumb."""
    P = lambda x, y, z: (x * s, y, z); g = join(ball(P(.84, 1.09, 0), (r * .92, r * .80, r)), pill(P(.79, 1.12, r * .62), P(.87, 1.11, r * 1.22), r * .40, r * .36), *[lock([P(.90, 1.12, z * r), P(.99, 1.08, z * r * 1.05), P(.985, .985, z * r * 1.05)], [r * .37, r * .37, r * .32], steps=4) for z in (-.68, 0, .68)], k=.022)
    add(m, cut(g, n, .034), mat, c, f"hand.{t}", up=(-.45 * s, .45, .77), extra=lambda v: .7 * step(.80, .72, np.abs(v[:, 0])), **k)
def boot(m, s, t, mat, c, sole, fat=1.0, n=300):
    """Weight sits low: a fat boot with a thick sole and a turned-down top."""
    P = lambda x, y, z: (x * s, y, z); f = fat; up = both(join(pill(P(.175, .26, -.02), P(.18, .15, -.01), .118 * f, .13 * f), ball(P(.195, .125, .125), (.160 * f, .120, .205 * f)), k=.07), lambda p: .045 - p[:, 1], k=.02)
    W = lambda v: {f"lowerleg.{t}": step(.15, .28, v[:, 1]), f"foot.{t}": 1 - step(.15, .28, v[:, 1])}
    x = cut(up, n, .040); m.add(x, mat, c, W, tone(x, c, low=(.05, .20), extra=lambda v: .5 * np.exp(-((v[:, 1] - .20 + v[:, 2] * .30) / .018) ** 2)))
    o = [(np.sin(a) * .172 * f + .012 * s, np.cos(a) * (.255 if np.cos(a) > 0 else .185) * f) for a in np.linspace(0, -2 * np.pi, 17)[:-1]]; add(m, placed(slab(np.array(o), .030, .010), P(.185, .034, .075), (-90, 0, 0), (1, 1, 1)), mat, sole, f"foot.{t}")
    add(m, hoop(.112 * f, .042 * f, 12, 5, P(.175, .285, -.02)), mat, sole if sole != "3A2430" else c, f"lowerleg.{t}")
def eyes(m, head, y, x, r, tall, c, dark, lid=.55, tilt=.35, mat="leather", hole=1.75, dim="3A2430"):
    """Small, apart, deep: a dark hollow and a coloured light far inside it."""
    for s in (-1, 1):
        if hole: decal(m, head, oval(x * s, y, r * hole, r * tall * hole * .92, r * tall * lid * 1.5, tilt * s), .008, dark, mat, n=110)
        decal(m, head, oval(x * s, y - r * .08, r, r * tall, r * tall * lid, tilt * s), .016, dim, mat, n=80, h=.018)
        decal(m, head, oval(x * s * .97, y - r * .16, r * .66, r * tall * .66, r * tall * lid * .72, tilt * s), .026, c, "glow", n=60, h=.015)
def metal(m, x, bone_, c="B9C3CE", **k): add(m, x, "brass", c, bone_, deep=.50, high=.35, **k)

# --- Wind-up Skeleton ---------------------------------------------------------------------------------------------------------------
IVORY, PINK, PLUM = "D8B077", "E0457F", "6B2C5C"
def skull_shape():
    cran = join(ball((0, 1.80, -.05), (.495, .445, .475)), ball((0, 1.61, .10), (.40, .26, .36)), k=.10)
    f = join(cran, twin(ball((.275, 1.515, .235), (.155, .085, .160))), ball((0, 1.445, .275), (.225, .130, .195)), k=.055); f = join(f, twin(pill((.065, 1.795, .425), (.335, 1.835, .285), .066, .056)), k=.035)
    f = carve(f, twin(ball((.63, 1.66, .10), (.185, .19, .22))), k=.09); f = carve(f, twin(ball((.335, 1.36, .30), (.120, .105, .16))), k=.04)
    socks = [ball((-.188, 1.655, .475), (.128, .132, .215)), ball((.186, 1.660, .475), (.112, .116, .215))]; nose = join(*[pill((x, 1.508, .50), (x * .25, 1.565, .49), .030, .016) for x in (-.034, .034)])
    return carve(f, *socks, k=.028), socks, nose
def skull_head(m, tris=1360, thread=PINK, light="9A3A00", gold=None):
    """Head, jaw, teeth and eyes; gold = which upper tooth is a gold one."""
    f, socks, nose = skull_shape(); f = carve(f, lambda p: nose(p * [1, 1, .55] + [0, 0, .22]), k=.01); sk = Skin(f, (0, 1.66, .02)); D, B, L = rgb("8A5A34"), rgb(IVORY), rgb("EBCF9C")
    jaw = twin(lock([(0, 1.205, .385), (.165, 1.215, .325), (.285, 1.29, .12), (.345, 1.47, -.02)], [.092, .088, .074, .060], steps=9)); all_ = join(f, jaw)
    on = lambda pts: [lay(f, (x, y, 1.3) if z is None else (x * 2, y * 2 - 1.75, z * 2), (0, 0, -1) if z is None else (-x, 1.75 - y, -z))[0] for x, y, z in pts]
    crack = on([(.10, 2.26, .12), (.17, 2.16, .24), (.12, 2.08, .33), (.22, 2.01, .33), (.19, 1.93, .40), (.27, 1.88, .36)]); twig = on([(.22, 2.01, .33), (.31, 2.03, .26)]); a = np.linspace(-1.75, 1.75, 30); seam = on([(np.sin(t) * .5, 2.02 - .10 * abs(np.sin(t)) + (.022 if k % 2 else -.022), -.02 - np.cos(t) * .42) for k, t in enumerate(a)])
    def paint(p, n, ao):
        c = mix(mix(D, B, step(-.80, .20, n[:, 1])), L, step(.20, .95, n[:, 1]) * .85); c = mix(c, rgb("B98A54"), .45 * step(.05, .75, noise(p, 1.6))); c = mix(c, rgb("F2DDB2"), .35 * step(.35, .9, noise(p + 3, 2.6)))
        c = mix(c, rgb("6A3D2A"), .85 * (1 - ao) ** .8); inside = np.minimum(np.minimum(socks[0](p), socks[1](p)), nose(p * [1, 1, .55] + [0, 0, .22]) + .012); c = mix(c, rgb("5A3227"), step(.035, .010, inside) * .7); c = mix(c, rgb(NIGHT), step(.012, -.012, inside))
        k = np.minimum(line(p, crack), line(p, twig) + .004); c = mix(c, rgb("F6E6C2"), .7 * step(.030, .020, k)); c = mix(c, rgb("4A2A26"), step(.015, .009, k)); c = mix(c, rgb("8B5D38"), .75 * step(.011, .006, line(p, seam)))
        th = cross_stitches(p, crack[1:], .085, .042, .009); return mix(mix(c, rgb("5A2A35"), step(.007, .002, th - .004)), rgb(thread), step(.003, -.002, th))
    sk.put(m, cut(f, tris, .036), "clay", "head", sk.bake(paint, all_))
    J = cut(jaw, 300, .040); m.add(J, "clay", IVORY, "head", tone(J, IVORY, deep=.50, high=.35, extra=lambda v: .8 * step(1.36, 1.46, v[:, 1])))
    add(m, knob((0, 1.345, .13), (.245, .125, .225), 10, 5), "clay", NIGHT, "head")
    def teeth(arc, up):
        for k, (a, L_, r, lean) in enumerate(arc):
            a = np.radians(a); x, z = (np.sin(a) * .178, .275 + np.cos(a) * .160) if up else (np.sin(a) * .176, .215 + np.cos(a) * .168); y = 1.415 - .03 * abs(np.sin(a)) if up else 1.235 + .05 * np.sin(a) ** 2; e = y - L_ if up else y + L_
            T = fang((x, y, z), (x + lean, e, z + (.010 if up else 0)), r); gold_ = up and k == gold; m.add(T, "brass" if gold_ else "clay", "E8CF9E", "head", tone(T, "D0922A" if gold_ else "E6CD9C", deep=.55, high=.45, wear=.2, extra=lambda v, y=y, e=e: .75 * step(.55, .05, np.abs(v[:, 1] - y) / abs(e - y))))
    teeth([(-78, .100, .036, 0), (-46, .125, .044, -.004), (-15, .190, .056, -.006), (18, .172, .054, .010), (49, .118, .043, .004), (79, .098, .036, 0)], True); teeth([(-62, .100, .036, .004), (-31, .108, .040, 0), (34, .118, .041, -.006), (64, .096, .036, 0)], False)
    for s, r, z in ((-1, .058, .335), (1, .050, .335)): m.add(knob((.188 * s, 1.645, z), (r, r * 1.05, r), 10, 6), "glow", light, "head")
@piece("foe_minion", 6150)
def minion(m):
    skull_head(m)
    cap = dict(by=(.12, 2.165, -.06), turn=(-8, 0, -17), scale=.60); C = placed(fluted([(0, -.03), (.385, -.03), (.425, .02), (.375, .17), (.325, .215), (0, .22)], 30, lambda a, y, r: .026 * np.cos(a * 15) * step(.18, .02, y) * step(.2, .34, r)), **cap); metal(m, C, "head", "D63A78", extra=lambda v: .6 * step(.3, .8, noise(v, 4)))
    metal(m, placed(placed(slab(outline("star", .24, inner=.5), .012, .004), (0, .23, 0), (-90, 0, 0)), **cap), "head", "F3E3BF")
    # a stuffed pink belly inside three fat ribs
    K = lambda y: float(np.interp(y, [q[1] for q in PEAR[2:10]], [q[0] for q in PEAR[2:10]])) * .90; B_ = placed(lathe(PEAR, 18, 80), scale=(.90, 1, .88)); m.add(B_, "felt", PINK, trunk, tone(B_, PINK, low=(.55, .80), extra=lambda v: .45 * np.max([np.exp(-((v[:, 1] - y) / .045) ** 2) for y in (1.0, .86, .72)], 0)))
    for y, r in ((1.005, .062), (.865, .066), (.72, .066)): R = hoop(K(y) + .018, r, 15, 6, (0, y, 0), (7, 0, 0), 1, .93, 1.05, gap=74); add(m, R, "clay", IVORY, "chest" if y > .8 else trunk, deep=.48, high=.35, wear=.3)
    add(m, cut(join(twin(lock([(.03, 1.10, .20), (.14, 1.125, .15), (.235, 1.115, .02)], [.050, .056, .070], steps=5)), k=.02), 200, .034), "clay", IVORY, "chest", deep=.48, high=.35)
    q, nn = lay(pear(.9, .88), (0, .845, 1)); add(m, facing(slab(outline("heart", .088, steps=14), .020, .007), q, nn), "felt", "F0C9A0", "chest")
    P_ = [(0, .40), (.27, .40), (.345, .44), (.385, .53), (.375, .60), (.36, .615), (0, .60)]; S = placed(lathe(P_, 18, 60), scale=(.99, 1, .92)); add(m, S, "felt", PLUM, "hips", low=(.40, .60))
    add(m, facing(slab([(-.075, -.06), (.07, -.07), (.08, .06), (-.065, .07)], .014, .005), (.19, .52, .315), (.45, 0, 1), 8), "felt", "C98A3C", "hips")
    for s, t in ((1, "l"), (-1, "r")):
        W = dict(deep=.48, high=.35, wear=.3); near = lambda xs: (lambda v: .7 * np.max([step(.055, .0, np.abs(np.abs(v[:, 0]) - x)) for x in xs], 0))
        add(m, bone((.20 * s, 1.105, 0), (.43 * s, 1.107, -.012), .066, .095, 8), "clay", IVORY, f"upperarm.{t}", extra=near((.44,)), **W); add(m, bone((.47 * s, 1.107, -.012), (.72 * s, 1.107, 0), .070, .098, 8), "clay", IVORY, f"lowerarm.{t}", extra=near((.46,)), **W)
        add(m, placed(hoop(.098, .038, 12, 5), (.715 * s, 1.107, 0), (0, 0, 90)), "felt", PINK, f"lowerarm.{t}"); hand(m, s, t, "clay", IVORY, .170, 290, deep=.48, high=.35, wear=.3)
        add(m, bone((.165 * s, .47, 0), (.172 * s, .17, 0), .080, .105, 8), "clay", IVORY, leg(s), **W)
        F_ = both(join(ball((.185 * s, .095, .02), (.150, .115, .165)), *[ball((.185 * s + x, .080, .235 - abs(x) * .5), (.082, .085, .095)) for x in (-.115, 0, .115)], k=.028), lambda p: .008 - p[:, 1], k=.02); add(m, cut(F_, 250, .038), "clay", IVORY, f"foot.{t}", low=(.0, .13), **W)
@piece("foe_minion_weapon", 620)
def fork(m):
    tines = [lock([(x * .8, .66, 0), (x, .84, .02), (x * .96, 1.17, -.04)], [.046, .046, .026], steps=5) for x in (-.185, 0, .185)]
    F = held(cut(join(pill((0, -.34, 0), (0, .50, 0), .056, .042), ball((0, -.37, 0), (.088, .11, .046)), ball((0, .62, 0), (.235, .12, .046)), *tines, k=.04), 490, .030, (-.4, -.6, -.2), (.4, 1.4, .2)), turn=(0, 90, 0)); metal(m, F, "handslot.r", "AEB9C6", extra=lambda v: .7 * step(.62, .50, v[:, 2]) * step(.35, .48, v[:, 2]))
@piece("foe_minion_key", 360)
def k1(m): key(m, "D63A78", .88, -.42)

# --- Snip: a sock with bad plans ---------------------------------------------------------------------------------------------------------
MUST, BRICK = "DB9A1E", "C23A28"
@piece("foe_rogue", 6000)
def rogue(m):
    body = pear(.93, .92); tail = [(0, 1.80, -.03), (-.03, 2.16, -.05), (-.28, 2.38, -.06), (-.56, 2.28, -.02), (-.66, 2.03, .02)]
    f = join(ball((0, 1.60, 0), (.465, .43, .43)), pill((0, 1.25, 0), (0, 1.0, 0), .27, .24), lock(tail, [.40, .28, .215, .205, .20], steps=10), k=.10); f = join(f, body, k=.05); f = both(f, lambda p: .56 - p[:, 1], k=.02)
    sk = Skin(f, [(0, .60, 0), (0, 1.0, 0), (0, 1.55, 0)] + tail, radii=[.38, .27, .46, .42, .28, .215, .205, .20]); q = lambda x, y, z=1.4, d=(0, 0, -1): lay(f, (x, y, z), d)
    W = hang_ = lambda v: (lambda h: {**{b: x * (1 - h) for b, x in trunk(v).items()}, "head": h})(step(1.02, 1.30, v[:, 1]))
    darn = lay(f, (1.2, 1.78, .55), (-1, -.05, -.45))[0]
    def paint(p, n, ao):
        U = sk.uv(p); a, s = U[:, 0] * 2 * np.pi, U[:, 1] * sk.L; knit = .5 + .5 * np.sin(a * 34) * 1.0; row = .5 + .5 * np.sin(s * 150 + 2.2 * np.abs(np.sin(a * 17)))
        base = np.where((s > sk.L - .60 - .30)[:, None] & (p[:, 1:2] > 1.7), rgb(BRICK), rgb(MUST)); heel = _len((p - [0, 1.22, -.36]) * [1, .8, 1]); base = np.where((heel < .27)[:, None], rgb(BRICK), base)
        c = mix(base * .50 + [.02, 0, .03], base, step(-.85, .15, n[:, 1])); c = mix(c, base * .72 + rgb("FFE6A8") * .28, step(.15, .95, n[:, 1])); c = mix(c, base * .55, .36 * (1 - knit) + .16 * (1 - row)); c = mix(c, base * .62, .40 * step(.1, .8, noise(p, 1.5)))
        c = mix(c, rgb("4E1E1C"), .8 * (1 - ao)); th = np.abs(heel - .285) - .008; c = mix(c, rgb("F3DDAA"), step(.004, -.002, th) * (np.sin(np.arctan2(p[:, 0], p[:, 1] - 1.22) * 14) > -.2)); d = p - darn; e = _len(d)
        grid = np.maximum(np.sin(d[:, 1] * 190), np.sin((d[:, 0] * .5 - d[:, 2]) * 190)); c = mix(c, mix(rgb("1E5E66"), rgb("49A7A2"), step(.0, .6, grid)), step(.115, .105, np.maximum(np.abs(d[:, 1]), np.abs(d[:, 0] * .5 - d[:, 2]) * 1.0) + (e > .2)))
        return mix(c, rgb("8E5510"), .55 * np.exp(-((np.abs(p[:, 1] - 1.21) - .0) / .03) ** 2))
    sk.put(m, cut(f, 1650, .046), "knit", W, sk.bake(paint))
    # the zip is the mouth: tape along both lips, teeth sit in the tape and follow it
    x = np.linspace(-.325, .335, 13); mid = 1.365 + .165 * (np.abs(x) / .33) ** 2.1 + .018 * x; gap = .056 * np.sin(np.linspace(.12, np.pi - .05, 13)) ** .8 * (1 + .25 * np.sin(x * 9)); up, dn = np.c_[x, mid + gap], np.c_[x, mid - gap]
    decal(m, f, poly2(np.r_[up, dn[::-1]]), .010, NIGHT, "leather", n=210)
    for lip, d in ((up, 1), (dn, -1)):
        pts = np.array([q(a, b + d * .016)[0] for a, b in lip]); T = tube(pts, [.012, .030, .032, .030, .012], 5, crease=80); add(m, T, "leather", "8E2A22", "head")
        for k in range(23):
            if (k + (d < 0)) % 2: continue
            a = np.interp(k / 22 * 11 + .5, range(13), lip[:, 0]); b = np.interp(a, lip[:, 0], lip[:, 1]); s = np.degrees(np.arctan(np.interp(a + .03, lip[:, 0], lip[:, 1]) - np.interp(a - .03, lip[:, 0], lip[:, 1])) / .06 * .06 / .06 if False else np.arctan2(np.interp(a + .03, lip[:, 0], lip[:, 1]) - np.interp(a - .03, lip[:, 0], lip[:, 1]), .06))
            o, nn = q(a, b - d * .012); L_ = .058 + .014 * np.sin(k * 2.3); metal(m, facing(brick(.034, L_, .040), o + nn * .008, nn, s), "head", "C9A24A" if False else "C3CBD3")
    o, nn = q(x[-1], mid[-1]); metal(m, facing(pad(.062, .075, .05, .015), o + nn * .02, nn, 25), "head", BRASS); metal(m, facing(pad(.050, .135, .024, .010, (.0, -.085, .012)), o + nn * .02, nn, 12), "head", BRASS)
    for s in (-1, 1):        # sewn bead eyes under heavy cloth lids
        decal(m, f, oval(.175 * s, 1.685, .066, .082, .040, .28 * s), .016, NIGHT, "leather", n=100, h=.020); decal(m, f, oval(.175 * s - .018, 1.690, .017, .020), .024, "F6E9CC", "leather", n=30, h=.011)
        decal(m, f, oval(.175 * s, 1.690, .096, .104, None, .28 * s, .028), .036, "B9780F", "knit", n=100, tint=lambda v: mix(rgb("8A560C"), rgb("D99A24"), step(1.71, 1.79, v[:, 1]))); o, nn = q(.185 * s, 1.835); add(m, facing(pad(.20, .046, .05, .016), o + nn * .010, nn, 17 * s), "leather", "5B2420", "head")
    for y, r in ((.545, .395), (.625, .400)): add(m, hoop(r, .052, 20, 6, (0, y, 0), sz=.98), "knit", BRICK if y < .6 else "EFD9A6", trunk, wear=.25)
    B2 = hoop(.350, .036, 20, 5, (0, .775, 0), (0, 0, -5), sz=.98, tall=1.5); add(m, B2, "leather", "6A3A24", trunk); o, nn = lay(body, (.02, .775, 1)); metal(m, facing(pad(.150, .125, .04, .014), o + nn * .035, nn), "spine", BRASS); add(m, facing(pad(.085, .065, .03, .008), o + nn * .050, nn), "leather", "4A2618", "spine")
    for s, t in ((1, "l"), (-1, "r")):
        A = along([(0, 0), (.098, .02), (.112, .16), (.100, .42), (.092, .52), (.112, .75), (.118, .95), (0, 1)], (.16 * s, 1.09, 0), (.71 * s, 1.105, 0), 10); add(m, A, "knit", MUST, arm(s), extra=lambda v: .55 * np.exp(-((np.abs(v[:, 0]) - .455) / .035) ** 2)); add(m, placed(hoop(.112, .046, 12, 5), (.705 * s, 1.105, 0), (0, 0, 90)), "leather", "8E2A22", f"lowerarm.{t}")
        hand(m, s, t, "leather", BRICK, .170, 300); L2 = along([(0, 0), (.118, .02), (.105, 1), (0, 1)], (.16 * s, .56, 0), (.175 * s, .22, 0), 9); add(m, L2, "knit", MUST, leg(s), deep=.42); boot(m, s, t, "leather", "7A3526", "3A2430", 1.05, 270)
def shears(m, t, side):
    put = lambda x: held(x, t, (0, 90, 0)); blade = [(.02, .16), (.135, .28), (.155, .55), (.110, 1.00), (0, 1.38), (-.04, .95), (-.05, .16)]; h = f"handslot.{t}"
    metal(m, put(slab([(x * side, y) for x, y in blade][::side], .028, .018)), h, "C2CCD6", extra=lambda v: .55 * step(.42, .20, v[:, 2])); metal(m, put(disc((0, .19, 0), (0, 0, 1), .10, .050, 12)), h, BRASS)
    add(m, put(along([(0, 0), (.062, 0), (.062, 1), (0, 1)], (0, -.12, 0), (0, .16, 0), 8)), "leather", "B5301F", h); add(m, put(hoop(.150, .056, 14, 6, (0, -.29, 0), (90, 0, 0), 1, 1.15)), "leather", "B5301F", h, extra=lambda v: .4 * step(.2, .8, noise(v, 3)))
@piece("foe_rogue_weapon", 420)
def snip_r(m): shears(m, "r", 1)
@piece("foe_rogue_weapon_left", 420)
def snip_l(m): shears(m, "l", -1)
@piece("foe_rogue_key", 360)
def k2(m): key(m, "D9A02C", .90, -.44)

# --- Doodler: a hat, a collar, boots, and nobody in between ------------------------------------------------------------------------------------
VIO, MOSS, SUN = "6A3BC4", "8DB52A", "E3A92C"
def skirt(v):
    k = step(.66, .32, v[:, 1]) * .62; left = step(-.16, .16, v[:, 0]); W = {b: w * (1 - k) for b, w in trunk(v).items()}; W["upperleg.l"] = k * left; W["upperleg.r"] = k * (1 - left); return W
@piece("foe_mage", 6250)
def mage(m):
    dark = ball((0, 1.42, 0), (.385, .35, .365)); add(m, cut(dark, 240, .06), "leather", "241631", "head", high=.05, deep=.6); eyes(m, dark, 1.475, .158, .066, 1.12, "4F8A00", "150B1E", .62, .30, hole=0, dim="4C7A1C")
    grin = np.array([(-.170, 1.335, 0), (-.105, 1.290, 0), (-.060, 1.322, 0), (-.005, 1.272, 0), (.050, 1.315, 0), (.100, 1.285, 0), (.185, 1.372, 0), (.215, 1.360, 0)]); decal(m, dark, lambda p: line(p * [1, 1, 0], grin) - .013 - .004 * noise(p, 9), .012, "B9DB4A", "felt", n=130, h=.013)
    hat_from = len(m.parts)
    spine = [(0, 1.74, -.04), (0, 2.02, -.07), (.09, 2.38, -.20), (.36, 2.50, -.38), (.57, 2.24, -.42)]; cone = lock(spine, [.45, .37, .255, .18, .115], steps=11); cone = bumpy(cone, lambda p: .020 * np.sin(p[:, 1] * 21 + p[:, 0] * 6) * step(1.95, 2.2, p[:, 1])); hat = both(cone, lambda p: 1.70 - p[:, 1]); sk = Skin(hat, spine)
    P = lambda x, y, z=1.4: lay(cone, (x, y, z))[0]; star_ = [P(np.sin(a) * r - .03, 2.14 + np.cos(a) * r) for a, r in zip(np.linspace(0, 2 * np.pi, 11), [.135, .058] * 5 + [.135])]; t = np.linspace(.6, 13, 40); curl = [P(.27 + np.cos(a) * a * .0068, 1.90 + np.sin(a) * a * .0068) for a in t]; zap = [P(x, y) for x, y in ((-.27, 2.06), (-.20, 1.98), (-.27, 1.95), (-.19, 1.85))]
    back = [lay(cone, (x, y, -1.6), (0, 0, 1))[0] for x, y in ((-.05, 1.80), (-.02, 1.95), (.02, 2.10), (.05, 2.24))]; patch = lay(cone, (-1.3, 2.0, -.45), (1, 0, .30))[0]
    def paint(p, n, ao):
        B = rgb(VIO); c = mix(B * .48 + [.02, 0, .04], B, step(-.8, .25, n[:, 1])); c = mix(c, rgb("8E63DE"), step(.15, .85, n[:, 1]) * .8); c = mix(c, B * .62, .45 * step(.0, .8, noise(p, 1.7))); c = mix(c, B * .45, .55 * step(-.2, -1, np.sin(p[:, 1] * 21 + p[:, 0] * 6)) * step(1.95, 2.2, p[:, 1])); c = mix(c, rgb("1E1030"), .8 * (1 - ao))
        d = p - patch; e = np.maximum(np.abs(d[:, 1] + .1 * d[:, 2]), np.abs(d[:, 0] * .5 - d[:, 2] * .85)); c = mix(c, mix(rgb("A06B1C"), rgb(SUN), step(-.6, .4, noise(p, 4))), step(.112, .106, e) * (_len(d) < .2)); c = mix(c, rgb("F2E2B8"), step(.010, .005, np.abs(e - .092)) * (np.sin((d[:, 1] - d[:, 0] * .5 + d[:, 2]) * 95) > 0) * (_len(d) < .2))
        rough = .006 * noise(p, 14)
        for pts, w, col in ((star_, .019, "F0C63C"), (curl, .013, "B9DB4A"), (zap, .017, "F08A9A")): c = mix(c, rgb(col), .92 * step(w + .004, w - .004, line(p, pts) + rough))
        k = line(p, back); c = mix(c, B * .35, step(.012, .005, k)); return mix(c, rgb("D8C6F2"), step(.004, -.002, cross_stitches(p, back, .075, .045, .010)))
    sk.put(m, cut(hat, 640, .052), "felt", "head", sk.bake(paint, join(hat, dark)))
    def brim(a, v): r = .36 + .51 * v; up = np.clip(np.cos(a), 0, 1) ** 1.5; return (np.sin(a) * r * (1 - .10 * up * v), 1.715 + v * (-.15 + .58 * up) + .055 * np.sin(a * 3 + 1) * v, np.cos(a) * r * (1 - .42 * up * v))
    n, w = 30, 5; pts = np.array([brim(a, v) for a in np.linspace(0, 2 * np.pi, n + 1)[:-1] for v in np.linspace(0, 1, w + 1)]); T = np.array([t for i in range(n) for j in range(w) for t in ((i * (w + 1) + j, (i + 1) % n * (w + 1) + j, i * (w + 1) + j + 1), ((i + 1) % n * (w + 1) + j, (i + 1) % n * (w + 1) + j + 1, i * (w + 1) + j + 1))]); N = np.zeros_like(pts); F = np.cross(pts[T[:, 1]] - pts[T[:, 0]], pts[T[:, 2]] - pts[T[:, 0]]); [np.add.at(N, T[:, k], F) for k in range(3)]; N /= _len(N)[:, None]
    if N[:, 1].mean() < 0: N, T = -N, T[:, ::-1]
    rr = np.tile(np.linspace(0, 1, w + 1), n); top = (pts + N * .028, N, T); m.add(top, "felt", VIO, "head", lambda _: mix(mix(rgb(VIO) * .5, rgb("7E50D4"), step(.0, .75, rr)), rgb(VIO) * .62, .4 * step(.0, .8, noise(pts, 1.8)))); m.add((pts - N * .028, -N, T[:, ::-1]), "felt", "35196E", "head", lambda _: mix(rgb("1E0F42"), rgb("4A2796"), step(.1, 1, rr)))
    R = tube(np.array([brim(a, 1) for a in np.linspace(0, 2 * np.pi, 33)]), [.046], 6, crease=80); add(m, R, "felt", MOSS, "head"); H_ = placed(hoop(.452, .040, 22, 5, tall=1.6), (0, 1.795, -.045)); add(m, H_, "leather", "7A4A24", "head"); q, nn = lay(cone, (0, 1.80, 1.4)); metal(m, facing(pad(.15, .14, .05, .015), q + nn * .035, nn), "head", BRASS); add(m, facing(pad(.08, .07, .04, .01), q + nn * .05, nn), "leather", "4A2A18", "head"); add(m, knob((.59, 2.13, -.42), .105, 10, 6), "felt", MOSS, "head")
    for q_ in m.parts[hat_from:]: q_['v'] = q_['v'] - [0, .055, 0]
    robe = [(0, .36), (.37, .34), (.425, .38), (.405, .50), (.365, .66), (.325, .80), (.27, .95), (.235, 1.06), (.18, 1.13), (0, 1.14)]; Q = fluted(robe, 26, lambda a, y, r: .030 * np.cos(a * 6.5) * step(.80, .36, y) * step(.1, .3, r)); m.add(Q, "felt", VIO, skirt, tone(Q, VIO, low=(.34, .62), extra=lambda v: .5 * step(.0, -1, np.cos(np.arctan2(v[:, 0], v[:, 2]) * 6.5)) * step(.80, .45, v[:, 1])))
    E_ = hoop(.418, .044, 26, 5, (0, .375, 0)); m.add(E_, "felt", MOSS, skirt, tone(E_, MOSS)); add(m, hoop(.340, .040, 20, 5, (0, .765, 0), tall=1.35), "leather", "7A4A24", trunk); metal(m, disc((0, .765, .375), (0, 0, 1), .082, .028, 12), "spine", BRASS)
    U = hoop(.255, .098, 18, 6, (0, 1.125, 0), (7, 0, 0), wob=lambda a, b: .20 * np.sin(a * 7)); add(m, U, "felt", MOSS, "chest", extra=lambda v: .5 * step(.2, -1, np.sin(np.arctan2(v[:, 0], v[:, 2]) * 7)))
    add(m, facing(slab([(-.085, -.07), (.08, -.085), (.09, .075), (-.075, .08)], .014, .005), lay(lambda p: turned(robe)(p), (.20, .56, 1.2))[0], (.45, .15, 1), 10), "felt", SUN, skirt)
    P2 = cut(join(ball((-.335, .665, .20), (.095, .105, .075)), ball((-.335, .735, .205), (.085, .045, .080)), k=.02), 130, .034); add(m, P2, "leather", "8E5A2C", "hips")
    for s, t in ((1, "l"), (-1, "r")):
        A = along([(0, 0), (.105, .02), (.120, .3), (.125, .6), (.158, .97), (.10, .95), (0, .9)], (.16 * s, 1.08, 0), (.71 * s, 1.105, 0), 12); add(m, A, "felt", VIO, arm(s), extra=lambda v: .5 * np.exp(-((np.abs(v[:, 0]) - .455) / .035) ** 2)); add(m, placed(hoop(.148, .034, 14, 5), (.695 * s, 1.105, 0), (0, 0, 90)), "felt", MOSS, f"lowerarm.{t}")
        hand(m, s, t, "leather", "C98A2A", .168, 300); add(m, along([(0, 0), (.10, .02), (.10, 1), (0, 1)], (.16 * s, .50, 0), (.175 * s, .22, 0), 8), "felt", "35196E", leg(s)); boot(m, s, t, "leather", "8E5A2C", "3A2430", 1.12, 270)
@piece("foe_mage_weapon", 420)
def crayon(m):
    c = lambda prof, a, b, n=12: held(along(prof, (0, a, 0), (0, b, 0), n, 45)); h = "handslot.r"
    add(m, c([(0, 0), (.112, 0), (.122, .03), (.122, .97), (.112, 1), (0, 1)], -.36, .84), "felt", "6E9E1E", h); X = c([(.125, 0), (.138, .02), (.138, .5), (.138, .98), (.125, 1)], -.20, .66); add(m, X, "felt", "D9A93A", h, extra=lambda v: .55 * step(.2, .7, noise(v, 3.4)))
    for y in (-.13, .59): add(m, c([(.139, 0), (.146, .1), (.146, .9), (.139, 1)], y - .036, y + .036), "felt", VIO, h)
    Y = c([(.115, 0), (.085, .45), (.045, .9), (0, 1)], .835, 1.16); add(m, Y, "felt", "7DB51E", h, extra=lambda v: .8 * step(1.02, 1.14, v[:, 2]))
@piece("foe_mage_key", 360)
def k3(m): key(m, "8DB52A", .90, -.42)

# --- Tin Brute: somebody angry under a pot -----------------------------------------------------------------------------------------------------------
BLUE, RUST, LEAD = "2C78B8", "7A3E2A", "8E9AA8"
@piece("foe_warrior", 5480)
def warrior(m):
    dark = ball((0, 1.36, -.01), (.425, .36, .415)); add(m, cut(dark, 120, .075), "leather", "241728", "head", high=.05, deep=.6); eyes(m, dark, 1.475, .172, .088, .86, "8E1200", "140A14", .50, .42, hole=0, dim="7A1E14")
    by, turn = np.array([0, 1.565, -.05]), (-15, 0, 0); M = euler(turn); pot_ = [(0, .0), (.585, .0), (.605, .03), (.615, .48), (.565, .60), (.44, .645), (0, .655)]; put = lambda x: placed(x, by, turn); shape = move(turned([(-.4, 0)] + pot_[1:-1] + [(-.4, .655)]), by, turn); sk = Skin(shape, by + M @ [0, .30, 0]); rng = np.random.default_rng(5); dots = rng.normal(size=(170, 3)); dots /= _len(dots)[:, None]; big = rng.uniform(.012, .030, 170); chips = [(.62, .47), (2.3, .50), (4.2, .44), (5.4, .06), (1.2, .05), (3.3, .08), (.05, .10)]
    def paint(p, n, ao):
        q = (p - by) @ M; B = rgb(BLUE); c = mix(B * .50 + [.02, 0, .03], B, step(-.10, .42, q[:, 1])); c = mix(c, rgb("5FA5D6"), .75 * step(.35, .95, n[:, 1])); c = mix(c, B * .66, .40 * step(.1, .8, noise(p, 1.6))); d = p - sk.c; d /= _len(d)[:, None]
        near = d @ dots.T; k = near.argmax(1); c = mix(c, rgb("D9E2DE"), .8 * step(1.15, .85, np.arccos(np.clip(near[np.arange(len(k)), k], -1, 1)) / big[k])); a = np.arctan2(q[:, 0], q[:, 2]) % (2 * np.pi); chip = np.min([np.hypot(np.minimum(np.abs(a - x), 2 * np.pi - np.abs(a - x)) * .6, q[:, 1] - y) for x, y in chips], 0) + .028 * noise(p, 6)
        c = mix(c, rgb("E8E4D2"), step(.086, .076, chip)); c = mix(c, rgb("3A2A30"), step(.068, .058, chip)); c = mix(c, rgb(RUST), .8 * step(.040, .015, chip)); edge = np.abs(np.hypot(q[:, 0], q[:, 2]) - .56) + np.abs(q[:, 1] - .60); c = mix(c, rgb("9CCBE8"), .6 * step(.10, .03, edge)); c = mix(c, B * .4, .6 * step(.045, .0, np.abs(q[:, 1] - .10)) * .6)
        for y in (.17, .19): c = mix(c, B * .55, .35 * step(.008, .003, np.abs(q[:, 1] - y - .16 - .02 * np.sin(a * 2))))
        return mix(c, rgb("1A1020"), .7 * (1 - ao))
    sk.put(m, put(lathe(pot_[1:], 26, 50)), "clay", "head", sk.bake(paint)); add(m, put(hoop(.622, .054, 24, 5, (0, .0, 0))), "clay", "D6CBB0", "head", extra=lambda v: .7 * step(.35, .8, noise(v, 3)))
    I = put(lathe([(0, .02), (.60, .0)][::-1], 18, 60)); m.add(I, "leather", "170E1A", "head"); add(m, put(along([(0, 0), (.070, 0), (.062, .3), (.090, .85), (.056, 1), (0, 1)], (0, .36, -.58), (0, .45, -1.12), 9)), "leather", "5E3524", "head", extra=lambda v: .6 * step(-.85, -.65, v[:, 2]))
    for s in (1, -1): metal(m, put(disc((.05 * s, .36, -.612), (0, 0, -1), .030, .016, 7)), "head", LEAD)
    for d in (1, -1):        # clothes pegs for horns
        for e in (-1, 1):
            o = np.array([(.056, 0), (.056, .26), (.034, .34), (.066, .44), (.034, .58), (-.030, .58), (-.030, 0)]) * [e, 1]; X = placed(placed(slab(o if e > 0 else o[::-1], .070, .014), (e * .047, 0, 0), (0, 0, -e * 4)), (d * .565, 1.905, -.09), (0, 0, -d * 50), 1.22); add(m, X, "clay", "C98A44" if e > 0 else "B0743A", "head", extra=lambda v: .55 * step(.0, .8, np.sin(v[:, 2] * 70 + 3 * noise(v, 2))))
        metal(m, placed(hoop(.085, .024, 10, 4, (0, .27, 0)), (d * .565, 1.905, -.09), (0, 0, -d * 50), 1.22), "head", LEAD)
    # a dented bucket for a body; its rim is the lower lip, and the teeth stand in it
    tub = [(0, .42), (.31, .42), (.375, .47), (.395, .60), (.385, .74), (.345, .86), (.30, .96), (.29, 1.0), (.26, 1.0), (0, .98)]; Z = placed(fluted(tub, 22, lambda a, y, r: -.022 * np.exp(-((a - .75) / .35) ** 2 - ((y - .66) / .10) ** 2) - .016 * np.exp(-((a + 1.0) / .3) ** 2 - ((y - .56) / .08) ** 2), 60), scale=(1, 1, .98)); metal(m, Z, trunk, LEAD, low=(.42, .70), extra=lambda v: .75 * step(.25, .85, noise(v, 1.7)))
    for y, r in ((.51, .385), (.985, .285)): metal(m, hoop(r, .036, 18, 5, (0, y, 0)), trunk, "77828F")
    for k in range(6): a = np.radians(-62 + k * 24.8 + 12); metal(m, knob((np.sin(a) * .315, .925, np.cos(a) * .315), (.024, .024, .020), 6, 3), "chest", "C9D2DA")
    # the jaw: a tin bowl that hangs from two bolts; the teeth are rooted down inside it, behind the lip
    J = lathe([(0, 1.015), (.25, 1.015), (.40, 1.06), (.485, 1.15), (.505, 1.245), (.462, 1.255), (.44, 1.16), (0, 1.10)], 18, 50); metal(m, J, "head", LEAD, extra=lambda v: np.maximum(.75 * step(.2, .8, noise(v, 1.9)), .95 * step(.468, .450, np.hypot(v[:, 0], v[:, 2])) * step(1.12, 1.15, v[:, 1])))
    metal(m, hoop(.492, .034, 18, 5, (0, 1.245, 0)), "head", "77828F")
    for a, L, r, lean in ((-62, .120, .046, -.02), (-33, .200, .062, -.014), (-2, .105, .046, .008), (29, .175, .058, .012), (60, .115, .046, .02)):
        a = np.radians(a); x, z = np.sin(a) * .440, np.cos(a) * .440; T = fang((x, 1.17, z), (x + lean, 1.245 + L, z + .012), r); m.add(T, "clay", IVORY, "head", tone(T, "DDBF8A", deep=.5, high=.4, wear=.25, extra=lambda v: .85 * step(1.32, 1.24, v[:, 1])))
    for s in (1, -1): metal(m, disc((.512 * s, 1.215, 0), (s, 0, 0), .080, .045, 12), "head", BRASS)
    add(m, hoop(.402, .044, 22, 5, (0, .665, 0), tall=1.5), "leather", "6A3A24", trunk); metal(m, facing(pad(.19, .16, .05, .018), (0, .665, .435), (0, 0, 1)), "spine", BRASS); add(m, facing(pad(.11, .085, .03, .01), (0, .665, .456), (0, 0, 1)), "leather", "3E2016", "spine")
    for s, t in ((1, "l"), (-1, "r")):
        A = along([(0, 0), (.105, .02), (.115, .2), (.100, .45), (.120, .75), (.120, 1), (0, 1)], (.17 * s, 1.08, 0), (.71 * s, 1.105, 0), 10); add(m, A, "leather", "5C4A56", arm(s), extra=lambda v: .55 * np.exp(-((np.abs(v[:, 0]) - .455) / .04) ** 2)); C = along([(.115, 0), (.135, .02), (.172, .95), (.160, 1), (.12, .9)], (.52 * s, 1.105, 0), (.72 * s, 1.105, 0), 12); metal(m, C, f"lowerarm.{t}", LEAD, extra=lambda v: .7 * step(.3, .8, noise(v, 3)))
        hand(m, s, t, "leather", "B23A2A", .198, 250); add(m, along([(0, 0), (.13, .02), (.115, 1), (0, 1)], (.165 * s, .52, 0), (.18 * s, .22, 0), 9), "leather", "5C4A56", leg(s)); boot(m, s, t, "leather", "5E3524", "2B1A22", 1.22, 240)
@piece("foe_warrior_weapon", 600)
def cutter(m):
    t = (0, 62, 0); A = lambda q, c, mat="brass", **k: (metal(m, held(q, turn=t), "handslot.r", c, **k) if mat == "brass" else add(m, held(q, turn=t), mat, c, "handslot.r", **k)); g = lambda v: .6 * step(.30, .40, np.hypot(v[:, 2] - .98, np.hypot(v[:, 0] + .883, v[:, 1] - 1.049))) * step(.3, .7, noise(v, 5))
    A(disc((0, .98, 0), (0, 0, 1), .44, .032, 24, .9), "B4BFCA", extra=g); A(disc((0, .98, 0), (0, 0, 1), .30, .042, 18, .5), "8E9AA8"); A(disc((0, .98, 0), (0, 0, 1), .11, .115, 10), BRASS)
    for d in (-1, 1): A(brick(.11, .58, .032) if False else pad(.11, .58, .034, .012, (0, .73, d * .074), (d * -5, 0, 0)), "6E7986")
    A(along([(0, 0), (.09, .02), (.10, .12), (.070, .3), (.092, .6), (.075, .9), (.10, .95), (0, 1)], (0, -.38, 0), (0, .48, 0), 9), "A8402A", "leather", extra=lambda v: .5 * step(.1, .8, noise(v, 3)))
@piece("foe_warrior_shield", 580)
def lid(m):
    q = lambda prof, n=22: held(placed(lathe(prof, n, 45), (0, 0, .17), (90, 0, 0)), "l"); r = lambda v: np.hypot(v[:, 0] - .883, v[:, 2])
    X = q([(0, -.03), (.52, -.03), (.565, .0), (.50, .045), (.40, .075), (.38, .070), (.22, .115), (0, .135)]); m.add(X, "clay", BLUE, "handslot.l", lambda v: mix(mix(rgb(BLUE) * .55, rgb("4C95CC"), step(.55, .12, r(v)) * .85 + .15), rgb(BLUE) * .5, .5 * step(.1, .7, noise(v, 2.5)) + .6 * np.exp(-((r(v) - .385) / .02) ** 2)))
    add(m, held(placed(hoop(.545, .044, 22, 5), (0, 0, .175), (90, 0, 0)), "l"), "clay", "D6CBB0", "handslot.l", up=(0, 1, .4), extra=lambda v: .7 * step(.35, .8, noise(v, 3))); add(m, q([(0, .12), (.085, .12), (.065, .18), (.125, .225), (.11, .285), (0, .305)], 11), "leather", "5E3524", "handslot.l", up=(0, 1, 0))
@piece("foe_warrior_key", 360)
def k4(m): key(m, "3E9DB0", .86, -.50, 1.0)

import foes_forest_toys, foes_forest_bosses
