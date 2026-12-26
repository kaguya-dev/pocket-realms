"""Haunted Hollow's four masters, all of them marionettes on the same strings. Count Cobweb: a vampire who counts webs, a spider for a brooch.
Lady Mothilda: a moth in a ball gown, her wings are lampshades. Baron von Straw: a scarecrow, the crow owns the hat. Doctor Patchwork: sewn
from other toys, humming coils of cotton reels. Every part lies round its bone, as in haunted_count_look.gd and boss_*_look.gd."""
from foes_haunted_kit import *
from shapes import _len
COUNTS = ((-.9, -1.4, -1.0), (.9, 1.6, 1.0))

# --- Count Cobweb -------------------------------------------------------------------------------------------------------------------------
SUIT, CAPE, LINING, PALE, HAIR = "4C3B8E", "6236B4", "B92F48", "CDBBE8", "34234F"
def torso(r=1.0): return join(turned([(0, -.62), (.25, -.62), (.33, -.45), (.34, -.25), (.41, .02), (.44, .16), (.34, .29), (.16, .36), (0, .36)], round=.03), k=0) if r == 1 else grow(torso(), (r - 1) * .4)
@piece("toy_count_body", 1500)
def count_body(m):
    f = torso(); soft(m, f, 560, SUIT, "felt", .055, box=COUNTS, wear=.2)
    v = lambda p: np.maximum(np.abs(p[:, 0]) - (.075 + .30 * step(-.55, .25, p[:, 1])), np.maximum(p[:, 1] - .27, -.50 - p[:, 1] + np.abs(p[:, 0]) * .8)); layer(m, f, v, .018, 190, LINING)
    s = lambda p: np.maximum(np.abs(p[:, 0]) - (.02 + .24 * step(-.22, .27, p[:, 1])), -.20 - p[:, 1]); layer(m, f, s, .034, 150, "E9DCCB", h=.035, z=.2)
    for x in (-1, 1): L = [lay(f, (x * a, y, 1.2)) for a, y in ((.10, -.42), (.24, -.12), (.33, .12), (.20, .30))]; put(m, K.both_sides(K.ribbon(np.array([q + n * .035 for q, n in L]), np.array([n for q, n in L]), [.05, .15, .19, .08])), "felt", "38296E")
    for k, y in enumerate((-.02, -.27, -.39)): q, n = lay(f, (0, y, 1.2)); put(m, disc(q + n * .035, n, .042, .018, 9), "brass", GOLD)
    q, n = lay(f, (.27, .00, 1.2)); R = lambda e: facing(e, q + n * .055, n); put(m, R(merged([K.ribbon([(-.05, .15, 0), (-.03, .02, .01)], (0, 0, 1), .07), K.ribbon([(.05, .15, 0), (.03, .02, .01)], (0, 0, 1), .07)])), "felt", LINING); put(m, R(placed(disc((0, -.04, .01), (0, 0, 1), .092, .02, 12))), "brass", GOLD); put(m, R(K.ribbon([(-.03, -.01, .038), (.005, .02, .038), (.005, -.10, .038)], (0, 0, 1), .024)), "wood", "6A3A1C")      # a medal for counting to one
def cape_at(u, v, inner=0.0):
    t = u - .5; a = np.pi + t * (4.3 - .5 * v); w = .44 + .60 * v ** .8 - inner + np.sin(t * 30) * .055 * v; hem = np.abs(np.sin(t * np.pi * 5)) ; return np.c_[-np.sin(a) * w, -v * 1.18 + (hem ** .7) * .17 * step(.62, 1, v) - .02, np.cos(a) * w * .92]
def collar_at(u, v, inner=0.0): t = u - .5; a = np.pi + t * 4.3; up = 1 - v; w = .42 - inner + up * (.30 + .04 * np.cos(t * TAU)); return np.c_[-np.sin(a) * w, up * (.32 + .58 * np.abs(2 * t) ** 1.7) - .03, np.cos(a) * w]
@piece("toy_count_cape", 2050)
def count_cape(m):
    out, _ = sheet(lambda u, v: cape_at(u, v), 40, 7); put(m, out, "felt", CAPE, low=(-.5, -1.2), wear=.22); inn, _ = sheet(lambda u, v: cape_at(1 - u, v, .045), 30, 4); put(m, inn, "felt", LINING, low=(-.3, -1.2)); e = np.linspace(0, 1, 81)
    P = cape_at(e, np.ones(81), .02); put(m, tube(P[::2], [.030], 4, crease=120), "felt", "A88AE6"); c1, _ = sheet(lambda u, v: collar_at(u, v), 22, 3); put(m, c1, "felt", CAPE, wear=.2); c2, _ = sheet(lambda u, v: collar_at(1 - u, v, .045), 22, 3); put(m, c2, "felt", LINING); e = np.linspace(0, 1, 27); put(m, tube(collar_at(e, 0 * e, .02), [.028], 4, crease=120), "felt", "A88AE6")
    def at(u, v): h = 2e-3; p = cape_at(u, v); n = np.cross(cape_at(u, v + h) - p, cape_at(u + h, v) - p); n /= _len(n)[:, None]; return p, np.where(((n * p * (1, 0, 1)).sum(1) < 0)[:, None], -n, n)
    m.add(web(at, np.linspace(.28, .72, 7), (.30, .52, .76), .022, .016, .16), "felt", "CDBDF2")
    for x in (-1, 1): put(m, disc((x * .37, -.02, .27), (x * .5, .1, 1), .085, .03, 10), "brass", GOLD)
    put(m, tube([(-.37, -.05, .30), (0, -.13, .47), (.37, -.05, .30)], [.020], 4, 7), "brass", GOLD)
