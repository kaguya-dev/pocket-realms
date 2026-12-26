"""Neon Skyworks' common toys: Blip (a boy's cardboard robot suit), Zipwheel (rides on a pizza), Beam Buzzer (a bumblebee with a camera
eye), Big Lifty (a forklift with dinner forks). Pivots as in game/scripts/future_*_look.gd; Blip hangs on the skeleton's bones."""
from foes_future_kit import *
from shapes import _len

# --- Blip: a box on his head, a tin round his belly, tumble-dryer hoses and two magnets ---------------------------
@piece("foe_f_bot", 3200)
def blip(m):
    t = Toy(m); H = np.array([0, 1.661, .02]); W, T, D = 1.14, .84, .78
    walls, c = dyed(K.brick((W, T, D), H, cut=.03), lambda q: np.where((q[:, 1] > H[1] + T / 2 - .012)[:, None], rgb("6B4A34"), rgb("D9C6A2"))); t(walls, "paper", c, "head")
    for k, (w, d, tilt, y) in enumerate(((W, .30, 50, 0), (D, .36, 28, 90), (W, .32, 24, 180), (D, .36, 40, -90))):       # the four flaps stand up like hair
        out = (D if k % 2 == 0 else W) / 2; f, c = K.card((w * .97, .04, d), (0, 0, d / 2), front="E2CFA8", edge=CARDD); f = placed(f, (0, 0, 0), (-tilt, 0, 0)); f = placed(f, (0, 0, out - .02)); t(placed(f, H + (0, T / 2 - .01, 0), (0, y, 0)), "paper", c, "head")
    t(K.brick((1.04, .74, .07), H + (0, 0, D / 2 + .005), cut=0), "wood", "2A3060", "head")
    for s in (1, -1):
        t(disc(H + (s * (W / 2 + .035), 0, 0), (s, 0, 0), .20, .055, 12), "tin", TIN, "head"); t(disc(H + (s * (W / 2 + .09), 0, 0), (s, 0, 0), .13, .035, 10), "wood", TEAL, "head")
        g = lambda q, s=s: placed(q, H + (s * (W / 2 + .004), -.29, -.18), (0, 90 * s, 0)); t(g(dash([[(-.12, -.07, 0), (-.12, .10, 0)], [(-.19, .03, 0), (-.12, .11, 0), (-.05, .03, 0)], [(.09, -.07, 0), (.09, .10, 0)], [(.02, .03, 0), (.09, .11, 0), (.16, .03, 0)]], .035, (0, 0, 1))), "paper", CORAL, "head")
    t(placed(K.brick((.60, .13, .02), cut=0), H + (.12, -.10, -D / 2 - .005), (0, 0, 32)), "paper", "E9CB8E", "head"); t(placed(K.brick((.60, .13, .02), cut=0), H + (.12, -.10, -D / 2 - .012), (0, 0, -38)), "paper", "F1DCA8", "head")
    coil = np.array([(np.cos(a) * .075, a * .013, np.sin(a) * .075) for a in np.linspace(0, 3.6 * TAU, 23)]) + H + (.12, T / 2 - .06, -.06); t(tube(coil, [.024], 4, crease=95), "tin", TIN, "head"); bulb_ = coil[-1] + (-.07, .02, 0); m.add(knob(bulb_ + (0, .12, 0), (.125, .14, .125), 8, 5), "glow", "FF7FA8", "head"); t(disc(bulb_ + (0, .0, 0), (0, 1, 0), .085, .04, 7), "wood", INKY, "head")
    t(tube([H + p for p in ((-.30, .30, -.10), (-.34, .52, -.08), (-.24, .66, -.02))], [.022], 4, 5, crease=95), "wood", CORAL, "head"); t(tube([H + p for p in ((-.16, .30, .05), (-.12, .54, .08), (-.20, .62, .16))], [.022], 4, 5, crease=95), "wood", SUN, "head")
    t(hose((0, 1.05, 0), (0, 1.27, .01), .17, 2, 9), "tin", TIN, "chest")
    n = 14; prof = [(.10, .455), (.36, .46), (.395, .485), (.37, .53), (.37, 1.02), (.395, 1.055), (.34, 1.09), (.10, 1.09)]; t(rev(prof, n, 50), "tin", TIN, trunk, low=(.42, .7)); me, c = dyed(rev([(.384, .57), (.384, .70), (.384, .77), (.384, .985)], n, 50), lambda q: np.where(((q[:, 1] > .70) & (q[:, 1] < .77))[:, None], rgb(PAPER), rgb(TEAL))); t(me, "paper", c, trunk)
    t(placed(K.brick((.30, .19, .05), cut=0), (0, .885, .385)), "wood", "2A3060", "chest"); m.add(placed(K.brick((.20, .10, .05), cut=0), (0, .885, .40)), "glow", "FFD36B", "chest"); star(t, .075, (.20, .63, .345), (0, 30, 12), SUN, "chest")
    for s, b in ((1, "l"), (-1, "r")):
        t(disc((s * .355, 1.02, 0), (s, 0, 0), .135, .035, 10), "wood", CORAL, "chest"); t(hose((s * .33, 1.03, 0), (s * .76, 1.05, 0), .085, 6, 8), "tin", "B7C3D2", arm(s)); t(disc((s * .775, 1.05, 0), (s, 0, 0), .115, .03, 9), "wood", TEAL, f"hand.{b}")
        q = np.array([(s * x, 1.05, z) for x, z in ((1.05, .155), (.93, .165), (.835, .11), (.805, 0), (.835, -.11), (.93, -.165), (1.05, -.155))])
        t(tube(q, [.068], 6, crease=70), "wood", CORAL, f"hand.{b}"); [t(stick((s * 1.045, 1.05, z), (s * 1.13, 1.05, z), .070, 6), "tin", "E6ECF3", f"hand.{b}") for z in (.155, -.155)]
        t(hose((s * .17, .48, 0), (s * .175, .20, 0), .092, 4, 8), "tin", "B7C3D2", leg(s)); F = both(join(ball((s * .185, .10, .085), (.155, .125, .225)), ball((s * .18, .15, -.02), .135), k=.05), lambda p: .035 - p[:, 1], k=.02); t(cut(F, 190, .045), "felt", TEAL, f"foot.{b}"); t(placed(sole_([(np.sin(a) * .165, np.cos(a) * (.235 if np.cos(a) > 0 else .16)) for a in np.arange(12) * TAU / 12][::-1], 0, .055), (s * .185, 0, .06)), "wood", PAPER, f"foot.{b}")

