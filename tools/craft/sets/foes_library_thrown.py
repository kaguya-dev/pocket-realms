"""What flies, falls and unfolds in The Whispering Stacks: stamp, book trolley, ladder, pop-up books, cardboard scenery, blots, flying books, paper
stars and the stopped clock. Sizes as in boss_stamp.gd, boss_trolley.gd, boss_ladder.gd, boss_pop_book.gd, boss_scenery.gd, library_popup.gd, library_sky.gd."""
from foes_library_kit import *
from shapes import _len
WAL, OAK_, TEAL_ = "7E4A34", "A3683F", "3C7C8A"
def skyline(m, xs, tops, c, z=0.0, half=.045, rim=.07, edge="F3E3BE", y0=0.0):
    """Cardboard whose upper edge runs through (xs, tops); the pale board shows as a rim."""
    q, r = [], []
    for a, b, t, u in zip(xs[:-1], xs[1:], tops[:-1], tops[1:]):
        if b - a < 1e-6: q.append(((a, t, -half + z), (a, t, half + z), (a, u, half + z), (a, u, -half + z), (1 if u < t else -1, 0, 0))); continue
        q.append(((a, t, z - half), (b, u, z - half), (b, u, z + half), (a, t, z + half), ((t - u), b - a, 0)))
        for s in (-1, 1): q.append(((a, y0, z + s * half), (b, y0, z + s * half), (b, u, z + s * half), (a, t, z + s * half), (0, 0, s))); k = z + s * (half + .008); r.append(((a, y0, k), (b, y0, k), (b, u - rim, k), (a, t - rim, k), (0, 0, s)))
    put(m, L.quads(q, 40), "paper", edge, deep=.5); put(m, L.quads(r, 20), "paper", c)
@piece("toy_lb_stamp", 1200)
def stamp(m):
    put(m, lathe([(0, 0), (2.26, 0), (2.32, .05), (2.32, .24), (2.1, .26)], 24, 50), "ceramic", "4A5FC0"); put(m, lathe([(2.24, .22), (2.46, .28), (2.46, .56), (2.30, .74), (1.6, .86), (1.1, .92)], 24, 50), "wood", WAL); put(m, lathe([(2.42, .60), (2.48, .62), (2.38, .80), (2.28, .80)], 24, 60), "brass", BRASS)
    put(m, lathe([(1.2, .86), (.98, 1.02), (.52, 1.30), (.36, 1.75), (.40, 2.10), (.56, 2.22), (.56, 2.32), (.40, 2.38)], 16, 70), "wood", OAK_); put(m, lathe([(.42, 2.26), (.76, 2.42), (.86, 2.76), (.66, 3.10), (.30, 3.24), (0, 3.27)], 16, 90), "wood", CREST); put(m, hoop(.55, .06, 16, 4, (0, 2.27, 0)), "brass", BRASS)
    for a in (0, 180): W = At(m, (0, .55, 0), (-40, 0, 0)) if 0 else At(m, (0, 0, 0), (0, a, 0)); put(W, L.brick((1.1, .06, .56), (0, .86, 1.62), .02, (27, 0, 0)), "paper", SHEET); lines(W, [([(-.38, .905 + .06, 1.52), (.38, .905 + .06, 1.52)], (0, .9, .45), .09), ([(-.38, .885 - .02, 1.70), (.10, .885 - .02, 1.70)], (0, .9, .45), .09)], CREST)
def wheel(m, at, r, w): W = At(m, at, (0, 0, 90)); put(W, lathe([(r * .55, -w * .5), (r * .95, -w * .45), (r, 0), (r * .95, w * .45), (r * .55, w * .5)], 14, 60), "leather", "43282E"); put(W, lathe([(0, -w * .62), (r * .58, -w * .55), (r * .58, w * .55), (0, w * .62)], 10, 60), "brass", BRASS)
@piece("toy_lb_cart", 1900)
def cart(m):
    for x in (-.95, .95):
        for z in (-.9, .9): wheel(m, (x, .34, z), .34, .22)
    a = np.linspace(0, np.pi, 8); o = [(-.98, -.95), (.98, -.95)] + [(np.cos(t) * .98, .82 + np.sin(t) * .52) for t in a]
    for z in (-1.28, 1.28):
        put(m, placed(slab(o, .075, .025), (0, 1.40, z)), "wood", WAL); k = 1 if z > 0 else -1; m.add(placed(L.fan(np.c_[outline("star", .40, 5, .5), np.zeros(10)], (0, 0, .10)), (0, 1.55, z + k * .08), (0, 0 if k > 0 else 180, 0)), "brass", BRASS); put(m, tube([(-.50, 2.38, z), (-.45, 2.62, z), (.45, 2.62, z), (.50, 2.38, z)], [.055], 6, 6, crease=100), "brass", BRASS)
    for y in (.55, 1.45): put(m, L.brick((1.94, .13, 2.5), (0, y, 0), .03), "wood", OAK_)
    put(m, L.brick((.10, 1.6, 2.44), (0, 1.35, 0), 0), "wood", "5E3828")
    for s in (-1, 1):
        S, br = L.spines([(-1.16, 1.16, y + .06, .80, .84) for y in (.55, 1.45)], 3 + s, .74, colors=(CREST, NAVY, OCHRE, PINE, WINE), thick=(.24, .36))
        for me, c in S: put(m, placed(me, turn=(0, s * 90, 0)), "leather", c)
        if br: put(m, placed(merged(br), turn=(0, s * 90, 0)), "brass", BRASS)
