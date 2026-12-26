"""The six landmarks of the forest, in metres, standing at the landmark's spot with the front to +z."""
from scene_forest_kit import *
from shapes import _len

def _parts():
    from scene_forest import toadstool, door, window, scallop, pencil
    return toadstool, door, window, scallop

# --- Windmill: a teapot. Sails apart, they turn round z at (0, 4.45, 2.72) -----------------------------
POT = [(1.72, 0), (1.80, .10), (2.22, .75), (2.46, 1.55), (2.44, 2.35), (2.10, 3.20), (1.72, 3.75), (1.66, 3.92)]
LID = [(1.80, 3.90), (1.90, 4.02), (1.80, 4.22), (1.38, 4.72), (.72, 5.10), (.20, 5.22)]
@piece("scene_forest_windmill", 3500)
def windmill(m):
    toadstool, door, window, scallop = _parts(); n = 26; P = [tuple(p) for p in curve(POT, 12)]; f = turned([(0, 0), *P, (0, 3.92)]); r = lambda y: np.interp(y, [q[1] for q in P], [q[0] for q in P])
    add(m, rev(P, n, 80), "ceramic", "FBF1DC", grade(-.4, 1.6, .80)); band = lambda a, b, c, k=n: add(m, rev([(r(a) + .025, a), (r((a + b) / 2) + .035, (a + b) / 2), (r(b) + .025, b)], k, 80), "ceramic", c)
    band(.16, .42, TEAL); band(3.38, 3.56, TEAL)
    a = np.linspace(0, TAU, 49); y = 3.08 + .10 * np.cos(a * 12); pts, ns = pull(f, np.c_[np.sin(a) * r(3.1), y, np.cos(a) * r(3.1)], .035); add(m, ribbon(pts, ns, .085), "ceramic", RED)
    L = [(1.60, 3.86), *LID, (0, 5.24)]; me = rev(L, 30, 80); pictured(m, [(me, cap_uv("lid", me, L[1:]))], "ceramic"); add(m, rev([(1.80, 3.88), (1.95, 3.98), (1.84, 4.12)], 30, 80), "ceramic", GOLD)
    add(m, rev([(.16, 5.15), (.13, 5.34), (.30, 5.48), (.33, 5.64), (.22, 5.82), (0, 5.88)], 12, 85), "ceramic", GOLD)
    door(m, (0, 0, 2.62), 1.05, 1.75, deep=.32); add(m, brick((1.7, .14, .5), (0, .07, 2.72), .04), "wood", STICK)
    for x in (-1, 1): p, q = pull(f, [(x * 1.35, 2.15, 2.05)], .0); window(m, p[0], q[0], .30, 10)
    p, q = pull(f, [(0, 2.75, 2.3)], 0); window(m, p[0], q[0], .22, 8)
    s = curve([(2.05, 1.15, 0), (2.85, 1.55, 0), (3.15, 2.55, 0), (3.62, 3.25, 0)], 8); add(m, tube(s, [.62, .42, .33, .27], 10, crease=90), "ceramic", "FBF1DC"); d = s[-1] - s[-2]; d /= np.linalg.norm(d)
    lip = placed(rev([(.27, -.32), (.29, -.02), (.37, .08), (.36, .14), (.24, .10), (.20, -.10), (0, -.12)], 10, 70), s[-1], (0, 0, -np.degrees(np.arctan2(d[0], d[1])))); add(m, lip, "ceramic", TEAL)
    add(m, tube([(-2.05, 3.05, 0), (-2.85, 3.35, 0), (-3.35, 2.55, 0), (-3.05, 1.55, 0), (-2.25, 1.05, 0)], [.22, .20, .20, .20, .24], 8, 11, crease=90), "ceramic", TEAL)
    add(m, stick((0, 4.45, 1.2), (0, 4.45, 2.66), .16, 8), "wood", WOOD); add(m, stick((0, 4.45, 1.58), (0, 4.45, 1.76), .30, 8), "brass", GOLD)
