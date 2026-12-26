"""Frozen Music Box's four conductors. Maestro Tusk: a walrus in tails with a concert wig of cotton. Big Brrr: a rug of a yeti who is always cold, a
hot-water bottle on his belly. The Mouse King: three heads who each want the crown. Old Flurry: a village under glass with a nightcap. Parts lie
round the pivots of frozen_maestro_look.gd: the box on the toy, the body on the box (0.47 up), the head on its neck, an arm at its shoulder."""
from foes_frozen import *
from shapes import _len
import scene_frozen_kit as W
HIDE, LIGHT, TAILS, WINE = "A87D90", "E3C0BA", "3D4C94", "A84C66"
def drum_box(m, wall, rim, top, r=1.03):
    put(m, lathe([(r, .05), (r, .40)], 26), "wood", wall, wear=.22); put(m, merged([hoop(r + .005, .062, 26, 6, (0, y, 0)) for y in (.065, .40)]), "brass", rim); put(m, lathe([(r, .40), (.98, .465), (0, .47)], 26, 40), "felt", top)
def lids(m, f, x, y, r, skin, c=INK, tall=1.35):
    for s in (-1, 1): mark(m, f, oval(s * x, y, r * 1.6, r * tall * 1.35), .030, skin, "felt", 60, .03); smile(m, f, [(s * x - r * 1.25, y + .01), (s * x, y - r * .75), (s * x + r * 1.25, y + .01)], r * .30, c, 60, .040)

# --- Maestro Tusk --------------------------------------------------------------------------------------------------------------------------
@piece("toy_maestro_box", 2000)
def maestro_box(m):
    drum_box(m, WINE, BRASS, IVORY); L = []
    for k in range(24):
        a = TAU * k / 24
        for j in range(3):
            if (k * 7 + j * 5) % 4 < 2: L.append(facing(W.rev([(.032, 0), (.022, .05), (0, .055)], 4, 80), (np.sin(a) * 1.02, .14 + j * .09, np.cos(a) * 1.02), (np.sin(a), 0, np.cos(a))))
    L = [placed((q[0], q[1], q[2])) for q in L]; put(m, merged(L), "brass", "F6CB6A")
TUSK = join(ball((0, .62, 0), (.87, .70, .80)), ball((0, 1.0, .02), (.68, .46, .60)), k=.12)
@piece("toy_maestro_body", 5200)
def maestro_body(m):
    f = TUSK; soft(m, both(f, lambda p: -.02 - p[:, 1]), 800, HIDE, "felt", .09); layer(m, f, oval(0, .70, .44, .66), .025, 420, IVORY, "felt", .07, .1)
    op = lambda p: np.maximum(np.hypot(p[:, 0] / (.18 + .26 * np.clip((1.28 - p[:, 1]) / 1.0, 0, 1.2)), 0 * p[:, 0]) - 1, -p[:, 2]) * .3; coat = lambda p: np.maximum(np.maximum(f(p) - .050, -op(p)), .16 - p[:, 1]); soft(m, coat, 1500, TAILS, "felt", .075)
    put(m, wrap(f, .40, .22, (3, 0), n=26, lift=.055, wob=0, far=1.6)[0], "felt", RED); put(m, merged([knob((0, y, z), (.052, .052, .035), 8, 5) for y, z in ((.94, .665), (.76, .795), (.58, .845))]), "brass", BRASS)
    for s in (-1, 1):
        q = [(s * .13, 1.18), (s * .30, 1.02), (s * .36, .78), (s * .20, .92)]; mark(m, lambda p: f(p) - .045, poly2(q), .030, RED, "felt", 200, .030, ((-.8, .5, .2), (.8, 1.4, 1.3)))
        put(m, placed(slab([(-.20, .30), (.20, .30), (.24, -.20), (.10, -.62), (-.10, -.62), (-.22, -.20)], .06, .03), (s * .27, .22, -.86), (52, 0, s * 5)), "felt", "354380"); put(m, knob((s * .24, .50, -.74), (.06, .06, .04), 8, 4), "brass", BRASS)
        fl = join(*[pill((s * .32, .06, .72), (s * (.34 + d), .045, 1.10 - abs(d) * .4), .13, .085) for d in (-.15, .02, .18)], k=.06); soft(m, fl, 230, "96697E", "felt", .055)
    bow(m, (0, 1.19, .66), 1.75, RED)
