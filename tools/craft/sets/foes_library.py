"""The five common toys of The Whispering Stacks, one joke each. Bookworm: a swot with a stolen page between his teeth. Paper Squadron: a plane with a
fat little pilot. Blotty: a bottle of ink with a hangover. The Tome: a knight in a newspaper hat who lives in a book. The Ribbon: a bookmark that believes it is a cobra."""
from foes_library_kit import *
from shapes import _len
SKIN_, BELLY = "8DA62C", "E2CB7A"
# --- Bookworm
for k_ in (0, 1):
    @piece(f"toy_t_l_ring{k_}", 420)
    def ring_(m, k=k_):
        f = both(ball((0, 0, 0), (.375, .32, .325)), k=.0); me = cut(f, 260, .06, *BOX, scan=.08); c = tone(me, (SKIN_, "6E8F2A")[k], deep=.55, high=.2)
        m.add(me, "plush", "FFFFFF", "", tint=lambda v: mix(c(v) if callable(c) else c, rgb(BELLY) * .96, step(.10, .02, _len((v - [0, -.05, .33]) * [.75, 1, 1]) - .20)))
        for s in (-1, 1): put(m, knob((s * .27, -.24, .10), (.10, .075, .13), 7, 4), "leather", WINE)
@piece("toy_t_l_worm_head", 2300)
def worm_head(m):
    f = join(ball((0, 0, 0), (.47, .43, .43)), twin(ball((.20, -.15, .22), (.20, .17, .20))), k=.10); f = join(f, ball((0, .02, .40), (.075, .065, .07)), k=.03); me = cut(f, 760, .05, *BOX, scan=.07); c = tone(me, SKIN_, deep=.55, high=.22); m.add(me, "plush", "FFFFFF", "", tint=lambda v: mix(c(v) if callable(c) else c, rgb(BELLY), step(.05, -.03, np.maximum(_len((v - [0, -.20, .30]) * [.80, 1.2, 1]) - .24, 0))))
    eyes(m, f, .19, .085, .050, 1.35, lift=.014); glasses(m, (.19, .085, .435), .145, .024, tilt=6)
    for s in (-1, 1): put(m, tube([(s * .33, .11, .42), (s * .43, .13, .20), (s * .45, .10, .0)], [.02], 4, 5, crease=100), "brass", BRASS)
    brow(m, f, .19, .285, .08, .025, .020)
    mark(m, f, oval(0, -.17, .15, .055, top=.02), .012, NIGHT, "clay", 50, .02)
    for s in (-1, 1): put(m, placed(slab([(.040, -.06), (.046, .05), (-.046, .05), (-.040, -.06)], .022, .012), (s * .050, -.185, .425), (-6, s * 5, 0)), "clay", "F0E2BE")
    fold(m, [[(.05, -.23, .43), (.20, -.17, .42), (.52, -.20, .62), (.42, -.40, .66)], [(.42, -.40, .66), (.52, -.20, .62), (.64, -.22, .56), (.60, -.32, .60)]], PAGE); lines(m, [([(.22 + d, -.21 - d * .5, .465 + d * .3), (.44 + d * .7, -.235 - d * .75, .625 + d * .3)], (-.3, .5, .8), .018) for d in (0, .05)])
    T = (-8, 0, 7); g = lambda q: placed(q, (.03, .36, -.06), T); put(m, g(lathe([(.34, 0), (.335, .10), (.29, .18), (0, .20)], 14, 50)), "felt", WINE); put(m, g(placed(slab([(.44, -.44), (.44, .44), (-.44, .44), (-.44, -.44)], .030, .012), (0, .225, 0), (90, 45, 0))), "felt", "A23B54")
    put(m, g(lathe([(.36, -.01), (.375, .02), (.36, .06)], 14, 60)), "felt", BRASS); put(m, g(tube([(0, .27, 0), (.28, .275, .18), (.50, .24, .30), (.55, .06, .33)], [.018], 4, 8, crease=100)), "knit", BRASS); put(m, g(placed(lathe([(.03, .10), (.055, .06), (.075, -.12), (0, -.13)], 7, 80), (.55, 0, .33))), "knit", BRASS); put(m, g(knob((0, .27, 0), (.05, .03, .05), 7, 4)), "brass", BRASS)
