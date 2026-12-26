"""The Whispering Stacks' other two masters. Lord Foldington: a pop-up castle, all of him cut from cardboard, a stage for a belly and the gate for a
mouth. Inspector Overdue: a returns box on a cart, a long nose under a small cap, a rubber stamp for a hammer. As in boss_foldington_look.gd and boss_overdue_look.gd."""
from foes_library_kit import *
from shapes import _len
def rect(w, h, x=0, y=0): return [(x - w / 2, y - h / 2), (x + w / 2, y - h / 2), (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)]
def flat(m, pts, z, c, mat="paper"): p = np.array(pts, float); m.add(L.fan(np.c_[p, np.full(len(p), z)], (*p.mean(0), z), (0, 0, 1)), mat, c)
# --- Lord Foldington ------------------------------------------------------------------------------------------------------------------------
ROSE, ROSE2, ROOF = "DB8C9C", "B9687E", "3E5C9A"
def gable(m, w, h, x, y, z, c=ROOF, half=.035):
    card(m, [(x - w / 2, y), (x + w / 2, y), (x, y + h)], c, z, half); lines(m, [([(x - w * k, y + h * v, z + half + .012), (x + w * k, y + h * v, z + half + .012)], (0, 0, 1), .024) for k, v in ((.33, .20), (.22, .42))], "7C96CC")
@piece("toy_fold_keep", 1900)
def f_keep(m):
    spring(At(m, (0, 0, -.05)), .90, 1.50, .125, .040); L.opened(m, 2.44, (0, .10, 0), paper=PAGE, lines=5, color=WINE, n=4)
    for s in (-1, 1):
        card(m, rect(.68, .72, s * .62, .56), ROSE2, -.26, .04)
        for i in range(3): card(m, rect(.15, .18, s * (.40 + i * .22), .98), ROSE2, -.26, .04, rim=.025)
        flat(m, np.array(arch(.20, .34)) + (s * .66, .42), -.21, NIGHT)
        for i in range(3): a = np.arange(8) * TAU / 8; card(m, np.c_[s * (.56 + i * .24) + np.cos(a) * .22, .36 + np.sin(a) * .24], (PINE, MOSS, PINE)[i], .56 - .15 * i, .03, rim=.03)
    for i in range(3): put(m, L.brick((.94 - i * .15, .13, .32), (0, .27 + i * .12, .46 - i * .18), 0), "paper", (SHEET, BRASS)[i % 2])
    put(m, L.brick((.76, .72, .50), (0, .60, -.10), .03), "paper", ROSE)