WF = join(ball((0, .36, 0), (.57, .52, .53)), k=.0); MUZ = join(*[ball((s * .205, .185, .42), (.30, .235, .25)) for s in (-1, 1)], k=.03)
@piece("toy_maestro_head", 5200)
def maestro_head(m):
    f = join(WF, MUZ, k=.03); soft(m, WF, 700, HIDE, "felt", .075); soft(m, MUZ, 620, LIGHT, "plush", .055); put(m, knob((0, -.03, .42), (.19, .10, .15), 10, 6), "felt", "7E4A5C"); put(m, knob((0, .385, .615), (.125, .085, .085), 11, 7), "felt", "5A3448")
    d = [knob((s * (.13 + .11 * k), .245 - .11 * j - .02 * k, .665 - .012 * k - .055 * k * k * .7 - .015 * j), .020, 5, 4) for s in (-1, 1) for k in range(3) for j in range(2)]; put(m, merged(d), "clay", "8E6474"); put(m, merged([along([(.018, 0), (.006, 1)], (s * .40, .20 - .06 * j, .52), (s * .80, .17 - .17 * j, .50), 4) for s in (-1, 1) for j in range(3)]), "paper", IVORY)
    for s in (-1, 1):
        mark(m, WF, oval(s * .41, .35, .075, .055), .012, "DB7F8C", "clay", 44, .025, ((-.8, -.2, .0), (.8, .8, .8))); b = join(pill((s * .10, .645, .47), (s * .25, .74, .42), .075, .085), pill((s * .25, .74, .42), (s * .42, .69, .30), .085, .045), k=.03); soft(m, b, 190, "E6E8EF", "plush", .045)          # brows like snowdrifts
        for c, r, t in (((.50, .56, -.12), .27, "big"), ((.62, .32, -.16), .21, "small"), ((.70, .60, -.20), .16, "small"), ((.33, .80, -.20), .24, "small"), ((.52, .10, -.18), .17, "small")): tuft(m, (s * c[0], c[1], c[2]), r, t, "E1E6F0", (10, 40 * r * 10, 20 * s))
    tuft(m, (0, .66, -.32), .40, "big", "E1E6F0"); put(m, hoop(.125, .022, 16, 5, (.205, .515, .485), (80, 0, -20)), "brass", BRASS); put(m, tube([(.33, .46, .43), (.42, .26, .42), (.47, .06, .32), (.40, -.10, .30)], [.013], 4, 7), "brass", BRASS)
@piece("toy_maestro_eyes", 400)
def maestro_eyes(m): eyes(m, WF, .195, .515, .055, 1.35, INK, lift=.018)
@piece("toy_maestro_lids", 500)
def maestro_lids(m): lids(m, WF, .195, .515, .055, HIDE)
@piece("toy_maestro_tusks", 400)
def maestro_tusks(m):                                                  # two icicles, capped in brass
    for s in (-1, 1): put(m, along([(.095, 0), (.105, .18), (.075, .62), (0, 1)], (s * .20, .04, .59), (s * .30, -.58, .96), 8, 60), "glass", "CDE6F1"); put(m, along([(.115, 0), (.12, .4), (.105, 1)], (s * .20, .08, .565), (s * .215, -.05, .645), 9, 60), "brass", BRASS)
@piece("toy_maestro_arm", 1100)
def maestro_arm(m):
    put(m, along([(.0, -.14), (.17, -.10), (.235, .10), (.225, .55), (.235, 1)], (0, .06, 0), (0, -.44, 0), 13), "felt", TAILS); put(m, placed(lathe([(.20, 0), (.25, .01), (.25, .10), (.20, .11)], 14, 60), (0, -.52, 0)), "felt", IVORY); put(m, disc((0, -.465, .245), (0, 0, 1), .05, .02, 9), "brass", BRASS)
    soft(m, join(ball((0, -.65, 0), (.20, .19, .125)), *[pill((x * .7, -.70, 0), (x * 1.15, -.88 + abs(x) * .25, .01), .085, .065) for x in (-.13, 0, .13)], pill((-.0, -.62, .08), (.0, -.70, .19), .07, .06), k=.035), 420, HIDE, "felt", .045)
@piece("toy_maestro_baton", 300)
def maestro_baton(m): d = euler((110, 0, 0)) @ np.array([0, 1.0, 0]); put(m, along([(0, 0), (.095, .05), (.075, .12), (.05, .16), (.03, .9), (0, 1)], -d * .16, d * 1.27, 7, 50), "glass", "CDE6F1"); put(m, along([(.075, 0), (.075, 1)], d * .02, d * .09, 9), "brass", BRASS)