# --- Zipwheel: the pizza is the wheel --------------------------------------------------------------------------------
@piece("toy_future_scoot_wheel", 700)
def pizza(m):                                                  # rolls round x
    t = Toy(m, (0, 0, 0), (0, 0, -90)); n = 16; w = lambda a: (1 + .035 * np.sin(a * 5) + .02 * np.sin(a * 9), 0); prof = [(.36, -.115), (.43, -.125), (.475, -.05), (.475, .05), (.43, .125), (.36, .115)]; t(rev(prof, n, 80, w), "felt", "C98A48")
    for s in (1, -1):
        me = K.skin([loop(.37, 0, n), loop(.20, .035, 8), loop(0, .04, 1)], 80); t(placed(me, (0, .10 * s, 0), (0, 0, 0) if s > 0 else (180, 0, 0)), "felt", "F2C14E")
        for k, (a, r, d) in enumerate(((.2, .25, .085), (1.5, .27, .08), (2.6, .24, .09), (3.9, .27, .085), (5.1, .25, .08))): t(placed(rev([(d, 0), (d * .85, .035), (0, .04)], 7, 60), (np.sin(a) * r, .125 * s, np.cos(a) * r), (0, 0, 0) if s > 0 else (180, 0, 0)), "felt", "C2453A")
        for k in range(3): a = .85 + k * 2.1; t(placed(K.brick((.16, .02, .04), cut=0), (np.sin(a) * .16, .145 * s, np.cos(a) * .16), (0, 40 * k, 0)), "felt", "5E9C4C")
        t(placed(rev([(.075, 0), (.075, .10), (0, .11)], 8, 50), (0, .10 * s, 0), (0, 0, 0) if s > 0 else (180, 0, 0)), "brass", SUN)
