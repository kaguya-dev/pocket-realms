"""Things on the back. The hair hangs down to y 1.16 and out to z -.70, so they stay under it, beside it or behind it.
What the key's shaft passes through ends before z -.72, like today's, so the game can keep its key room."""
from extras_new_kit import *
from extras_new_kit import _len
RED, CREAM, GOLD, INK, BROWN = "D9483F", "F7EAD0", "E9AC3A", "2A1A35", "7E4A2C"
CH = "chest"
def turn(n): return np.linspace(0, 2 * np.pi, n, endpoint=False)

@piece("back_backpack", 1500)
def backpack(m):
    main = box((0, .850, -.550), (.265, .175, .150), .10); m.add(sculpt(main, (-.3, .66, -.72), (.3, 1.07, -.37), .045, 330), "felt", "C98149", CH)
    flap = both(grow(main, .026), lambda p: .875 + .5 * np.abs(p[:, 0]) ** 1.5 - p[:, 1] - 1.2 * np.maximum(-p[:, 2] - .65, 0), k=.02); m.add(sculpt(flap, (-.33, .80, -.75), (.33, 1.09, -.36), .040, 320), "felt", "8F4F2E", CH)
    for s in (-1, 1):
        m.add(around_((s * .285, .790, -.54), (.085, .12, .115), box((s * .280, .790, -.54), (.062, .092, .09), .05), .034, 110), "felt", "A9653B", CH)
        m.add(sweep([(s * .115, .950, -.728), (s * .115, .865, -.738), (s * .115, .785, -.716)], (0, 0, -1), band(.026, .012)), "leather", "5E3522", CH); m.add(disc((s * .115, .860, -.744), .036, .014, (0, 0, -1), 9, 0, .3), "brass", GOLD, CH)
    c = np.array([0, .640, -.585]); q, t = crisp(placed(lathe([(0, -.31), (.055, -.31), (.086, -.29), (.089, -.10), (.089, .10), (.086, .29), (.055, .31), (0, .31)], 12, 60), c, (0, 0, 90)), lambda c_: pick(np.abs(c_[:, 0]) > .295, "4FA79A", "F7EAD0")); m.add(q, "knit", "4FA79A", CH, t)
    for x in (-.16, .16): m.add(sweep([c + (x, np.sin(a) * .094, np.cos(a) * .094) for a in turn(10)], [(0, np.sin(a), np.cos(a)) for a in turn(10)], tape(.022, .010), True, 80), "leather", "5E3522", CH)

@piece("back_quiver", 1500)
def quiver(m):
    at = dict(by=(.0, .780, -.555), turn=(-8, 0, 57)); m.add(placed(lathe([(0, -.33), (.085, -.325), (.112, -.29), (.120, 0), (.135, .245), (.120, .255), (.105, .235), (0, .19)], 16, 45), **at), "leather", "A5623C", CH)
    for y, r in ((.205, .142), (-.235, .126)): m.add(placed(lathe([(r - .02, y - .045), (r + .012, y - .032), (r + .012, y + .032), (r - .02, y + .045)], 16, 60), **at), "knit", "E9C05A", CH)
    m.add(placed(facing(slab(outline("heart", .060, steps=12), .014, .008), (0, 0, -.124), (0, 0, -1)), **at), "felt", RED, CH)
    for k, (x, z, h, c) in enumerate(((-.055, .03, .50, "F0634F"), (.055, .02, .57, "F6C63C"), (0, -.055, .46, "4FA3E0"))):
        m.add(placed(tube([(x, .1, z), (x * 1.5, h + .06, z * 1.5)], [.016, .016], 5), **at), "wood", "E8C98E", CH)
        for a in (0, 90): m.add(placed(placed(slab([(0, -.15), (.060, -.085), (.066, .055), (0, .010), (-.066, .055), (-.060, -.085)], .009, .004), (x * 1.5, h, z * 1.5), (0, a + k * 25, 0)), **at), "felt", c, CH)