@piece("toy_t_l_crumbs", 260)
def crumbs(m):
    for i in range(14): a = i * 2.4; r = .2 + .045 * i; s = .13 - .003 * i; q = [placed((np.array([[-s, 0, -s * .7], [s * 1.1, .02, -s * .5], [s * .7, 0, s * .8], [-s * .6, .03, s * .6]]), np.zeros((4, 3)), None and 0), (np.sin(a) * r, .30 - .017 * i, np.cos(a) * r), (i * 47 % 60 - 30, np.degrees(a), i * 31 % 50 - 25))[0]]; fold(m, q, (PAGE, OLD, PAGE)[i % 3])
# --- Paper Squadron
def dart(m, s, mark_, paper_=SHEET, wide=.5):
    """A dart folded from one page; nose +z, with a keel and rims of colour. The wings have a fold that turns up."""
    P = lambda *p: np.array(p, float) * s; N, K0, K1 = P(0, 0, .62), P(0, -.25, -.42), P(0, -.13, .30)
    for x in (-1, 1):
        inn, tip, up = P(x * .07, .02, -.5), P(x * wide, .09, -.5), P(x * (wide + .05), .24, -.46); e = N + (tip - N) * .45; fold(m, [[N, e, tip, inn]], paper_); fold(m, [[e, up, tip]], mark_); fold(m, [[N, inn, K0, K1]], PAGE, dark=.55); j = lambda t, u: (N + (tip - N) * t) * (1 - u) + (N + (inn - N) * t) * u + P(0, .014, 0)
        m.add(L.both_sides(quad_strip([(j(.30, .0), j(.30, .30)), (j(1, 0), j(1, .16))])), "paper", mark_); lines(m, [([j(t, .35), j(t, .85)], (0, 1, 0), .022 * s) for t in (.60, .72, .84)])
def quad_strip(rows): v = np.array([p for r in rows for p in r]); return soften(v, np.array([t for k in range(len(rows) - 1) for t in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))]), 80)
for k_, c_ in enumerate((PINE, OCHRE, WINE)):
    @piece(f"toy_t_l_wing{k_}", 260)
    def wing(m, c=c_): dart(m, .86, c); put(m, knob((0, .02, .50), (.05, .045, .09), 6, 4), "clay", c)
