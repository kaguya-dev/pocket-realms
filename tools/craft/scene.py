"""The teapot windmill, felt trees and small things of the forest."""
from kit import *
from shapes import _len
rng = np.random.default_rng(7)
CREAM, RED, TEAL, WOOD, DWOOD, BRASS, BLUE = "F7EBD2", "D8423C", "2F9C95", "C98D52", "8A5530", "E3A336", "3E6FB8"
out = sys.argv[1]; which = sys.argv[2]
def tuftball(c, r, count, color, m, length=.16, width=.022, squash=1.0):
    g = np.arange(count) + .5; y = 1 - 2 * g / count; a = np.pi * (1 + 5 ** .5) * g
    d = np.c_[np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)]
    d += rng.normal(size=d.shape) * .06; d /= _len(d)[:, None]
    t = np.cross(d, rng.normal(size=d.shape)); t /= _len(t)[:, None]; s = np.cross(d, t)
    L = length * rng.uniform(.6, 1.2, count)[:, None]; b = np.array(c) + d * r * .93; tip = b + d * L + t * L * .45
    v = np.stack([b + s * width, b - s * width, tip], 1).reshape(-1, 3); n = np.repeat(d, 3, 0) + 0.0
    shade = np.tile([.72, .72, 1.12], count)[:, None] * np.repeat(rng.uniform(.88, 1.1, count), 3)[:, None]
    i = np.arange(count * 3).reshape(-1, 3)
    v[:, 1] = c[1] + (v[:, 1] - c[1]) * squash
    m.add((v, n, i), "wool", color, paint=lambda v, c: np.clip(c * shade, 0, 1))