@piece("scene_forest_windmill_sails", 900)
def sails(m):
    add(m, placed(rev([(.34, -.08), (.36, .10), (.24, .20), (.17, .34), (0, .40)], 10, 50), turn=(90, 0, 0)), "wood", DWOOD)
    for k, (c, p) in enumerate(((RED, TEAL), (GOLD, PINK), (TEAL, RED), (PINK, GOLD))):
        t = (0, 0, 90 * k + 20); add(m, placed(placed(popsicle(2.5, .19, .045, 5), (1.32, 0, .06)), turn=t), "wood", STICK); nx, ny = 5, 3
        X, Y = np.meshgrid(np.linspace(.52, 2.42, nx), np.linspace(.06, .84, ny), indexing="ij"); Z = .11 - .16 * np.sin((Y - .06) / .78 * np.pi); X = X + .05 * np.sin(Y * 6) * np.where(X > 2, 1, 0); q = np.stack([X, Y, Z], -1).reshape(-1, 3)
        i = np.array([z for a in range(nx - 1) for b in range(ny - 1) for z in ((a * ny + b, (a + 1) * ny + b, (a + 1) * ny + b + 1), (a * ny + b, (a + 1) * ny + b + 1, a * ny + b + 1))]); add(m, placed(both_sides(soften(q, i, 90)), turn=t), "felt", c, lambda v: np.full(len(v), 1.0))
        z = lambda x, y: (x, y, .135 - .16 * np.sin((y - .06) / .78 * np.pi)); d = []
        for x0, y0, x1, y1, c_ in ((.60, .16, 2.34, .16, 7), (.60, .74, 2.34, .74, 7), (.60, .24, .60, .66, 2), (2.33, .24, 2.33, .66, 2)):
            for j in range(c_): a, b = (j + .2) / c_, (j + .8) / c_; d.append(ribbon([z(x0 + (x1 - x0) * a, y0 + (y1 - y0) * a), z(x0 + (x1 - x0) * b, y0 + (y1 - y0) * b)], (0, 0, 1), .045))
        add(m, placed(merged(d), turn=t), "felt", "FFF6E3"); e = .19; x = 1.15 + .5 * (k % 2)
        add(m, placed(fan([z(x - e, .26), z(x + e, .29), z(x + e * .9, .64), z(x - e * 1.1, .60)], np.array(z(x, .45)) + (0, 0, .0)), turn=t), "felt", p)
        add(m, placed(merged([brick((.07, .25, .13), (x, .0, .07), 0) for x in (.62, 1.45, 2.26)]), turn=t), "felt", "FFF6E3")
@piece("scene_forest_sack", 200)
def sack(m):
    f = bumpy(turned([(0, 0), (.44, .02), (.52, .20), (.44, .50), (.20, .68), (0, .68)], round=.03), lambda p: .03 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3))
    w = lambda a: (1 + .07 * np.sin(a * 3), 0); add(m, rev([(.40, 0), (.54, .16), (.50, .42), (.22, .66), (.15, .72), (.27, .86), (0, .80)], 9, 85, w), "knit", "E9CFA0", grade(-.1, .5)); add(m, rev([(.19, .66), (.20, .74)], 8, 90), "knit", RED)
    add(m, spot(f, (0, .40, .5), .17, lift=.045, poly=outline("heart", 1.0, steps=10)), "felt", TEAL)

# --- Building blocks --------------------------------------------------------------------------------------
_c = lambda x, y, r, a, b, n=6: [(x + r * np.cos(t), y + r * np.sin(t)) for t in np.radians(np.linspace(a, b, n))]
LETTERS = {"A": [[(-.34, -.42), (0, .42), (.34, -.42)], [(-.20, -.12), (.20, -.12)]], "B": [[(-.24, -.42), (-.24, .42)], [(-.24, .38), (.02, .38), *_c(.02, .19, .19, 90, -90, 5), (-.24, 0)], [(.02, 0), *_c(.05, -.20, .20, 90, -90, 5), (-.24, -.40)]],
    "C": [_c(.04, 0, .38, 48, 312, 9)], "7": [[(-.28, .37), (.27, .37), (-.08, -.43)]], "R": [[(-.24, -.42), (-.24, .42)], [(-.24, .38), (.02, .38), *_c(.02, .17, .21, 90, -90, 5), (-.24, -.04)], [(.0, -.04), (.28, -.42)]]}