@piece("toy_t_l_leader", 1500)
def leader(m):
    """The plane himself is cross: his face is drawn across the fold of his nose, his goggles sit on his forehead, two ends of a scarf fly behind."""
    V = lambda *p: np.array(p, float); N, T, K = V(0, -.02, 1.0), V(0, .47, .02), V(0, -.40, -.50); a = T - N; a /= _len(a[None])[0]
    side = lambda s: (V(s * .40, .08, .27), V(s * 1.02, .20, -.80), V(s * .10, .12, -.84)); S = side(1)[0]; e = S - N - a * ((S - N) @ a); e /= _len(e[None])[0]
    def at(x, y, lift=.012): s = -1 if x < 0 else 1; d = e * [s, 1, 1]; n = np.cross(a, d) * -s; n = n if n[1] > 0 else -n; return N + a * y + d * abs(x) + n * lift
    for s in (-1, 1):
        S, W, I = side(s); fold(m, [[N, S, T]], "FBF1DC", dark=.80); fold(m, [[S, W, I, T]], SHEET, dark=.70); fold(m, [[N, I, K]], PAGE, dark=.55); fold(m, [[T, I, V(0, .10, -.84)]], PAGE); E = S + (W - S) * .45; U = W + V(s * .07, .30, .02); fold(m, [[E, U, W]], CREST, dark=.7)
        q = lambda t, u: (S + (W - S) * t) * (1 - u) + (T + (I - T) * t) * u + V(0, .016, 0); m.add(L.both_sides(quad_strip([(q(.80, .0), q(.80, .92)), (q(.93, 0), q(.93, .96))])), "paper", CREST); lines(m, [([q(t, .22), q(t, u)], (0, 1, 0), .030) for t, u in ((.30, .70), (.45, .82), (.60, .76))])
        stroke(m, [N + V(0, .012, 0), S + V(0, .014, 0)], (0, 1, .3), .030, OLD, "paper")
        dab(m, at, s * .155, .60, .060, .088); dab(m, at, s * .155 + .020, .632, .019, .024, "FFF6E6", lift=.020)
        stroke(m, [at(s * .035, .690, .018), at(s * .14, .755, .018), at(s * .245, .800, .018)], (0, .88, .47), [.050, .062, .034])
        put(m, placed(hoop(.115, .030, 12, 5), (s * .135, .50, -.09), (28, 0, s * -16)), "brass", BRASS); put(m, placed(lathe([(.10, 0), (0, .035)], 10, 100), (s * .135, .50, -.09), (28, 0, s * -16)), "glass", "6FB0A8")
    M = [at(x, y, .018) for x, y in ((-.150, .360), (-.095, .425), (-.045, .375), (0, .43), (.045, .375), (.095, .425), (.150, .360))]; stroke(m, M, (0, .88, .47), .030)
    put(m, tube([(-.27, .30, -.10), (-.14, .49, -.13), (.14, .49, -.13), (.27, .30, -.10)], [.028], 4, 8, crease=100), "leather", WALNUT)
    for s, l in ((-1, .55), (1, .38)): fold(m, [[(s * .03, .06, -.74), (s * .19, .08, -.74), (s * .27, .22, -.78 - l * .5), (s * .10, .20, -.78 - l * .5)], [(s * .10, .20, -.78 - l * .5), (s * .27, .22, -.78 - l * .5), (s * .22, .10, -.80 - l), (s * .05, .08, -.80 - l)]], PINE, "knit")
# --- Blotty
def bottle(p): return turned([(0, .13), (.47, .13), (.60, .30), (.60, .62), (.50, .88), (.31, 1.02), (.29, 1.16), (0, 1.17)], round=.03)(p)
@piece("toy_t_l_ink", 2500)
def ink_(m):
    f = bottle; me = cut(f, 900, .055, *BOX, scan=.08); c = tone(me, "33579C", deep=.55, high=.30); m.add(me, "ceramic", "FFFFFF", "", tint=lambda v: mix(c(v) if callable(c) else c, rgb("7FB4C8"), step(.80, .86, v[:, 1] + .03 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 4)) * .8))
    flat = lambda p: np.maximum(np.abs(p[:, 0] + .02 * np.sin(p[:, 1] * 30)) - .40, np.abs(p[:, 1] - .54 + .03 * p[:, 0]) - .265); mark(m, f, flat, .020, PAGE, "paper", 170, .045); g = lambda p: f(p) - .020
    eyes(m, g, .165, .60, .050, 1.35, INK, n=44); mark(m, g, lambda p: np.abs(p[:, 1] - .43 - .022 * np.sin(p[:, 0] * 42)) + np.maximum(0, np.abs(p[:, 0]) - .13) - .020, .014, INK, "clay", 60, .018)
    for s in (-1, 1): mark(m, g, lambda p, s=s: seg(p * [1, 1, 0], (s * .24, .715 - .02 * s, 0), (s * .10, .745 + .01 * s, 0)) - .018, .014, INK, "clay", 24, .018); mark(m, g, lambda p, s=s: np.abs(np.hypot(p[:, 0] - s * .165, p[:, 1] - .575) - .085) - .008 + np.maximum(0, p[:, 1] - .54) * 2, .010, "6D7CA8", "clay", 26, .018)
    put(m, hoop(.315, .062, 16, 6, (0, 1.19, 0)), "brass", BRASS)
    drips = join(*[lockp(a, l) for a, l in ((.75, .34), (1.35, .20), (2.6, .46), (3.6, .26), (4.7, .42), (5.5, .20))], k=.04); soft(m, drips, 420, INK, "ceramic", .045)
    for s in (-1, 1): put(m, along([(.085, 0), (.075, 1)], (s * .25, .20, 0), (s * .25, .06, 0), 7), "felt", WALNUT); soft(m, join(ball((s * .26, .07, .02), (.15, .10, .15)), ball((s * .28, .06, .16), (.145, .085, .15)), k=.04), 150, WINE, "leather", .05)