@piece("toy_lb_rail", 60)
def rail(m): put(m, L.brick((.55, 1.0, .34), (0, .5, 0), 0), "wood", WAL); put(m, L.brick((.20, 1.0, .36), (0, .5, 0), 0), "wood", OAK_)
@piece("toy_lb_rung", 280)
def rung(m):
    put(m, L.brick((5.9, .95, .24), (0, 0, 0), .07), "wood", OAK_); lines(m, [([(x, y, .128), (x + l, y, .128)], (0, 0, 1), .05) for x, y, l in ((-2.1, .18, 1.5), (-.2, -.16, 2.0), (1.1, .22, .9))], WAL)
    for s in (-1, 1): put(m, L.brick((.72, .56, .50), (s * 2.95, 0, 0), .06), "brass", BRASS); put(m, disc((s * 2.95, 0, .26), (0, 0, 1), .13, .04, 8), "brass", "C98E30")
@piece("toy_lb_cord", 60)
def cord(m): put(m, lathe([(.045, 0), (.045, 16)], 6, 100), "knit", CREST)
@piece("toy_lb_shut", 420)
def shut(m): L.book(m, (2.5, .62, 3.2), (0, 0, 0), 0, PINE, clasp=True, bands=2, n=5, lines=2); W = At(m, (.1, .635, 0), (-90, 0, 0)); put(W, placed(hoop(1.0, .05, 24, 4), turn=(90, 0, 0)), "brass", BRASS)
@piece("toy_lb_open", 600)
def spread(m): L.opened(m, 5.0, (0, .10, 0), paper=SHEET, lines=6, color=PINE, n=6)
def spike_(m, a, lean, tall, wide, c, y=.2):
    R = euler((0, np.degrees(a), 0)) @ euler((np.degrees(lean), 0, 0)); p = lambda *q: R @ np.array(q, float) + (0, y, 0); fold(m, [[p(-wide, 0, 0), p(0, 0, .16), p(0, tall, 0)], [p(0, 0, .16), p(wide, 0, 0), p(0, tall, 0)]], c, dark=.6)
@piece("toy_lb_burst", 420)
def burst(m):
    for r in range(3):
        n = 9 - r * 2
        for i in range(n): spike_(m, TAU * (i + .5 * r) / n, .95 - r * .36, 2.3 + r * .35, .44, (OCHRE, SHEET, "4FA383")[r])
@piece("toy_lb_screen", 740)
def screen(m):
    for s in (-1, 1):
        T = At(m, (s * 1.02, 1.1, -.22), (0, s * 13.75, 0)); put(T, L.brick((2.06, 2.2, .12), (0, 0, 0), .03), "leather", PINE); put(T, L.brick((1.90, 2.04, .20), (0, .02, .14), .03), "paper", SHEET); lines(T, [([(-.72, .74 - i * .27, .250), (.72 - .6 * (i == 5), .74 - i * .27, .250)], (0, 0, 1), .075) for i in range(6)]); put(T, placed(hoop(.52, .035, 18, 4), (0, 0, -.068), (90, 0, 0)), "brass", BRASS); m.add(merged([placed(L.fan(np.c_[outline("star", .40, 5, .5), np.zeros(10)], (0, 0, .07)), (s * 1.02, 1.1, -.22) + euler((0, s * 13.75, 0)) @ np.array([0, 0, -.065]), (0, 180 + s * 13.75, 0))]), "brass", BRASS)
        put(T, merged([L.brick((.30, .30, .17), (s * .92, k * .98, -.0), .03) for k in (-1, 1)]), "brass", BRASS)
    put(m, lathe([(.16, 0), (.16, 2.24), (0, 2.26)], 8, 60), "leather", "22573E"); put(m, L.both_sides(L.ribbon([(0, 2.28, -.02), (0, 2.26, .20), (.02, 1.6, .27), (.0, .92, .30)], (0, .2, 1), .20)), "felt", CREST)