FACE = join(ball((0, .46, 0), (.445, .44, .42)), ball((0, .17, .07), (.27, .20, .27)), k=.12)
@piece("toy_count_head", 2600)
def count_head(m):
    nose = pill((0, .40, .40), (0, .285, .60), .062, .050); ears = twin(join(pill((.40, .42, -.02), (.62, .60, -.05), .105, .045), pill((.62, .60, -.05), (.70, .70, -.06), .045, .018), k=.02)); f = join(FACE, nose, ears, k=.05); soft(m, f, 900, PALE, "clay", .052, low=(.2, -.05), wear=.16)
    line_ = lambda p: np.where(p[:, 2] > -.05, .60 + .24 * step(.0, .27, np.abs(p[:, 0])) - .32 * step(.30, .43, np.abs(p[:, 0])), .60 - .42 * step(-.05, -.25, p[:, 2])); hair = both(grow(FACE, .055), lambda p: line_(p) - p[:, 1], k=.02); hair = carve(join(hair, ball((0, .80, -.12), (.34, .17, .30)), k=.06), grow(ears, .012), k=.01); soft(m, hair, 520, HAIR, "hair", .055, high=.14)
    for s in (-1, 1): mark(m, f, lambda p, s=s: seg(p * [1, 1, 0], (s * .52, .50, 0), (s * .64, .61, 0)) - .030, .008, "9C7CC4", "clay", 26, .024)
    S = lambda p: np.hypot((np.abs(p[:, 0]) - .185) / 1.2, p[:, 1] - .455) - .100; mark(m, FACE, S, .008, "8B68B4", "clay", 90, .026)                 # tired, from counting
    for s in (-1, 1):
        q, n = onto(FACE, [(s * x, y + .045 * (s > 0), 1.2) for x, y in ((.075, .555), (.18, .625), (.33, .69))], (0, 0, -1)); put(m, tube(q + n * .018, [.036, .044, .012], 6, 5, crease=120), "hair", HAIR)
        q, n = onto(FACE, [(s * .185, y, 1.2) for y in (.185, .10, .01)], (0, 0, -1)); put(m, K.ribbon(q + n * .008, n, .022), "clay", "6A4C8C")               # a puppet's jaw
    M = np.array([(-.17, .215, 0), (-.08, .175, 0), (.04, .170, 0), (.14, .20, 0), (.20, .25, 0)]); mark(m, FACE, lambda p: line(p * [1, 1, 0], M) - .020, .010, "3C1B33", "clay", 90, .020)
    for x, l in ((-.095, .085), (.085, .125)): q, n = lay(FACE, (x, .175, 1.2)); put(m, along([(0, 0), (.032, .02), (.026, .5), (0, 1)], q + n * .012 + (0, .012, 0), q + n * .022 - (0, l, 0), 6), "clay", "F6EFE0")
@piece("toy_count_eyes", 260)
def count_eyes(m):
    top = lambda s: (lambda p: np.maximum(np.hypot((p[:, 0] - s * .185) / .070, (p[:, 1] - .45) / .078) * .072 - .072, p[:, 1] - .488 - .30 * (s * p[:, 0] - .185)))
    for s in (-1, 1): mark(m, FACE, top(s), .020, "F2C230", "glow", 60, .024); mark(m, FACE, oval(s * .180, .440, .020, .036), .029, NIGHT, "clay", 24, .014)
@piece("toy_count_bow", 260)
def count_bow(m):
    for s in (-1, 1): put(m, K.placed(fluted([(0, 0), (.05, .01), (.13, .19), (.125, .225), (0, .205)], 9, lambda a, y, r: .015 * np.cos(a * 4), 70), (0, 0, .085), (0, 0, -s * 90), (1, 1, .55)), "felt", "D23C55")
    put(m, knob((0, 0, .105), (.062, .07, .055), 8, 5), "felt", "A82840")
@piece("toy_count_knot", 900)
def count_knot(m):
    for k, (y, a, b) in enumerate(((0, 14, 11), (-.14, -17, -14), (-.30, 11, -20), (-.20, -6, 25))): put(m, hoop(.62, .036, 22, 5, (0, y, .04), (a, 0, b), wob=lambda A, B, k=k: .25 * np.sin(A * 5 + k)), "knit", "E4D9C2")
@piece("toy_count_arm", 420)
def count_arm(m): sleeve(m, SUIT, 1.0)
@piece("toy_count_hand", 760)
def count_hand(m): glove(m, "E8E0F0", 1.0, "EADCC6", SUIT)
@piece("toy_count_thigh", 160)
def count_thigh(m): thigh(m, "3C2F70")
@piece("toy_count_shoe", 520)
def count_shoe(m): shoe(m, "2E2140", 1.0, leg="3C2F70", point=.05)
@piece("toy_count_bar", 850)
def count_bar(m):                                                      # two ice-lolly sticks, tied with thread; a spider keeps him company
    put(m, placed(K.popsicle(3.4, .36, .09, 6), turn=(-90, 0, 0)), "wood", "C99459", wear=.3); put(m, placed(K.popsicle(2.7, .36, .09, 6), (0, .17, 0), (-90, 90, 0)), "wood", "D8A66C", wear=.3)
    for t in (45, -45): put(m, placed(hoop(.27, .035, 10, 4, (0, .08, 0), (90, 0, 0), tall=1.0), turn=(0, t, 0)), "knit", "D23C55")
    for x, y, z in ((1.5, 0, 0), (-1.5, 0, 0), (0, .17, 1.1), (0, .17, -1.1)): put(m, placed(hoop(.10, .035, 10, 5), (x, y - .13, z), (90, 0, 0)), "brass", GOLD); put(m, knob((x, y + .11, z), (.075, .05, .075), 8, 4), "brass", GOLD)