def lockp(a, l): d = np.array([np.sin(a), 0, np.cos(a)]); return join(pill(d * .34 + (0, 1.13, 0), d * .50 + (0, .92, 0), .055, .07), pill(d * .50 + (0, .92, 0), d * .615 + (0, .92 - l, 0), .06, .075), k=.05)
@piece("toy_t_l_ink_wave", 200)
def ink_wave(m): put(m, rev_wave(), "ceramic", "3F63B4"); put(m, knob((.09, .10, .03), (.10, .085, .10), 8, 5), "ceramic", "5478C6"); put(m, knob((-.10, .07, -.05), .055, 6, 4), "ceramic", "5478C6")
def rev_wave(): return fluted([(.27, -.06), (.28, .03), (.20, .07), (0, .06)], 12, lambda a, y, r: .02 * np.sin(a * 3), 90)
@piece("toy_t_l_ink_quill", 260)
def ink_quill(m): L.feather(m, 1.25, (0, -.32, 0), (0, 0, 0), "3E8C74", n=8); put(m, lathe([(.034, 0), (.040, .06), (.034, .14)], 6, 60) if 0 else placed(lathe([(.036, 0), (.042, .06), (.036, .14)], 6, 60), (.004, -.12, 0)), "brass", BRASS)
@piece("toy_l_drop", 200)
def drop(m): put(m, lathe([(0, -.24), (.17, -.18), (.24, -.02), (.19, .14), (.07, .32), (0, .46)], 10, 100), "ceramic", "3F63B4", high=.35); put(m, knob((-.09, .06, .185), (.045, .07, .03), 6, 4), "ceramic", "A9C6EE")
# --- The Tome
@piece("toy_t_l_tome_spine", 200)
def tome_spine(m):
    a = np.linspace(-np.pi / 2, np.pi / 2, 7); prof = np.c_[np.sin(a) * .30, -.44 - np.cos(a) * .18]; o = np.r_[prof, prof[::-1] * [.8, 1] + [0, .06]]
    q = [((*[prof[k][0], .24, prof[k][1]],), (prof[k + 1][0], .24, prof[k + 1][1]), (prof[k + 1][0], 2.06, prof[k + 1][1]), (prof[k][0], 2.06, prof[k][1]), (prof[k][0] + prof[k + 1][0], 0, -1)) for k in range(6)]; put(m, L.quads(q, 70), "leather", "7A2A40"); put(m, L.brick((.5, 1.78, .06), (0, 1.15, -.43), 0), "leather", "5E2032")
    b = []
    for y in (.55, 1.15, 1.75): b += [((prof[k][0] * 1.06, y - .06, prof[k][1] - .02), (prof[k + 1][0] * 1.06, y - .06, prof[k + 1][1] - .02), (prof[k + 1][0] * 1.06, y + .06, prof[k + 1][1] - .02), (prof[k][0] * 1.06, y + .06, prof[k][1] - .02), (prof[k][0] + prof[k + 1][0], 0, -1)) for k in range(6)]
    put(m, L.quads(b, 70), "brass", BRASS)