@piece("toy_future_scoot_body", 2700)
def zip_body(m):                                               # origin in the middle of the wheel
    t = Toy(m)
    for s in (1, -1): t(bar(1.02, .20, .045, (s * .255, .36, -.01), 'y'), "wood", "E9C48A"); t(disc((s * .31, 0, 0), (s, 0, 0), .09, .03, 8), "brass", COPPER)
    guard = [(np.sin(a) * .60, np.cos(a) * .60) for a in np.linspace(-1.15, 1.0, 9)]; v = np.array([(x, y, z) for z, y in guard for x in (-.20, .20)]); i = np.array([q for k in range(8) for q in ((2 * k, 2 * k + 2, 2 * k + 1), (2 * k + 1, 2 * k + 2, 2 * k + 3))]); t(K.both_sides(soften(v, i, 80)), "paper", CORAL)
    B = join(ball((0, .90, -.02), (.40, .33, .36)), ball((0, 1.10, 0), (.27, .16, .24)), k=.10); t(cut(B, 420, .065), "felt", "E9A93A", low=(.55, .85))
    t(placed(K.brick((.62, .12, .54), cut=0), (0, .665, -.02)), "wood", INKY); belt = [(np.sin(a) * .405, .90 + .10 * np.sin(a), -.02 + np.cos(a) * .365) for a in np.linspace(0, TAU, 17)]; t(merged([ribbon(np.array(belt), np.array([(np.sin(a), 0, np.cos(a)) for a in np.linspace(0, TAU, 17)]), .10)]), "felt", CORAL)
    Hd = join(ball((0, 1.42, 0), (.44, .40, .42)), k=0); t(knob((0, 1.38, 0), (.40, .36, .38), 14, 6), "felt", PAPER); shell = both(ball((0, 1.42, -.03), (.50, .45, .53)), lambda p: (1.44 + .28 * p[:, 2]) - p[:, 1], k=.02); t(cut(shell, 380, .07), "clay", CORAL)
    for x in (-.24, 0, .24): t(tube([(x, 1.52 + .30 * np.sqrt(max(1 - (x / .5) ** 2, 0)) * np.cos(a) ** .5 + .055, -.03 + .47 * np.sin(a)) for a in np.linspace(-1.05, .85, 6)], [.035, .055, .055, .035], 5, crease=95), "clay", PAPER)
    vis = [(np.sin(a) * .425, np.cos(a) * .405) for a in np.linspace(-1.15, 1.15, 9)]; v = np.array([(x, y, z) for x, z in vis for y in (1.245, 1.475)]); i = np.array([q for k in range(8) for q in ((2 * k, 2 * k + 2, 2 * k + 1), (2 * k + 1, 2 * k + 2, 2 * k + 3))]); t(soften(v, i, 95), "wood", "272B58")
    for s in (1, -1):                                          # cross little lights behind the visor
        e = np.array([(-.115, .075), (-.115, -.055), (.095, -.055), (.095, .005)]) * [s, 1]; e = e[::s]; a = .42 * s; c = np.array((np.sin(a) * .437, 1.36, np.cos(a) * .418)); m.add(facing(fan(np.c_[e, np.zeros(4)], (0, 0, .01)), c, (np.sin(a), .0, np.cos(a))), "glow", "7FE9F2"); t(stick((s * .39, 1.42, .02), (s * .16, 1.075, .17), .022, 4), "wood", INKY)
        t(hose((s * .30, 1.04, .02), (s * .56, .985, .34), .072, 5, 7, (s * .12, -.05, -.02)), "tin", "B7C3D2"); t(knob((s * .60, .985, .37), (.125, .115, .125), 9, 5), "felt", CORAL)
        for k, c_ in enumerate((SUN, PAPER, SKY)): p = np.array([(s * .74, .985, .36), (s * (.80 + .03 * k), 1.02 - .04 * k, .16), (s * (.84 + .05 * k), .97 - .07 * k, -.06), (s * (.82 + .09 * k), 1.0 - .11 * k, -.26)]); t(K.both_sides(ribbon(p, (0, 1, 0), .06)), "felt", c_)
    t(stick((-.74, .985, .36), (.74, .985, .36), .042, 6), "tin", TIN); t(placed(rev([(.05, 0), (.115, .05), (.125, .15), (.10, .16)], 9, 60), (0, .985, .34), (90, 0, 0)), "tin", TIN); m.add(placed(rev([(.11, .14), (.07, .19), (0, .20)], 9, 90), (0, .985, .34), (90, 0, 0)), "glow", "FFD36B")
    