@piece("toy_bat", 350)
def bat(m):                                                            # folded from pink paper; flies to +z
    put(m, knob((0, 0, 0), (.25, .235, .25), 10, 6), "felt", "E2528F")
    for s in (-1, 1):
        put(m, along([(.085, 0), (.06, .5), (0, 1)], (s * .12, .17, .02), (s * .19, .42, .0), 5), "felt", "E2528F"); put(m, knob((s * .095, .06, .225), (.040, .052, .025), 7, 4), "clay", "FFF0B0"); put(m, along([(.028, 0), (0, 1)], (s * .06, -.07, .235), (s * .06, -.16, .25), 4), "clay", "FFF0E0")
        P = np.array([(.16, .10, .14), (.50, .24, .20), (.94, .06, .04), (.80, .08, -.22), (.62, .13, -.10), (.44, .10, -.30), (.32, .10, -.10), (.16, .04, -.16)]) * [s, 1, 1]; t = np.array([(0, 1, 6), (0, 6, 7), (1, 4, 6), (4, 5, 6), (1, 2, 4), (2, 3, 4)]); me = soften(P, t if s < 0 else t[:, ::-1], 20); me = me if me[1][:, 1].mean() > 0 else soften(P, t[:, ::-1] if s < 0 else t, 20); put(m, K.both_sides(me), "paper", "F07FAE", deep=.7)

# --- Lady Mothilda ------------------------------------------------------------------------------------------------------------------------------
FLUFF, WING, EDGE, GOWN, MFACE = "EBDCC0", "DC9A52", "7E4570", "2F8A7C", "C4AEDC"
@piece("toy_moth_body", 2750)
def moth_body(m):
    w = lambda n, d: lambda a, y, r: d * np.sin(a * n) * step(.35, .85, r); put(m, along([(.22, 0), (.27, .3), (.32, .75), (.24, 1)], (0, -.26, 0), (0, .26, 0), 14), "felt", GOWN, wear=.2)
    for r, y0, y1, n, d, c in ((.90, -.20, -.98, 9, .055, GOWN), (.73, -.17, -.70, 8, .050, "49A894"), (.52, -.14, -.44, 7, .040, "6FC2AA")):
        P = [(r * .93, y1 + .045), (r, y1 - .005), (r * 1.01, y1 + .03), (r * .92, y1 + .10), (r * .58, (y0 + y1) / 2 + .02), (.30 + (r - .52) * .2, y0 - .02), (.25, y0 + .03)]; put(m, fluted(P, n * 4, w(n, d), 100), "felt", c, low=(y0, y1), wear=.18)
        a = np.linspace(0, TAU, n * 4 + 1); R = r * 1.015 + d * np.sin(a * n); put(m, tube(np.c_[np.sin(a) * R, np.full(len(a), y1 + .015), np.cos(a) * R], [.022], 4, crease=120), "felt", "E3AE45")
    put(m, placed(lathe([(.27, -.05), (.295, -.03), (.295, .03), (.27, .05)], 14, 60), (0, -.17, 0)), "felt", "E3AE45"); put(m, facing(placed(slab(outline("heart", .075, steps=8), .02, .008)), (0, -.17, .31), (0, 0, 1)), "brass", GOLD)
    f = join(*[ball((np.sin(a) * .29, .20 + .035 * (k % 2), np.cos(a) * .28), (.155, .135, .155)) for k, a in enumerate(np.arange(9) * TAU / 9)], k=.03); soft(m, f, 560, FLUFF, "plush", .055, wear=.25)
def wing_shape(side, at, rx, ry, tilt):
    """A lampshade's silk on a wire: scalloped, with an eye on it."""
    a = np.arange(28) * TAU / 28; f = 1 + .06 * np.cos(a * 7) + .16 * np.maximum(0, np.cos(a - .55)) ** 3; o = np.c_[np.cos(a) * rx * f, np.sin(a) * ry * f]; T = (0, np.degrees(.22) * side, np.degrees(tilt) * side); at = np.array(at) * [side, 1, 1]; flip = np.array([side, 1.0])
    def layer(s, z, dx=0.0, r=None, sign=1):
        q = (o * s if r is None else np.c_[np.cos(a) * r[0], np.sin(a) * r[1]]) * flip + [dx * side, 0]; q = q if side > 0 else q[::-1]; me = K.fan(np.c_[q, np.full(28, z)], (dx * side, 0, z + .015), (0, 0, 1)); return placed(me if sign > 0 else (me[0] * [1, 1, -1], me[1] * [1, 1, -1], me[2][:, ::-1]) if sign < 0 else me, at, T)
    return layer, placed(tube(np.r_[np.c_[o * flip, 0 * a], np.c_[o[:1] * flip, [0]]], [.032], 4, crease=120), at, T), at, T
@piece("toy_moth_cape", 2300)
def moth_cape(m):
    for s in (-1, 1):
        for at, rx, ry, t in (((1.02, .46, -.42), .86, .62, .5), ((.80, -.46, -.40), .60, .50, -.55)):
            L, rim, c, T = wing_shape(s, at, rx, ry, t); put(m, rim, "felt", EDGE)
            for sign in (1, -1):
                put(m, L(1.0, .012, sign=sign), "felt", WING, up=(0, 1, .3), extra=lambda v, c=c, rx=rx: .8 * step(rx * .45, rx * .95, _len(v - c)))
                put(m, L(1, .034, .16 * rx, (.36 * ry, .36 * ry), sign), "felt", FLUFF); put(m, L(1, .050, .16 * rx, (.25 * ry, .25 * ry), sign), "felt", "2F8A7C"); put(m, L(1, .066, .16 * rx, (.13 * ry, .15 * ry), sign), "felt", NIGHT)
                put(m, L(1, .080, .21 * rx, (.045 * ry, .05 * ry), sign), "felt", "FFF3DC")
                root = -.62 * rx; z = .030 * sign; V = [K.ribbon(np.array([(root * s, -.10 * ry, z), ((root + (x - root) * .5) * s, y * .45, z), (x * s, y, z)]), (0, 0, sign), .030) for x, y in ((.02 * rx, .70 * ry), (-.30 * rx, .66 * ry), (.05 * rx, -.72 * ry), (-.32 * rx, -.62 * ry))]; put(m, placed(merged(V), c, T), "felt", EDGE)
    f = twin(pill((.12, .10, -.34), (.50, .16, -.40), .07, .05)); soft(m, f, 90, EDGE, "felt", .045)