# --- Big Brrr -------------------------------------------------------------------------------------------------------------------------------
FUR, BLUE_ = "D9E3F2", "6D9AD6"
def shag(m, rows, n, sq=(1, .95), c=FUR):
    """Skirts of thick yarn, one over the other. rows: (radius at the shoulder, height, radius at the hem, height, where)."""
    for k, (r0, y0, r1, y1) in enumerate(rows):
        w = lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, .86), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, -.05, .09)); t = k * TAU / n / 2; me = K.skin([K.loop(r1 * .82, y1 + .10, n, None, sq, t), K.loop(r1, y1, 2 * n, w, sq, t), K.loop((r0 + r1) / 2 * 1.06, (y0 + y1) / 2 + .04, n, None, sq, t), K.loop(r0, y0, n, None, sq, t)], 110); put(m, me, "plush", c, low=(y1 - .05, y1 + (y0 - y1) * .6), wear=.08)
@piece("toy_yeti_box", 1100)
def yeti_box(m): drum_box(m, "5488C6", BRASS, IVORY, 1.07); a = np.arange(25) * TAU / 24; put(m, tube(np.c_[np.sin(a) * 1.09, np.where(np.arange(25) % 2, .36, .11), np.cos(a) * 1.09], [.028], 4, crease=20), "knit", IVORY)
@piece("toy_yeti_body", 4200)
def yeti_body(m):
    put(m, lathe([(.7, .02), (.95, .25), (1.0, .7), (.96, 1.15), (.72, 1.48), (0, 1.62)], 18, 120, (1, .92)), "plush", FUR); shag(m, [(.98, .72, 1.12, .12), (1.02, 1.08, 1.14, .48), (.92, 1.40, 1.10, .84)], 13)
    b = ball((0, .56, .40), (.60, .54, .74)); soft(m, both(b, lambda p: .55 - p[:, 2]), 420, BLUE_, "felt", .08)
    B = lambda p: p - np.array([.0, .60, 1.13]); box_ = join(ball((0, .60, 1.14), (.30, .36, .13)), k=.0); soft(m, box_, 330, RED, "knit", .055); put(m, along([(.10, 0), (.085, .4), (.12, .7), (.12, 1)], (0, .90, 1.10), (0, 1.10, 1.02), 9), "felt", "E98A6A"); mark(m, box_, poly2(outline("heart", .15, 24) + [0, .60]), .02, IVORY, "felt", 90, .035, ((-.4, .2, 1.0), (.4, 1.1, 1.6)))          # his hot-water bottle
    put(m, wrap(lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2] / .92) - .0, (p[:, 1] - .6) * .0) - 1.05, .66, .10, (0, 9), n=26, lift=.05, wob=0, far=1.7)[0], "leather", "8A5A48")
    for s in (-1, 1):
        ft = join(ball((s * .52, .10, .92), (.27, .16, .32)), *[ball((s * .55 + x, .08, 1.22 - abs(x) * .3), (.10, .095, .11)) for x in (-.17, 0, .17)], k=.03); soft(m, both(ft, lambda p: -.06 - p[:, 1]), 260, BLUE_, "felt", .06); tuft(m, (s * .50, .20, .72), .27, "small", FUR)
    put(m, hoop(.74, .17, 22, 7, (0, 1.34, .08), (9, 0, 0), sz=.95), "knit", "E07A4C"); put(m, K.brick((.32, .62, .12), (-.52, .98, .97), .04, (-8, -26, -6)), "knit", "E07A4C"); put(m, K.brick((.33, .13, .13), (-.545, .78, 1.0), .03, (-8, -26, -6)), "knit", IVORY)