@piece("toy_lb_heap", 1100)
def heap(m):
    C = (WINE, NAVY, OCHRE, PINE)
    for i in range(8): a = i * TAU / 8; L.book(m, (.62, .17, .46), (np.sin(a) * .64, .04 + .05 * (i % 2), np.cos(a) * .64), 0, C[i % 4], bands=1, n=2, lines=0, R=euler((10 * np.sin(i * 2), np.degrees(a), 14)))
    for i in range(4): L.book(m, (.60, .17, .44), (np.sin(i * 1.7) * .24, .17 + i * .10, np.cos(i * 1.7) * .24), 0, C[(i + 2) % 4], bands=1, n=2, lines=0, R=euler((8, i * 109, -7)))
    for i in range(5): a = i * 1.26 + .4; L.sheet(m, .40, .30, (np.sin(a) * .92, .06 + .2 * (i % 2), np.cos(a) * .92), np.degrees(a), SHEET, lines=0, tilt=(16, 12))
@piece("toy_lb_blob", 420)
def blob(m):
    f = join(ball((0, 0, 0), (.50, .46, .50)), ball((0, -.18, -.22), (.42, .26, .38)), twin(ball((.38, -.24, -.16), (.15, .12, .16))), k=.06); soft(m, f, 260, "3F54B8", "ceramic", .06, high=.3); mark(m, f, oval(-.20, .30, .13, .06, tilt=.4), .010, "9DB0F4", "ceramic", 24, .03)
    for s in (-1, 1): mark(m, f, oval(s * .17, .08, .085, .11, top=.145), .014, "FFF3CF", "clay", 34, .028); mark(m, f, oval(s * .155, .07, .040, .060, top=.13), .026, NIGHT, "clay", 16, .015)
@piece("toy_lb_scenery0", 320)
def waves(m):
    x = np.linspace(-1.2, 1.2, 19); t = 1.0 + .40 * np.abs(np.cos((x + 0) * np.pi / .8)) ** .7; skyline(m, x, t, "4C86B0"); x2 = np.linspace(-1.2, 1.2, 13); skyline(m, x2, .52 + .22 * np.abs(np.sin(x2 * np.pi / .8)), "7DB8D0", .10, .02)
@piece("toy_lb_scenery1", 320)
def firs(m):
    P = [(-.60, .42), (-.46, .95), (-.42, .92), (-.32, 1.42), (-.27, 1.38), (0, 2.12)]; one = P + [(-x, y) for x, y in P[-2::-1]]; xs, ts = [], []
    for c in (-.6, .6): xs += [c + x * .98 for x, _ in one]; ts += [y for _, y in one]
    skyline(m, [-1.2] + xs + [1.2], [.42] + ts + [.42], "2F7352"); x = np.linspace(-1.2, 1.2, 9); skyline(m, x, .36 + .12 * np.abs(np.sin(x * np.pi / 1.2)), "5F8A4C", .10, .02)
@piece("toy_lb_scenery2", 260)
def walls(m):
    xs, ts = [-1.2], [1.3]
    for i in range(3): c = (i - 1) * .8; xs += [c - .23, c - .23, c + .23, c + .23]; ts += [1.3, 1.70, 1.70, 1.3]
    skyline(m, xs + [1.2], ts + [1.3], "CDA768")
    for s in (0, 180): W = At(m, turn=(0, s, 0)); W.add(merged([placed(L.fan(np.c_[np.array(arch(.24, .50)), np.zeros(7)], (0, .25, 0), (0, 0, 1)), (x, .55, .058)) for x in (-.8, 0, .8)]), "paper", NAVY); lines(W, [([(x, y, .058), (x + .2, y, .058)], (0, 0, 1), .05) for x, y in ((-.52, .32), (.22, 1.10), (.95, .40), (-.55, 1.02))], "9A7440", "paper")
    put(m, L.brick((2.4, .10, .13), (0, .05, 0), 0), "paper", SHEET)