if which == "mill":
    m = Model("mill")
    prof = [(0, 0), (1.25, 0), (1.38, .08), (1.78, .75), (1.90, 1.45), (1.78, 2.15), (1.42, 2.75), (1.22, 2.95), (0, 2.98)]
    P = curve(prof, 44); body = turned([tuple(p) for p in P], round=.03)
    def glaze(v, c):
        y, a = v[:, 1], np.arctan2(v[:, 0], v[:, 2]); c = c.copy()
        c[(y > .20) & (y < .36)] = rgb(TEAL); c[(y > .43) & (y < .48)] = rgb(TEAL); c[(y > 2.58) & (y < 2.70)] = rgb(TEAL)
        wave = 2.42 + .055 * np.cos(a * 16); c[np.abs(y - wave) < .025] = rgb(RED)
        return c
    door = [(x, y) for x, y in ((-.42, .0), (.42, .0), (.42, .85))] + [(.42 * np.cos(t), .85 + .42 * np.sin(t)) for t in np.linspace(.15, np.pi - .15, 12)] + [(-.42, .85)]
    hole = move(cut_out(door, 1.0, .01), (0, .14, 1.6)); wins = [(-.62, 1.72, .19), (.62, 1.72, .19)]
    wh = [can((x, y, 1.6), r, .8, .01, (0, 0, 1)) for x, y, r in wins]
    pot = carve(body, both(hole, lambda p: 1.36 - p[:, 2]), *[both(w, lambda p: 1.42 - p[:, 2]) for w in wh], k=.05)
    m.carve(pot, (-2, -.05, -2), (2, 3.1, 2), .036, "ceramic", CREAM, paint=glaze)
    m.carve(move(cut_out([(x * .97, y * .985) for x, y in door], .04, .02), (0, .14, 1.42)), (-.5, .1, 1.3), (.5, 1.5, 1.5), .03, "wood", "B5703A")
    m.carve(join(*[box((x, .72, 1.465), (.012, .60, .012)) for x in (-.21, 0, .21)]), (-.3, .1, 1.4), (.3, 1.4, 1.5), .02, "wood", "6B3E20")
    m.add(merged([placed(slab(outline("disc", .06), .02, .01), (.28, .75, 1.49)), *[placed(slab([(-.17, -.03), (.17, -.03), (.17, .03), (-.17, .03)], .014, .008), (-.25, y, 1.475)) for y in (.42, 1.02)]]), "metal", BRASS)
    fr = move(lambda p: np.maximum(np.abs(polygon(np.array(door), p[:, :2])) - .062, np.abs(p[:, 2]) - .075), (0, .14, 1.615))
    lean = lambda f: lambda p: f(np.c_[p[:, 0], p[:, 1], p[:, 2] + .10 * (p[:, 0] / .42) ** 2 - .17 * np.clip(p[:, 1] - .2, 0, 2)])
    m.carve(both(lean(fr), lambda p: .06 - p[:, 1]), (-.55, .05, 1.3), (.55, 1.55, 2.05), .03, "wood", DWOOD)
    for x, y, r in wins:
        n = slope(body, np.array([[x, y, 1.7]]))[0]; q = np.array([[x, y, 1.9]])
        for _ in range(9): q = q - body(q)[:, None] * slope(body, q)
        q = q[0]
        m.carve(ring(q, r + .03, .05, n), q - .36, q + .36, .028, "wood", DWOOD)
        m.carve(can(q - n * .11, r + .02, .02, .01, n), q - .4, q + .4, .03, "lamp", "FFC45C", shade=False)
        s = np.cross((0, 1, 0), n); s /= np.linalg.norm(s); u = np.cross(n, s)
        m.carve(join(pill(q - s * r, q + s * r, .018), pill(q - u * r, q + u * r, .018)), q - .28, q + .28, .017, "wood", DWOOD)
    # lid with a knob, spout with a lip, handle
    lid = turned([tuple(p) for p in curve([(0, 2.93), (1.27, 2.93), (1.36, 2.98), (1.30, 3.10), (.98, 3.42), (.5, 3.66), (0, 3.73)], 26)], round=.03)
    def dots(v, c):
        a, y = np.arctan2(v[:, 0], v[:, 2]), v[:, 1]; c = c.copy()
        for row, (yy, n) in enumerate(((3.17, 14), (3.40, 9), (3.58, 5))):
            r = np.hypot(v[:, 0], v[:, 2]); da = (a * n / 2 / np.pi + .5 * (row % 2) + .5) % 1 - .5
            k = step(.112, .086, np.hypot(da * 2 * np.pi / n * r, (y - yy) * 1.5))[:, None]; c = c * (1 - k) + rgb("FFF3DC") * k
        c[y < 3.02] = rgb(BRASS); return c
    m.carve(lid, (-1.5, 2.85, -1.5), (1.5, 3.85, 1.5), .026, "ceramic", RED, paint=dots)
    m.carve(join(can((0, 3.80, 0), .12, .1, .03), ball((0, 4.02, 0), (.23, .2, .23)), k=.06), (-.3, 3.6, -.3), (.3, 4.3, .3), .035, "ceramic", BRASS)
    sp = [(1.55, 1.05, 0), (2.15, 1.35, 0), (2.42, 2.05, 0), (2.85, 2.62, 0)]
    spout = join(lock(sp, [.46, .34, .24, .21], steps=16), ball((1.5, 1.05, 0), .5), k=.18)
    spout = carve(spout, pill((2.72, 2.48, 0), (3.1, 2.95, 0), .125, .16), both(body, lambda p: body(p) + .2), k=.03)
    m.carve(spout, (1.2, .4, -.7), (3.2, 3.0, .7), .05, "ceramic", CREAM, paint=lambda v, c: np.where((v[:, 0] * .77 + v[:, 1] * .64 > 3.60)[:, None], rgb(TEAL), c))
    hd = lock([(-1.55, 2.32, 0), (-2.25, 2.55, 0), (-2.62, 1.90, 0), (-2.35, 1.15, 0), (-1.62, .85, 0)], [.17, .15, .15, .14, .17], steps=20)
    m.carve(hd, (-2.9, .5, -.3), (-1.3, 2.9, .3), .05, "ceramic", CREAM, paint=lambda v, c: np.where((v[:, 0] < -2.2)[:, None], rgb(TEAL), c))
    m.save(out, .5)
    # sails: ice-cream sticks with patched cloth
    s = Model("sails"); s.carve(join(can((0, 0, .02), .24, .13, .04, (0, 0, 1)), ball((0, 0, .16), (.14, .14, .10)), k=.03), (-.3, -.3, -.2), (.3, .3, .35), .028, "wood", DWOOD)
    s.carve(can((0, 0, -.35), .10, .45, .02, (0, 0, 1)), (-.2, -.2, -.9), (.2, .2, .2), .03, "wood", WOOD)
    cols = [RED, "F0B93A", TEAL, "E986A8"]
    for k in range(4):
        r = euler((0, 0, 90 * k + 20)); g = lambda mm: (mm[0] @ r.T, mm[1] @ r.T, mm[2])
        stick_ = [(.085 * np.cos(t), 2.28 + .085 * np.sin(t)) for t in np.linspace(0, np.pi, 9)] + [(-.085, .1), (.085, .1)]
        mid = np.array([(x, y - 1.2) for x, y in stick_]); s.add(g(placed(slab(mid, .028, .014), (0, 1.2, .06))), "wood", "DDB077")
        cl = lambda p: (np.maximum.reduce([np.abs(p[:, 0] - .36) - .33 - .015 * np.sin(p[:, 1] * 9), np.abs(p[:, 1] - 1.32) - .82 - .015 * np.sin(p[:, 0] * 11), np.abs(p[:, 2] - .10 + .11 * np.sin(np.clip((p[:, 0] - .03) / .66, 0, 1) * np.pi)) - .016])) * .8
        s.add(g(mesh(cl, (0, .45, -.1), (.75, 2.2, .2), .032)), "felt", cols[k])
        flat = lambda x, y: (x, y, .10 - .11 * np.sin(np.clip((x - .03) / .66, 0, 1) * np.pi) + .02)
        path = [flat(x, y) for x, y in np.r_[np.c_[np.full(20, .09), np.linspace(.56, 2.08, 20)], np.c_[np.linspace(.09, .63, 12), np.full(12, 2.08)], np.c_[np.full(20, .63), np.linspace(2.08, .56, 20)], np.c_[np.linspace(.63, .09, 12), np.full(12, .56)]]]
        p = np.array(path); d = np.r_[0, np.cumsum(_len(np.diff(p, axis=0)))]; st = []
        for q in np.arange(.05, d[-1] - .05, .115):
            a, b = [np.array([np.interp(t, d, p[:, j]) for j in range(3)]) for t in (q, q + .062)]
            st.append(tube([a, (a + b) / 2 + (0, 0, .012), b], [.012, .014, .012], 5, 4))
        s.add(g(merged(st)), "wool", "FFF6E0")
        y0 = 1.05 + .3 * (k % 2); pz = flat(.36, y0); s.add(g(placed(slab([(-.14, -.13), (.13, -.15), (.15, .13), (-.12, .15)], .012, .006), pz, (0, 0, 14 * k))), "felt", cols[(k + 2) % 4])
        for yy in (.62, 1.32, 2.0): s.add(g(tube([(-.10, yy, .05), (-.06, yy + .01, .12), (.06, yy + .02, .135), (.12, yy + .03, .10)], [.018], 6, 6)), "wool", "FFF6E0")
    s.save(out, .3)