YH = join(ball((0, .33, .20), (.49, .43, .36)), ball((0, .08, .36), (.36, .19, .24)), k=.08)
@piece("toy_yeti_head", 4200)
def yeti_head(m):
    put(m, knob((0, .37, -.10), (.68, .60, .52), 16, 9), "plush", FUR); soft(m, YH, 650, BLUE_, "felt", .065); L = []
    for k in range(13): a = -2.4 + k * 4.8 / 12; r = .62 + .05 * (k % 2); L.append(along([(.155, 0), (.14, .35), (.0, 1)], (np.sin(a) * .50, .38 + np.cos(a) * .44, .16 - .06 * (k % 2)), (np.sin(a) * (r + .32), .38 + np.cos(a) * (r * .88 + .28), .16), 6, 120))
    put(m, merged(L), "plush", FUR); mark(m, YH, lambda p: np.maximum(np.hypot(p[:, 0] / .27, (p[:, 1] - .13) / .10) - 1, 0 * p[:, 0] - 1) * .1, .012, "33305C", "clay", 140, .035, ((-.8, -.3, .1), (.8, .8, 1.0)))
    put(m, merged([along([(.055, 0), (.045, .6), (0, 1)], (s * .15, .045, .60), (s * .16, .20, .635), 7, 80) for s in (-1, 1)]), "clay", IVORY); put(m, knob((0, .31, .575), (.13, .085, .08), 10, 6), "felt", "3F62A8")
    for s in (-1, 1):
        put(m, tube([(s * .16, .60, .53), (s * .30, .70, .46), (s * .44, .66, .34)], [.075, .095, .05], 7, 6, crease=120), "plush", FUR); P = curve([(s * .46, .76, -.05), (s * .78, .88, -.05), (s * .98, 1.12, -.02), (s * .92, 1.40, .04), (s * .74, 1.44, .10)], 9); put(m, tube(P, np.linspace(.19, .05, 9), 9, crease=100), "clay", "D9A55C"); q = np.linspace(.16, .08, 4)
        put(m, merged([facing(placed(hoop(r + .012, .025, 10, 4), turn=(90, 0, 0)), P[k], P[k + 1] - P[k - 1]) for k, r in zip((1, 3, 5), (.17, .135, .10))]), "clay", "F0CC8C"); tuft(m, (s * .63, .42, .02), .20, "small", RED)
    put(m, tube([(s_ * .66, .5 + .56 * np.cos(np.arcsin(min(abs(s_), 1))), -.02) for s_ in (-1, -.8, -.4, 0, .4, .8, 1)], [.035], 5, crease=120), "brass", BRASS)
@piece("toy_yeti_eyes", 400)
def yeti_eyes(m): eyes(m, YH, .20, .475, .056, 1.3, "1F2344", lift=.018)
@piece("toy_yeti_lids", 500)
def yeti_lids(m): lids(m, YH, .20, .475, .056, BLUE_)
@piece("toy_yeti_arm", 1500)
def yeti_arm(m):
    put(m, lathe([(.0, -.72), (.26, -.70), (.33, -.35), (.36, 0), (.26, .24), (0, .33)], 12, 120), "plush", FUR); shag(m, [(.34, .10, .43, -.34), (.34, -.26, .44, -.62), (.32, -.54, .42, -.90)], 8, (1, 1)); soft(m, join(ball((0, -.98, .02), (.33, .30, .29)), *[pill((x, -1.10, .08), (x * 1.1, -1.24, .14), .125, .105) for x in (-.21, 0, .21)], k=.04), 380, BLUE_, "felt", .07)
@piece("toy_yeti_lolly", 700)
def yeti_lolly(m):
    g = lambda q: placed(q, turn=(101.5, 0, 0)); put(m, g(placed(K.popsicle(.95, .14, .04, 4), (0, .28, 0), (0, 0, 90))), "wood", "E2B277"); body = lambda lo, hi: K.brick((.54, hi - lo, .27), (0, (lo + hi) / 2, 0), .055)
    for lo, hi, c in ((.60, .94, "E07A4C"), (.92, 1.26, "F2C45A")): put(m, g(body(lo, hi)), "clay", c)
    f = carve(lambda p: np.hypot(np.maximum(np.abs(p[:, 0]) - .17, 0), np.hypot(np.maximum(np.abs(p[:, 1] - 1.38) - .12, 0), np.maximum(np.abs(p[:, 2]) - .05, 0))) - .09, ball((.26, 1.60, 0), .17), ball((.10, 1.66, 0), .11)); me = cut(f, 330, .05, (-.4, 1.1, -.3), (.4, 1.8, .3)); put(m, g(me), "clay", "DD6E98")
@piece("toy_yeti_icicles", 400)
def yeti_icicles(m): put(m, merged([along([(.085, 0), (.07, .4), (0, 1)], (np.sin(a) * 1.04, .28, np.cos(a) * .98), (np.sin(a) * 1.06, -.06 - .10 * (k % 3), np.cos(a) * 1.0), 6, 60) for k, a in enumerate(1.1 + np.arange(9) * (TAU - 2.2) / 8)]), "glass", "BFE0F0")