W_, D_, T_ = 3.7, 2.9, .3
def leaf(m, up):
    k = 1 if up else -1; put(m, L.brick((W_, .09, D_), (0, .15 + k * .105, 0), .025), "leather", PINE); put(m, L.brick((W_ - .24, .07, D_ - .14), (0, .15 + k * .040, -.05), 0), "paper", PAGE)
def face_down(me): return placed(me, turn=(180, 0, 0))
def plate(w, d, at, up=True, R=0): q = L.fan(np.array([(-w / 2, 0, -d / 2), (-w / 2, 0, d / 2), (w / 2, 0, d / 2), (w / 2, 0, -d / 2)]), (0, 0, 0), (0, 1, 0)); return placed(q if up else face_down(q), at, (0, R, 0))
@piece("toy_l_pop_base", 420)
def pop_base(m):
    leaf(m, False); m.add(plate(W_ - .5, D_ - .42, (0, .152, -.05)), "paper", "7DA468"); m.add(merged([plate(.52, .44, (np.sin(i * 1.4) * .35, .157, -1.0 + i * .62), R=12 * np.sin(i * 2)) for i in range(4)]), "paper", SHEET)
    for x, z in ((-1.2, -.8), (1.15, -.3), (-1.05, .55), (1.3, .75)): m.add(placed(L.fan(np.c_[np.cos(-np.arange(7) * TAU / 7) * .26, np.zeros(7), np.sin(-np.arange(7) * TAU / 7) * .22], (0, 0, 0), (0, 1, 0)), (x, .157, z)), "paper", "2F7352")
    P = [(0, .13, .9), (0, .13, 1.40), (0, .06, 1.66), (0, .06, D_ / 2 + .55), (0, .05, D_ / 2 + 1.3)]; put(m, L.both_sides(L.ribbon(P, (0, 1, .1), .72)), "felt", CREST); lines(m, [([(s * .28, .070, 1.72), (s * .28, .065, 2.7)], (0, 1, 0), .05) for s in (-1, 1)], BRASS, "felt"); m.add(placed(L.fan(np.c_[outline("star", .24, 5, .5), np.zeros(10)], (0, 0, .03)), (0, .075, 2.25), (-90, 0, 0)), "brass", BRASS)
@piece("toy_l_pop_lid", 620)
def pop_lid(m):
    leaf(m, True); m.add(plate(W_ - .5, D_ - .42, (0, .148, -.05), False), "paper", "3E5C9A"); m.add(merged([placed(L.fan(np.c_[outline("star", .15 + .05 * (i % 3), 5, .5), np.zeros(10)], (0, 0, .015)), (np.sin(i * 2.4) * 1.3, .143, np.cos(i * 2.4 + .5) * .95), (90, 0, 0)) for i in range(7)]), "paper", "F0C24A")
    m.add(placed(L.fan(np.c_[outline("star", .74, 5, .5), np.zeros(10)], (0, 0, .09)), (0, .302, 0), (-90, 0, 0)), "brass", BRASS); put(m, hoop(.92, .035, 24, 4, (0, .305, 0)), "brass", BRASS); put(m, merged([L.brick((W_ * .84, .03, .07), (0, .305, s * D_ * .41), 0) for s in (-1, 1)]), "brass", BRASS)
    put(m, merged([L.brick((.46, .12, .46), (x * (W_ / 2 - .2), .265, z * (D_ / 2 - .2)), .02) for x in (-1, 1) for z in (-1, 1)]), "brass", BRASS)
