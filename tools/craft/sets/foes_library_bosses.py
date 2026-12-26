"""The Whispering Stacks' first two masters. Keeper Shushworth: a reading lamp with a moustache of two quills, his chest an index cabinet on three
books. Mister Blotch: a comma that got out of hand, standing in his own ink glass. Parts lie as in library_keeper_look.gd and boss_blotch_look.gd."""
from foes_library_kit import *
from shapes import _len
WAL, WALL2, SKIN = "7E4A34", "A3683F", "E8BC86"

# --- Keeper Shushworth ----------------------------------------------------------------------------------------------------------------------
@piece("toy_keeper_keep", 1500)
def k_keep(m):
    spring(m, 1.02, 1.85, .25, .052)
    for a in (45, 135, 225, 315): x, z = np.sin(np.radians(a)) * .74, np.cos(np.radians(a)) * .60; put(m, placed(lathe([(.10, -.06), (.145, -.03), (.145, .03), (.10, .06)], 10, 60), (x, .145, z), (0, 0, 90)), "wood", NIGHT); put(m, knob((x, .27, z), (.11, .07, .11), 8, 4), "brass", BRASS)
    L.book(m, (1.42, .31, 1.92), (0, .29, 0), 95, WINE, clasp=False, bands=2, n=5); L.book(m, (1.26, .27, 1.66), (.02, .60, 0), 82, PINE, bands=2, n=5); L.book(m, (1.10, .22, 1.40), (0, .87, 0), 98, OCHRE, bands=2, n=5)
    put(m, L.both_sides(L.ribbon([(.40, 1.095, .30), (.42, 1.10, .62), (.44, .92, .76), (.45, .62, .84), (.47, .42, .80)], (0, .3, 1), .17)), "felt", CREST)                # where he stopped reading
def drawer(m, x, y, z=.375):
    put(m, L.brick((.49, .25, .07), (x, y, z), .02), "wood", WALL2); put(m, L.brick((.30, .135, .02), (x, y + .030, z + .038), 0), "brass", BRASS); put(m, L.brick((.25, .090, .02), (x, y + .030, z + .044), 0), "paper", SHEET); lines(m, [([(x - .08, y + .030, z + .057), (x + .07, y + .030, z + .057)], (0, 0, 1), .022)]); put(m, knob((x, y - .080, z + .055), (.045, .040, .045), 7, 4), "brass", BRASS)
def cards(m, x, y, z0, out, n=4):
    for k in range(n): put(m, L.brick((.36, .21, .022), (x + np.sin(k * 3) * .03, y + .10 + .05 * (k % 2), z0 + out * (k + .3) / n), 0, (12 - k * 6, 0, np.sin(k * 5) * 8)), "paper", (SHEET, PAGE)[k % 2])
@piece("toy_keeper_chest", 1900)
def k_chest(m):
    put(m, L.brick((1.16, 1.0, .72), (0, -.04, 0), .05), "wood", WAL); put(m, L.brick((1.30, .12, .86), (0, .47, 0), .045), "wood", WALL2); put(m, L.brick((1.28, .15, .84), (0, -.55, 0), .045), "wood", "6A3B2E")
    for x in (-.27, .27):
        for y in range(3): drawer(m, x, .245 - y * .29)
    for s in (-1, 1): put(m, placed(fluted([(0, 0), (.055, .01), (.17, .24), (.165, .285), (0, .26)], 10, lambda a, y, r: .02 * np.cos(a * 4), 70), (s * .04, .50, .42), (0, 0, -s * 90), (1, 1, .62)), "felt", CREST)
    put(m, knob((0, .50, .45), (.085, .095, .075), 8, 5), "felt", WINE)
    T = At(m, (.34, .5, -.52), (3, 0, -9))                                                                                                                             # the ladder on his back
    for s in (-1, 1): put(T, L.brick((.09, 2.25, .08), (s * .25, 0, 0), .02), "wood", OCHRE)
    for i in range(5): put(T, along([(.038, 0), (.038, 1)], (-.27, -.84 + i * .42, 0), (.27, -.84 + i * .42, 0), 6), "wood", "D29A55")