# --- Beam Buzzer: a bumblebee with a camera eye and a plug for a sting --------------------------------------------------
@piece("toy_future_drone_body", 2300)
def buzzer(m):
    t = Toy(m); n = 16; prof = [(0, -.70), (.20, -.68), (.40, -.55), (.54, -.30), (.58, -.02), (.55, .24), (.46, .42), (.30, .46), (0, .46)]; fine = curve(np.c_[np.array(prof), np.zeros(9)], 15)[:, :2]; fine[[0, -1], 0] = 0; me = placed(rev([tuple(p) for p in fine], n, 95), turn=(90, 0, 0)); me = (me[0] * [1.04, .94, 1], me[1], me[2])
    band = lambda q: np.floor((q[:, 2] + 1.03) / .215).astype(int) % 2 == 0; me, c = dyed(me, lambda q: np.where(band(q)[:, None], rgb("3B2E66"), rgb("8E63DC"))); t(me, "felt", c)
    w = lambda a: (np.where(np.round(a * 22 / TAU).astype(int) % 2 == 0, 1.0, .88), 0); t(placed(K.skin([loop(.44, .20, 11), loop(.66, .26, 22, w), loop(.62, .40, 22, w), loop(.40, .46, 11)], 90), turn=(90, 0, 0)), "plush", PAPER)              # a fur collar
    t(placed(rev([(.44, .34), (.46, .52), (.40, .58), (.34, .56), (.30, .46), (0, .46)], 16, 50), turn=(90, 0, 0)), "tin", "59639A")
    for s in (1, -1): t(placed(K.brick((.34, .11, .12), cut=.02), (s * .20, .45, .50), (18, 0, 20 * s)), "wood", INKY); t(tube([(s * .16, .46, .20), (s * .24, .74, .26), (s * .38, .84, .40)], [.026], 4, 6, crease=95), "wood", INKY); t(knob((s * .39, .85, .42), .075, 7, 4), "felt", SUN)
    for i in range(4):
        g = Toy(m, turn=(0, 45 + 90 * i, 0)); g(bar(.80, .16, .04, (0, .08, .80), 'z'), "wood", "E9C48A"); g(placed(rev([(.13, 0), (.13, .20), (.07, .22), (.05, .29)], 8, 45), (0, .05, 1.08)), "wood", CORAL)
    t(stick((0, -.24, -.52), (0, -.32, -.82), .10, 8, .13), "wood", INKY); [t(placed(K.brick((.045, .07, .24), cut=0), (x, -.345, -.92), (15, 0, 0)), "brass", SUN) for x in (-.06, .06)]
    for s in (1, -1): t(tube([(s * .26, -.42, .16), (s * .34, -.62, .20), (s * .36, -.66, .34)], [.045, .04, .05], 5, crease=80), "wood", INKY); t(tube([(s * .26, -.44, -.18), (s * .34, -.62, -.16), (s * .36, -.66, -.02)], [.045, .04, .05], 5, crease=80), "wood", INKY)