for s_ in (-1, 1):
    @piece(f"toy_t_l_tome_cover{s_}", 460)
    def tome_cover(m, s=s_):
        put(m, L.brick((.12, 1.90, 1.34), (s * .16, .85, .62), .045), "leather", WINE); put(m, L.brick((.15, 1.68, 1.18), (s * .035, .85, .58), .03), "paper", PAGE); put(m, merged([L.brick((.156, .022, 1.186), (s * .035, y, .582), 0) for y in (.20, .52, .85, 1.18, 1.50)]), "paper", EDGE)
        put(m, merged([L.brick((.15, .24, .26), (s * .16, y, 1.18), .02) for y in (.02, 1.68)]), "brass", BRASS); lines(m, [([(-s * .046, 1.42 - i * .19, .30), (-s * .046, 1.42 - i * .19, .30 + (.68 if i % 3 else .40))], (-s, 0, 0), .04) for i in range(6)])
        put(m, placed(L.fan(np.c_[outline("star", .36, 5, .5), np.zeros(10)], (0, 0, .07)), (s * .222, .9, .65), (0, s * 90, 0)), "brass", BRASS); put(m, placed(hoop(.46, .025, 18, 4), (s * .222, .9, .65), (0, 0, 90)), "brass", BRASS)
@piece("toy_t_l_tome_foot", 260)
def tome_foot(m): put(m, along([(.10, 0), (.13, 1)], (0, .26, -.05), (0, .0, -.03), 8), "felt", OLD); soft(m, both(join(ball((0, 0, .0), (.17, .13, .17)), ball((0, -.01, .16), (.17, .12, .18)), k=.05), lambda p: -p[:, 1] - .105), 170, WALNUT, "leather", .055)
@piece("toy_t_l_knight", 2700)
def knight(m):
    """Folded from pages: pleated skirt, a stout chest, a newspaper hat pulled down over a cross little face."""
    fold(m, frill(.52, .33, -.06, .46, 9), PAGE, dark=.55); fold(m, frill(.42, .30, .06, .48, 8), WINE, dark=.6); f = join(ball((0, .68, 0), (.42, .33, .34)), ball((0, .56, .05), (.38, .22, .32)), k=.08); soft(m, f, 420, OLD, "paper", .055); mark(m, f, polygon_of([(-.24, .90), (.24, .90), (.20, .62), (0, .47), (-.20, .62)]), .022, PINE, "felt", 90, .04); g = lambda p: f(p) - .022; mark(m, g, polygon_of(outline("star", .10, 5, .5) + [0, .71]), .014, BRASS, "brass", 60, .02); put(m, hoop(.385, .055, 16, 5, (0, .46, .02), sz=.88), "leather", WALNUT)
    for s in (-1, 1): fold(m, [[(s * .28, 1.04, -.22), (s * .72, .82, -.24), (s * .76, .80, .0), (s * .30, 1.05, 0)], [(s * .30, 1.05, 0), (s * .76, .80, 0), (s * .70, .80, .26), (s * .28, 1.02, .24)], [(s * .24, .96, -.18), (s * .64, .68, -.20), (s * .66, .66, .22), (s * .24, .94, .20)]], PAGE); put(m, along([(.10, 0), (.14, .5), (.12, 1)], (s * .48, .84, .04), (s * .60, .58, .32), 8), "paper", OLD); soft(m, join(ball((s * .61, .55, .38), (.155, .14, .15)), pill((s * .54, .60, .46), (s * .50, .62, .52), .06), k=.03), 170, WALNUT, "leather", .05)
    prof = np.array([(.98, .35), (1.10, .425), (1.42, .44), (1.64, .31), (1.76, .0)]); R = lambda y: np.interp(y, prof[:, 0], prof[:, 1])     # a bucket helm of eight folds, one of them down the nose
    def at(x, y, lift=0.0):
        """x: the angle in eighths of a turn; the sides are flat."""
        k = np.floor(x); t = x - k; p = lambda j: np.array([np.sin(j * TAU / 8), 0, np.cos(j * TAU / 8)]); return (p(k) * (1 - t) + p(k + 1) * t) * (R(y) + lift) + np.array([0, y, .02])
    fold(m, [[at(k, a[0]), at(k + 1, a[0]), at(k + 1, b[0]), at(k, b[0])][:4 if b[1] else 3] for k in range(8) for a, b in zip(prof[:-1], prof[1:])], "FBF1DC", dark=.72)
    top, low = (lambda x: 1.285 + .085 * abs(x)), (lambda x: 1.135 + .02 * abs(x)); xs = (-1.25, -1, -.5, 0, .5, 1, 1.25); m.add(L.both_sides(quad_strip([(at(x, low(x), .010), at(x, top(x), .010)) for x in xs])), "clay", NIGHT)
    for s in (-1, 1):
        dab(m, at, s * .46, 1.225, .125, .056, LAMP, "glow", lift=.024, cut=lambda x: top(x) - .022); put(m, tube([at(s * x, top(x) + .012, .030) for x in (0, .5, 1, 1.3)], [.034, .036, .036, .022], 5, 5, crease=100), "brass", BRASS)
        lines(m, [([at(s * x, y0, .012), at(s * x, y1, .012)], (s * .4, 0, .9), .026) for x, y0, y1 in ((.35, 1.02, 1.095), (.62, 1.02, 1.095), (.89, 1.02, 1.095))], NIGHT); lines(m, [([at(s * a, y, .012), at(s * b, y, .012)], (s, .1, .3), .026) for a, b, y in ((1.25, 1.9, 1.50), (1.2, 1.7, 1.56), (1.5, 1.95, 1.20), (1.4, 1.95, 1.12))])
        put(m, disc(at(s * 1.42, 1.36, .02), (s, 0, .35), .058, .03, 9), "brass", BRASS)
    put(m, tube([at(0, y, .02) for y in (1.0, 1.10, 1.28)], [.030], 5, 4, crease=100), "brass", BRASS); put(m, tube([at(k, .985, .014) for k in range(8)] + [at(0, .985, .014)], [.034], 4, 9, crease=100), "brass", BRASS)
    a = np.radians(np.linspace(-58, 112, 9)); rim = np.c_[np.sin(-a) * .40, 1.36 + np.cos(a) * .40]; c = np.array([0, 1.36]); out = [c + (p - c) * (1.62 if k % 2 else 1.95) for k, p in enumerate(rim)]                      # his crest: red paper, cut with scissors
    for w in (-1, 1): fold(m, [[(w * .055, *rim[k][::-1]), (w * .055, *rim[k + 1][::-1]), (w * .012, *out[k + 1][::-1]), (w * .012, *out[k][::-1])] for k in range(8)], CREST, dark=.62)