@piece("scene_forest_blocks", 1600)
def blocks(m):
    for at, yaw, s, c, ch in (((-1.15, 1.0, .5), .35, 2.0, "E0523E", "A"), ((1.15, 1.0, -.2), .95, 2.0, TEAL, "B"), ((-.1, 2.9, .1), .6, 1.8, GOLD, "C"), ((.9, .6, 1.9), 1.2, 1.2, BLUE, "7"), ((-1.5, .6, -1.6), .2, 1.2, PINK, "R")):
        go = lambda q: placed(q, at, (0, np.degrees(yaw), 0)); add(m, go(brick((s, s, s), cut=s * .09)), "wood", "F7DDB0", lambda v, y=at[1], s=s: .84 + .16 * step(y - s / 2, y + s * .3, v[:, 1])); h = s / 2
        ink = CREAM if ch != "C" else "B8542F"
        for k, turn in enumerate(((0, 0, 0), (0, 90, 0), (0, 180, 0), (0, 270, 0), (-90, 0, 0))):
            p = s * .37; q = np.array([(-p, -p), (p, -p), (p, p), (-p, p)]); o = np.concatenate([[a * .84 + b * .16, a * .16 + b * .84] for a, b in zip(q, np.roll(q, -1, 0))]); face = fan(np.c_[o, np.full(8, h + .012)], (0, 0, h + .012), (0, 0, 1)); add(m, go(placed(face, turn=turn)), "felt", c)
            if k in (0, 1, 4): add(m, go(placed(merged([ribbon(np.c_[np.array(l) * s * .62, np.full(len(l), h + .03 + .004 * j)], (0, 0, 1), s * .115) for j, l in enumerate(LETTERS[ch])]), turn=turn)), "felt", ink)
            else: add(m, go(placed(fan(np.c_[outline("star", s * .27, 5, .5), np.full(10, h + .03)], (0, 0, h + .05)), turn=turn)), "felt", ink)

# --- Mushroom ring -----------------------------------------------------------------------------------------
@piece("scene_forest_mushrooms", 3000)
def mushrooms(m):
    toadstool, door, window, scallop = _parts(); H, W = 3.9, 3.4; y = 2.35
    add(m, rev([(.86, 0), (.72, .35), (.58, 1.2), (.52, 2.0), (.62, 2.6)], 14, 80), "felt", "FFF0D8", grade(-.3, 1.8, .74)); w = scallop(9, .10, -.10); add(m, skin([loop(.50, 2.12, 9), loop(.98, 1.80, 27, w), loop(.95, 1.86, 27, w), loop(.52, 2.22, 9)], 85), "felt", "FFD9A8")
    n = 24; g = lambda a: (1, np.where(np.round(a * n / TAU).astype(int) % 2 == 0, .10, 0)); add(m, dyed(skin([loop(.5, 2.62, n), loop(1.10, 2.42, n, g), loop(1.70, 2.36, n)], 40), lambda c: np.where((np.round((np.arctan2(c[:, 0], c[:, 2]) % TAU) * n / TAU - .5).astype(int) % 2 == 0)[:, None], rgb("F7C9A0"), rgb("E5A67E")))[0], "felt", "F1BC93")
    prof = [(1.66, 2.34), (1.78, 2.44), (1.76, 2.66), (1.52, 3.12), (1.08, 3.56), (.52, 3.82), (0, 3.90)]; me = rev(prof, 32, 85); pics = [(me, cap_uv("cap_red", me, prof))]
    door(m, (0, 0, .80), .62, 1.05, deep=.25); q = np.array((.30, 1.45, .48)); window(m, q, q * (1, 0, 1), .15)
    for i in range(7):
        a = TAU * i / 7 + .3; s = (1.25, .95, 1.6, 1.05, 1.45, .92, 1.35)[i]; toadstool(m, s, s * .9, ("cap_pink", "cap_gold", "cap_red")[i % 3], 14, at=(np.sin(a) * 2.35, 0, np.cos(a) * 2.35), lean=(np.cos(a) * 9, 0, -np.sin(a) * 9), pics=pics)
    pictured(m, pics, "felt")