@piece("back_wings", 1500)
def wings(m):
    """Two sheets of folded paper, pleated like a fan and held by a button."""
    root = np.array([.05, .880, -.430]); tips = np.array([(.86, 1.46, -.74), (.99, 1.34, -.73), (1.08, 1.19, -.71), (1.10, 1.03, -.69), (1.05, .88, -.66), (.94, .75, -.63), (.77, .66, -.59), (.56, .61, -.55)])
    for s in (1, -1):
        for lay, (size, tone) in enumerate(((1.0, "FFF8EA"), (.66, "F3D9A8"))):
            line = [root + (t - root) * size + [0, 0, -.045 * lay] for t in tips]; ridge = [line[0]] + [q for a, b in zip(line, line[1:]) for q in ((a * .5 + b * .5 - root) * .90 + root + [0, 0, .060 * size], b)]
            v, t = [], []
            for a, b in zip(ridge, ridge[1:]):
                b0 = len(v); o = np.array([0, 0, .008]); v += [root + o, a + o, b + o, root - o, a - o, b - o]; t += [(b0, b0 + 1, b0 + 2), (b0 + 3, b0 + 5, b0 + 4), (b0 + 1, b0 + 4, b0 + 5), (b0 + 1, b0 + 5, b0 + 2)]
            v, t = np.array(v), np.array(t); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); want = np.where(np.arange(len(t)) % 4 == 0, 1, np.where(np.arange(len(t)) % 4 == 1, -1, 0)); wrong = (fn[:, 2] * want < 0); mid = v[t].mean(1) - root; wrong |= (want == 0) & ((fn * mid).sum(1) < 0); t[wrong] = t[wrong][:, ::-1]
            q = soften(v, t, 12); q = q if s > 0 else flipped(q); m.add(q, "paper", tone, CH)
    p = root * [0, 1, 1] + [0, 0, -.030]; m.add(around_(p, (.10, .10, .06), ball(p, (.085, .085, .045)), .028, 120), "felt", RED, CH); button(m, p + [0, 0, -.04], .058, (0, 0, -1), GOLD, "wood", CH)

@piece("back_balloon", 1500)
def balloon(m):
    c = np.array([.74, 2.46, -.72]); q, t = crisp(placed(lathe([(0, -.30), (.035, -.285), (.085, -.225), (.165, -.135), (.225, -.02), (.240, .075), (.215, .165), (.150, .235), (.070, .270), (0, .278)], 18, 180), c), lambda p: pick(np.arctan2(p[:, 0] - c[0], p[:, 2] - c[2]) / (2 * np.pi) * 6 % 1 < .5, "E84B50", "F2696A")); m.add(q, "clay", "E84B50", CH, t)
    m.add(placed(lathe([(0, .02), (.018, .02), (.052, -.03), (0, -.02)], 8, 60), c - [0, .30, 0]), "clay", "C93A44", CH); n = np.array([-.45, .25, -.86]); n /= np.linalg.norm(n)
    for r in (40, -50): m.add(facing(slab([(-.085, -.024), (.085, -.024), (.085, .024), (-.085, .024)], .006), c + n * .236 + [0, .06, 0], n, r), "felt", "FBE3B4", CH)          # a plaster, where it was mended
    k = np.array([.13, .98, -.375]); m.add(tube(curve([k, (.42, .93, -.72), (.76, 1.20, -.84), (.80, 1.70, -.76), c - [0, .31, 0]], 16), [.012, .012], 4), "felt", CREAM, CH)
    m.add(egg(k, (.036, .036, .030), 6, 4), "felt", RED, CH)
    for s in (-1, 1): m.add(egg(k + [s * .055, .012, -.02], (.050, .030, .018), 6, 4, (0, 0, s * 25)), "felt", RED, CH)