MOSS = L.MOSS
@piece("toy_fold_chest", 2300)
def f_chest(m):
    put(m, L.brick((1.20, 1.04, .06), (0, -.02, -.20), 0), "paper", "6FA3C8"); put(m, L.brick((1.24, .12, .66), (0, -.54, .08), .02), "wood", WALNUT)
    put(m, disc((.25, .22, -.16), (0, 0, 1), .16, .015, 12), "paper", "F0C24A"); [put(m, knob((-.26 + d * .12, .20 + e, -.15), (r, r * .8, .03), 8, 4), "paper", SHEET) for d, e, r in ((-1, 0, .09), (0, .04, .12), (1, 0, .09))]
    for y, z, c, h in ((-.38, -.04, "3F78A8", .16), (-.43, .12, PINE, .11)): x = np.linspace(-.52, .52, 13); top = y + h + .045 * np.abs(np.sin(np.arange(13) * np.pi / 2)); q = [((x[k], -.52, z), (x[k + 1], -.52, z), (x[k + 1], top[k + 1], z), (x[k], top[k], z), (0, 0, 1)) for k in range(12)]; put(m, L.quads(q), "paper", c)
    card(m, [(-.22, -.10), (-.13, -.27), (.17, -.27), (.26, -.10)], "9A6240", -.10, .02, rim=.02); put(m, L.brick((.026, .36, .026), (.02, .06, -.10), 0), "wood", WALNUT); card(m, [(.05, -.07), (.24, -.07), (.05, .22)], CREST, -.09, .015, rim=.02); card(m, [(-.01, -.07), (-.15, -.07), (-.01, .14)], SHEET, -.09, .015, rim=.01)
    for s in (-1, 1):
        for i in range(3): put(m, lathe([(.085, -.50), (.075, -.20), (.055, -.12), (.080, .40)], 7, 80) if 0 else placed(lathe([(.090, -.50), (.080, -.22), (.058, -.12), (.082, .40)], 7, 80), (s * (.50 - i * .085), 0, .22 - i * .02)), "felt", (WINE, "A83C54")[i % 2])
        put(m, tube([(s * .60, -.10, .28), (s * .42, -.15, .32), (s * .27, -.10, .24)], [.030], 5, 4), "knit", BRASS); card(m, rect(.22, 1.10, s * .62, -.02), ROSE, .32, .05); put(m, L.brick((.27, .10, .15), (s * .62, -.53, .32), .015), "brass", BRASS)
    for i in range(5): x = (i - 2) * .235; card(m, [(x - .125, .44), (x - .11, .28), (x, .16), (x + .11, .28), (x + .125, .44)], (CREST, WINE)[i % 2], .30, .025, edge=BRASS, rim=.028)
    card(m, rect(1.50, .24, 0, .53), ROSE, .33, .055); put(m, L.brick((1.56, .07, .17), (0, .67, .33), .015), "brass", BRASS); m.add(merged([placed(L.fan(np.c_[outline("star", .085, 5, .5), np.zeros(10)], (0, 0, .02)), (x, .53, .40)) for x in (-.5, 0, .5)]), "brass", BRASS)
    for i in range(6): put(m, knob(((i - 2.5) * .19, -.45, .36), (.055, .05, .05), 7, 4), "clay", "FFE6A0")
def turret(s):
    @piece(f"toy_fold_tower{s}", 420)
    def f(m):
        x = s * .10; put(m, L.brick((.40, .10, .30), (x, -.10, 0), .02), "paper", ROSE2); card(m, rect(.46, .86, x, .30), ROSE, 0, .05); card(m, rect(.58, .15, x, .74), ROSE2, .01, .06, rim=.028); flat(m, np.array(arch(.16, .30)) + (x, .28), .062, NIGHT); flat(m, np.array(arch(.10, .22)) + (x, .31), .068, LAMP); lines(m, [([(x + a, y, .062), (x + a + .10, y, .062)], (0, 0, 1), .022) for a, y in ((-.19, .10), (.08, .02), (.09, .56), (-.18, .60))], ROSE2)
        gable(m, .68, .60, x, .80, 0); put(m, L.brick((.035, .40, .035), (x, 1.52, 0), 0), "wood", WALNUT); card(m, [(x + .02, 1.50), (x + .36, 1.59), (x + .02, 1.71)], BRASS, 0, .015, rim=.02)