@piece("toy_t_l_lance", 420)
def lance(m):
    g = lambda q: placed(q, turn=(90, 0, 0)); put(m, g(lathe([(0, -.42), (.075, -.40), (.085, .10), (.065, 1.02), (0, 1.03)], 8, 60)), "wood", WALNUT); put(m, g(lathe([(.21, .08), (.20, .14), (.10, .24)], 10, 60)), "brass", BRASS); put(m, g(lathe([(.09, .98), (.13, 1.02), (.13, 1.16), (.115, 1.24)], 8, 60)), "brass", BRASS)
    put(m, placed(slab([(.10, 0), (.165, .22), (.07, .50), (0, .74), (-.07, .50), (-.165, .22), (-.10, 0)], .035, .02), (0, 0, 1.18), (90, 0, 0)), "tin", "C6CBD8"); put(m, placed(slab([(.012, .10), (.012, .60), (-.012, .60), (-.012, .10)], .040, 0), (0, 0, 1.20), (90, 0, 0)), "clay", NIGHT); put(m, knob((0, 0, 1.90), (.05, .045, .08), 6, 4), "ceramic", INK)
# --- The Ribbon: a cobra of satin
SATIN, SHINE = "6B4FA6", "8468C4"
def band(y0, y1, w0, w1, bow=.05, n=5):
    """A strip of satin, thick at its hem, hollow like a hood."""
    x = np.linspace(-1, 1, n); f = lambda y, w, z: np.c_[x * w, np.full(n, y), -bow * (1 - x ** 2) + z]; return [(f(y0, w0, z)[k], f(y0, w0, z)[k + 1], f(y1, w1, z)[k + 1], f(y1, w1, z)[k], (0, 0, s)) for s, z in ((1, .035), (-1, -.035)) for k in range(n - 1)] + [((s * w0, y0, -.035), (s * w0, y0, .035), (s * w1, y1, .035), (s * w1, y1, -.035), (s, 0, 0)) for s in (-1, 1)]