@piece("toy_keeper_open", 1500)
def k_open(m):
    for i, (o, k) in enumerate(((.55, 0), (.34, 1), (.20, 2), (.62, 1))): x, y = (.27, -.27)[i % 2], .245 - k * .29; put(m, L.brick((.44, .20, o), (x, y, .36 + o / 2), 0), "wood", WAL); drawer(m, x, y, .37 + o); cards(m, x, y, .42, o)
for f_, s_ in enumerate((1, -1)):
    @piece(f"toy_keeper_tower{s_}", 760)
    def k_tower(m, first=f_):
        put(m, knob((0, -.03, 0), (.30, .16, .27), 10, 5), "felt", NAVY); put(m, L.brick((.70, .07, .44), (0, .08, 0), .02), "brass", BRASS)
        for i in range(4): L.stand(m, (.145, (.50, .42, .55, .46)[(i + first) % 4], .34), (-.225 + i * .150, .115, 0), (WINE, NAVY, OCHRE, PINE)[(i + first) % 4], n=2, bands=1)
KF = join(ball((0, .50, 0), (.47, .42, .40)), ball((0, .31, .07), (.33, .20, .29)), k=.10)
@piece("toy_keeper_helmet", 2700)
def k_head(m):
    put(m, lathe([(.30, -.12), (.31, -.06), (.17, .0), (.13, .05), (.18, .09), (.13, .13), (.18, .17), (.16, .22)], 14, 70), "brass", BRASS)
    f = join(KF, ball((0, .435, .43), (.105, .115, .115)), k=.03); soft(m, f, 700, SKIN, "wood", .055, wear=.18)
    for s in (-1, 1):
        M = At(m, flip=s < 0); L.feather(M, .74, (.03, .305, .47), (4, 24, -98), "FBF1DC", n=7, dip=None, bend=.30)                                                         # the moustache
        q, n = onto(KF, [(s * x, y, 1.2) for x, y in ((.07, .735), (.20, .775), (.34, .735))], (0, 0, -1)); put(m, tube(q + n * .035, [.040, .068, .026], 7, 6, crease=120), "plush", "E9DBBE")
        put(m, placed(hoop(.150, .030, 14, 5), (s * .185, .570, .405), (82, s * 14, 0)), "brass", BRASS); put(m, placed(hoop(.06, .03, 8, 4), (s * .47, .50, .0), (0, 0, 90)), "brass", BRASS)
    put(m, tube([(-.05, .60, .43), (0, .625, .455), (.05, .60, .43)], [.024], 5, 4), "brass", BRASS); mark(m, KF, oval(0, .225, .055, .050), .012, NIGHT, "clay", 40, .018)                    # shhh
    P, T = (0, .835, -.02), (-17, 0, 0); G = At(m, P, T); L.shade(m, P, .88, .66, T, L.GLASS, 16, bulb=False); prof = np.array([(.88, .02), (.86, .12), (.65, .435), (.28, .62)])
    for k in range(16): a = (k + .5) * TAU / 16; put(G, tube([(np.sin(a) * r * .985, y + .008, np.cos(a) * r * .985) for r, y in prof], [.026, .026, .022, .012], 4, 3, crease=100), "ceramic", "4FB384")
    put(G, lathe([(.15, .60), (.17, .68), (.09, .72), (.07, .80), (.12, .86), (.10, .95), (0, .98)], 10, 60), "brass", BRASS)
    for k in range(5): put(m, knob((.70, .74 - k * .085, .30), .032, 5, 3), "brass", BRASS)
    put(m, lathe([(0, 0), (.075, .03), (.055, .12), (.02, .17), (0, .18)], 8, 70) if 0 else placed(lathe([(0, 0), (.075, .03), (.055, .12), (.02, .17), (0, .18)], 8, 70), (.70, .17, .30)), "wood", CREST)
@piece("toy_keeper_eyes", 420)
def k_eyes(m):
    for s in (-1, 1): mark(m, KF, oval(s * .185, .570, .128, .128), .016, "FFDF8E", "glow", 70, .03); mark(m, KF, oval(s * .170, .560, .048, .066), .028, NIGHT, "clay", 30, .016)
    r = lathe([(.84, 0), (0, .20)], 16, 80); n = np.where(((r[1][:, 1] > 0))[:, None], -r[1], r[1]); tri = np.array(r[2]); v = np.array(r[0]); c = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]); tri[c[:, 1] > 0] = tri[c[:, 1] > 0][:, ::-1]; m.add(placed((v, n, tri), (0, .845, -.02), (-17, 0, 0)), "glow", LAMP)