@piece("toy_l_pop_castle", 900)
def pop_castle(m):
    xs, ts = [-1.45], [1.60]
    for i in range(6): c = (i - 2.5) * .48; xs += [c - .15, c - .15, c + .15, c + .15]; ts += [1.60, 1.88, 1.88, 1.60]
    skyline(m, xs + [1.45], ts + [1.60], "DB8C9C", 0, .07)
    for s in (-1, 1):
        x = s * 1.45; put(m, L.brick((.64, 2.1, .50), (x, 1.05, 0), .02), "paper", "C97588"); put(m, L.brick((.78, .20, .64), (x, 2.12, 0), .02), "paper", SHEET); r = lathe([(.56, 2.2), (0, 3.02)], 4, 20); put(m, placed(r, (x, 0, 0), (0, 45, 0)), "paper", "3E5C9A"); put(m, L.brick((.03, .34, .03), (x, 3.10, 0), 0), "wood", WAL); card(m, [(x + .02, 3.08), (x + .34, 3.17), (x + .02, 3.27)], BRASS, 0, .012, rim=.02)
        for f in (0, 180): W = At(m, turn=(0, f, 0)); W.add(placed(L.fan(np.c_[np.array(arch(.24, .50)), np.zeros(7)], (0, .25, 0), (0, 0, 1)), (x, 1.22, .258)), "paper", NIGHT); W.add(placed(L.fan(np.c_[np.array(arch(.15, .38)), np.zeros(7)], (0, .18, 0), (0, 0, 1)), (x, 1.26, .264)), "glow", LAMP)
    for f in (0, 180):
        W = At(m, turn=(0, f, 0)); W.add(placed(L.fan(np.c_[np.array(arch(.80, 1.06, 7)), np.zeros(9)], (0, .5, 0), (0, 0, 1)), (0, 0, .082)), "paper", SHEET); W.add(placed(L.fan(np.c_[np.array(arch(.64, .94, 7)), np.zeros(9)], (0, .45, 0), (0, 0, 1)), (0, 0, .088)), "wood", WAL); lines(W, [([(x, .05, .095), (x, .80, .095)], (0, 0, 1), .035) for x in (-.15, 0, .15)], "4E2E2A"); lines(W, [([(x, y, .085), (x + .26, y, .085)], (0, 0, 1), .06) for x, y in ((-.95, .35), (.60, .30), (-.78, .85), (.72, .80), (-.35, 1.30), (.30, 1.28))], "B9687E", "paper")
for k_, c_ in enumerate((PINE, NAVY, TEAL_, OCHRE)):
    for s_ in (-1, 1):
        @piece(f"toy_l_fly{k_}_{s_}", 90)
        def fly(m, c=c_, s=s_): put(m, L.brick((.34, .030, .48), (s * .18, -.022, 0), 0), "leather", c); put(m, L.brick((.29, .055, .42), (s * .155, .016, 0), 0), "paper", SHEET); lines(m, [([(s * .06, .047, z), (s * .25, .047, z)], (0, 1, 0), .022) for z in (-.12, -.04, .04, .12)]); put(m, L.brick((.07, .034, .07), (s * .32, -.022, .21), 0), "brass", BRASS)
for k_, c_ in enumerate((SHEET, "F6C95A")):
    @piece(f"toy_l_star{k_}", 90)
    def star(m, c=c_):
        v = np.c_[outline("star", .54, 5, .46), np.zeros(10)]; fold(m, [[v[i], v[(i + 1) % 10], (0, 0, z)] for i in range(10) for z in (-.12, .12)], c, dark=.66); put(m, lathe([(.016, .50), (.016, 9.4)], 4, 100), "knit", OLD)
@piece("toy_l_clock", 700)
def clock(m):
    """It has stopped at five to twelve."""
    a = np.linspace(0, np.pi, 9); put(m, L.brick((.86, .11, .38), (-.06, .055, 0), .025), "wood", "4E2E2A"); put(m, placed(slab([(-.31, -.20), (.31, -.20)] + [(np.cos(t) * .31, .20 + np.sin(t) * .31) for t in a], .13, .03), (-.06, .30, 0)), "wood", WAL); g = (-.06, .49, .125)
    put(m, disc(g, (0, 0, 1), .250, .018, 18), "brass", BRASS); put(m, disc((g[0], g[1], .142), (0, 0, 1), .205, .008, 16), "paper", SHEET); lines(m, [([(g[0] + np.sin(t) * .150, g[1] + np.cos(t) * .150, .154), (g[0] + np.sin(t) * .188, g[1] + np.cos(t) * .188, .154)], (0, 0, 1), .018) for t in np.arange(12) * TAU / 12], NIGHT)
    for l, w, t in ((.155, .022, -TAU / 12), (.100, .032, -.04)): stroke(m, [(*g[:2], .160), (g[0] + np.sin(t) * l, g[1] + np.cos(t) * l, .160)], (0, 0, 1), w, "3E5C9A")
    put(m, knob((*g[:2], .160), (.022, .022, .012), 7, 3), "brass", BRASS); put(m, knob((-.06, .84, 0), (.05, .06, .05), 8, 5), "brass", BRASS); put(m, lathe([(.02, 0)], 3) if 0 else L.brick((.46, .03, .04), (-.06, .15, .16), 0), "brass", BRASS)
    for i, c in enumerate((CREST, NAVY, OCHRE)): L.stand(m, (.15, .62 - .07 * i, .36), (.44 + i * .165, 0, 0), c, n=2, bands=1, lines=0)