if which == "trees":
    def spool(m, h=.62, r=.30):
        m.carve(join(turned([(0, 0), (r, 0), (r, .09), (r * .62, .15), (r * .62, h - .15), (r, h - .09), (r, h), (0, h)], round=.015), k=0), (-r - .1, -.05, -r - .1), (r + .1, h + .05, r + .1), .028, "wood", WOOD)
        y = np.linspace(.17, h - .17, 90); a = np.linspace(0, 2 * np.pi * 7, 90); m.add(tube(np.c_[np.sin(a) * r * .68, y, np.cos(a) * r * .68], [.03], 6), "wool", RED)
    for name, cols in (("fir_a", ("3E9B62", "55B06C", "74C47A")), ("fir_b", ("D9668F", "E884A4", "F5A6B8"))):
        m = Model(name); spool(m)
        for k, (y, R, h) in enumerate(((.55, 1.12, 1.25), (1.25, .90, 1.15), (1.95, .66, 1.15))):
            wav = lambda p, y=y, h=h: (.075 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 9 + k)) * step(y + h * .75, y, p[:, 1])
            cone = bumpy(turned([(0, y + .10), (R * .92, y), (R, y + .03), (R * .52, y + h * .52), (.05, y + h), (0, y + h)], round=.045), lambda p, w=wav: w(p) * step(.05, .4, np.hypot(p[:, 0], p[:, 2])))
            m.carve(cone, (-R - .2, y - .15, -R - .2), (R + .2, y + h + .15, R + .2), .05, "felt", cols[k], paint=lambda v, c, y=y, h=h: c * (.82 + .26 * step(y, y + h, v[:, 1]))[:, None])
            m.add(stitches(cone, around(R * .92, y + .17, 200), .095, .75, .015, .006), "wool", "FFF3DC")
        m.add(placed(slab(outline("star", .24, 5, .5), .05, .035, .02), (0, 3.22, 0), (0, 25, 0)), "felt", "F5C53C"); m.save(out, .4)
    m = Model("pom_a"); m.carve(can((0, .65, 0), .13, .68, .02), (-.2, -.05, -.2), (.2, 1.4, .2), .035, "wood", "E7B04A")
    for c, r, col, n in (((0, 1.95, 0), .92, "F2A13C", 5200), ((.62, 1.45, .28), .50, "F6B955", 1900), ((-.55, 1.42, .30), .46, "E98A33", 1700)):
        m.carve(ball(c, r * .97), np.array(c) - r, np.array(c) + r, .10, "wool", col); tuftball(c, r, n, col, m)
    m.save(out, .5)