for s_ in (1, -1): turret(s_)
@piece("toy_fold_helmet", 1900)
def f_head(m):
    put(m, L.brick((.40, .34, .18), (0, -.05, -.02), .03), "paper", SHEET); card(m, rect(1.40, .88, 0, .56), ROSE2, -.12, .045); [card(m, rect(.19, .24, (i - 2) * .30, 1.09), ROSE2, -.12, .045, rim=.028) for i in range(5)]
    gable(m, .92, .84, 0, 1.02, -.02, half=.04); put(m, knob((0, 1.90, -.02), .085, 9, 6), "brass", BRASS); m.add(placed(L.fan(np.c_[outline("star", .15, 5, .5), np.zeros(10)], (0, 0, .04)), (0, 1.30, .032)), "brass", BRASS)
    card(m, rect(1.18, .98, 0, .50), ROSE, .06, .06); [card(m, rect(.27, .21, (i - 1) * .42, 1.07), ROSE, .06, .06) for i in range(3)]; put(m, L.brick((1.26, .075, .19), (0, .955, .06), .015), "brass", BRASS)
    lines(m, [([(x, y, .132), (x + .13, y, .132)], (0, 0, 1), .026) for x, y in ((-.54, .20), (-.46, .11), (.38, .16), (.42, .07), (-.10, .88))], ROSE2)
    g = np.array(arch(.52, .44, 7)); flat(m, g * (1.16, 1.10) + (0, .02), .131, SHEET); flat(m, g + (0, .02), .137, NIGHT); [put(m, placed(slab([(-.055, 0), (0, -.15), (.055, 0), (0, .03)], .02, 0), ((i - 1) * .135, .40 - .03 * abs(i - 1), .160)), "paper", SHEET) for i in range(3)]; put(m, L.brick((.40, .035, .05), (0, .055, .155), 0), "felt", CREST)
    put(m, L.brick((.19, .31, .07), (0, .60, .20), .02, (-16, 0, 0)), "wood", OCHRE); lines(m, [([(-.08, y, .243 + (.60 - y) * -.29 * -1), (.08, y, .243 + (.60 - y) * .29)], (0, .2, 1), .018) for y in (.52, .60, .68)], WALNUT)
    for s in (-1, 1):
        put(m, tube([(s * .03, .47, .20), (s * .20, .43, .21), (s * .38, .45, .19), (s * .47, .54, .17), (s * .40, .61, .17), (s * .34, .55, .17)], [.050, .070, .055, .040, .030, .015], 7, 11, crease=120), "plush", "6E2438")                 # moustache
        flat(m, np.array(arch(.33, .38, 7)) + (s * .29, .525), .131, BRASS); put(m, L.brick((.37, .045, .10), (s * .29, .520, .165), 0), "wood", WALNUT); put(m, L.brick((.40, .10, .13), (s * .28, .895, .17), .02, (0, 0, s * 15)), "paper", ROOF)
@piece("toy_fold_eyes", 160)
def f_eyes(m):
    """Two windows, somebody is in."""
    for s in (-1, 1):
        flat(m, np.array(arch(.26, .33, 7)) + (s * .29, .545), .138, "FFE6A0", "glow"); a = np.arange(12) * TAU / 12; flat(m, np.c_[s * .265 + np.cos(a) * .052, .655 + np.sin(a) * .075], .146, NIGHT, "clay"); flat(m, np.c_[s * .265 + .018 + np.cos(a) * .017, .685 + np.sin(a) * .02], .152, "FFF6E6", "clay")
def pleat(m, n, y0, y1, w=.15): y = np.linspace(y0, y1, n + 1); z = lambda i: (.13, -.13)[i % 2]; fold(m, [[(-w, y[i], z(i)), (w, y[i], z(i)), (w, y[i + 1], z(i + 1)), (-w, y[i + 1], z(i + 1))] for i in range(n)], SHEET); lines(m, [([(-w, y[i], z(i) * 1.02), (w, y[i], z(i) * 1.02)], (0, 0, 1 if z(i) > 0 else -1), .05) for i in range(n + 1)], ROSE2, "paper")
@piece("toy_fold_arm", 160)
def f_arm(m): pleat(m, 6, -.06, .27)
@piece("toy_fold_fist", 420)
def f_fist(m):
    pleat(m, 5, -.03, .23); put(m, L.brick((.40, .10, .32), (0, .27, 0), .02), "paper", ROOF); put(m, placed(slab([(-.17, -.14), (.17, -.14), (.20, .06), (.14, .15), (-.14, .15), (-.20, .06)], .085, .03), (0, .45, 0)), "paper", SHEET)
    for x in (-.125, 0, .125): put(m, placed(slab([(-.050, -.10), (.050, -.10), (.048, .08), (0, .12), (-.048, .08)], .070, .02), (x, .66 - abs(x) * .3, 0), (0, 0, -x * 90)), "paper", SHEET)
    put(m, placed(slab([(-.05, -.10), (.05, -.10), (.045, .08), (0, .11), (-.045, .08)], .07, .02), (.23, .50, .03), (0, 0, -52)), "paper", SHEET)