@piece("back_snail", 1500)
def snail(m):
    c, big, thick, turns = np.array([0, .800, -.700]), .250, .200, 2.35
    def coil(p): r, a = np.hypot(p[:, 1] - c[1], p[:, 2] - c[2]) / big, np.arctan2(p[:, 1] - c[1], p[:, 2] - c[2]) / (2 * np.pi); return (r ** .85 * turns - a) % 1
    f = bumpy(ball(c, (thick, big, big)), lambda p: .055 * (np.sqrt(np.clip(4 * coil(p) * (1 - coil(p)), 0, 1)) - .6) * np.clip(np.abs(p[:, 0]) / .09, 0, 1)); w = mesh(f, c - [.27, .36, .36], c + [.27, .36, .36], .034); v, i = thin(w[0], w[2], 1020)
    def paint(v): q = coil(v); e = np.minimum(q, 1 - q); side = np.clip(np.abs(v[:, 0]) / .07, 0, 1); k = np.interp(e, [0, .14, .5], [0, .55, 1]) * side + (1 - side) * .9; return rgb("7A4526") + (rgb("E8A35C") - rgb("7A4526")) * k[:, None]
    m.add((v, slope(f, v, .010), i), "clay", "D98A4A", CH, paint)
    for deg in range(-150, 60, 30):
        d = np.array([0, np.sin(np.radians(deg)), -np.cos(np.radians(deg))]); m.add(tube([c + d * big * np.cos(b) * 1.035 + [np.sin(b) * thick * 1.03, 0, 0] for b in np.radians([-34, -12, 12, 34])], [.006, .019, .006], 4), "felt", "FBE3B4", CH)
    m.add(placed(lathe([(.080, -.035), (.135, -.025), (.140, .015), (.085, .03)], 14, 80), (0, .800, -.400), (-90, 0, 0)), "felt", "FBE3B4", CH)

@piece("back_ghost", 1500)
def ghost(m):
    """A handkerchief that floats over one shoulder and never lets go."""
    c = np.array([.88, 1.70, -.76]); tail = lock([c - [0, .05, 0], c - [.0, .27, .0], c - [.06, .45, .0], c - [.18, .55, .02], c - [.32, .53, .03]], [.205, .175, .115, .060, .020], steps=14)
    arms = [lock([c + [s * .15, -.09, .08], c + [s * .245, -.03, .14], c + [s * .27, .055, .17]], [.055, .048, .040], steps=5) for s in (-1, 1)]; body = bumpy(join(ball(c + [0, .02, 0], (.225, .235, .215)), tail, *arms, k=.05), lambda p: .012 * np.sin(np.arctan2(p[:, 0] - c[0], p[:, 2] - c[2]) * 7) * step(c[1], c[1] - .2, p[:, 1]))
    m.add(sculpt(body, c - [.40, .66, .32], c + [.36, .32, .34], .042, 820), "felt", "F4F0FF", CH)
    def on(x, y): p, n = onto(body, [c + [x, y, .25]]); return p[0], n[0]
    for s in (-1, 1):
        p, n = on(s * .080, .055); m.add(dome(p, (.036, .050, .018), n, 9, 2), "plastic", INK, CH); m.add(dome(p + n * .014 + [.012, .018, 0], (.012, .014, .008), n, 5, 1), "plastic", "FFFFFF", CH); p, n = on(s * .145, -.010); m.add(dome(p, (.036, .022, .008), n, 7, 1), "felt", "FF9FC0", CH)
    p, n = on(0, -.018); m.add(dome(p, (.024, .030, .010), n, 7, 2), "felt", "7A2F52", CH)
    e = c - [.32, .53, .03]; m.add(egg(e, .046, 6, 4), "felt", "B79BE8", CH); [m.add(egg(e + [s * .05, .03, 0], (.050, .030, .020), 6, 4, (0, 0, s * 30)), "felt", "B79BE8", CH) for s in (-1, 1)]

@piece("back_jetpack", 1500)
def jetpack(m):
    """Two food tins with the paper still on, and felt fire."""
    m.add(around_((0, .80, -.45), (.15, .19, .09), box((0, .80, -.45), (.12, .16, .065), .04), .04, 130), "leather", "6E4A38", CH)
    for s in (-1, 1):
        x, z = s * .175, -.540; at = lambda q: placed(q, (x, .5 - .9 * .5 - .015, z), scale=(1, .9, 1))
        q, t = crisp(at(lathe([(0, .585), (.118, .585), (.128, .600), (.122, .620), (.122, .665), (.127, .68), (.127, .90), (.122, .915), (.122, .955), (.128, .975), (.110, .99)], 14, 45)), lambda p: pick((p[:, 1] > .672) & (p[:, 1] < .908), "C9D2DE", "EE5F42")); m.add(q, "tin", "C9D2DE", CH, t)
        m.add(at(lathe([(.118, .982), (.108, 1.04), (.062, 1.115), (0, 1.150)], 14, 60)), "felt", CREAM, CH)
        m.add(at(lathe([(.050, .59), (.100, .515), (.088, .510), (.040, .57)], 12, 60)), "tin", "8996A8", CH); m.add(facing(slab(outline("star", .062, 5, .52), .010, .005), (x, .745, z - .130), (0, 0, -1)), "felt", "FFE27A", CH)
        fin = slab(np.array([(0, .04), (.105, -.07), (.105, -.165), (0, -.11)]), .014, .007); m.add(placed(fin if s > 0 else flipped(fin), (x + s * .115, .74, z)), "felt", CREAM, CH)
        for r, low, c, mat in ((.080, .360, "F58A2E", "felt"), (.048, .400, "FFE27A", "glow")):
            v, n, i = lathe([(0, .555), (r * .7, .545), (r, .485), (r * .72, .42), (0, low)], 9, 180); v = v * [1, 1, 1] + np.c_[.018 * np.sin(v[:, 1] * 30) * (v[:, 1] < .5), 0 * v[:, 0], 0 * v[:, 0] - (.045 if mat == "glow" else 0)]; m.add(at((v, n, i)), mat, c, CH)