if which == "small":
    m = Model("rock")
    r = join(ball((0, .28, 0), (.62, .42, .50)), ball((.45, .16, .22), (.34, .26, .30)), k=.05); m.carve(r, (-.8, -.2, -.7), (.9, .8, .7), .045, "felt", "A7A3B8", paint=lambda v, c: c * (.78 + .32 * step(0, .65, v[:, 1]))[:, None])
    m.add(stitches(r, [(-.5, .3, .45), (-.3, .52, .42), (0, .62, .36), (.2, .60, .33)], .06, .7, .012), "wool", "FFF3DC"); m.save(out, .3)
    m = Model("shroom"); st = turned([tuple(p) for p in curve([(0, 0), (.26, 0), (.19, .25), (.15, .62), (0, .66)], 16)], round=.01); m.carve(st, (-.35, -.05, -.35), (.35, .75, .35), .03, "felt", CREAM)
    cap = carve(ball((0, .58, 0), (.52, .42, .52)), ball((0, .42, 0), (.55, .20, .55)), k=.05)
    def cd(v, c):
        c = c.copy()
        for a, e in ((0, 1.35), (.8, .75), (2.1, .8), (3.4, .7), (4.6, .8), (5.6, .72), (1.45, .3), (2.8, .32), (4.0, .3), (5.1, .3), (.1, .3)):
            q = np.array([np.sin(a) * np.cos(e) * .52, .58 + np.sin(e) * .42, np.cos(a) * np.cos(e) * .52]); k = step(.094, .078, _len(v - q))[:, None]; c = c * (1 - k) + rgb("FFF6E3") * k
        return c
    m.carve(cap, (-.6, .3, -.6), (.6, 1.1, .6), .016, "felt", RED, paint=cd); m.save(out, .25)
    for name, col in (("bloom_a", "F2C53A"), ("bloom_b", "F08BB0"), ("bloom_c", "FFF6E3")):
        m = Model(name); m.add(tube([(0, 0, 0), (.02, .16, 0), (0, .30, .02)], [.018], 6, 6), "wool", "4C9A57")
        t = np.linspace(0, 2 * np.pi, 40, endpoint=False); q = .13 + .055 * np.cos(5 * t)
        m.add(placed(slab(np.c_[np.cos(t) * q, np.sin(t) * q], .015, .01), (0, .31, .03), (-62, 0, 0)), "felt", col)
        m.add(placed(slab(outline("disc", .058), .022, .012), (0, .325, .035), (-62, 0, 0)), "paint", "D8423C" if name != "bloom_b" else "FFF0C8"); m.save(out, .2)
    for name, col in (("button_a", "E9C9A0"), ("button_b", "C9866A"), ("button_c", "8FB7B4")):
        m = Model(name); d = turned([(0, -.03), (.60, -.03), (.64, .02), (.61, .075), (.53, .085), (.48, .045), (0, .035)], round=.012)
        m.carve(carve(d, *[can((x, 0, z), .07, .3) for x in (-.14, .14) for z in (-.14, .14)], k=.02), (-.7, -.08, -.7), (.7, .13, .7), .03, "paint", col); m.save(out, .15)
    m = Model("pencil"); hexa = outline("disc", .13, steps=6)
    m.add(placed(slab(hexa, .55, .012), (0, .55, 0), (90, 0, 0)), "paint", "F0B52F"); m.add(lathe([(.125, 1.10), (.03, 1.38)], 6), "wood", "EBC898"); m.add(lathe([(.034, 1.37), (0, 1.46)], 8), "paint", "3B3440"); m.save(out, .3)