@piece("toy_keeper_arm", 420)
def k_arm(m): sleeve(m, NAVY, 1.2, BRASS, top=BRASS)
@piece("toy_keeper_fist", 780)
def k_fist(m): glove(m, "F3E6D0", 1.18, "EBD9B0", NAVY, BRASS, button=BRASS)
@piece("toy_keeper_spade", 700)
def k_bell(m):
    put(m, lathe([(0, -.56), (.10, -.53), (.11, -.44), (.055, -.38), (.060, .5), (.055, 1.30)], 8, 60), "wood", WAL)
    for y in (.02, .20): put(m, hoop(.066, .030, 8, 4, (0, y, 0)), "leather", CREST)
    put(m, lathe([(0, 1.28), (.55, 1.29), (.58, 1.35), (.55, 1.41), (.44, 1.42)], 16, 60), "wood", "43282E"); put(m, lathe([(.51, 1.42), (.52, 1.47), (.48, 1.66), (.34, 1.85), (.12, 1.94), (0, 1.95)], 16, 70), "brass", BRASS); put(m, hoop(.515, .035, 16, 4, (0, 1.47, 0)), "brass", "F0C060"); put(m, lathe([(.06, 1.93), (.055, 2.02), (.13, 2.03), (.14, 2.08), (.07, 2.14), (0, 2.15)], 10, 60), "wood", CREST)
@piece("toy_keeper_shield", 420)
def k_ledger(m):
    R = euler((0, 0, -90)); L.book(m, (.86, .22, 1.08), (-.11, 0, 0), 0, PINE, clasp=True, bands=2, R=R, n=4); put(m, L.both_sides(L.ribbon([(.0, -.40, .26), (.02, -.56, .27), (.05, -.72, .25)], (1, 0, 0), .13)), "felt", CREST)
@piece("toy_lb_worm", 1900)
def k_worm(m):
    """Who really runs the library."""
    for i in range(4, -1, -1):
        c = np.array([0, .27 + max(.42 - i * .24, 0) - .01 * i, .10 - i * .30]); r = .29 - i * .025; put(m, knob(c, (r, r * .92, r * .95), 10, 6), "plush", ("8DA62C", "708F2C")[i % 2])
        for s in (-1, 1): put(m, knob(c + (s * r * .7, -r * .75, .02), (.075, .055, .09), 6, 3), "leather", WINE)
    f = join(ball((0, 1.0, .18), (.38, .35, .35)), twin(ball((.15, .88, .36), (.16, .13, .15))), k=.08); soft(m, f, 340, "9DB635", "plush", .06); eyes(m, f, .155, 1.06, .046, 1.35, n=44); brow(m, f, .155, 1.21, .07, .03, .020); glasses(m, (.155, 1.06, .53), .118, .022); mark(m, f, lambda p: np.abs(p[:, 1] - .85 - 1.2 * p[:, 0] ** 2) + np.maximum(0, np.abs(p[:, 0]) - .09) - .016, .012, NIGHT, "clay", 40, .016)
    for s in (-1, 1): put(m, tube([(s * .12, 1.30, .14), (s * .16, 1.42, .12), (s * .22, 1.50, .16)], [.022], 4, 4, crease=100), "wood", "5E7A26"); put(m, knob((s * .22, 1.52, .16), .055, 7, 4), "knit", CREST)
    L.book(m, (.42, .13, .56), (0, .50, .46), 90, WINE, bands=1, n=2)