@piece("back_music_box", 1500)
def music_box(m):
    c = np.array([0, .690, -.610]); H = (.245, .130, .150); m.add(sculpt(box(c, H, .035), c - np.array(H) * 1.1, c + np.array(H) * 1.1, .05, 150), "wood", "5FA6DA", CH)
    e = np.array([(-H[0], -H[2]), (H[0], -H[2]), (H[0], H[2]), (-H[0], H[2])]); e = np.array([p for a, b in zip(e, np.roll(e, -1, 0)) for p in (a + (b - a) * .10, a + (b - a) * .90)])
    for y in (-.102, .102): m.add(sweep([c + (x, y, z) for x, z in e], [(x / H[0], 0, z / H[2]) for x, z in e], band(.024, .016), True, 40), "brass", GOLD, CH)
    m.add(facing(slab(outline("heart", .060, steps=14), .012, .006), c + [0, -.005, -.152], (0, 0, -1)), "felt", RED, CH)
    for x in (-.155, .155): m.add(facing(slab(outline("star", .046, 5, .5), .010, .004), c + [x, 0, -.152], (0, 0, -1)), "felt", CREAM, CH)
    T = c + [0, .130, -.020]; at = lambda q: placed(q, T, scale=.80); m.add(at(lathe([(.125, 0), (.130, .02), (.110, .032), (0, .032)], 18, 45)), "brass", GOLD, CH)
    a = turn(20); r = np.array([.012, .125, .134, .050, .030]); y = np.array([.100, .088, .100, .135, .145]); P = np.stack([np.c_[np.sin(a) * r_, y_ + .016 * np.sin(a * 5) * (r_ > .1), np.cos(a) * r_] for r_, y_ in zip(r, y)], 1); m.add(at(sheet(P, True, True, 70)), "felt", "F58FBE", CH)
    m.add(at(tube([(0, .02, 0), (0, .11, 0)], [.012, .014], 5)), "felt", "F6CDB0", CH); m.add(at(lathe([(.030, .13), (.036, .175), (.028, .205), (0, .21)], 8, 80)), "felt", "F58FBE", CH)
    for s in (-1, 1): m.add(at(tube(curve([(s * .030, .190, 0), (s * .075, .235, 0), (s * .022, .305, 0)], 5), [.012, .010], 4)), "felt", "F6CDB0", CH)
    m.add(at(egg((0, .238, 0), .042, 8, 5)), "felt", "F6CDB0", CH); m.add(at(egg((0, .254, .010), (.046, .036, .040), 8, 5)), "felt", "7A4A30", CH); m.add(at(egg((0, .292, .008), .022, 6, 4)), "felt", "7A4A30", CH)
    h = c + [.245, -.01, 0]; m.add(tube([h, h + [.055, 0, 0], h + [.060, .085, 0], h + [.105, .088, 0]], [.017, .017], 6), "brass", GOLD, CH); m.add(egg(h + [.12, .088, 0], .038, 7, 5), "wood", RED, CH)