def satin(m, qs, c=SATIN): put(m, L.quads(qs, 100), "felt", c, high=.30)
def hems(m, y0, y1, w0, w1): put(m, merged([along([(.038, 0), (.038, 1)], (s * w0 * .98, y0, 0), (s * w1 * .98, y1, 0), 5) for s in (-1, 1)]), "felt", BRASS)
@piece("toy_t_l_satin1", 130)
def satin1(m): satin(m, band(-.02, .29, .31, .31)); hems(m, -.02, .29, .31, .31); m.add(placed(L.fan(np.array([(0, .085, 0), (-.085, 0, 0), (0, -.085, 0), (.085, 0, 0)])[::1], (0, 0, .012), (0, 0, 1)), (0, .135, .010)), "felt", "F0C24A")
@piece("toy_t_l_satin0", 420)
def satin0(m):
    satin(m, band(.10, .29, .31, .31)); hems(m, .10, .29, .31, .31)
    for s in (-1, 1): g = lambda q: placed(q, (s * .20, .02, 0), (0, 0, s * 11)); put(m, g(L.quads(band(-.16, .20, .13, .13, .0, 3), 60)), "felt", SATIN); put(m, g(along([(.036, 0), (.036, 1)], (s * .13, -.16, 0), (s * .13, .20, 0), 5)), "felt", BRASS); soft(m, join(ball((s * .25, -.13, .04), (.13, .075, .13)), ball((s * .26, -.135, .15), (.12, .065, .12)), k=.03), 90, BRASS, "leather", .055)
@piece("toy_t_l_satin_head", 1500)
def satin_head(m):
    """A cobra's hood out of ribbon, a brass clip for a collar, a forked tongue, a tassel standing on end."""
    hood = move(cut_out([(-.20, -.12), (-.47, .10), (-.52, .30), (-.36, .50), (0, .56), (.36, .50), (.52, .30), (.47, .10), (.20, -.12)], .05, .05), (0, 0, -.06)); f = join(ball((0, .22, .06), (.30, .25, .20)), ball((0, .13, .20), (.21, .135, .17)), k=.07); soft(m, hood, 260, "7E60BE", "felt", .055); soft(m, f, 460, "E3D3EE", "felt", .05)
    put(m, tube([(-.21, -.13, 0), (-.485, .10, 0), (-.54, .31, 0), (-.375, .52, 0), (0, .585, 0), (.375, .52, 0), (.54, .31, 0), (.485, .10, 0), (.21, -.13, 0)], [.036], 5, 15, crease=100), "felt", BRASS)
    eyes(m, f, .150, .245, .046, 1.35, n=44, top=.285); [mark(m, f, lambda p, q=np.array(q): line(p * [1, 1, 0], q) - .024, .018, NIGHT, "clay", 34, .018) for q in ([(-.245, .315, 0), (-.06, .285, 0)], [(.07, .355, 0), (.15, .425, 0), (.245, .385, 0)])]; mark(m, f, lambda p: np.abs(p[:, 1] - .075 - .35 * p[:, 0] ** 2 * 4) + np.maximum(0, np.abs(p[:, 0]) - .13) - .013, .012, NIGHT, "clay", 60, .016)
    fold(m, [[(-.035, .07, .345), (.035, .07, .345), (.035, .02, .50), (-.035, .02, .50)], [(-.035, .02, .50), (0, .02, .50), (-.06, .06, .62)], [(0, .02, .50), (.035, .02, .50), (.06, .06, .62)]], "D0455A", "felt"); put(m, L.brick((.50, .13, .17), (0, -.10, 0), .035), "brass", BRASS)
    put(m, knob((0, .62, 0), (.085, .075, .085), 8, 5), "knit", BRASS); put(m, merged([tube([(np.sin(a) * .04, .66, np.cos(a) * .04), (np.sin(a) * .13, .80, np.cos(a) * .13), (np.sin(a) * .27, .74, np.cos(a) * .24)], [.040, .034, .012], 4, 4, crease=100) for a in np.arange(7) * TAU / 7]), "knit", "F0C24A")