# --- Broken tower: a cardboard tube somebody painted ---------------------------------------------------------
@piece("scene_forest_tower", 2600)
def tower(m):
    toadstool, door, window, scallop = _parts(); A = [(4, 3.0), (11, 2.3), (20, 2.0), (29, 1.35), (40, 1.5), (50, 1.08), (61, 1.2), (71, 1.75), (81, 2.05), (89, 2.9)]      # the breach, then seven whole battlements
    for k in range(7): A += [(96 + k * 38 + d, h) for d, h in ((0, 3.95), (19, 3.95), (20, 3.42), (37, 3.42))]
    A.sort(); a, top = np.radians([q[0] for q in A]), np.array([q[1] for q in A]); n = len(a); R = lambda y: 2.0 - .10 * y + .012 * y * y; lilac, dark, card = "BFA8DC", "8E79B8", "D9AC74"
    ring_ = lambda k, d=0: np.c_[np.sin(a) * (R(k) - d), k * np.ones(n), np.cos(a) * (R(k) - d)]; rows = [ring_(np.minimum(y, top)) for y in (0, .5, 1.05)] + [ring_(1.05 + (top - 1.05) * t) for t in (.5, 1)]
    out = skin(rows, 60); me, c = dyed(out, lambda q: np.where((q[:, 1] < .4)[:, None], rgb(dark), rgb(lilac))); add(m, me, "paper", c, grade(-.5, 2.5, .82)); inn = [ring_(1.05 + (top - 1.05) * t, .16) for t in (1, 0)] + [ring_(np.zeros(n), .16)]; add(m, skin(inn, 60), "paper", card, grade(-.6, 2.6, .62)); add(m, skin([rows[-1], inn[0]], 30), "paper", "F3D6A4")
    add(m, fan(ring_(np.full(n, .04), .16), (0, .04, 0), (0, 1, 0)), "paper", "8A6A78"); f = lambda p: np.hypot(p[:, 0], p[:, 2]) - R(p[:, 1]); q = []
    for t, y, w, h in ((-1.35, .95, .5, .26), (-1.15, 1.3, .42, .24), (.25, .85, .5, .26), (.12, 1.5, .4, .24), (-1.25, 2.3, .5, .26), (-.10, 2.45, .4, .24), (1.25, .75, .5, .26), (4.3, 1.1, .5, .26), (5.0, 2.0, .45, .25), (2.2, 1.7, .5, .26)): q.append(spot(f, (np.sin(t) * R(y), y, np.cos(t) * R(y)), 1.0, lift=.025, poly=[(-w * .5, -h * .4), (-w * .4, -h * .5), (w * .4, -h * .5), (w * .5, -h * .4), (w * .5, h * .4), (w * .4, h * .5), (-w * .4, h * .5), (-w * .5, h * .4)]))
    add(m, merged(q), "paper", "D8C6EE"); e = np.array([np.sin(-.60), 0, np.cos(-.60)]); door(m, e * 2.02, .95, 1.55, np.degrees(-.60), .22); y = 2.55; window(m, e * R(y) + (0, y, 0), e, .27, 8)
    for c, s, t, col in (((1.55, .28, 1.75), .56, (0, 25, 0), lilac), ((2.2, .22, 1.35), .44, (0, 60, 0), dark), ((1.75, .76, 1.60), .42, (0, 10, 12), "D8C6EE"), ((.75, .20, 2.35), .38, (0, 40, 8), "D8C6EE"), ((.55, .30, .35), .6, (20, 30, 0), lilac), ((-.35, .28, -.75), .5, (0, 70, 15), dark)): add(m, brick((s * 1.25, s, s), c, s * .1, t), "wood", col)
    pencil(m, 2.25, .09, "E0523E", 6, by=(-2.45, 0, 1.15), turn=(0, 0, -4)); x0, y0 = -2.45 + .13, 2.0; X = np.linspace(0, 1.15, 5); w = .10 * np.sin(X * 5); T = np.c_[x0 + X, y0 - .02 * X, 1.15 + w]; B = np.c_[x0 + X * np.r_[1, 1, 1, 1, .78], y0 - .78 + .05 * X, 1.15 + w]; v = np.r_[T, B]; i = np.array([z for k in range(4) for z in ((k, k + 5, k + 6), (k, k + 6, k + 1))]); add(m, both_sides(soften(v, i, 90)), "felt", GOLD); add(m, placed(both_sides(fan(np.c_[outline("star", .20, 5, .5), np.zeros(10)], (0, 0, 0), (0, 0, 1))), (x0 + .5, y0 - .38, 1.23)), "felt", "E0523E")
    add(m, placed(both_sides(fan(np.c_[outline("star", .20, 5, .5), np.zeros(10)], (0, 0, 0), (0, 0, -1))), (x0 + .5, y0 - .38, 1.08)), "felt", "E0523E")