# --- Mister Blotch --------------------------------------------------------------------------------------------------------------------------
WET, SHINE_, CUP = "3F54B8", "9DB0F4", "86BCC4"
def wet(m, f, n, h=.055, c=WET, box=BOX): soft(m, f, n, c, "ceramic", h, box=box, high=.30, wear=.08)
@piece("toy_blotch_keep", 1900)
def b_keep(m):
    put(m, L.brick((1.72, .18, 1.72), (0, .09, 0), .06), "ceramic", "5E98A6"); put(m, L.brick((1.58, .64, 1.58), (0, .46, 0), .14), "ceramic", CUP, high=.35); put(m, L.brick((1.44, .40, 1.604), (0, .37, 0), .05), "ceramic", "4A62B8"); put(m, L.brick((1.604, .40, 1.44), (0, .37, 0), .05), "ceramic", "4A62B8")
    put(m, lathe([(.76, .76), (.70, .82), (.62, .88), (.74, .92), (.76, 1.00), (.66, 1.05), (.56, 1.02)], 18, 60), "brass", BRASS)
    put(m, L.brick((.96, .50, .05), (0, .42, .80), .02), "brass", BRASS); put(m, L.brick((.86, .40, .05), (0, .42, .815), 0), "paper", SHEET)
    q = lambda p, r: m.add(placed(L.fan(np.c_[np.cos(np.arange(9) * TAU / 9) * r, np.sin(np.arange(9) * TAU / 9) * r, np.zeros(9)], (0, 0, .004)), (*p, .846)), "clay", INK); q((-.16, .46), .105); q((.03, .36), .045); q((.12, .47), .03); stroke(m, [(-.09, .40, .847), (-.10, .34, .847), (-.18, .29, .847)], (0, 0, 1), [.09, .06, .02], INK); lines(m, [([(.20, y, .846), (.36, y, .846)], (0, 0, 1), .025) for y in (.50, .43, .36)])
    col = turned([(0, .90), (.58, .92), (.46, 1.10), (.36, 1.40), (.42, 1.72), (0, 1.75)], round=.03); dr = [lockb(a, l) for a, l in ((.62, .42), (1.25, .24), (2.5, .5), (3.5, .30), (4.6, .46), (5.55, .28))]; wet(m, join(col, ring((0, 1.02, 0), .62, .075), *dr, k=.06), 760, .06)
def lockb(a, l): d = np.array([np.sin(a), 0, np.cos(a)]); return join(pill(d * .55 + (0, 1.04, 0), d * .80 + (0, .94, 0), .07, .08), pill(d * .80 + (0, .94, 0), d * .845 + (0, .94 - l, 0), .06, .095), k=.05)
BB = join(ball((0, -.06, 0), (.64, .60, .57)), ball((0, -.42, .02), (.62, .34, .58)), k=.12)
@piece("toy_blotch_chest", 1500)
def b_chest(m):
    wet(m, BB, 560, .065); mark(m, BB, oval(-.30, .20, .15, .075, tilt=.5), .008, SHINE_, "ceramic", 40, .03); mark(m, BB, oval(-.47, .02, .045, .07), .008, SHINE_, "ceramic", 20, .02)
    c = fluted([(.50, .36), (.56, .30), (.62, .34), (.42, .54), (.36, .52)], 18, lambda a, y, r: .035 * np.cos(a * 9), 60); put(m, c, "paper", SHEET, deep=.6)
    at = lambda x, y, l=.05: (lambda q, n: q + n * l)(*lay(BB, (x, y, 1.2))); put(m, placed(slab([(.09, .09), (-.09, .09), (-.065, -.08), (.065, -.08)], .05, .02), at(0, .27, .06), (-22, 0, 0)), "felt", WINE)
    T = np.array([at(0, .20), at(.02, .05), at(.05, -.18), at(.06, -.36)]); put(m, L.both_sides(L.ribbon(T, (0, .1, 1), [.12, .19, .25, .05])), "felt", CREST); put(m, L.both_sides(L.ribbon(T[1:3] + (0, 0, .012), (0, .1, 1), [.05, .06])), "felt", BRASS)                      # the tie is beyond saving