MH = join(ball((0, .42, 0), (.455, .43, .42)), ball((0, .27, .08), (.38, .27, .34)), k=.08)
@piece("toy_moth_head", 2400)
def moth_head(m):
    soft(m, MH, 520, MFACE, "felt", .06, low=(.3, .0)); hood = both(grow(MH, .075), lambda p: .72 - .70 * step(.18, -.12, p[:, 2]) - .28 * step(.26, .42, np.abs(p[:, 0])) - p[:, 1], k=.02); hood = join(hood, *[ball((x, y, z), r) for x, y, z, r in ((0, .80, .20, .13), (-.18, .79, .16, .12), (.18, .79, .16, .12), (-.34, .66, .13, .11), (.34, .66, .13, .11))], k=.035); soft(m, hood, 620, FLUFF, "plush", .055, wear=.25)
    for s in (-1, 1):
        C = curve([(s * .15, .84, .10), (s * .26, 1.20, .14), (s * .52, 1.44, .18), (s * .84, 1.38, .22)], 9); put(m, tube(C, [.036, .026, .020], 5, crease=120), "felt", EDGE); L = []
        for k in range(1, 9): l = .20 - abs(k - 5) * .022; d = C[k] - C[k - 1]; d /= np.linalg.norm(d); o = np.array([-d[1], d[0], 0]); L += [K.both_sides(K.ribbon([C[k], C[k] + (o * q + d * .5) * l * .6, C[k] + (o * q + d * .9) * l], (0, 0, 1), [.055, .050, .012])) for q in (1, -1)]
        put(m, merged(L), "felt", WING); mark(m, MH, oval(s * .305, .265, .072, .045), .010, "D9789A", "clay", 34, .024); q, n = onto(MH, [(s * x, y, 1.2) for x, y in ((.12, .60), (.20, .645), (.30, .64))], (0, 0, -1)); put(m, tube(q + n * .006, [.010, .018, .008], 4, 5), "felt", EDGE)
    mark(m, MH, lambda p: np.min([oval(-.028, .212, .034, .026)(p), oval(.028, .212, .034, .026)(p), oval(0, .190, .042, .024)(p)], 0), .016, "B93A62", "clay", 60, .018); mark(m, MH, oval(.155, .215, .016, .016), .012, NIGHT, "clay", 16, .012)
@piece("toy_moth_eyes", 460)
def moth_eyes(m):
    for s in (-1, 1):
        mark(m, MH, oval(s * .205, .440, .082, .112), .022, "D8633A", "clay", 70, .026); mark(m, MH, oval(s * .198, .432, .050, .076), .030, NIGHT, "clay", 46, .020); mark(m, MH, oval(s * .205 + .022, .476, .020, .024), .038, "FFF6E6", "clay", 24, .012)
        for k in range(3): x, y = s * (.262 + .022 * k), .515 - .030 * k; q, n = lay(MH, (x, y, 1.2)); put(m, along([(.012, 0), (0, 1)], q + n * .01, q + n * .045 + (s * .055, .055 - .02 * k, 0), 4), "clay", NIGHT)
@piece("toy_moth_tiara", 500)
def moth_tiara(m):
    a = np.linspace(-1.15, 1.15, 12); put(m, tube(np.c_[np.sin(a) * .43, 0 * a + .02, np.cos(a) * .43], [.028], 5, crease=120), "brass", GOLD)
    for i in range(5): b = (i - 2) * .42; h = .32 - abs(i - 2) * .065; o = np.array([np.sin(b) * .42, 0, np.cos(b) * .42]); put(m, along([(.062, 0), (.050, .3), (.018, 1)], o + (0, .02, 0), o * 1.06 + (0, h, 0), 5), "brass", GOLD); put(m, knob(o * 1.07 + (0, h + .03, 0), .052 if i != 2 else .070, 7, 5), "clay", "D9547F")
@piece("toy_moth_arm", 420)
def moth_arm(m): put(m, knob((0, -.01, 0), .115, 8, 5), "wood", OAK); soft(m, join(ball((0, .09, 0), (.155, .12, .155)), ball((0, .20, 0), (.12, .08, .12)), k=.04), 190, FLUFF, "plush", .05)
@piece("toy_moth_hand", 760)
def moth_hand(m): glove(m, "EFE6DA", .88, "E3AE45", GOWN, button=None)
@piece("toy_moth_thigh", 160)
def moth_thigh(m): thigh(m, GOWN, .85)
@piece("toy_moth_shoe", 520)
def moth_shoe(m): shoe(m, EDGE, .88, leg="E3D2B8", trim=GOLD, point=.06)