@piece("back_spade", 1500)
def spade(m):
    """A beach spade and a rake, crossed and tied together."""
    def tool(s, z, *parts): [m.add(placed(q, (0, .790, z), (0, 180, s * 62)), mat, c, CH) for q, mat, c in parts]
    stick = (tube([(0, -.46, 0), (0, .44, 0)], [.030, .030], 7), "wood", "D29A5E"); grip = (tube([(-.080, -.47, 0), (.080, -.47, 0)], [.030, .030], 7), "wood", "4AA0DC")
    rows = [(.37, .040), (.40, .125), (.50, .142), (.62, .138), (.70, .105), (.765, .035)]; xs = np.linspace(-1, 1, 7); curl = lambda x: .050 - 3.0 * x ** 2; P = np.array([[(x * w, y, .018 + curl(x * w) * step(.36, .5, y) + o) for x in (xs if o > 0 else xs[::-1])] for o in (.012, -.012) for y, w in rows[::1 if o > 0 else -1]])
    front_, back_ = P[:6], P[6:][::-1][:, ::-1]; ring_ = np.concatenate([front_, back_[:, ::-1]], 1); tool(1, -.520, stick, grip, (sheet(ring_, False, True, 50, True), "tin", "EE5540"), (tube([(0, .40, .05), (0, .56, .055), (0, .64, .046)], [.026, .008], 5), "tin", "EE5540"))
    prongs = [(tube([(x, .43, 0), (x, .56, 0), (x, .635, .055)], [.021, .021, .014], 5), "tin", "EE5540") for x in np.linspace(-.145, .145, 5)]; tool(-1, -.590, stick, grip, (sculpt(box((0, .435, 0), (.175, .032, .028), .014), (-.18, .39, -.04), (.18, .48, .04), .024, 100), "tin", "EE5540"), *prongs)
    p = np.array([0, .790, -.555]); m.add(around_(p, (.085, .085, .095), bumpy(ball(p, (.072, .072, .085)), lambda q: .006 * np.sin((q[:, 0] + q[:, 1]) * 110)), .026, 200), "knit", "F6C63C", CH)
    for s in (-1, 1): m.add(egg(p + [s * .085, .02, -.055], (.070, .040, .026), 7, 4, (0, 0, s * 25)), "knit", "F6C63C", CH); m.add(tube([p + [s * .02, 0, -.06], p + [s * .06, -.10, -.075], p + [s * .085, -.18, -.06]], [.016, .022], 5), "knit", "F6C63C", CH)

@piece("back_hourglass", 1500)
def hourglass(m):
    add = lambda q, mat, c: m.add(placed(q, (0, .800, -.590), (0, 0, -8), .80), mat, c, CH)
    for y in (-.262, .262): add(placed(lathe([(0, -.036), (.185, -.036), (.208, -.018), (.208, .018), (.185, .036), (0, .036)], 18, 45), (0, y, 0)), "wood", "BE7C48")
    for a in np.radians([60, 180, 300]):
        x, z = np.sin(a) * .170, np.cos(a) * .170; add(placed(lathe([(.018, -.235), (.018, -.06), (.032, -.035), (.032, .035), (.018, .06), (.018, .235)], 7, 60), (x, 0, z)), "brass", GOLD)
    add(lathe([(.112, -.232), (.136, -.165), (.122, -.085), (.032, -.012), (.032, .012), (.122, .085), (.136, .165), (.112, .232)], 16, 60), "glass", "CDEAF2")
    add(lathe([(.116, -.232), (.1395, -.180), (.139, -.150), (.075, -.105), (0, -.085)], 16, 60), "clay", "E77FBC"); add(lathe([(.035, .010), (.098, .062), (.1265, .086), (.137, .120), (0, .112)], 16, 60), "clay", "E77FBC"); add(lathe([(.030, -.03), (.044, -.018), (.044, .018), (.030, .03)], 10, 60), "brass", GOLD)
    add(egg((0, .305, 0), (.05, .035, .05), 8, 4), "brass", GOLD)