def little(s):
    @piece(f"toy_blotch_tower{s}", 560)
    def f(m):
        g = join(ball((0, .13, 0), (.29, .26, .27)), lock([(0, .28, 0), (s * .03, .46, 0), (s * .12, .58, 0), (s * .21, .57, 0)], [.17, .10, .06, .025]), k=.06); wet(m, g, 260, .05, "5268C8")
        for x in (-1, 1): mark(m, g, oval(x * .10, .17, .060, .080, top=.215), .014, "FFF3CF", "clay", 30, .022); mark(m, g, oval(x * .09, .165, .026, .040, top=.205), .024, NIGHT, "clay", 14, .012)
        mark(m, g, lambda p: np.abs(p[:, 1] - .055 - .9 * p[:, 0] ** 2) + np.maximum(0, np.abs(p[:, 0]) - .07) - .013, .012, NIGHT, "clay", 26, .015)
for s_ in (1, -1): little(s_)
BH = join(ball((0, .46, 0), (.70, .62, .62)), lock([(0, .74, -.02), (-.10, 1.18, -.06), (.06, 1.52, -.10), (.40, 1.64, -.12), (.60, 1.48, -.12)], [.50, .33, .22, .13, .05]), k=.12)
@piece("toy_blotch_helmet", 2300)
def b_head(m):
    """The comma: round below, its tail in the air."""
    wet(m, join(BH, ball((.66, 1.27, -.12), (.075, .10, .075))), 900, .065, box=((-1.3, -.5, -1.2), (1.3, 2.2, 1.2))); mark(m, BH, oval(-.36, .90, .17, .085, tilt=.6), .010, SHINE_, "ceramic", 46, .03); mark(m, BH, oval(-.55, .68, .05, .08), .010, SHINE_, "ceramic", 22, .02)
    u = lambda p: p[:, 1] - 1.0 * (p[:, 0] - .02) ** 2; M = lambda p: np.maximum(np.maximum(u(p) - .345, .345 - .23 * np.sqrt(np.clip(1 - (p[:, 0] / .43) ** 2, 0, 1)) - u(p)), np.abs(p[:, 0]) - .43); mark(m, BH, M, .012, "1E1838", "clay", 150, .030)
    tri = np.abs(((p0 := lambda p: p[:, 0] / .125 + .25)(np.zeros((1, 3))) % 1)); teeth = lambda p: np.maximum(np.maximum(u(p) - .350, .350 - .115 * (1 - .55 * np.abs(((p[:, 0] / .135 + .5) % 1) - .5) * 2) * np.sqrt(np.clip(1.15 - (p[:, 0] / .40) ** 2, 0, 1)) - u(p)), np.abs(p[:, 0]) - .37); mark(m, BH, teeth, .026, SHEET, "paper", 170, .020)                        # a grin torn from a page
    for s in (-1, 1): q, n = onto(BH, [(s * x, y, 1.4) for x, y in ((.08, .80 - .03 * s), (.22, .90 - .02 * s), (.38, .915 + .05 * s))], (0, 0, -1)); put(m, tube(q + n * .02, [.048, .058, .022], 6, 6, crease=120), "clay", "1E1838")
@piece("toy_blotch_eyes", 420)
def b_eyes(m):
    for s, r, y in ((-1, .110, .64), (1, .145, .655)): t = y + r * .55; mark(m, BH, oval(s * .235, y, r, r * 1.15, top=t), .016, "FFEFC0", "glow", 80, .028); mark(m, BH, oval(s * .215, y - .005, r * .48, r * .66, top=t - .01), .028, NIGHT, "clay", 34, .016)
@piece("toy_blotch_arm", 260)
def b_arm(m): wet(m, join(ball((0, 0, 0), .20), pill((0, .02, 0), (0, .26, 0), .16, .13), k=.05), 230, .055)
@piece("toy_blotch_fist", 760)
def b_fist(m):
    wet(m, pill((0, 0, 0), (0, .22, 0), .13, .13), 120, .05); put(m, placed(lathe([(.17, 0), (.24, .02), (.25, .13), (.14, .15)], 12, 60), (0, .17, 0)), "paper", SHEET); put(m, disc((0, .245, .245), (0, 0, 1), .045, .018, 8), "brass", BRASS)
    wet(m, join(ball((0, .42, 0), (.19, .15, .16)), *[pill((x, .46, z), (x * 1.3, .61 - abs(x) * .3, z), .075, .07) for x, z in ((-.115, 0), (0, .02), (.115, 0))], pill((0, .37, .12), (0, .47, .22), .065, .06), k=.035), 330, .04)