if which == "ground":
    m = Model("ground"); N = 210; R = 15.0
    x = np.linspace(-R, R, N); gx, gz = np.meshgrid(x, x, indexing="ij"); p = np.c_[gx.ravel(), np.zeros(N * N), gz.ravel()]
    ctr = lambda z: 1.1 * np.sin(z * .33 + .4) + .35
    def bumps(p): return .06 * np.sin(p[:, 0] * 1.1 + 1) * np.sin(p[:, 2] * .9) + .03 * np.sin(p[:, 0] * 2.7) * np.sin(p[:, 2] * 2.3 + 2)
    dist = lambda p: np.abs(p[:, 0] - ctr(p[:, 2])) - (1.75 + .12 * np.sin(p[:, 2] * 2.1))
    H = lambda p: bumps(p) + .10 * step(-.02, .10, dist(p))
    sheet = lambda p: p[:, 1] - H(p)
    p[:, 1] = H(p); e = .02
    n = np.c_[(H(p - (e, 0, 0)) - H(p + (e, 0, 0))) / (2 * e), np.ones(len(p)), (H(p - (0, 0, e)) - H(p + (0, 0, e))) / (2 * e)]; n /= _len(n)[:, None]
    k = np.arange(N * N).reshape(N, N); a, b, c, d = k[:-1, :-1].ravel(), k[1:, :-1].ravel(), k[1:, 1:].ravel(), k[:-1, 1:].ravel()
    pathy = dist(p[(np.r_[a, a])]) < 0
    tri = np.r_[np.c_[a, c, b], np.c_[a, d, c]]
    def green(v, c):
        t = .5 + .5 * np.sin(v[:, 0] * .5 + 1.3) * np.sin(v[:, 2] * .43); g = rgb("79B858") * (1 - t[:, None]) + rgb("A5CC62") * t[:, None]
        s = step(.03, -.03, dist(v))[:, None]; sh = 1 - .28 * np.exp(-(dist(v) + .06) ** 2 / .012)[:, None]
        return (g * (1 - s) + rgb("EBCFA0") * s) * sh
    m.add((p, n, tri), "ground", "79B858", paint=green)
    for s in (1, -1):
        z = np.linspace(-14, 14, 700); w = 1.75 + .12 * np.sin(z * 2.1) + .20
        m.add(stitches(sheet, np.c_[ctr(z) + s * w, np.zeros(700), z], .19, .75, .026, .012), "wool", "FFF8E6")
    # tufts of wool grass
    v, nn, cc = [], [], []
    for _ in range(620):
        q = np.array([[rng.uniform(-13, 13), 0, rng.uniform(-13, 13)]])
        if dist(q)[0] < .35 or _len(q[:, [0, 2]] - np.array([[-4.2, -4.6]]))[0] < 2.2: continue
        q[0, 1] = H(q)[0]; col = rgb("8CC75E") * rng.uniform(.85, 1.15)
        for j in range(rng.integers(5, 10)):
            a = rng.uniform(0, 6.28); o = np.array([np.sin(a), 0, np.cos(a)]); s = np.array([o[2], 0, -o[0]]); L = rng.uniform(.16, .36); b = q[0] + o * .05
            tip = b + o * L * .5 + (0, L, 0); mid = b + o * L * .16 + (0, L * .6, 0)
            for tr in ((b + s * .03, b - s * .03, mid + s * .024), (b - s * .03, mid - s * .024, mid + s * .024), (mid + s * .024, mid - s * .024, tip)):
                v += tr; nn += [(0, 1, 0)] * 3; cc += [col * .8 if t is not tip else col * 1.2 for t in tr]
    v = np.array(v); cc = np.clip(np.array(cc), 0, 1)
    m.add((v, np.array(nn, float), np.arange(len(v)).reshape(-1, 3)), "grass", "FFFFFF", paint=lambda _v, _c: cc); m.save(out, .3)