# --- The Mouse King ----------------------------------------------------------------------------------------------------------------------------
GREY, PINK, ROYAL, CHEESE = "9288B2", "EDA0AE", "67459E", "F2C140"
@piece("toy_mouse_box", 1600)
def mouse_box(m):
    drum_box(m, CHEESE, "E39A2E", "F8DD86"); put(m, merged([disc((np.sin(a) * 1.03, .15 + .13 * (k % 2), np.cos(a) * 1.03), (np.sin(a), 0, np.cos(a)), .07 + .035 * (k % 3), .012, 9) for k, a in enumerate(np.arange(11) * 2.4)]), "clay", "C98324")
MB = turned([(0, .02), (.70, .02), (.62, .35), (.52, .70), (.54, 1.0), (.40, 1.24), (.18, 1.32), (0, 1.33)], round=.03)
@piece("toy_mouse_body", 3600)
def mouse_body(m):
    soft(m, MB, 900, COAT, "felt", .08); put(m, hoop(.70, .085, 22, 6, (0, .08, 0)), "plush", IVORY); put(m, wrap(MB, .46, .15, n=20, lift=.03, wob=0)[0], "leather", IVORY); put(m, K.brick((.24, .21, .08), (0, .46, .635), .03), "brass", BRASS)
    for k in range(3): y = .70 + .15 * k; q, n = onto(MB, [(x, y - .02 * (x == 0), 1.2) for x in (-.26, -.13, 0, .13, .26)], (0, 0, -1)); put(m, tube(q + n * .012, [.026], 5, crease=120), "brass", BRASS); put(m, merged([knob(q[j] + n[j] * .02, .05, 7, 4) for j in (0, 4)]), "brass", BRASS)
    for s in (-1, 1): put(m, placed(lathe([(.27, -.06), (.28, -.01), (.20, .08), (0, .11)], 12, 80), (s * .54, 1.17, .08), (0, 0, -s * 16)), "brass", BRASS); soft(m, join(*[pill((s * .30, .06, .60), (s * (.33 + d), .05, .98 - abs(d)), .12, .07) for d in (-.10, 0, .10)], k=.04), 170, PINK, "felt", .05)
    t = np.linspace(0, 1, 18); a = np.pi - .2 - t * 3.6; far = .6 + .62 * step(0, .4, t); put(m, tube(np.c_[np.sin(a) * far, .13 + .75 * step(.62, 1, t), np.cos(a) * far], np.linspace(.13, .045, 18), 7, crease=120), "felt", PINK)
PL = [((0, .3, .05), 0.0, 1.0), ((-.68, 0, .12), .38, .78), ((.68, 0, .12), -.38, .78)]
MH = join(ball((0, .28, 0), (.42, .385, .40)), pill((0, .20, .30), (0, .175, .60), .21, .10), k=.10)
def each(build):
    def f(m):
        for k, (at, tilt, size) in enumerate(PL):
            p = Piece("x", 0); build(p, k)
            for q in p.parts: me = placed((q["v"], q["n"], q["i"]), at, (0, 0, np.degrees(tilt)), size); m.add(me, q["mat"], "FFFFFF", "", tint=lambda v, c=q["c"]: c)
    return f
def mouse_head(m, k):
    small = k > 0; soft(m, MH, 460 if not small else 330, GREY, "felt", .065); put(m, along([(.20, 0), (.19, 1)], (0, -.40, -.06), (0, .02, -.03), 9), "felt", "7D74A0"); put(m, knob((0, .20, .70), (.095, .08, .075), 8, 5), "felt", RED); put(m, K.brick((.12, .13, .045), (0, .005, .555), .015, (-14, 0, 0)), "clay", "F5EBD7")
    for s in (-1, 1):
        put(m, placed(lathe([(0, -.05), (.24, -.05), (.29, 0), (.25, .05), (.21, .035), (0, .02)], 13, 60), (s * .42, .56, -.08), (90, s * 12, 0)), "felt", GREY); put(m, placed(lathe([(.205, .040), (0, .032)], 11), (s * .42, .56, -.08), (90, s * 12, 0)), "felt", PINK); put(m, merged([along([(.014, 0), (.005, 1)], (s * .13, .17 - j * .05, .52), (s * .48, .20 - j * .15, .50), 3) for j in range(2)]), "paper", IVORY)
    n = 5; w = lambda a: (1 + .10 * np.cos(a * n), .09 * np.cos(a * n)); T = (0, 0, (0, 12, -10)[k]); put(m, placed(K.skin([K.loop(.255, .0, 20), K.loop(.27, .16, 20, w), K.loop(.225, .15, 20, w), K.loop(.20, .03, 20)], 60), (0, .635, -.02), T), "brass", BRASS); put(m, placed(merged([knob((np.sin(a) * .30, .285, np.cos(a) * .30), .048, 7, 4) for a in np.arange(5) * TAU / 5]), (0, .635, -.02), T), "glass", (RED, "5C9FDC", "55AE9A")[k])
    br = ((-.10, .16), (.30, .34), (.40, .22))[k]          # vain, cross, sly
    for s in (-1, 1): mark(m, MH, lambda p, s=s: seg(p * [1, 1, 0], (s * .10, .485 - br[0] * .10, 0), (s * .225, .485 + br[1] * .12, 0)) - .018, .02, "4A4270", "felt", 50, .018)