@piece("back_inkwell", 1500)
def inkwell(m):
    c = np.array([0, .815, -.610]); add = lambda q, mat, col: m.add(placed(q, c, (0, 22.5, 0), .88), mat, col, CH)
    add(lathe([(0, -.215), (.200, -.215), (.236, -.190), (.244, -.125), (.236, .050), (.178, .125), (.098, .150), (.094, .19)], 8, 28), "ceramic", "2F4C9E"); add(lathe([(.090, .165), (.124, .170), (.134, .190), (.134, .222), (.118, .238), (.078, .238), (.072, .21), (0, .21)], 14, 45), "brass", GOLD)
    n = (0, 0, -1); m.add(facing(slab([(-.105, -.070), (-.090, -.082), (.090, -.082), (.105, -.070), (.105, .070), (.090, .082), (-.090, .082), (-.105, .070)], .010, .005), c + [0, -.045, -.206], n), "paper", "FBECCB", CH)
    t = np.radians(np.linspace(55, 305, 11)); r = np.radians(np.linspace(290, 70, 8)); moon = np.r_[np.c_[np.cos(t), np.sin(t)] * .052, np.c_[np.cos(r) * .042 + .019, np.sin(r) * .044]]; m.add(facing(slab(moon + [.022, 0], .006, .002), c + [0, -.045, -.218], n, 20), "felt", "2F4C9E", CH)
    m.add(around_(c + [.070, .060, -.160], (.055, .085, .06), join(ball(c + [.070, .090, -.140], (.036, .050, .030)), ball(c + [.072, .040, -.180], (.026, .036, .022)), k=.03), .022, 100), "ceramic", INK, CH)
    a = c + [0, .15, 0]; p = curve([a, a + [.26, .09, -.18], a + [.60, .28, -.26], a + [.84, .66, -.20]], 19); m.add(tube(p, [.018, .013, .006], 4), "felt", CREAM, CH)
    for s in (-1, 1):
        rows = []
        for k in range(5, 19):
            q = (k - 5) / 13; d = p[min(k + 1, 18)] - p[k - 1]; d /= np.linalg.norm(d); side = np.cross(d, (.10, .05, -1.)); side /= np.linalg.norm(side); w = (.135 if s > 0 else .095) * np.sin(np.pi * np.clip(q * .93 + .07, 0, 1)) ** .62 * (.55 if (k in (9, 14) and s > 0) or (k == 11 and s < 0) else 1); tip = p[k] + side * s * w + d * w * .45; mid = (p[k] + tip) / 2; up = np.cross(side, d); up /= np.linalg.norm(up)
            rows.append([p[k] + up * .010, mid + up * .016, tip, mid - up * .010, p[k] - up * .010])
        q = sheet(np.array(rows), False, True, 60, True); m.add(q, "felt", "EE7354", CH, lambda v: np.outer(np.interp(np.min(_len(v[:, None] - p[None]), 1), [0, .12], [.82, 1.12]), rgb("EE7354")))

@piece("back_ladybug", 1500)
def ladybug(m):
    c = np.array([0, .775, -.455]); R = np.array([.290, .235, .290]); f = both(ball(c, R), lambda p: p[:, 2] + .425, k=.04); g = bumpy(f, lambda p: -.030 * np.exp(-(p[:, 0] / .022) ** 2) + .010 * np.exp(-((_len((p - c) / R * [1, 1, 0]) - .93) / .06) ** 2)); m.add(sculpt(g, c - [.38, .38, .4], c + [.38, .38, .08], .038, 520), "felt", "E8402F", CH)
    for x, y, r in ((.130, .085, .058), (.170, -.050, .052), (.085, -.140, .048)):
        for s in (-1, 1): p, n = onto(f, [c + [s * x, y, -.29]]); button(m, p[0] - n[0] * .010, r, n[0], "33203F", "plastic", CH, "F7EAD0", 9)
    h = c + [0, .195, -.140]; m.add(egg(h, (.145, .090, .120), 10, 6), "felt", "33203F", CH)
    for s in (-1, 1):
        m.add(dome(h + [s * .078, .020, -.100], (.040, .046, .026), (s * .4, .15, -1), 8, 2), "felt", "FFFFFF", CH); m.add(dome(h + [s * .074, .014, -.122], (.022, .028, .014), (s * .4, .15, -1), 6, 2), "plastic", INK, CH)
        m.add(tube(curve([h + [s * .05, .05, -.05], h + [s * .11, .10, -.16], h + [s * .19, .10, -.23]], 5), [.013, .013], 4), "felt", "33203F", CH); m.add(egg(h + [s * .20, .102, -.24], .034, 7, 5), "brass", GOLD, CH)