@piece("toy_blotch_spade", 620)
def b_pen(m):
    put(m, lathe([(0, -.56), (.09, -.52), (.10, -.42), (.06, -.38), (.075, .2), (.11, .95)], 9, 60), "wood", CREST); put(m, lathe([(.125, .93), (.16, .96), (.15, 1.16), (.17, 1.20), (.13, 1.24)], 10, 60), "brass", BRASS); put(m, hoop(.09, .025, 9, 4, (0, .45, 0)), "brass", BRASS)
    put(m, slab([(.15, 1.18), (.34, 1.50), (.30, 1.72), (.10, 2.16), (0, 2.36), (-.10, 2.16), (-.30, 1.72), (-.34, 1.50), (-.15, 1.18)], .060, .03, .03), "brass", "EDC062")
    for s in (-1, 1): stroke(m, [(0, 1.58, s * .098), (0, 1.80, s * .098), (0, 2.24, s * .070)], (0, 0, 1), .030); put(m, disc((0, 1.55, s * .085), (0, 0, 1), .060, .012, 9), "clay", NIGHT)
    put(m, placed(lathe([(0, -.15), (.12, -.08), (.13, .03), (.05, .17), (0, .22)], 9, 100), (0, 2.40, 0), (180, 0, 0)), "ceramic", WET)
@piece("toy_blotch_shield", 560)
def b_cork(m):
    g = lambda q: placed(q, turn=(0, 0, -90)); put(m, g(lathe([(0, -.16), (.48, -.15), (.53, -.10), (.60, .10), (.57, .15), (0, .16)], 16, 50)), "wood", "C08A52"); put(m, g(hoop(.555, .045, 16, 4, (0, -.02, 0))), "brass", BRASS)
    for i in range(5): a = i * 1.9; put(m, knob((.158, np.sin(a) * .40, np.cos(a) * .40), (.012, .05, .035), 5, 3), "wood", "8A5836")
    put(m, knob((.15, .04, .0), (.045, .22, .20), 10, 5), "ceramic", WET); put(m, knob((.15, -.20, .13), (.035, .07, .06), 7, 4), "ceramic", WET); put(m, tube([(.17, .0, .10), (.17, -.12, .13), (.17, -.24, .06)], [.09, .06, .02], 5, 5, crease=100), "ceramic", WET)
@piece("toy_lb_puddle", 700)
def b_puddle(m):
    f = join(ball((0, 0, 0), (.95, .24, .95)), *[ball((np.sin(a) * .88, -.01, np.cos(a) * .88), (.30 + .07 * np.sin(i * 2.3), .13, .30)) for i, a in enumerate(np.arange(9) * TAU / 9)], k=.07); f = both(f, lambda p: -p[:, 1] - .02, k=.0); wet(m, f, 460, .075)
    for x, z, r in ((-.30, .20, .20), (.35, -.25, .13), (.25, .42, .10)): put(m, knob((x, .20, z), (r, .07, r * .9), 9, 4), "ceramic", "5E75D2"); put(m, knob((x - r * .3, .25, z + r * .1), (r * .35, .022, r * .2), 6, 3), "ceramic", SHINE_)
@piece("toy_lb_comma", 700)
def b_comma(m):
    f = join(ball((0, .74, 0), (.41, .40, .37)), lock([(.12, .55, 0), (.24, .34, 0), (.12, .14, 0), (-.16, .06, 0)], [.26, .17, .10, .04]), k=.06); wet(m, f, 420, .05); mark(m, f, oval(-.17, .98, .10, .05, tilt=.5), .010, SHINE_, "ceramic", 22, .022)
    for s in (-1, 1): mark(m, f, oval(s * .13, .78, .075, .098, top=.835), .014, "FFF3CF", "clay", 34, .024); mark(m, f, oval(s * .12, .775, .034, .054, top=.825), .024, NIGHT, "clay", 16, .013)
    mark(m, f, lambda p: np.abs(p[:, 1] - .62 - .6 * p[:, 0] ** 2) + np.maximum(0, np.abs(p[:, 0]) - .09) - .015, .012, NIGHT, "clay", 34, .016)