piece("toy_mouse_head", 5600)(each(mouse_head))
piece("toy_mouse_eyes", 700)(each(lambda m, k: eyes(m, MH, .165, .385, .048, 1.3, INK, lift=.016, n=46)))
piece("toy_mouse_lids", 900)(each(lambda m, k: lids(m, MH, .165, .385, .048, GREY)))
@piece("toy_mouse_cloak", 1850)
def mouse_cloak(m):
    def pt(flip): return lambda u, v: (lambda t, vv: np.c_[-np.sin(np.pi + t * (3.4 + .5 * vv)) * (.5 + .68 * vv ** .8 - flip * .05 + np.sin(t * 26) * .05 * vv), 1.32 - vv * 1.3, np.cos(np.pi + t * (3.4 + .5 * vv)) * (.5 + .68 * vv ** .8 - flip * .05 + np.sin(t * 26) * .05 * vv)])((1 - u if flip else u) - .5, v)
    for flip, c in ((0, ROYAL), (1, "4C3480")): me, _ = sheet(pt(flip), 26, 7); put(m, me, "felt", c)
    e = pt(0)(np.linspace(0, 1, 27), np.ones(27)); a = pt(0)(np.zeros(6), np.linspace(.08, 1, 6)); b = pt(0)(np.ones(6), np.linspace(.08, 1, 6)); put(m, tube(np.r_[a[:-1], e, b[::-1][1:]], [.075], 6, crease=120), "plush", IVORY); put(m, hoop(.50, .135, 18, 7, (0, 1.27, .02), (6, 0, 0)), "plush", IVORY)
    put(m, merged([knob(q + (0, .035, 0) + np.array([q[0], 0, q[2]]) * .055, (.028, .045, .028), 5, 4) for q in e[1::2]]), "clay", INK)
@piece("toy_mouse_arm", 900)
def mouse_arm(m):
    put(m, along([(0, -.16), (.15, -.12), (.20, .10), (.185, 1)], (0, .05, 0), (0, -.47, 0), 11), "felt", COAT); put(m, placed(lathe([(.18, 0), (.245, .02), (.24, .13), (.18, .15)], 13, 80), (0, -.57, 0)), "plush", IVORY); soft(m, join(ball((0, -.67, .01), (.165, .15, .13)), *[pill((x, -.72, .03), (x * 1.2, -.85, .05), .06, .048) for x in (-.11, 0, .11)], k=.03), 300, PINK, "felt", .04)
@piece("toy_mouse_sword", 700)
def mouse_sword(m):                                                    # really a pickle fork, with the last piece of cheese
    g = lambda q: placed(q, turn=(110, 0, 0)); put(m, g(along([(.06, 0), (.07, .5), (.055, 1)], (0, -.22, 0), (0, .10, 0), 8)), "leather", ROYAL); put(m, g(knob((0, .13, 0), (.20, .055, .12), 10, 5)), "brass", BRASS); put(m, g(along([(.05, 0), (.04, 1)], (0, .13, 0), (0, .98, 0), 7)), "tin", "C6D2E2"); put(m, g(tube([(-.10, 1.42, 0), (-.11, 1.10, 0), (0, .97, 0), (.11, 1.10, 0), (.10, 1.42, 0)], [.018, .034, .042, .034, .018], 6, 9, crease=100)), "tin", "C6D2E2")
    put(m, g(placed(K.plate([(-.24, -.13), (.24, -.13), (.24, .02), (-.24, .20)], .13, .03), (0, 1.28, 0), (0, 0, 8))), "clay", CHEESE); put(m, g(merged([disc((x, y, z), (0, 0, z), r, .012, 8) for x, y, z, r in ((.08, 1.24, .13, .05), (-.10, 1.31, .13, .04), (.02, 1.25, -.13, .055), (-.12, 1.32, -.13, .035))])), "clay", "C98324")