# --- Baron von Straw --------------------------------------------------------------------------------------------------------------------------------
SACK, STRAW, SCOAT, SPATCH, FELT = "CDA566", "E3B443", "517E3E", "C9552F", "6A3E30"
def tuft(at, out, r, h, n, seed=0, c=STRAW, w=.030):
    """Straw that sticks out in a ring: flat blades, uneven."""
    g = np.random.default_rng(seed); L = []
    for k in range(n):
        a = TAU * k / n + g.uniform(-.12, .12); d = np.array([np.sin(a), 0, np.cos(a)]); l = h * g.uniform(.7, 1.15); s = np.array([d[2], 0, -d[0]]); b = np.array(at, float) + d * r; t = b + d * out * l + np.array([0, np.sign(h) * abs(l), 0]) * (1 - abs(out) * .4) + s * g.uniform(-.05, .05); L.append(K.both_sides(K.ribbon([b, (b + t) / 2 + d * .02, t], d + [0, .2, 0], [w * 2, w * 1.9, w * .5])))
    return merged(L)
@piece("toy_straw_body", 1500)
def straw_body(m):
    f = grow(torso(), .015); soft(m, f, 520, SCOAT, "knit", .058, box=COUNTS, wear=.35); put(m, placed(lathe([(.36, -.05), (.395, -.035), (.395, .035), (.36, .05)], 16, 60), (0, -.34, 0)), "knit", "C99A5C"); q, n = lay(f, (.03, -.34, 1.2)); put(m, facing(merged([K.ribbon([(0, 0, .06), (-.05, -.20, .05)], (0, 0, 1), .045), K.ribbon([(0, 0, .06), (.07, -.17, .05)], (0, 0, 1), .045)]), q, n), "knit", "C99A5C"); put(m, knob(q + n * .05, (.06, .05, .04), 7, 4), "knit", "C99A5C")
    for x, y, s, r, c in ((-.18, -.08, .24, 12, SPATCH), (.20, .06, .19, -14, "5B94B8"), (.10, -.50, .15, 8, "D9A23C")):
        q, n = lay(f, (x, y, 1.2)); put(m, facing(pad(s, s, .035, .012), q + n * .012, n, r), "felt", c); h = s * .42; put(m, facing(merged([K.ribbon([(a * h, b * h, .022), (a * h * 1.35, b * h * 1.35, .022)], (0, 0, 1), .018) for a, b in ((-1, -.5), (-1, .5), (1, -.5), (1, .5), (-.4, 1), (.4, 1), (-.4, -1), (.4, -1))]), q + n * .012, n, r), "wood", THREAD)
    put(m, tuft((0, -.52, 0), .40, .28, -.26, 15, 1), "paper", STRAW); put(m, tuft((0, .27, 0), .75, .22, .22, 13, 2), "paper", STRAW)
@piece("toy_straw_cape", 2100)
def straw_cape(m):                                                     # a ragged checked cloak
    def at(u, v, inner=0.0): t = u - .5; a = np.pi + t * 4.4; w = .45 + .45 * v ** .7 - inner; rag = np.abs((t * 14) % 1 - .5) * .36 * step(.7, 1, v); return np.c_[-np.sin(a) * w, .05 - v * .82 + rag, np.cos(a) * w]
    n, r = 28, 5; out, _ = sheet(lambda u, v: at(u, v), n, r); mid = out[0][out[2]].mean(1); a = ((np.arctan2(-mid[:, 0], mid[:, 2]) - np.pi) + np.pi) % TAU - np.pi; k = np.floor((a / 4.4 + .5) * 14).astype(int) + np.floor((.05 - mid[:, 1]) / .82 * 4).astype(int)
    me, col = K.dyed(out, lambda q: np.where((k % 2 == 0)[:, None], rgb(SPATCH), rgb("DBA060"))); lo = me[0][:, 1]; m.add(me, "knit", "FFFFFF", tint=lambda v: col * (.62 + .38 * step(-.8, -.05, lo))[:, None]); inn, _ = sheet(lambda u, v: at(1 - u, v, .04), n, 2); put(m, inn, "knit", "7C3A28"); e = np.linspace(0, 1, 15); put(m, tube(at(e, 0 * e, .02), [.05], 5, crease=120), "knit", "C99A5C")
SACKF = join(ball((0, .40, 0), (.49, .465, .455)), ball((0, .16, .05), (.36, .20, .33)), k=.10)
@piece("toy_straw_head", 1900)
def straw_head(m):
    f = bumpy(SACKF, lambda p: .012 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9) * step(.35, .05, p[:, 1])); soft(m, f, 640, SACK, "knit", .058, low=(.25, -.05), wear=.4); put(m, hoop(.265, .050, 14, 5, (0, .02, 0), wob=lambda A, B: .15 * np.sin(A * 7)), "knit", FELT); put(m, fluted([(.24, -.02), (.33, -.10), (.34, -.08), (.25, .03)], 18, lambda a, y, r: .02 * np.sin(a * 9) * (r > .3), 90), "knit", SACK)
    X = np.linspace(-.29, .29, 9); Y = .175 + X ** 2 * 1.35 + .02 * X; M = np.c_[X, Y, 0 * X]; mark(m, SACKF, lambda p: line(p * [1, 1, 0], M) - .013, .012, "4A2A20", "clay", 110, .018); mark(m, SACKF, lambda p: np.min([seg(p * [1, 1, 0], (x, y - .055, 0), (x + .01, y + .055, 0)) for x, y in zip(X[::1], Y[::1])], 0) - .010, .014, "4A2A20", "clay", 190, .016)
    c = curve([(0, .36, .42), (.01, .37, .62), (.05, .33, .82), (.05, .35, .90)], 8); put(m, tube(c, [.088, .080, .045, .012], 8, crease=120), "clay", "E06F24", wear=.3); put(m, tuft((0, .44, -.02), .55, .47, -.22, 1, 3), "paper", STRAW); L = []
    g = np.random.default_rng(5)
    for k in range(13): a = 1.05 + k * (TAU - 2.1) / 12; d = np.array([np.sin(a), 0, np.cos(a)]); b = d * .47 + (0, .62, 0); t = b + d * .20 * g.uniform(.8, 1.2) + (g.uniform(-.05, .05), -.36 * g.uniform(.7, 1.15), 0); L.append(K.both_sides(K.ribbon([b, (b + t) / 2 + d * .06, t], d, [.09, .085, .015])))
    put(m, merged(L), "paper", STRAW); q, n = lay(SACKF, (.32, .60, 1.2)); put(m, facing(pad(.18, .18, .03, .01), q + n * .012, n, 14), "felt", SPATCH)