# --- Skeleton camp ----------------------------------------------------------------------------------------------
@piece("scene_forest_camp_tent", 900)
def tent(m):                                                         # a handkerchief over two crayons
    s, h = 1.62, 2.75; red = "C8503F"; nx, nz = 6, 6
    def sheet(u, t, z): y = h * (1 - t) + .02; k = np.sin(t * np.pi); return np.array([u * (s * t ** .92 - .10 * k), y - .20 * np.sin((z + 1) / 2 * np.pi) * (1 - t) - .0, z * 1.55 + .12 * z * t])
    for u in (1, -1):
        v = np.array([sheet(u, t, z) for t in np.linspace(0, 1, nx) for z in np.linspace(-1, 1, nz)]); i = np.array([q for a in range(nx - 1) for b in range(nz - 1) for q in ((a * nz + b, a * nz + b + 1, (a + 1) * nz + b + 1), (a * nz + b, (a + 1) * nz + b + 1, (a + 1) * nz + b))]); i = i if u > 0 else i[:, ::-1]; i = i[:, ::-1]
        me = soften(v, i, 90); me = me if (me[1][:, 0] * u).mean() > 0 else (me[0], -me[1], me[2][:, ::-1]); add(m, both_sides(me), "felt", red, grade(-.4, 1.6, .78)); o = np.array([u, .55, 0]); o /= np.linalg.norm(o); d = []
        for z0, z1, t0, t1, c in ((-.92, .92, .93, .93, 8), (.92, .92, .12, .88, 6), (-.92, -.92, .12, .88, 6)):
            for j in range(c): p, q = [(sheet(u, t0 + (t1 - t0) * e, z0 + (z1 - z0) * e) + o * .05) for e in ((j + .2) / c, (j + .8) / c)]; d.append(ribbon([p, q], o, .06))
        add(m, merged(d), "felt", "FFF6E3")
        for z, t, w, c in ((-.35, .52, .30, GOLD), (.45, .70, .24, TEAL)) if u > 0 else ((.1, .6, .30, TEAL), (-.5, .75, .24, GOLD)):
            p = sheet(u, t, z) + o * .055; k = sheet(u, t - .1, z) - sheet(u, t + .1, z); k /= np.linalg.norm(k); add(m, fan([p + np.array([0, 0, 1.0]) * w * x + k * w * y for x, y in ((-1, -.9), (1, -1), (.92, 1), (-1, .92))], p + o * .02), "felt", c)
    for z in (1.60, -1.60):
        for x in (1, -1):
            a, b = np.array([x * 1.45, 0, z]), np.array([-x * .30, 3.10, z + .10 * x * np.sign(z)]); add(m, stick(a, b, .085, 6), "wood", STICK); e = (b - a) / np.linalg.norm(b - a); add(m, stick(b, b + e * .26, .085, 6, .02), "wood", (TEAL, GOLD)[x > 0])
    add(m, brick((1.9, .10, 2.7), (0, .03, 0), 0), "felt", "6E4A78"); add(m, tube([(-.14, 2.62, 1.6), (.0, 2.70, 1.74), (.14, 2.62, 1.6)], [.05], 5), "felt", "FFF6E3")
    # a skull button over the way in
    c = np.array([0, 2.05, 1.70]); add(m, both_sides(fan([c + (np.cos(t) * .40, np.sin(t) * .40 - .02, -.03) for t in np.arange(10) * TAU / 10], c + (0, 0, -.03), (0, 0, 1))), "felt", "3E2C4A"); add(m, placed(rev([(.25, 0), (.24, .08), (.0, .12)], 10, 85), c + (0, .04, 0), (90, 0, 0)), "clay", "FFF6E3"); add(m, brick((.24, .14, .10), c + (0, -.20, .04), 0), "clay", "FFF6E3")
    add(m, merged([fan([c + (x + np.cos(t) * .065, .03 + np.sin(t) * .07, .125) for t in np.arange(6) * TAU / 6], c + (x, .03, .125), (0, 0, 1)) for x in (-.10, .10)]), "clay", "3E2C4A")