@piece("back_battery", 1500)
def battery(m):
    c = np.array([0, .815, -.620]); at = lambda q: placed(q, c, scale=(.90, .72, .90)); q, t = crisp(at(lathe([(0, -.285), (.200, -.285), (.232, -.260), (.232, -.205), (.224, -.195), (.224, .175), (.232, .185), (.232, .235), (.200, .262), (0, .262)], 20, 45)), lambda p: pick(np.where((p[:, 1] - c[1] < -.144) | (p[:, 1] - c[1] > .130), 1, 0), "3C4766", "F2A93B")); m.add(q, "tin", "3C4766", CH, t)
    m.add(at(lathe([(.100, .255), (.100, .325), (.080, .345), (0, .345)], 14, 45)), "tin", "D7DFEE", CH)
    for k in range(4):
        a = np.radians(np.linspace(-46, 46, 7)); m.add(sweep(np.c_[c[0] + np.sin(a) * .202, 0 * a + c[1] - .102 + k * .068, c[2] - np.cos(a) * .202], np.c_[np.sin(a), 0 * a, -np.cos(a)], band(.024, .018)), "glow", ("5CF0A0", "5CF0A0", "A8F27A", "EEF56A")[k], CH)
    b = np.array([(.02, .10), (-.065, -.012), (-.012, -.012), (-.03, -.10), (.065, .022), (.012, .022)]) * 1.15
    for s in (-1, 1): m.add(facing(slab(b, .014, .004), c + [s * .200, -.01, -.03], (s, 0, -.13)), "felt", "FFE27A", CH)
    m.add(sweep(curve([c + [.05, .232, -.05], c + [.17, .24, -.07], c + [.255, .13, -.04], c + [.240, .0, .04], c + [.15, -.08, .13]], 12), (0, .2, -1), wire(.018, 6)), "leather", "C23B33", CH); m.add(egg(c + [.05, .240, -.05], (.034, .022, .034), 7, 4), "leather", "C23B33", CH)

@piece("back_surfboard", 1500)
def surfboard(m):
    """A stick from an ice cream, painted for the sea."""
    t = np.linspace(0, 1, 15); w = .215 * np.sin(np.pi * np.clip(t * .985 + .0075, 0, 1)) ** .42; s_ = [(x, -.62 + 1.32 * q) for x, q in zip(w, t)]; e = np.array(s_ + [(-x, y) for x, y in s_[::-1]]); at = lambda q: placed(q, (0, .770, -.530), (0, 180, 62))
    rows = [(1, -.010), (1.0, .018), (.90, .034)]; m.add(at(slab(e, .034, .016, .004)), "wood", "2FB5B2", CH)
    half_ = lambda y: np.interp(y, [p[1] for p in s_], w) * .93
    for y0, h, c in ((.30, .050, "FFF3DC"), (.185, .038, "FF8458"), (.085, .050, "FFF3DC")):
        xs = np.linspace(-1, 1, 7); up = np.array([(x * half_(y0 + h - .2 * (1 - abs(x))), y0 + h - .20 * (1 - abs(x)) + .1) for x in xs]); lo = np.array([(x * half_(y0 - h - .2 * (1 - abs(x))), y0 - h - .20 * (1 - abs(x)) + .1) for x in xs]); v = np.r_[np.c_[lo, 0 * xs + .0385], np.c_[up, 0 * xs + .0385]]; f = [q for j in range(6) for q in ((j, j + 1, j + 7), (j + 1, j + 8, j + 7))]; m.add(at((v, np.tile([0., 0, 1], (14, 1)), np.array(f))), "wood", c, CH)
    m.add(at(placed(slab(outline("star", .085, 5, .5), .008, .003), (0, .50, .040))), "wood", "FFD35A", CH); m.add(at(placed(slab([(-.095, 0), (.095, 0), (.02, .14), (-.065, .17)], .013, .005), (0, -.45, .034), (90, 0, 90))), "wood", "FF8458", CH)
    m.add(at(sweep(curve([(0, -.55, .03), (.16, -.60, .06), (.25, -.44, .07), (.20, -.27, .05), (.07, -.24, .045)], 12), (0, 0, 1), wire(.014, 5))), "knit", "FFF3DC", CH)