# --- Old Flurry -----------------------------------------------------------------------------------------------------------------------------------
RIM, VEST = "77508C", "2F938A"; GL = ball((0, .95, 0), .985)
@piece("toy_globe_box", 1300)
def globe_box(m):
    put(m, lathe([(1.14, .02), (1.12, .10), (.99, .32), (.94, .36), (.80, .49), (0, .50)], 26, 45), "wood", RIM, wear=.22); put(m, merged([hoop(1.12, .065, 26, 6, (0, .06, 0)), hoop(.985, .055, 26, 6, (0, .345, 0))]), "brass", BRASS); m.add(merged([facing(flake(.115, .032), (np.sin(a) * 1.085, .20, np.cos(a) * 1.085), (np.sin(a), .55, np.cos(a))) for a in np.arange(8) * TAU / 8]), "felt", IVORY)
@piece("toy_globe_body", 1800)
def globe_body(m):
    put(m, lathe([(.80, .0), (.83, .10), (.80, .55), (.74, .62)], 24, 90), "knit", VEST); put(m, hoop(.81, .055, 24, 6, (0, .07, 0)), "knit", IVORY); put(m, placed(slab([(-.17, -.29), (.17, -.29), (.20, .28), (-.20, .28)], .05, .02), (0, .32, .785), (0, 0, 0)), "felt", IVORY); put(m, merged([disc((0, y, .845), (0, 0, 1), .062, .02, 10) for y in (.17, .39)]), "wood", RED); put(m, hoop(.77, .10, 26, 7, (0, .62, 0)), "brass", BRASS)
    for s in (-1, 1): soft(m, both(join(ball((s * .36, .05, .80), (.22, .15, .28)), ball((s * .39, .10, 1.04), (.16, .13, .14)), k=.05), lambda p: -.06 - p[:, 1]), 220, RIM, "felt", .06); tuft(m, (s * .39, .23, 1.13), .085, "small", IVORY); put(m, knob((s * .78, .50, .08), (.23, .22, .23), 10, 6), "knit", VEST)
@piece("toy_globe_head", 1900)
def globe_village(m):
    put(m, placed(lathe([(.80, .22), (.84, .34), (.70, .52), (.35, .62), (0, .64)], 20, 130)), "plush", "D3DEEF")
    for c, w, col, t in (((-.32, .56, -.05), .34, RED, 29), ((.36, .54, -.10), .29, "EDB553", -34), ((.02, .58, -.50), .31, "5C9FDC", 172)):
        g = lambda q: placed(q, c, (0, t, 0)); put(m, g(K.brick((w, w, w), (0, w / 2, 0), .02)), "felt", col); put(m, g(placed(K.plate([(-w * .70, 0), (w * .70, 0), (0, w * .75)], w * .62, .02), (0, w * .96, 0))), "plush", "E3E9F3"); m.add(g(merged([K.brick((w * .3, w * .40, .03), (x * w, w * .45, w * .51), 0) for x in (-.22, .22)])), "glow", "FFD27A")
    for c in ((-.64, .46, .02), (.68, .44, .0), (-.42, .48, -.56), (.48, .46, -.58)): put(m, placed(merged([lathe([(.19 - .05 * k, .17 * k), (0, .17 * k + .27)], 7, 120) for k in range(3)]), c), "felt", "3F8F78"); put(m, placed(lathe([(.075, .42), (0, .625)], 6, 120), c), "plush", "E3E9F3")
@piece("toy_globe_snow", 700)
def globe_snow(m):
    L = []
    for i in range(34): y = 1 - (i + .5) / 17; o = np.array([np.sin(i * 2.4) * np.sqrt(1 - y * y), y, np.cos(i * 2.4) * np.sqrt(1 - y * y)]); L.append(knob(o * (.5 + .36 * abs(np.sin(i * 5.1))), .034, 4, 3))
    put(m, merged(L), "plush", "EEF1F7")