@piece("scene_forest_camp_rack", 700)
def rack(m):                                                         # fork, spoon and crayon leaning on lolly sticks
    for x in (-.62, .62): add(m, brick((.12, 1.35, .12), (x, .67, -.10), 0), "wood", DWOOD); add(m, brick((.14, .12, .70), (x, .06, 0), 0), "wood", DWOOD)
    for y, z in ((1.15, .0), (.42, .06)): add(m, placed(popsicle(1.62, .17, .045, 4), (0, y, z)), "wood", STICK)
    tin = "DDE3EC"; t = (-9, 0, 0); at = lambda x: (x, .02, .32)
    add(m, placed(merged([placed(plate([(-.045, 0), (.045, 0), (.035, 1.02), (.15, 1.16), (.15, 1.55), (.09, 1.55), (.075, 1.24), (.03, 1.24), (.03, 1.55), (-.03, 1.55), (-.03, 1.24), (-.075, 1.24), (-.09, 1.55), (-.15, 1.55), (-.15, 1.16), (-.035, 1.02)], .025))]), at(-.38), t), "tin", tin)
    add(m, placed(merged([plate([(-.05, 0), (.05, 0), (.03, 1.05), (-.03, 1.05)], .025), placed(rev([(.05, -.30), (.14, -.20), (.19, .02), (.13, .22), (0, .29)], 8, 90, squash=(1, .35)), (0, 1.32, 0))]), at(0), t), "tin", tin); pencil(m, 1.5, .09, "E0523E", 6, by=at(.38), turn=t); add(m, placed(rev([(.10, .30), (.10, .62)], 6), at(.38), t), "wood", CREAM)
@piece("scene_forest_camp_target", 700)
def target(m):                                                       # an embroidery hoop on lolly sticks
    g = lambda q: placed(q, (0, 1.0, .10), (-8, 0, 0)); L = [(.66, CREAM), (.50, "E0523E"), (.34, CREAM), (.18, GOLD)]; F = lambda r, y: placed(rev([(r, y), (0, y)], 18), turn=(90, 0, 0))
    for k, (r, c) in enumerate(L): add(m, g(F(r, .02 + .012 * k)), "felt", c)
    add(m, g(placed(rev([(.66, -.02), (.0, -.02)], 18), turn=(-90, 0, 0), by=(0, 0, 0))), "felt", "E9CFA0"); add(m, g(placed(rev([(.64, -.06), (.72, -.06), (.72, .07), (.64, .07), (.64, .02)], 18, 40), turn=(90, 0, 0))), "wood", WOOD); add(m, g(brick((.16, .14, .14), (0, .76, 0), .03)), "brass", GOLD)
    d = [ribbon([(np.cos(a) * r, np.sin(a) * r, .065) for a in (t, t + .22)], (0, 0, 1), .03) for r in (.58, .42) for t in np.arange(10) * TAU / 10]; add(m, g(merged(d)), "felt", "7A3A4A")
    for x in (-1, 1): add(m, placed(popsicle(1.55, .15, .04, 4), (x * .40, .72, -.02), (0, 0, 90 - x * 14)), "wood", STICK)
    add(m, stick((0, 1.1, 0), (0, 0, -.62), .06, 6), "wood", STICK); pencil(m, .95, .045, TEAL, 5, by=(.42, 1.42, .92), turn=(-108, 14, 0))