@piece("toy_straw_eyes", 260)
def straw_eyes(m):                                                     # two buttons that never matched
    for s, r, h in ((1, .098, .485), (-1, .075, .49)): q, n = lay(SACKF, (s * .185, h, 1.2)); R = lambda e: facing(e, q + n * .010, n); put(m, R(placed(lathe([(r, 0), (r * 1.04, .025), (r * .82, .042), (r * .74, .028), (0, .028)], 12, 50), turn=(90, 0, 0))), "clay", "F0D890" if s > 0 else "A8D0C0"); put(m, R(merged([K.ribbon([(-r * .32, -r * .32, .034), (r * .32, r * .32, .034)], (0, 0, 1), r * .20), K.ribbon([(-r * .32, r * .32, .036), (r * .32, -r * .32, .036)], (0, 0, 1), r * .20)])), "clay", NIGHT)
@piece("toy_straw_hat", 1900)
def straw_hat(m):
    br = lambda a, r: step(.42, 1.0, r) * (.10 * np.sin(a * 2 + .6) + .045 * np.sin(a * 5)) - step(.4, 1.05, r) ** 2 * .10; b = lathe([(.38, -.01), (.98, -.02), (1.06, .015), (1.0, .045), (.42, .06)], 30, 70); v = b[0].copy(); r = np.hypot(v[:, 0], v[:, 2]); a = np.arctan2(v[:, 0], v[:, 2]); notch = 1 - .14 * np.exp(-((a - 2.3) / .10) ** 2) * (r > .8) - .10 * np.exp(-((a + 1.2) / .08) ** 2) * (r > .8); v = v * np.c_[notch, np.ones(len(v)), notch]; v[:, 1] += br(a, r); put(m, (v, b[1], b[2]), "felt", FELT, wear=.35)
    P = [(0, .0, 0), (0, .24, 0), (-.03, .44, -.02), (-.12, .64, -.04), (-.28, .78, -.05), (-.48, .78, -.06)]; put(m, tube(curve(P, 11), [.46, .43, .33, .25, .17, .05], 14, crease=130), "felt", FELT, wear=.35); put(m, tube([(0, .06, 0), (0, .13, 0), (0, .20, 0)], [.475, .468, .445], 16, crease=60), "felt", SPATCH); put(m, facing(pad(.20, .19, .03, .01), (.10, .36, .37), (.2, .25, 1), 12), "felt", "D9A23C")
    # The crow. The hat is his.
    c = np.array([.60, .235, .16]); f = join(ball(c, (.185, .175, .25)), ball(c + (.02, .23, .13), .155), pill(c + (0, .0, -.2), c + (-.02, .06, -.46), .085, .045), k=.05); soft(m, f, 420, "3E3260", "plush", .042); put(m, along([(0, 0), (.062, .05), (.045, .5), (0, 1)], c + (.02, .22, .25), c + (.03, .17, .49), 6), "clay", "E3A036")
    for s in (-1, 1):
        q = c + (.02 + s * .078, .275, .245); put(m, knob(q, (.036, .040, .024), 7, 4), "clay", "F3E9D8"); put(m, knob(q + (s * .004, -.002, .020), (.017, .021, .010), 6, 3), "clay", NIGHT); w = join(move(ball((0, 0, 0), (.05, .12, .22)), c + (s * .17, .0, -.05), (18, 0, -s * 12)), k=0); soft(m, w, 90, "52437C", "plush", .05); put(m, along([(.016, 0), (.016, 1)], c + (s * .07, -.13, .03), c + (s * .07, -.23, .05), 4), "clay", "E3A036")
    put(m, merged([K.both_sides(K.ribbon([c + (.02 + x, .37, .10), c + (.02 + x * 2.2, .47 - abs(x), .04)], (0, .2, 1), [.03, .008])) for x in (-.04, 0, .04)]), "plush", "3E3260")
@piece("toy_straw_fork", 420)
def straw_fork(m):
    put(m, tube([(0, -.68, 0), (.02, .1, .01), (0, .8, -.01), (0, 1.36, 0)], [.052, .058, .050, .052], 7, 7, crease=100), "wood", "A9743F", wear=.4); put(m, along([(.075, 0), (.085, .5), (.06, 1)], (0, 1.28, 0), (0, 1.44, 0), 8), "tin", "8C97AC", wear=.3); put(m, tube([(0, 2.06, -.36), (0, 1.62, -.37), (0, 1.46, -.24), (0, 1.43, 0), (0, 1.46, .24), (0, 1.62, .37), (0, 2.06, .36)], [.012, .045, .052, .058, .052, .045, .012], 6, 15, crease=100), "tin", "A9B5C9", wear=.35); put(m, tube([(0, 1.42, 0), (0, 1.75, .0), (.02, 2.14, .0)], [.052, .044, .012], 6, 4, crease=100), "tin", "A9B5C9", wear=.35); put(m, facing(K.both_sides(K.ribbon([(-.13, .10, 0), (.0, .0, .05), (.12, -.16, 0)], (0, 0, 1), .13)), (.07, 1.22, 0), (1, 0, 0)), "felt", SPATCH)