@piece("toy_future_drone_eye", 260)
def buzzer_eye(m): m.add(placed(rev([(.25, -.10), (.25, 0), (.18, .09), (0, .13)], 14, 90), turn=(90, 0, 0)), "glow", "FF6FA0"); t = Toy(m); t(placed(rev([(.115, .085), (.09, .135), (0, .15)], 10, 90), turn=(90, 0, 0)), "wood", EYE); t(knob((-.085, .10, .13), (.045, .05, .03), 6, 3), "clay", "FFFFFF")
@piece("toy_future_drone_prop", 260)
def buzzer_prop(m):                                            # four plastic spoons round a button
    t = Toy(m); t(rev([(.10, -.03), (.10, .03), (.05, .07), (0, .07)], 8, 50), "wood", CORAL)
    for k in range(4): o = np.array([(.035, .06), (.035, .24), (.11, .32), (.115, .42), (.05, .49), (-.05, .49), (-.115, .42), (-.11, .32), (-.035, .24), (-.035, .06)]); v = np.c_[o[:, 0], .0 * o[:, 0] + .10 * o[:, 0], o[:, 1]]; t(placed(K.both_sides(fan(v, (0, -.03, .34))), turn=(0, 90 * k, 0)), "wood", (SUN, "F6CD6B")[k % 2])

# --- Big Lifty: a fork lift, with forks ------------------------------------------------------------------------------------
@piece("toy_future_fork_body", 3000)
def lifty(m):
    t = Toy(m); OR = "E8772E"
    card(t, (1.46, .62, 1.86), (0, .76, -.18), front=OR, edge=OR, cut=.05); card(t, (1.56, .07, 1.98), (0, 1.09, -.18), front="F08A3E", edge=CARDD); t(K.brick((1.5, .13, 1.9), (0, .44, -.18), cut=0), "wood", INKY)
    for k, y in enumerate((1.29, 1.62)): b = Toy(m, (-.66, y, -1.0), (0, 0, -90)); K.battery(P(b), .19, 1.24, 9)        # two batteries for a counterweight
    t(placed(K.brick((.12, .78, .50), cut=0), (.10, 1.45, -1.0)), "felt", INKY); card(t, (1.36, .30, .07), (0, .78, -1.13), front=SUN, edge=CARDD); [t(placed(K.brick((.12, .34, .03), cut=0), (x, .78, -1.17), (0, 0, 32)), "paper", INKY) for x in (-.45, -.15, .15, .45)]
    for x in (-.62, .62):
        for z in (-.62, .48): t(placed(rev([(.065, 0), (.065, 1.28)], 6, 30), (x, 1.1, z)), "wood", (SKY, "D8504A")[(x > 0) ^ (z > 0)])
    for x in (-.42, .42):                                      # the mast: two rulers
        t(K.brick((.17, 2.62, .10), (x, 1.44, .92), cut=0), "wood", SUN); t(dash([[(x - .08, y, .974), (x - .08 + (.09 if k % 4 == 0 else .05), y, .974)] for k, y in enumerate(np.linspace(.25, 2.65, 17))], .028, (0, 0, 1)), "wood", "7A4A34")
    t(placed(popsicle(1.14, .20, .06, 4), (0, 2.70, .92)), "wood", CORAL)
    t(K.skin([np.array([(0, 2.36, -.08)])] + [np.array([(x * w, y, z * d - .08) for x, z in ((-.82, 1), (-1, .82), (-1, -.82), (-.82, -1), (.82, -1), (1, -.82), (1, .82), (.82, 1))]) for y, w, d in ((2.36, .76, .76), (2.50, .86, .86), (2.52, .83, .83), (2.42, .76, .76))][::1] + [np.array([(0, 2.42, -.08)])], 40), "tin", TIN)                       # a baking tray for a roof
    card(t, (1.08, .88, .66), (0, 1.62, -.08), front="E6D3AC", edge="E6D3AC", cut=.04); t(K.brick((.98, .74, .07), (0, 1.64, .27), cut=0), "wood", "2A3060")
    for s in (1, -1):
        t(disc((s * .56, 1.64, -.06), (s, 0, 0), .15, .035, 10), "tin", TIN); t(hose((s * .55, 1.36, .02), (s * .50, 1.33, .76), .080, 6, 7, (s * .20, -.10, 0)), "tin", "B7C3D2"); t(knob((s * .46, 1.36, .90), (.155, .135, .145), 9, 5), "felt", PAPER)
        t(placed(rev([(.17, 0), (.17, .07), (.13, .09)], 10, 50), (s * .54, .84, .75), (90, 0, 0)), "tin", TIN); m.add(placed(rev([(.135, .08), (.09, .13), (0, .14)], 10, 90), (s * .54, .84, .75), (90, 0, 0)), "glow", "FFD36B")