@piece("scene_forest_camp_fire", 500)
def fire(m):
    for i in range(7):
        a = TAU * i / 7; add(m, placed(rev([(.20, -.02), (.22, .10), (.11, .21), (0, .22)], 6, 90, squash=(1.05, .85), turn=i), (np.sin(a) * .64, 0, np.cos(a) * .64)), "felt", (STONE, "A290B6")[i % 2])
    for i in range(4): a = i * TAU / 4 + .4; b = np.array([np.sin(a), 0, np.cos(a)]); p, q = b * .52 + (0, .10, 0), b * -.04 + (0, .46, 0); add(m, stick(p, q, .06, 5), "wood", STICK); add(m, stick(q - (q - p) * .12, q + (q - p) * .14, .085, 5, .05), "wood", "D9473A")
    add(m, fan([(np.sin(t) * .45, .03, np.cos(t) * .45) for t in np.arange(8) * TAU / 8], (0, .07, 0)), "clay", "E2552B")
@piece("scene_forest_camp_flame", 150)
def flame(m):
    n = 5; w = lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, .72, 1.0), 0)
    for r, h, c, t in ((.34, .78, "E04A10", 0), (.21, 1.0, "FFB41F", .3)): add(m, skin([loop(r * .5, 0, n, turn=t), loop(r, h * .26, n * 2, w, turn=t), loop(r * .55, h * .62, n, turn=t + .5), np.array([[r * .15, h, 0.0]])], 95), "glow", c)

# --- Spinning top ---------------------------------------------------------------------------------------------------
@piece("scene_forest_top", 1500)
def top(m):
    n = 24; seg = lambda q, cs, k: np.array([rgb(c) for c in cs])[(np.floor((np.arctan2(q[:, 0], q[:, 2]) % TAU) * k / TAU).astype(int)) % len(cs)]
    add(m, rev([(0, 0), (.14, .16), (.18, .36), (.46, .60)], 12, 60), "brass", GOLD); me, c = dyed(rev([(.46, .60), (1.12, 1.02), (1.66, 1.52)], n, 80), lambda q: seg(q, (RED, CREAM, TEAL, CREAM), 8)); add(m, me, "wood", c, grade(.2, 1.7, .74))
    add(m, rev([(1.66, 1.50), (1.80, 1.62), (1.87, 1.82), (1.80, 2.02), (1.68, 2.10)], n, 85), "wood", GOLD); f = turned([(0, 1.5), (1.66, 1.5), (1.80, 1.62), (1.87, 1.82), (1.80, 2.02), (1.68, 2.10), (0, 2.1)]); add(m, merged([spot(f, (np.sin(t) * 1.87, 1.82, np.cos(t) * 1.87), .12, 6, .02, .01) for t in np.arange(12) * TAU / 12]), "wood", RED)
    prof = [(1.68, 2.10), (1.25, 2.40), (.80, 2.62), (.40, 2.74)]; me, c = dyed(rev(prof, n, 80), lambda q: seg(q, (RED, CREAM, TEAL, CREAM), 8)); add(m, me, "wood", c); g = turned([(0, 2.1), *prof, (0, 2.74)])
    for k in range(4): t = TAU * (k * 2 + 1.5) / 8; add(m, spot(g, (np.sin(t) * 1.22, 2.42, np.cos(t) * 1.22), .24, lift=.03, poly=outline("star", 1, 5, .5)), "wood", GOLD)
    add(m, rev([(.42, 2.70), (.42, 2.84), (.24, 2.92)], 12), "brass", GOLD); add(m, rev([(.20, 2.88), (.17, 3.66)], 8), "wood", RED); add(m, rev([(.24, 3.05), (.27, 3.22), (.24, 3.40)], 8, 80), "knit", CREAM); add(m, rev([(.17, 3.62), (.33, 3.76), (.35, 3.90), (.22, 4.06), (0, 4.10)], 10, 85), "brass", GOLD)