@piece("toy_straw_arm", 420)
def straw_arm(m): sleeve(m, SCOAT, 1.06, joint="C99A5C", top=SPATCH)
@piece("toy_straw_hand", 960)
def straw_hand(m): glove(m, "A8683A", 1.0, STRAW, SCOAT, joint="C99A5C", button=None); put(m, tuft((0, .26, 0), .8, .15, .14, 9, 4), "paper", STRAW)
@piece("toy_straw_thigh", 160)
def straw_thigh(m): thigh(m, "4F5F96")
@piece("toy_straw_shoe", 560)
def straw_shoe(m): shoe(m, FELT, 1.08, joint="C99A5C", leg="4F5F96", trim="E3B443")

# --- Doctor Patchwork ---------------------------------------------------------------------------------------------------------------------------------
GREEN, ROSE, LAB, TWINE, COPPER, SPARK = "7FB262", "D9829E", "D9D3C6", "50345A", "C9743A", "7FE6F0"
@piece("toy_patch_body", 2650)
def patch_body(m):
    f = join(turned([(0, -.52), (.42, -.52), (.45, -.35), (.46, -.05), (.48, .14), (.38, .28), (.18, .35), (0, .35)], round=.04), k=0); soft(m, f, 460, LAB, "felt", .062, box=COUNTS, wear=.28, low=(-.1, -.6)); layer(m, f, lambda p: np.maximum(np.abs(p[:, 0]) - (.03 + .19 * step(-.45, .28, p[:, 1])), -.46 - p[:, 1]), .016, 130, ROSE, z=.2)
    layer(m, f, lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - (.035 + .045 * step(.20, -.22, p[:, 1])), p[:, 1] - .24), -.30 - p[:, 1] + np.abs(p[:, 0])), .040, 90, TWINE, h=.028, z=.3)
    for s in (-1, 1):
        L = [lay(f, (s * a, y, 1.2)) for a, y in ((.05, -.40), (.18, -.10), (.27, .12), (.20, .28))]; put(m, K.both_sides(K.ribbon(np.array([q + n * .03 for q, n in L]), np.array([n for q, n in L]), [.05, .14, .18, .09])), "felt", "B9B2A6")
        q, n = lay(f, (s * .285, -.30, 1.2)); put(m, facing(pad(.20, .18, .04, .012), q + n * .015, n), "felt", ("8FB3CF", "D9B45A")[s > 0])
    q, n = lay(f, (.27, -.17, 1.2)); [put(m, along([(.026, 0), (.026, .8), (.012, 1)], q + n * .03 + (x, -.08, 0), q + n * .035 + (x * 1.3, .06 + h, 0), 5), "clay", c) for x, h, c in ((-.045, .02, "C94A6A"), (.015, .04, "4B78C9"), (.065, .0, "E3B443"))]
    # On his back: a battery box, and two coils wound on cotton reels.
    put(m, K.brick((.76, .50, .28), (0, .04, -.55), .05), "wood", TWINE, wear=.25); put(m, merged([K.ribbon([(x + .05, .20, -.70), (x - .04, .06, -.70), (x + .04, .05, -.70), (x - .05, -.12, -.70)][::-1], (0, 0, -1), .035) for x in (0,)]), "glow", "FFC23C")
    for s in (-1, 1):
        T = (0, 0, -s * 10); g = lambda e: placed(e, (s * .37, .22, -.60), T); put(m, g(lathe([(.18, 0), (.18, .06), (.10, .11), (.085, .12)], 12, 50)), "wood", "C08A50", wear=.3); put(m, g(lathe([(.085, .72), (.10, .74), (.17, .79), (.17, .85), (0, .86)], 12, 50)), "wood", "C08A50", wear=.3); put(m, g(placed(coil(.115, .042, 6, .56, 48, 5), (0, .14, 0))), "brass", COPPER); put(m, g(lathe([(.05, .84), (.045, 1.0), (0, 1.0)], 6)), "tin", "8C86A0"); put(m, g(knob((0, 1.12, 0), .165, 11, 7)), "glow", SPARK, deep=.85, high=.4)
@piece("toy_patch_cape", 2100)
def patch_cape(m):                                                     # the coat's tails, mended with squares of other toys
    at = lambda u, v, i=0.0: (lambda t, a, w: np.c_[-np.sin(a) * w, -.44 - v * .66 + .03 * np.sin(t * 40) * step(.8, 1, v), np.cos(a) * w * .95])(u - .5, np.pi + (u - .5) * 5.0, .47 + .28 * v - i + np.sin((u - .5) * 26) * .03 * v)
    out, _ = sheet(lambda u, v: at(u, v), 40, 6); put(m, out, "felt", LAB, wear=.3, low=(-.6, -1.15)); inn, _ = sheet(lambda u, v: at(1 - u, v, .035), 28, 2); put(m, inn, "felt", "8D86A0")
    def far(u, v): h = 2e-3; p = at(u, v); n = np.cross(at(u, v + h) - p, at(u + h, v) - p); n /= _len(n)[:, None]; return p, np.where(((n * p * (1, 0, 1)).sum(1) < 0)[:, None], -n, n)
    for u, v, s, c in ((.12, .55, .07, ROSE), (.30, .35, .06, "6F9CCB"), (.44, .66, .07, GREEN), (.60, .34, .065, "E3B443"), (.74, .62, .07, ROSE), (.90, .45, .06, "6F9CCB")):
        U, V = np.meshgrid(np.linspace(u - s, u + s, 4), np.linspace(v - .24, v + .24, 3), indexing="ij"); p, n = far(U.ravel(), V.ravel()); i = np.array([t for a in range(3) for b in range(2) for q in [a * 3 + b] for t in ((q, q + 1, q + 3), (q + 3, q + 1, q + 4))]); q = p + n * .014; w = np.cross(q[i[0, 1]] - q[i[0, 0]], q[i[0, 2]] - q[i[0, 0]]); i = i if w @ n[0] > 0 else i[:, ::-1]; put(m, (q, n, i), "felt", c, wear=.2)
        L = []
        for b in np.linspace(-.18, .18, 4):
            for e in (-1, 1): p, n = far(np.array([u + e * s * .82, u + e * s * 1.18]), np.array([v + b, v + b])); L.append(K.ribbon(p + n * .022, n, .016))
        m.add(merged(L), "wood", TWINE)