@piece("toy_fold_spade", 900)
def f_sun(m):
    put(m, L.brick((.13, 1.85, .10), (0, .37, 0), .02), "wood", "A3683F"); [put(m, L.brick((.15, .07, .12), (0, y, 0), 0), "paper", CREST) for y in (-.05, .22)]
    a = np.arange(24) * TAU / 24; r = np.where(np.arange(24) % 2 == 0, .92, .60); put(m, placed(slab(np.c_[np.sin(a) * r, np.cos(a) * r][::-1], .035, .0), (0, 1.62, 0)), "paper", "E08A3C"); put(m, disc((0, 1.62, 0), (0, 0, 1), .54, .065, 20), "paper", "F2BE46"); put(m, disc((0, 1.62, 0), (0, 0, 1), .44, .085, 18), "paper", "F9D777")
    for z in (-1, 1):
        w = At(m, (0, 1.62, 0), (0, 0 if z > 0 else 180, 0))
        for s in (-1, 1): stroke(w, [(s * .24, .10, .092), (s * .16, .045, .092), (s * .08, .10, .092)], (0, 0, 1), .034); put(w, disc((s * .25, -.06, .088), (0, 0, 1), .06, .006, 8), "paper", "E9965A")
        stroke(w, [(-.13, -.12, .092), (-.05, -.17, .092), (.05, -.17, .092), (.13, -.12, .092)], (0, 0, 1), .034)
@piece("toy_fold_shield", 420)
def f_moon(m):
    a = np.linspace(-1.95, 1.95, 15); C = np.c_[0 * a, np.sin(a) * .46, .14 - np.cos(a) * .46]; put(m, tube(C, list(.03 + .19 * np.cos(a * .78)), 8, 14, flat=.42, up=(1, 0, 0), crease=100), "paper", "CDD6EC"); st = lambda x, q: placed(placed(slab(outline("star", .19, 5, .5), .035, .0), turn=(0, 90, 0)), (x, .04, .22)); put(m, st(0, 0), "brass", BRASS); put(m, tube([(0, .42, .20), (0, .22, .22)], [.014], 4, 2), "knit", SHEET)
    for y, z in ((.10, -.27),): stroke(m, [(.10, y + .0, z - .07), (.105, y - .05, z), (.10, y, z + .07)], (1, 0, 0), .035); stroke(m, [(.09, -.12, z + .02), (.095, -.15, z + .08), (.085, -.12, z + .13)], (1, 0, 0), .030)
@piece("toy_lb_plane", 1500)
def f_plane(m): paper_plane(At(m, (0, 0, 0), size=.95), ROSE2, NAVY)

# --- Inspector Overdue ----------------------------------------------------------------------------------------------------------------------
COAT, LIGHT, FACEC = "3C7C8A", "5B9DA8", "E9B78C"
@piece("toy_late_keep", 2300)
def o_keep(m):
    spring(m, 1.02, 1.85, .25, .052)
    for x in (-1, 1):
        for z in (-.50, .50):
            W = At(m, (x * .80, .28, z), (0, 0, 90)); put(W, lathe([(.16, -.08), (.28, -.07), (.30, 0), (.28, .07), (.16, .08)], 14, 60), "leather", "43282E"); put(W, lathe([(0, -.10), (.17, -.09), (.17, .09), (0, .10)], 10, 60), "brass", BRASS); put(W, knob((0, -x * .11, 0), (.06, .04, .06), 7, 4), "wood", CREST)
    put(m, L.brick((1.58, .13, 1.40), (0, .43, 0), .03), "wood", WALNUT); put(m, L.brick((1.64, .12, 1.46), (0, .99, 0), .04), "wood", "A3683F"); put(m, L.brick((1.44, .50, .06), (0, .72, -.45), 0), "wood", "4E2E2A")
    for s in (-1, 1): put(m, L.brick((.12, .52, 1.36), (s * .72, .71, 0), .03), "wood", WALNUT)
    for i in range(7): tall = .34 + .10 * abs(np.sin(i * 2.1)); L.stand(m, (.170, tall, .44), (-.545 + i * .182, .495, .44), (WINE, NAVY, OCHRE, PINE)[(i * 3) % 4], n=2, bands=1 + i % 2, lines=0)