@piece("toy_future_fork_lamp", 200)
def lifty_lamp(m):                                             # a jelly turned out of its mould
    t = Toy(m); t(rev([(.23, 0), (.23, .06), (0, .06)], 12, 50), "ceramic", PAPER); w = lambda a: (np.where(np.round(a * 16 / TAU).astype(int) % 2 == 0, 1.0, .86), 0); m.add(K.skin([loop(.18, .055, 16, w), loop(.15, .20, 16, w), loop(.09, .32, 8), loop(0, .34, 1)], 60), "glow", "F0607E")
@piece("toy_future_fork_forks", 900)
def lifty_forks(m):
    t = Toy(m); card(t, (1.34, .46, .13), (0, .14, 0), front=CARDL, edge=CARDD); [t(disc((x, y, .07), (0, 0, 1), .045, .02, 7), "brass", COPPER) for x in (-.6, .6) for y in (.02, .27)]
    for x in (-.40, .40):                                      # dinner forks: handle up the board, prongs forward
        t(tube([(x, .52, .10), (x, .20, .11), (x, -.06, .12), (x, -.15, .24), (x, -.17, .46)], [.085, .07, .055, .055, .075], 6, flat=.55, up=(0, 1, .01), crease=70), "tin", TIN)
        o = [(-.05, .42), (.05, .42), (.19, .58), (.195, .74), (-.195, .74), (-.19, .58)]; v = np.array([(x + a, y, z) for y in (-.205, -.135) for a, z in o]); k = np.arange(6); j = (k + 1) % 6; tri = np.r_[[(0, 1, 2), (0, 2, 5), (2, 3, 4), (2, 4, 5)], [(a + 6, c + 6, b + 6) for a, b, c in ((0, 1, 2), (0, 2, 5), (2, 3, 4), (2, 4, 5))], np.c_[k, k + 6, j], np.c_[j, k + 6, j + 6]]; t(soften(v, tri, 40), "tin", TIN)
        for q in range(4): z = x - .150 + q * .10; t(tube([(z, -.17, .70), (z, -.185, .98), (z, -.15, 1.24)], [.036, .034, .018], 5, crease=80), "tin", "DCE4EC")
@piece("toy_future_fork_wheel", 460)
def lifty_wheel(m):                                            # jam-jar lids; rolls round x
    t = Toy(m, turn=(0, 0, -90)); t(rev([(.24, -.17), (.38, -.17), (.42, -.10), (.42, .10), (.38, .17), (.24, .17)], 14, 45), "wood", "4A4468")
    for s in (1, -1):
        g = Toy(m, turn=(0, 0, -90 * s)); g(rev([(.27, .13), (.27, .19), (.23, .215), (0, .205)], 12, 45), "wood", SKY)
        for k in range(4): a = TAU * k / 4; g(placed(rev([(.05, 0), (.045, .025), (0, .025)], 6, 50), (np.sin(a) * .13, .205, np.cos(a) * .13)), "wood", PAPER)