BLOCK = join(box((0, .44, 0), (.44, .37, .40), .15), box((0, .17, .05), (.40, .20, .36), .13), k=.06)
@piece("toy_patch_head", 2400)
def patch_head(m):                                                     # a cushion of a head, half green and half pink
    me = cut(BLOCK, 760, .058, *BOX, scan=.06); mid = me[0][me[2]].mean(1); two = lambda p: p[:, 0] + .10 * np.sin(p[:, 1] * 5 + 1) + .11; a = tone(me, GREEN, wear=.25, low=(.2, -.1))(0); b = tone(me, ROSE, wear=.25, low=(.2, -.1))(0); m2, tag = K.dyed(me, lambda q: np.where((two(q) > 0)[:, None], (1.0, 0, 0), (0, 0, 0))); D = {tuple(np.round(v, 5)): (x, y) for v, x, y in zip(me[0], a, b)}; col = np.array([D[tuple(np.round(v, 5))][0 if t[0] > .5 else 1] for v, t in zip(m2[0], tag)]); m.add(m2, "felt", "FFFFFF", tint=lambda v: col)
    Y = np.linspace(.02, .74, 8); X = -.11 - .10 * np.sin(Y * 5 + 1); q, n = onto(BLOCK, np.c_[X, Y, np.full(8, 1.2)], (0, 0, -1)); put(m, merged([K.ribbon(np.array([a_ - (.055, .012 * (-1) ** k, 0), a_ + (.055, .012 * (-1) ** k, 0)]) + b_ * .010, b_, .024) for k, (a_, b_) in enumerate(zip(q, n))]), "wood", TWINE)
    hair = both(grow(BLOCK, .045), lambda p: .70 - .05 * np.abs(((p[:, 0] * 8) % 1) - .5) * 4 * (p[:, 2] > 0) - .22 * step(.1, -.3, p[:, 2]) - p[:, 1], k=.01); soft(m, hair, 420, "3B2648", "hair", .05)
    M = np.array([(-.20, .115, 0), (-.05, .085, 0), (.12, .10, 0), (.26, .17, 0)]); mark(m, BLOCK, lambda p: line(p * [1, 1, 0], M) - .016, .012, TWINE, "clay", 90, .020); mark(m, BLOCK, lambda p: np.min([seg(p * [1, 1, 0], (x, y - .04, 0), (x, y + .04, 0)) for x, y in ((-.13, .10), (-.02, .086), (.09, .095), (.19, .135))], 0) - .010, .014, TWINE, "clay", 80, .016); q, n = lay(BLOCK, (.03, .27, 1.2)); put(m, knob(q + n * .02, (.075, .065, .07), 8, 5), "clay", "C94A6A")
    for s in (-1, 1):
        put(m, along([(.075, 0), (.075, 1)], (s * .40, .20, 0), (s * .60, .20, 0), 8), "tin", "8C97AC", wear=.3); put(m, disc((s * .63, .20, 0), (s, 0, 0), .135, .045, 6, .15), "brass", COPPER, wear=.3); q, n = onto(BLOCK, [(s * x, y + .02 * s, 1.2) for x, y in ((.08, .575), (.18, .60), (.31, .635 if s > 0 else .57))], (0, 0, -1)); put(m, tube(q + n * .015, [.028, .040, .022], 5, 5, crease=120), "hair", "3B2648")
@piece("toy_patch_eyes", 260)
def patch_eyes(m):
    for s, r in ((-1, .098), (1, .072)): mark(m, BLOCK, oval(s * .185, .445, r, r * 1.06), .018, "F2DE84", "glow", 60, .026); mark(m, BLOCK, oval(s * .180, .440, r * .36, r * .46), .027, NIGHT, "clay", 24, .014)
@piece("toy_patch_goggles", 760)
def patch_goggles(m):
    a = np.linspace(0, TAU, 21); r = lambda a: 1 / np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a))) ** .6; put(m, tube(np.c_[np.sin(a) * .465 * r(a), 0 * a, np.cos(a) * .435 * r(a)], [.040], 5, crease=120), "leather", TWINE)
    for s in (-1, 1): g = lambda e: facing(placed(e, turn=(90, 0, 0)), (s * .19, .04, .41), (0, .26, .96)); put(m, g(lathe([(.13, -.02), (.175, .0), (.18, .11), (.145, .13), (.13, .10)], 14, 50)), "brass", COPPER, wear=.3); put(m, g(lathe([(.14, .095), (.08, .125), (0, .135)], 12, 90)), "glow", "58C2D0")
    put(m, tube([(-.05, .06, .53), (0, .085, .55), (.05, .06, .53)], [.03], 5), "brass", COPPER)
@piece("toy_patch_arm", 420)
def patch_arm(m): sleeve(m, LAB, 1.22, joint=TWINE, top=ROSE)
@piece("toy_patch_hand", 760)
def patch_hand(m): glove(m, "C94A6A", 1.25, "8FB3CF", LAB, joint=TWINE, button=None)
@piece("toy_patch_thigh", 160)
def patch_thigh(m): thigh(m, "565A98", 1.12)
@piece("toy_patch_shoe", 560)
def patch_shoe(m): shoe(m, TWINE, 1.2, joint=TWINE, leg="565A98", trim=COPPER)
from foes_haunted_bosses_show import *