@piece("toy_t_l_bow", 520)
def bow(m):
    put(m, knob((0, 0, .10), (.16, .15, .12), 9, 5), "felt", SHINE)
    for s in (-1, 1): put(m, tube([(s * .05, 0, .06), (s * .34, .30, .06), (s * .66, .22, .06), (s * .62, -.06, .06), (s * .30, -.10, .06), (s * .05, 0, .06)], [.09, .11, .11, .09], 6, 11, crease=100), "felt", SATIN); put(m, placed(slab([(.10, 0), (.13, -.44), (0, -.34), (-.13, -.44), (-.10, 0)], .03, .01), (s * .12, -.06, .08), (0, 0, s * 24)), "felt", SATIN)
# --- What stands about
@piece("toy_l_crate0", 420)
def crate0(m):
    y = 0
    for i, c in enumerate((WINE, PINE, NAVY)): L.book(m, (.70, .25, .86), (0, y, 0), 5 * (i - 1), c, bands=0); y += .25
    for q in ((.84, .79, .06), (.06, .79, .98)): put(m, L.brick(q, (0, .385, 0), 0), "knit", OLD)
    for s in (-1, 1): put(m, tube([(0, .79, 0), (s * .16, .92, .02), (s * .27, .84, 0), (s * .14, .79, 0), (0, .79, 0)], [.03], 4, 7, crease=100), "knit", OLD)
@piece("toy_l_crate1", 300)
def crate1(m): L.pot(m, .46, (0, 0, 0), PINE, 12)
@piece("toy_l_crate2", 260)
def crate2(m):
    put(m, L.brick((.86, .62, .70), (0, .31, 0), .05), "wood", WALNUT); put(m, L.brick((.94, .13, .78), (0, .63, 0), .04), "wood", "9A6240"); put(m, L.brick((.50, .26, .03), (0, .32, .35), 0), "brass", BRASS); put(m, L.brick((.42, .19, .03), (0, .32, .36), 0), "paper", PAGE); put(m, L.brick((.54, .02, .09), (0, .70, 0), 0), "wood", NIGHT); put(m, L.brick((.38, .28, .02), (.04, .80, 0), 0, (0, 0, 11)), "paper", PAGE); put(m, knob((.06, .80, .015), (.05, .05, .015), 7, 3), "clay", WINE)
@piece("toy_l_spike", 60)
def spike(m):
    T = (0, 1.75, 0)
    for s in (-1, 1): fold(m, [[(0, 0, .24 * z), (.40 * s, 0, 0), T] for z in (-1, 1)], (PAGE, OLD)[s > 0], dark=.6)
    fold(m, [[(-.09, 0, .22 * z), (0, 0, .27 * z), (0, 1.79, .01 * z)] for z in (-1, 1)] + [[(.09, 0, .22 * z), (0, 0, .27 * z), (0, 1.79, .01 * z)] for z in (-1, 1)], WINE)
@piece("toy_l_pop_star", 50)
def pop_star(m): m.add(merged([placed(L.fan(np.c_[outline("star", .42, 5, .48), np.zeros(10)], (0, 0, .10)), turn=(0, a, 0)) for a in (0, 180)]), "glow", LAMP)