@piece("toy_globe_face", 3000)
def globe_face(m):
    put(m, knob((0, .885, 1.03), (.165, .14, .13), 12, 7), "felt", "E58F78")
    for s in (-1, 1):
        put(m, tube([(s * .03, .74, 1.05), (s * .24, .66, 1.05), (s * .48, .66, .93), (s * .66, .80, .76), (s * .60, .92, .76)], [.10, .145, .125, .08, .03], 9, 10, crease=120), "plush", IVORY); put(m, tube([(s * .16, 1.29, .98), (s * .32, 1.38, .90), (s * .50, 1.32, .82)], [.065, .10, .05], 8, 6, crease=120), "plush", IVORY); mark(m, GL, oval(s * .56, .90, .10, .07), .012, "E58F9A", "clay", 60, .035, ((-1.1, .5, .0), (1.1, 1.3, 1.3)))
    put(m, hoop(.665, .15, 24, 8, (0, 1.60, 0)), "plush", IVORY); P = curve([(0, 1.58, 0), (.06, 1.95, -.03), (.32, 2.32, -.07), (.72, 2.45, -.11), (1.02, 2.30, -.14), (1.13, 2.14, -.15)], 11); R = np.array([.66, .62, .55, .48, .40, .33, .27, .22, .17, .13, .10])
    me = tube(P, R, 14, crease=120); mid = (P[:-1] + P[1:]) / 2; me, col = K.dyed(me, lambda q: np.where((np.argmin(((q[:, None] - mid[None]) ** 2).sum(-1), 1) % 2 == 0)[:, None], rgb(RED), rgb("E9B9AC"))); m.add(me, "knit", "FFFFFF", tint=lambda v: col * (.74 + .26 * step(1.5, 2.4, v[:, 1]))[:, None])
    tuft(m, (1.15, 2.02, -.15), .21, "big", IVORY)
@piece("toy_globe_eyes", 400)
def globe_eyes(m): eyes(m, GL, .29, 1.10, .068, 1.35, INK, lift=.016)
@piece("toy_globe_lids", 500)
def globe_lids(m): lids(m, GL, .29, 1.10, .068, "BCD6E8")
@piece("toy_globe_arm", 800)
def globe_arm(m):
    put(m, along([(0, -.2), (.15, -.15), (.20, .1), (.18, 1)], (0, .05, 0), (0, -.38, 0), 11), "knit", IVORY); put(m, hoop(.175, .075, 14, 6, (0, -.41, 0)), "plush", RED); soft(m, join(ball((0, -.61, 0), (.21, .24, .16)), pill((.13, -.52, .04), (.27, -.60, .08), .075, .07), k=.04), 320, RED, "knit", .05)
@piece("toy_globe_candle", 500)
def globe_cane(m):
    k = np.arange(21); y = np.where(k <= 12, -.15 + k * .09, 0); a = (k - 12) / 8 * np.pi; P = np.where((k <= 12)[:, None], np.c_[0 * k, y, 0 * k], np.c_[.22 - np.cos(a) * .22, .93 + np.sin(a) * .26, 0 * k]) @ euler((110, 0, 0)).T
    for j in range(0, 20, 2): put(m, tube(P[j:j + 3], [.092], 8, crease=100), "clay", (RED, IVORY)[j // 2 % 2])

# --- To look at -----------------------------------------------------------------------------------------------------------------------------------------
def stand(key, head, arm, more, baton, by):
    def f(m):
        U = np.array([0, .47, 0]); S.bring(m, f"toy_{key}_box"); S.bring(m, f"toy_{key}_body", U); H = U + head; [S.bring(m, f"toy_{key}_{q}", H) for q in ("head", "eyes") + more[0]]; [S.bring(m, f"toy_{key}_{q}", U) for q in more[1]]
        for s in (-1, 1): T = (-78 if s < 0 else -30, 0, s * 25); A = U + np.array(arm) * [s, 1, 1]; S.bring(m, f"toy_{key}_arm", A, T); s < 0 and S.bring(m, f"toy_{key}_{baton}", A + euler(T) @ np.array(by), T)
    piece("zz_fb_" + key, 99999)(f)
stand("maestro", (0, 1.28, .12), (.68, .98, .1), (("tusks",), ()), "baton", (0, -.72, .1)); stand("yeti", (0, 1.22, .34), (.94, 1.18, .12), ((), ("icicles",)), "lolly", (0, -1.0, .12))
stand("mouse", (0, 1.38, .1), (.58, 1.08, .12), ((), ("cloak",)), "sword", (0, -.72, .1)); stand("globe", (0, .62, 0), (.86, .5, .12), (("face", "snow"), ()), "candle", (0, -.6, .1))