@piece("toy_late_chest", 1300)
def o_chest(m):
    a = np.linspace(0, np.pi, 9); o = [(-.58, -.54), (.58, -.54)] + [(np.cos(t) * .58, .22 + np.sin(t) * .40) for t in a]; put(m, slab(o, .42, .06), "tin", COAT); put(m, L.brick((1.28, .15, .94), (0, -.56, 0), .03), "tin", "2C5F6C"); put(m, hoop(.60, .03, 16, 4) if 0 else L.brick((1.20, .06, .87), (0, -.40, 0), 0), "brass", BRASS)
    put(m, L.brick((.94, .27, .06), (0, .19, .41), 0), "clay", NIGHT); put(m, L.brick((1.04, .09, .24), (0, .365, .48), .02, (17, 0, 0)), "brass", BRASS); put(m, L.brick((1.04, .08, .16), (0, .035, .45), .02), "brass", BRASS); [put(m, L.brick((.08, .32, .13), (s * .49, .20, .44), .015), "brass", BRASS) for s in (-1, 1)]
    L.book(m, (.46, .13, .56), (.06, .11, .52), 78, CREST, bands=1, n=2)                                                                                              # what it caught last
    put(m, L.brick((.48, .40, .05), (-.23, -.20, .435), .015), "paper", SHEET); put(m, L.brick((.50, .11, .07), (-.23, -.035, .435), .015), "felt", CREST); m.add(merged([placed(L.fan(np.array(rect(.085, .070)) @ np.eye(2, 3), (0, 0, .001), (0, 0, 1)), (-.36 + (i % 3) * .13, -.17 - (i // 3) * .12, .464)) for i in range(5)]), "clay", INK)
    stroke(m, [(-.07, -.32, .465), (.02, -.24, .465)], (0, 0, 1), .03, CREST); stroke(m, [(-.07, -.24, .465), (.02, -.32, .465)], (0, 0, 1), .03, CREST)
    for y in (-.10, -.30): put(m, disc((.30, y, .43), (0, 0, 1), .070, .025, 10), "brass", BRASS)
@piece("toy_late_open", 900)
def o_open(m):
    for i in range(6): L.book(m, (.36, .12, .44), (np.sin(i * 2.4) * .34, .16 - i * .13, .64 + .10 * np.sin(i * 1.3) + i * .03), 0, (WINE, NAVY, OCHRE, PINE)[i % 4], bands=1, n=2, lines=0, R=euler((40 + i * 7, i * 63, 17 * np.sin(i * 3))))
    for i in range(5): L.sheet(m, .26, .32, (np.cos(i * 1.9) * .5, .05 - i * .12, .68 + .07 * i), i * 46, SHEET, lines=0, tilt=(52, 12))
for f_, s_ in enumerate((1, -1)):
    @piece(f"toy_late_tower{s_}", 420)
    def o_spike(m, first=f_):
        put(m, knob((0, -.03, 0), (.28, .15, .26), 10, 5), "felt", COAT); put(m, lathe([(0, .02), (.28, .04), (.29, .09), (.06, .13), (.025, .16), (.022, .80), (0, .92)], 10, 60), "brass", BRASS)
        for i in range(6): put(m, L.brick((.42, .055, .32), (np.sin(i * 2) * .04, .19 + i * .085, np.cos(i * 3) * .03), 0, (6 * np.sin(i * 1.7), i * 43 + first * 57, 6 * np.cos(i * 2.3))), "paper", (SHEET, "E9A08C", PAGE)[(i + first) % 3])
OF = join(ball((0, .60, 0), (.37, .44, .36)), ball((0, .30, .07), (.31, .22, .29)), k=.10)
@piece("toy_late_helmet", 2500)
def o_head(m):
    put(m, coil(.15, .040, 3.5, .26, 30, 5) if 0 else placed(coil(.15, .040, 3.5, .26, 30, 5), (0, -.10, 0)), "brass", BRASS); f = join(OF, pill((0, .52, .30), (0, .44, .82), .105, .055), twin(ball((.38, .55, -.02), (.055, .11, .085))), k=.045); soft(m, f, 720, FACEC, "felt", .055, wear=.16); put(m, knob((0, .435, .86), (.095, .085, .09), 9, 6), "felt", "D8664E")
    for s in (-1, 1):
        soft(m, join(ball((s * .345, .36, .10), (.075, .19, .12)), ball((s * .27, .24, .19), (.08, .09, .10)), k=.06), 110, "5B3530", "plush", .055)                                  # side whiskers
        q, n = onto(OF, [(s * x, y, 1.2) for x, y in ((.055, .765), (.16, .815), (.265, .845))], (0, 0, -1)); put(m, tube(q + n * .035, [.040, .062, .030], 6, 6, crease=120), "plush", "5B3530")
    mark(m, OF, lambda p: np.abs(p[:, 1] - .235 + .10 * p[:, 0]) + np.maximum(0, np.abs(p[:, 0]) - .11) - .017, .012, NIGHT, "clay", 40, .018)
    put(m, placed(hoop(.150, .028, 14, 5), (.175, .665, .335), (84, 20, 0)), "brass", BRASS); put(m, tube([(.32, .62, .28), (.42, .40, .26), (.40, .16, .22), (.28, .02, .20)], [.014], 4, 7), "brass", BRASS)
    C = At(m, (.02, .93, -.02), (-7, 0, -9)); put(C, lathe([(.395, -.04), (.41, .0), (.41, .17), (.395, .19)], 16, 60), "felt", "2C5F6C"); put(C, lathe([(.40, .17), (.56, .33), (.55, .39), (.30, .43), (0, .44)], 16, 70), "felt", COAT); put(C, hoop(.415, .026, 16, 4, (0, .04, 0)), "brass", BRASS); put(C, knob((0, .45, 0), (.06, .035, .06), 7, 3), "brass", BRASS)
    a = np.linspace(-1.25, 1.25, 9); v = [((np.sin(a[k]) * .40, .015, np.cos(a[k]) * .40), (np.sin(a[k + 1]) * .40, .015, np.cos(a[k + 1]) * .40), (np.sin(a[k + 1]) * .60, -.05, np.cos(a[k + 1]) * .62 + .06), (np.sin(a[k]) * .60, -.05, np.cos(a[k]) * .62 + .06), (0, 1, 0)) for k in range(8)]; put(C, L.both_sides(L.quads(v, 80)), "leather", NIGHT)
    put(C, disc((0, .25, .50), (0, .35, 1), .115, .025, 12), "brass", "F0C060"); stroke(C, [(0, .29, .53), (0, .245, .545), (.045, .235, .55)], (0, .35, 1), .026)                 # a clock, past its hour
@piece("toy_late_eyes", 420)
def o_eyes(m):
    for s in (-1, 1): mark(m, OF, oval(s * .175, .665, .098, .110, top=.708), .016, "FFE6A0", "glow", 60, .026); mark(m, OF, oval(s * .165, .655, .046, .066, top=.700), .028, NIGHT, "clay", 30, .015)
@piece("toy_late_arm", 420)
def o_arm(m): sleeve(m, COAT, 1.15, BRASS, top=LIGHT)
@piece("toy_late_fist", 780)
def o_fist(m): glove(m, "F3E6D0", 1.12, "2C5F6C", COAT, BRASS, button=BRASS)
@piece("toy_late_spade", 900)
def o_hammer(m):
    put(m, lathe([(0, -.60), (.14, -.55), (.15, -.42), (.07, -.34), (.065, .5), (.075, 1.15)], 9, 60), "wood", "A3683F"); put(m, lathe([(.10, 1.08), (.20, 1.14), (.20, 1.28), (.12, 1.30)], 10, 60), "brass", BRASS); put(m, L.brick((.80, .48, .92), (0, 1.50, 0), .05), "wood", WALNUT); put(m, L.brick((.86, .11, .98), (0, 1.50, 0), .02), "brass", BRASS)
    put(m, lathe([(.10, 1.72), (.08, 1.80), (.15, 1.88), (.12, 1.98), (0, 2.01)], 10, 80), "wood", CREST)
    for e in (0, 180):
        W = At(m, (0, 1.50, 0), (0, e, 0)); put(W, L.brick((.72, .42, .16), (0, 0, .53), .03), "ceramic", "4A5FC0"); put(W, placed(hoop(.145, .022, 14, 4), (0, 0, .615), (90, 0, 0)), "ceramic", SHINE_); stroke(W, [(0, .09, .620), (0, 0, .620), (.075, -.03, .620)], (0, 0, 1), .034, SHINE_, "ceramic"); lines(W, [([(s * .20, y, .616), (s * .31, y, .616)], (0, 0, 1), .034) for s in (-1, 1) for y in (-.09, 0, .09)], SHINE_, "ceramic")
SHINE_ = "A9B9F6"
@piece("toy_late_shield", 420)
def o_pad(m):
    put(m, L.brick((.20, .72, .62), (0, 0, 0), .04), "leather", "2C5F6C"); put(m, L.brick((.12, .60, .52), (.09, -.01, 0), 0), "paper", SHEET); put(m, L.brick((.28, .12, .66), (.02, .34, 0), .025), "brass", BRASS); lines(m, [([(.156, y, -.18), (.156, y, w)], (1, 0, 0), .040) for y, w in ((.16, .18), (.04, .10), (-.08, .18))], INK); put(m, placed(hoop(.06, .014, 10, 4), (.156, -.19, -.10), (0, 0, 90)), "clay", CREST)
    y = np.linspace(-.30, -1.18, 7); x = lambda i: .17 + (.09 if i % 2 else 0); fold(m, [[(x(i), y[i], -.21), (x(i), y[i], .21), (x(i + 1), y[i + 1], .21), (x(i + 1), y[i + 1], -.21)] for i in range(6)], SHEET); lines(m, [([((x(i) + x(i + 1)) / 2 + .012, (y[i] + y[i + 1]) / 2, -.13), ((x(i) + x(i + 1)) / 2 + .012, (y[i] + y[i + 1]) / 2, .12)], (1, 0, 0), .030) for i in range(6)], INK)
@piece("toy_lb_ticket", 160)
def o_ticket(m):
    put(m, L.brick((.66, .46, .045), (0, 0, 0), .012), "paper", SHEET); put(m, L.brick((.67, .12, .06), (0, .165, 0), 0), "felt", CREST); lines(m, [([(.02, y, .030), (x, y, .030)], (0, 0, 1), .032) for y, x in ((.05, .27), (-.04, .27), (-.13, .17))], INK); put(m, placed(hoop(.088, .016, 10, 4), (-.16, -.04, .028), (90, 0, 0)), "clay", INK); stroke(m, [(-.16, .02, .032), (-.16, -.04, .032), (-.11, -.06, .032)], (0, 0, 1), .022, INK)
@piece("toy_lb_lost", 1100)
def o_lost(m):
    """The book nobody brought back. It is as sorry as everybody else."""
    L.book(m, (.82, .28, 1.02), (0, .80, -.14), 0, WINE, bands=2, n=4, R=np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float), clasp=False); at = lambda x, y, l=.012: np.array([x + .04, y, .14 + l]); m.add(L.both_sides(L.fan(np.array([at(np.cos(t) * .28, .84 + np.sin(t) * .25, .004) for t in np.arange(12) * TAU / 12]), at(0, .84, .004), (0, 0, 1))), "paper", SHEET)
    for s in (-1, 1):
        dab(m, at, s * .115, .87, .042, .058); dab(m, at, s * .115 + .014, .890, .014, .017, "FFF6E6", lift=.018); stroke(m, [at(s * .055, 1.015), at(s * .18, .965)], (0, 0, 1), .034)
        put(m, along([(.05, 0), (.045, 1)], (s * .18, .32, 0), (s * .18, .08, 0), 6), "wood", NIGHT); put(m, knob((s * .18, .07, .06), (.12, .08, .16), 8, 5), "leather", WALNUT); put(m, tube([(s * .40, .74, .05), (s * .54, .70, .12), (s * .62, .84, .16)], [.040], 5, 4), "wood", NIGHT); put(m, knob((s * .63, .90, .17), .085, 8, 5), "felt", SHEET)
    stroke(m, [at(-.08, .72), at(-.03, .75), at(.03, .75), at(.08, .72)], (0, 0, 1), .026); put(m, placed(lathe([(0, -.05), (.03, -.03), (0, .06)], 6, 100), at(.20, .80, .02)), "ceramic", "6FA3E0"); put(m, L.both_sides(L.ribbon([(.30, .36, .02), (.32, .22, .05), (.30, .10, .04)], (0, 0, 1), .10)), "felt", BRASS)
