"""The four machines at the end of Neon Skyworks: Rebootron, Clawdia, General Toasty and DJ Jukes. Every part lies as the game's
old shape did (game/scripts/future_boss_look.gd and boss_claw/toast/juke_look.gd), so all their moves keep working. Screens are the game's."""
from foes_future_kit import *
from shapes import _len
RED, BLUE, PINK, MINT, STEEL = "D94A4C", "3D58B4", "EE7FAA", "6FCDB2", "C3CEDB"
def cuff(t, color, roll=PAPER):
    """The back end of a floating hand, with the frayed wire that once held it."""
    b = t.on((0, 0, -.42), (-90, 0, 0)); b(rev([(0, .0), (.44, .0), (.56, .12), (.60, .36)], 14, 70), "felt", color); b(rev([(.58, .28), (.67, .34), (.67, .46), (.56, .52), (.42, .44), (0, .40)], 14, 85), "plush", roll); b(tube([(0, .36, 0), (.05, .62, .02), (-.03, .80, .06)], [.06, .055, .05], 5, 6, crease=95), "wood", INKY); [b(stick((-.03, .78, .06), (-.03 + x, .98, .06 + z), .02, 3), "brass", COPPER) for x, z in ((.07, .02), (-.06, .06), (0, -.07))]
def on_(t): t.on = lambda by=(0, 0, 0), turn=(0, 0, 0): Placed(t, by, turn); return t
class Placed:
    def __init__(self, t, by, turn): self.t, self.a = t, (by, turn)
    def __call__(self, me, mat, color, bone="", **k): return self.t(placed(me, *self.a), mat, color, bone, **k)
def both_fists(script, most):
    def keep(f):
        for s, name in ((1, "1"), (-1, "-1")): piece(f"toy_{script}_fist{name}", most)(lambda m, s=s: f(on_(Toy(m)), s))
        return f
    return keep
def side_stub(t, x, y, z, color=RED):
    """A shoulder: a tin cup with a spring that lost its arm."""
    for s in (1, -1): t(disc((s * (x + .05), y, z), (s, 0, 0), .34, .07, 14), "tin", TIN); t(disc((s * (x + .13), y, z), (s, 0, 0), .24, .05, 12), "wood", color); a = np.linspace(0, 2.6 * TAU, 17); t(tube(np.c_[s * (x + .16 + a * .020), y + np.cos(a) * .13, z + np.sin(a) * .13], [.035], 4, crease=95), "tin", STEEL)
def cord(t, path, color=INKY):
    """The mains lead, pulled out of the wall."""
    t(tube(curve(path, 12), [.055], 5, crease=95), "wood", color); e, d = np.array(path[-1], float), np.array(path[-1], float) - np.array(path[-2], float); d /= np.linalg.norm(d); t(stick(e - d * .05, e + d * .26, .13, 7, .16), "wood", PAPER); [t(stick(e + d * .24 + (q, 0, 0), e + d * .48 + (q, 0, 0), .028, 4), "brass", SUN) for q in (-.07, .07)]
def plaster(t, at, turn, bone=""): [t(placed(placed(K.brick((.46, .13, .02), cut=0), turn=(0, 0, r)), at, turn), "felt", c) for r, c in ((40, "E3B98A"), (-40, "EBC79B"))]
def antenna(t, x, y, z):
    t(placed(rev([(.22, 0), (.18, .12), (0, .15)], 10, 60), (x, y, z)), "wood", INKY)
    for s, h in ((1, .95), (-1, .78)): t(tube([(x, y + .08, z), (x + s * .32, y + .08 + h * .55, z), (x + s * .62, y + h, z - .04)], [.035, .032, .03], 4, crease=95), "tin", TIN); t(knob((x + s * .64, y + h + .04, z - .04), .12, 7, 4), "tin", "E8EDF3")

def back(t, z, y, color=CARDL, dark=INKY):
    """The side nobody should see: a lid with slots, screws, a sticker and an arrow that says which way is up."""
    t(K.brick((1.7, 1.25, .05), (0, y, z), cut=0), "paper", color); t(dash([[(-.6, y - .40 + .16 * k, z - .032), (.6, y - .40 + .16 * k, z - .032)] for k in range(4)], .075, (0, 0, -1)), "wood", dark); [t(placed(rev([(.06, 0), (.05, .03), (0, .035)], 6, 60), (x, yy, z - .02), (-90, 0, 0)), "brass", SUN) for x in (-.75, .75) for yy in (y - .52, y + .52)]
    t(dash([[(q, y + .95, z + .012), (q, y + 1.35, z + .012)] for q in (-.52, -.18)] + [[(q - .13, y + 1.20, z + .012), (q, y + 1.37, z + .012), (q + .13, y + 1.20, z + .012)] for q in (-.52, -.18)], .06, (0, 0, -1)), "paper", dark); t(placed(K.brick((.60, .34, .02), cut=0), (.42, y + 1.15, z + .015), (0, 0, 9)), "paper", PAPER); t(dash([[(.22, y + 1.12 + .10 * k, z - .004), (.62, y + 1.18 + .10 * k, z - .004)] for k in (0, 1)], .035, (0, 0, -1)), "paper", "8C6B7E")

# --- Rebootron: an arcade machine out of removal boxes -----------------------------------------------------------------
SHAPE = np.array([(-1.0, .70), (.95, .70), (.95, 1.75), (1.45, 1.98), (1.41, 2.20), (.81, 2.43), (.56, 3.97), (1.397, 4.35), (.945, 5.01), (-.70, 5.05), (-1.0, 4.40)])      # z, y
@piece("toy_future_boss_cabinet", 4200)
def reboot(m):
    t = Toy(m); mid = np.array([0, 2.8]); inner = (SHAPE - mid) * [.965, .985] + mid; me, c = cutout(inner, -1.36, 1.36, RED, RED, "x"); t(me, "paper", c, low=(.6, 1.5)); grown = (SHAPE - mid) * [1.07, 1.035] + mid
    for s in (1, -1):
        a, b = sorted((s * 1.34, s * 1.54)); me, c = cutout(grown, a, b, BLUE, CARDD, "x"); t(me, "paper", c, low=(.6, 1.4))
        g = lambda q, s=s: placed(q, (s * 1.545, 0, 0), (0, 90 * s, 0)); f = np.array([(-.10, 4.05), (.42, 4.05), (.16, 3.12), (.60, 3.12), (-.34, 1.25), (-.02, 2.62), (-.50, 2.62)]) * [-s, 1]; T, _ = ears(f)
        for grow_, z, col in ((1.16, .004, PAPER), (1.0, .012, SUN)): q = (f - f.mean(0)) * grow_ + f.mean(0); v = np.c_[q, np.full(7, z)]; t(g((v, np.tile((0, 0, 1.0), (7, 1)), T)), "paper", col)
        for k in range(3): star(t, (.13, .10, .12)[k], (s * 1.552, (4.62, 1.15, 1.75)[k], (.35, .55, -.70)[k]), (0, 90 * s, 20 * k), PAPER)
        for p in ((1.44, 2.12), (.70, 3.10), (1.05, 4.10), (1.22, 4.76), (.99, 1.2)): m.add(knob((s * 1.44, p[1], p[0] + .07), .085, 6, 4), "glow", LIGHTS[0])       # fairy lights up both edges
    side_stub(t, 1.54, 2.35, -.30, SUN)
    n, u = np.array((0, .159, .987)), np.array((0, .987, -.159)); c0 = np.array((0, 3.21, .735)); R = lambda q: placed(q, c0 - n * .045, (-9.17, 0, 0))
    t(R(K.brick((2.62, 1.60, .05), (0, 0, 0), cut=0)), "paper", CARDL); t(R(K.brick((2.40, 1.42, .07), (0, 0, 0), cut=0)), "wood", "262C5C"); [t(R(placed(rev([(.07, 0), (.06, .04), (0, .045)], 6, 60), (x, y, .025), (90, 0, 0))), "brass", SUN) for x in (-1.25, 1.25) for y in (-.74, .74)]
    S = lambda q: placed(q, np.array((0, 4.70, 1.20)) - np.array((0, .565, .825)) * .03, (-34.4, 0, 0)); t(S(K.brick((2.66, .80, .03), cut=0)), "paper", PAPER); t(S(K.brick((2.54, .70, .045), cut=0)), "wood", "262C5C")
    card(t, (1.56, .82, .10), (0, 1.22, .955), front=CARDL); [t(K.brick((.34, .46, .07), (x, 1.22, 1.01), cut=0), "wood", INKY) for x in (-.36, .36)]; [m.add(K.brick((.07, .26, .05), (x, 1.24, 1.04), cut=0), "glow", LIGHTS[1]) for x in (-.36, .36)]; t(dash([[(-.10, 1.06, 1.012), (0, 1.00, 1.012), (.10, 1.06, 1.012)]], .035, (0, 0, 1)), "paper", RED)
    plaster(t, (-.92, 1.45, .972), (0, 0, 0)); t(placed(K.brick((.26, .62, .02), cut=0), (.75, 5.03, .55), (90, 0, 12)), "paper", "EBD49C"); antenna(t, -.55, 5.02, -.25)
    for s in (1, -1): f, c = K.card((1.25, .04, .52), (0, 0, .26), front=CARD); t(placed(placed(f, turn=(-50, 0, 0)), (s * .66, 5.02, -.68), (0, 180, 0)), "paper", c)
    back(t, -1.0, 2.1); cord(t, [(.5, 1.0, -1.0), (.7, .45, -1.45), (.2, .16, -1.75), (-.6, .14, -1.65), (-1.15, .15, -1.9)])
@piece("toy_future_boss_buttons", 420)
def reboot_buttons(m):
    t = Toy(m, turn=(17, 0, 0)); card(t, (2.56, .12, .66), front=CARDL); w = lambda a: (np.where(np.round(a * 16 / TAU).astype(int) % 2 == 0, 1.12, 1), 0)
    for i in range(4): x, z = .1 + i % 2 * .42 + (.18 if i > 1 else 0), -.14 if i < 2 else .16; t(placed(K.skin([loop(.165, .055, 16, w), loop(.135, .17, 8), loop(0, .19, 1)], 50), (x, 0, z)), "wood", (SUN, SKY, ROSE, LIME)[i])
    t(placed(rev([(.20, .05), (.17, .10), (0, .10)], 10, 60), (-.68, 0, 0)), "wood", INKY)
@piece("toy_future_boss_stick", 200)
def reboot_stick(m): t = Toy(m); t(stick((0, 0, 0), (0, .42, 0), .06, 6), "paper", PAPER); t(knob((0, .54, 0), .23, 10, 6), "wood", ROSE); t(merged([ribbon([(np.sin(a) * (.05 + .013 * a), .54 + np.cos(a) * (.05 + .013 * a), .245 - .006 * a) for a in np.linspace(0, 8, 14)], (0, 0, 1), .035)]), "wood", PAPER)
@piece("toy_future_boss_boot", 900)
def reboot_boot(m):                                            # a basketball boot
    t = Toy(m, (0, 0, .02)); f, me = shoe(440); t(me, "felt", BLUE); sole(t, .56, .98, .80, 0, .17, PAPER); t(cut(both(grow(f, .025), lambda p: .62 - p[:, 2], lambda p: p[:, 1] - .36, k=.02), 110, .09, (-1, 0, -1.2), (1, 1.4, 1.5), .10), "clay", PAPER)
    t(hose((0, .72, -.20), (0, 1.15, -.20), .27, 3, 10), "tin", "9AA7B8"); t(placed(rev([(.33, 0), (.38, .06), (.36, .15), (.28, .17)], 12, 85), (0, .70, -.22)), "plush", PAPER)
    for k in range(3): q = pull_(f, [(x, .60 - .10 * k, .22 + .16 * k) for x in (-.20, 0, .20)]); t(K.both_sides(ribbon(q[0], q[1], .055)), "felt", PAPER)
    star(t, .13, (.535, .36, -.12), (0, 90, 0), SUN); star(t, .13, (-.535, .36, -.12), (0, -90, 0), SUN)
def pull_(f, p, lift=.03): return K.pull(f, p, lift)
@both_fists("future_boss", 1250)
def reboot_fist(t, s):
    f, me = mitt(s, 720); t(me, "felt", GLOVE)
    for x in (-.20, 0, .20): q, n = pull_(f, [(x, .55, z) for z in np.linspace(-.22, .10, 4)], .015); t(ribbon(q, n, .05), "felt", "8C6B7E")
    cuff(t, RED)

# --- Clawdia: a sweet machine that keeps the sweets -------------------------------------------------------------------------
@piece("toy_boss_claw_cabinet", 5200)
def clawdia(m):
    t = Toy(m); t(K.brick((2.9, 1.50, 2.06), (0, 1.45, 0), cut=.10), "paper", PINK, low=(.7, 1.6)); card(t, (3.06, .16, 2.24), (0, 2.27, 0), front=PAPER); t(K.brick((2.26, 1.10, .04), (0, 1.75, 1.03), cut=0), "wood", "2A2C5C"); t(K.brick((2.60, 2.2, .10), (0, 3.40, -.90), cut=0), "paper", "7C6CCB"); [star(t, .17, (x, y, -.845), (0, 0, 15), "F6D98A") for x, y in ((-.85, 4.05), (.15, 3.75), (.95, 4.15))]
    n = 30; rows = []                       # a frilled skirt
    for y, gr, fold in ((1.02, .99, 0), (.80, 1.12, .035), (.56, 1.24, .07)): a = np.arange(n) * TAU / n; k = gr + np.where(np.arange(n) % 2 == 0, fold, -fold); rows.append(np.c_[np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .45 * 1.47 * k, np.full(n, y), np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .45 * 1.07 * k])
    me = K.skin(rows[::-1], 40); t(K.both_sides(me), "felt", "F3E3EC"); t(K.brick((2.98, .13, 2.14), (0, 1.03, 0), cut=0), "felt", "E2486B")
    for i in range(9):                                         # the ones nobody ever won
        x, y, z = -1.02 + (i % 5) * .51 if i < 5 else -.78 + (i - 5) * .52, 2.62 + .05 * (i % 2) if i < 5 else 2.60, -.48 if i < 5 else .38; col = (SUN, SKY, "E2486B", LIME, "F09A50")[(i * 2) % 5]; r = .33; t(knob((x, y, z), r, 10, 6), "plush", col, low=(2.35, 2.75))
        for s in (1, -1): t(knob((x + s * .22, y + .26, z), .12, 6, 3), "plush", col); t(knob((x + s * .10, y + .06, z + .305), (.036, .048, .025), 5, 3), "clay", EYE)
        t(knob((x, y - .06, z + .31), (.075, .055, .045), 6, 3), "plush", PAPER)
    for x in (-1.36, 1.36):
        for z in (-.95, .95): me, c = dyed(rev([(.10, y) for y in np.linspace(2.33, 4.42, 9)], 7), lambda q: np.where((np.floor((q[:, 1] - 2.33) / .261) % 2 == 0)[:, None], rgb("E2486B"), rgb(PAPER))); t(placed(me, (x, 0, z)), "paper", c)
    t(K.brick((3.02, .70, 2.16), (0, 4.74, 0), cut=.10), "paper", PINK); t(K.brick((2.42, .66, .03), (0, 4.74, 1.085), cut=0), "wood", "2A2C5C")
    k = 9; w = 3.0 / k                                          # a paper lace edge under the roof
    for i in range(k): x = -1.5 + w * (i + .5); a = np.linspace(0, np.pi, 6); t(placed(K.both_sides(fan(np.r_[[(x - w / 2, 0, 0)], np.c_[x - np.cos(a[1:-1]) * w / 2, -np.sin(a[1:-1]) * .20, 0 * a[1:-1]], [(x + w / 2, 0, 0)]][::-1], (x, -.05, .01))), (0, 4.42, 1.10)), "paper", PAPER)
    for i in range(5): bulb(t, (-1.2 + i * .6, 5.08, -.75), LIGHTS[(i + 1) % 4], .11, up=True)
    side_stub(t, 1.45, 1.75, 0, MINT)
@piece("toy_boss_claw_bow", 760)
def clawdia_bow(m):
    t = Toy(m, turn=(0, 0, 14))
    for s in (1, -1): f = join(ball((s * .66, .12, 0), (.58, .46, .27)), ball((s * .98, .14, 0), (.28, .50, .24)), k=.12); f = carve(f, ball((s * .70, .12, .30), (.32, .20, .16)), k=.08); t(cut(f, 230, .085, (-1.5, -.8, -.6), (1.5, .9, .6), .10), "felt", "E2486B"); t(tube([(s * .10, 0, .02), (s * .34, -.24, .10), (s * .42, -.50, .16)], [.14, .15, .17], 6, 4, flat=.35, up=(0, 0, 1), crease=80), "felt", "C63A5C")
    t(knob((0, .10, .10), (.25, .27, .24), 10, 6), "felt", "F2708A")
    for x, y in ((.55, .40), (-.62, .38), (.95, .30), (-.98, .22)): t(knob((x, y, .19), (.065, .065, .04), 6, 3), "felt", PAPER)
@piece("toy_boss_claw_crane", 300)
def clawdia_crane(m):
    t = Toy(m); tin(t, .30, 1.0, 10, label=MINT, y=-.02); t(K.brick((.20, .16, 2.35), (0, 1.12, .80), cut=0), "wood", SUN); t(dash([[(-.105 + 0, 1.202, z), (-.02, 1.202, z)] for z in np.linspace(-.25, 1.9, 14)], .03, (0, 1, 0)), "wood", "7A4A34"); t(disc((0, 1.12, 1.75), (1, 0, 0), .20, .13, 10), "brass", COPPER)
def fingers(t, size, rope):
    """Three fingers round a knob, hanging from the origin, as claw_shape() in boss_claw_look.gd."""
    t(stick((0, 0, 0), (0, -rope - .1 * size, 0), .05, 5), "wood", INKY); t(placed(rev([(.30 * size, 0), (.44 * size, .05 * size), (.44 * size, .16 * size), (.20 * size, .30 * size), (0, .30 * size)], 12, 50), (0, -rope - .24 * size, 0)), "tin", STEEL); t(knob((0, -rope - .34 * size, 0), .27 * size, 9, 5), "wood", "E2486B")
    for i in range(3): g = lambda q: placed(q, turn=(0, 120 * i, 0)); y = -rope; t(g(tube([(0, y - .18 * size, .28 * size), (0, y - .36 * size, .68 * size), (0, y - .66 * size, .80 * size), (0, y - 1.04 * size, .64 * size), (0, y - 1.38 * size, .30 * size)], [.115 * size, .125 * size, .13 * size, .12 * size, .05 * size], 6, crease=70)), "tin", STEEL); t(g(disc((0, y - .56 * size, .79 * size), (1, 0, 0), .15 * size, .15 * size, 8)), "wood", MINT)
@piece("toy_boss_claw_claw", 560)
def clawdia_claw(m): fingers(Toy(m), .75, .5)
@piece("toy_boss_claw_boot", 700)
def clawdia_boot(m):                                           # patent shoes and a rolled sock
    t = Toy(m, (0, 0, .10)); f, me = shoe(330, .80, .47, .42); t(me, "ceramic", "D8385A"); sole(t, .49, .92, .70, 0, .11, INKY); t(hose((0, .50, -.18), (0, 1.0, -.18), .20, 3, 9), "knit", PAPER); t(placed(rev([(.24, 0), (.31, .06), (.29, .16), (.20, .18)], 11, 85), (0, .48, -.18)), "plush", PAPER); q, n = pull_(f, [(x, .58, .10) for x in (-.44, -.22, 0, .22, .44)], .02); t(K.both_sides(ribbon(q, n, .11)), "ceramic", "B52A48"); t(knob(q[2] + n[2] * .03, .075, 7, 3), "brass", SUN)
@both_fists("boss_claw", 850)
def clawdia_fist(t, s): fingers(t.on((0, 0, -.2), (-90, 0, 0)), 1.0, .1); cuff(t, PINK)

# --- General Toasty: a toaster with a career ------------------------------------------------------------------------------------
@piece("toy_boss_toast_cabinet", 4200)
def toasty(m):
    t = Toy(m); f = box((0, 2.22, 0), (1.90, 1.10, 1.12), .42); t(cut(f, 620, .16, (-2.4, .8, -1.6), (2.4, 3.6, 1.6), .15), "tin", STEEL, low=(1.1, 1.9)); t(K.brick((3.66, .44, 2.20), (0, .96, 0), cut=.08), "wood", INKY); [t(K.brick((3.72, .07, 2.27), (0, y, 0), cut=0), "brass", SUN) for y in (1.10,)]
    for s in (1, -1): t(cut(box((s * 1.86, 2.18, 0), (.22, .98, 1.18), .20), 200, .16, (-2.4, .8, -1.6), (2.4, 3.6, 1.6), .15), "clay", RED); t(K.brick((.10, 1.30, .16), (s * 2.10, 2.20, .45), cut=0), "wood", INKY); t(K.brick((2.96, .16, .72), (0, 3.31, s * .52), cut=.04), "wood", INKY); m.add(K.brick((2.62, .05, .44), (0, 3.385, s * .52), cut=0), "glow", "FF9A4A")
    t(K.brick((2.46, 1.42, .16), (0, 2.30, 1.10), cut=.04), "wood", INKY); t(K.brick((2.32, 1.30, .03), (0, 2.30, 1.195), cut=0), "wood", "2A2C5C"); t(K.brick((1.66, .50, .10), (0, 1.32, 1.14), cut=0), "brass", SUN); t(K.brick((1.56, .44, .03), (0, 1.32, 1.21), cut=0), "wood", "2A2C5C")
    for s in (1, -1): t(tube([(0, 1.63, 1.30), (s * .30, 1.65, 1.36), (s * .66, 1.57, 1.34), (s * .98, 1.70, 1.28), (s * 1.10, 1.92, 1.24)], [.08, .12, .12, .08, .03], 7, 9, crease=90), "plush", "7A4A34")            # the moustache
    for i in range(3): x, y = 1.40 + (i % 2) * .24, 2.86 - i * .36; t(K.brick((.20, .22, .05), (x, y, 1.14), cut=0), "felt", (ROSE, SKY, LIME)[i]); t(placed(rev([(.13, 0), (.12, .05), (0, .06)], 9, 60), (x, y - .19, 1.13), (90, 0, 0)), "brass", SUN); star(t, .08, (x, y - .19, 1.195), color="FFF0B0")
    for z in (-.78, .78): [t(knob((x, .69, z), (.16, .10, .16), 7, 3), "wood", INKY) for x in (-1.6, 1.6)]
    for k in range(4): y = 1.55 + .42 * k; t(dash([[(x, y, -1.135), (x + .55, y, -1.135)] for x in (-1.15, -.28, .60)], .13, (0, 0, -1)), "wood", INKY)
    cord(t, [(-1.2, 1.2, -1.1), (-1.3, .5, -1.5), (-.7, .15, -1.8), (.2, .15, -1.7), (.8, .15, -2.0)])
@piece("toy_boss_toast_slice", 420)
def toasty_slice(m):
    t = Toy(m); half = [(.95, 0), (.98, 1.15), (1.18, 1.40), (1.12, 1.78), (.75, 1.98)]; P_ = np.array([(-.95, 0)] + half + [(.30, 1.99), (.22, 1.78), (-.02, 1.74), (-.18, 1.86), (-.30, 1.99)] + [(-x, y) for x, y in half[::-1][:-1]]); me, c = cutout(P_, -.17, .17, "B8743F", "9C5A2E"); t(me, "felt", c); mid = np.array([0, .95]); In = (P_ - mid) * .84 + mid; T, _ = ears(In)
    for z, k in ((.185, 1), (-.185, -1)): v = np.c_[In, np.full(len(In), z)]; t((v, np.tile((0, 0, float(k)), (len(In), 1)), T if k > 0 else T[:, ::-1]), "felt", "F3CE8A"); t(placed(K.brick((.52, .44, .10), cut=.03), (.12, .95, z + .04 * k), (0, 0, 14)), "clay", "FFE27A")
@piece("toy_boss_toast_cap", 900)
def toasty_cap(m):
    t = Toy(m, (0, .55, .62), (7, 0, 0)); G = "4B6A4E"; t(rev([(.62, 0), (.66, .04), (.66, .30)], 18, 60), "felt", INKY); t(rev([(.66, .28), (.92, .46), (1.16, .62), (1.12, .74), (.70, .86), (0, .96)], 18, 85), "felt", G); t(rev([(.675, .10), (.69, .14), (.69, .22), (.675, .26)], 18, 70), "brass", SUN)
    a = np.linspace(-1.0, 1.0, 9); v = np.r_[[(np.sin(q) * .60, .04, np.cos(q) * .60) for q in a], [(np.sin(q) * .94, -.10, np.cos(q) * 1.14) for q in a]]; i = np.array([q for k in range(8) for q in ((k, k + 9, k + 1), (k + 1, k + 9, k + 10))]); t(K.both_sides(soften(v, i, 95)), "leather", INKY)
    e = Toy(m, (0, .55 + .52, .62 + 1.08), (-20, 0, 0)); e(placed(rev([(.24, 0), (.22, .06), (0, .07)], 12, 60), turn=(90, 0, 0)), "brass", SUN); star(e, .17, (0, 0, .075), color=RED)
    for s in (1, -1): e(tube([(s * .24, -.10, .02), (s * .42, .02, .0), (s * .52, .22, -.06)], [.05, .08, .02], 5, 5, flat=.4, crease=90), "brass", SUN)
@piece("toy_boss_toast_lever", 120)
def toasty_lever(m): t = Toy(m); t(K.brick((.50, .20, .62), (.10, 0, 0), cut=.07), "wood", SUN); t(K.brick((.05, .05, .50), (.36, 0, 0), cut=0), "wood", COPPER)
@piece("toy_boss_toast_boot", 900)
def toasty_boot(m):                                            # army boots, polished once
    t = Toy(m, (0, 0, .02)); f, me = shoe(420, .82, .50, .60); t(me, "leather", "6A3F30"); sole(t, .55, .92, .74, 0, .18, INKY); t(placed(rev([(.38, 0), (.40, .06), (.39, .30), (.45, .34), (.45, .44), (.34, .46), (0, .42)], 12, 70), (0, .58, -.24)), "leather", "7C4C39")
    for k in range(3): q, n = pull_(f, [(x, .62 - .09 * k, .16 + .16 * k) for x in (-.18, 0, .18)], .03); t(K.both_sides(ribbon(q, n, .05)), "felt", SUN)
@both_fists("boss_toast", 1150)
def toasty_fist(t, s):                                         # oven gloves
    f = join(box((0, 0, .18), (.62, .40, .78), .34), lock([(-s * .42, .02, -.18), (-s * .78, .04, .10), (-s * .80, .04, .46)], [.26, .25, .21], steps=5), k=.08); t(cut(f, 620, .11, (-1.4, -.8, -1), (1.4, .8, 1.4), .12), "felt", RED)
    for a, b in (((-.45, -.35), (.45, .55)), ((-.45, .10), (.30, .85)), ((-.10, -.40), (.45, .15)), ((.45, -.35), (-.45, .55)), ((.45, .10), (-.30, .85)), ((.10, -.40), (-.45, .15))): p = [(a[0] + (b[0] - a[0]) * q, .6, a[1] + (b[1] - a[1]) * q) for q in np.linspace(0, 1, 5)]; t(K.dashes(f, p, .10, .7, .035, .02), "felt", "F3B7A8")
    t.on((0, 0, -.42), (-90, 0, 0))(rev([(.0, .02), (.54, .0), (.64, .06), (.66, .40), (.56, .46), (0, .36)], 16, 70), "felt", PAPER); q, n = pull_(f, [(0, .6, .30)], .03); star(t, .26, q[0], (-90, 0, 0), SUN); t(tube([(0, .30, -.84), (0, .46, -1.0), (0, .30, -1.12), (0, .16, -.90)], [.035], 4, crease=95), "felt", RED)

# --- DJ Jukes: a jukebox with headphones on ----------------------------------------------------------------------------------------
def arch_(wide, foot, n=12): return np.array([(wide, foot)] + [(np.cos(a) * wide, 3.55 + np.sin(a) * wide * .92) for a in np.linspace(0, np.pi, n + 1)] + [(-wide, foot)])
@piece("toy_boss_juke_cabinet", 4200)
def jukes(m):
    t = Toy(m); W = "8050C0"; me, c = cutout(arch_(1.62, .70), -.95, .84, W, "6A40A6"); t(me, "wood", c, low=(.6, 1.7)); me, c = cutout(arch_(1.60, .72), .82, .90, CARDL, CARDD); t(me, "paper", c); me, c = cutout(arch_(1.27, .86), .86, .985, "F0A93C", "C98430"); t(me, "paper", c)
    for k, a in enumerate(np.linspace(0, np.pi, 11)): m.add(knob((np.cos(a) * 1.435, 3.55 + np.sin(a) * 1.33, .95), .10, 7, 4), "glow", (LIGHTS[1], LIGHTS[2])[k % 2])
    for s in (1, -1): [m.add(knob((s * 1.435, y, .95), .10, 7, 4), "glow", LIGHTS[k % 2 + 1]) for k, y in enumerate((2.95, 2.35, 1.75, 1.15))]
    for x in (-.64, .64):                                      # two pie tins with paper cones
        g = Toy(m, (x, 1.50, .98), (90, 0, 0)); g(rev([(.62, 0), (.64, .05), (.58, .15), (.50, .13)], 18, 60), "tin", TIN); g(cone_in(.51, .13, .18, .03, 18), "paper", "3B3460"); g(knob((0, .06, 0), (.21, .14, .21), 10, 5), "felt", ROSE)
        g(merged([ribbon([(np.sin(a) * r, .035 + (r - .18) * .30 + .012, np.cos(a) * r) for a in np.linspace(0, TAU, 17)], (0, 1, 0), .03) for r in (.33, .43)]), "paper", "8C7FC0")
    t(K.brick((2.44, .10, .36), (0, 2.27, 1.02), cut=0), "wood", INKY)
    for i in range(9): x = (i - 4) * .262; t(K.brick((.235, .10, .30), (x, 2.36, 1.05), cut=0), "wood", PAPER)
    for i in (0, 1, 3, 4, 5, 7): t(K.brick((.12, .10, .18), ((i - 3.5) * .262, 2.44, .99), cut=0), "wood", INKY)
    t(K.brick((2.44, 1.40, .06), (0, 3.18, 1.01), cut=0), "paper", CARDL); t(K.brick((2.30, 1.28, .07), (0, 3.18, 1.02), cut=0), "wood", "2A2C5C"); t(placed(K.brick((1.84, .56, .05), cut=0), (0, 4.27, 1.085), (-20, 0, 0)), "paper", PAPER); t(placed(K.brick((1.76, .49, .06), cut=0), (0, 4.272, 1.09), (-20, 0, 0)), "wood", "2A2C5C") ; t(K.brick((1.4, .30, .16), (0, 4.20, .96), cut=0), "paper", CARDD)
    for k in range(6): t(placed(rev([(.05, 0), (.04, .04), (0, .045)], 5, 60), (-1.05 + .42 * k, .99, .985), (90, 0, 0)), "brass", SUN)
    for s in (1, -1): star(t, .32, (s * 1.63, 2.2, -.05), (0, 90 * s, 12), SUN); star(t, .18, (s * 1.63, 1.45, .35), (0, 90 * s, -10), PAPER)
    back(t, -.985, 2.0, "A884DC"); cord(t, [(.4, 1.0, -.95), (.7, .4, -1.4), (.1, .15, -1.7), (-.7, .15, -1.6), (-1.2, .15, -1.9)])
def cone_in(r1, y1, r0, y0, n):
    """A cone seen from inside, looking up."""
    v, nn, i = rev([(r1, -y1), (r0, -y0), (0, -y0)], n, 60); return v * [1, -1, 1], nn * [1, -1, 1], i[:, ::-1]
@piece("toy_boss_juke_phones", 1500)
def jukes_phones(m):
    t = Toy(m); a = np.linspace(0, np.pi, 15); t(tube(np.c_[np.cos(a) * 1.92, 3.9 + np.sin(a) * 1.80, np.full(15, -.15)], [.20], 8, flat=1.5, up=(0, 0, 1), crease=90), "felt", INKY); b = a[4:11]; t(tube(np.c_[np.cos(b) * 1.90, 3.9 + np.sin(b) * 1.93, np.full(7, -.15)], [.13, .22, .24, .24, .24, .22, .13], 8, flat=1.6, up=(0, 0, 1), crease=95), "plush", ROSE)
    for s in (1, -1):
        g = Toy(m, (s * 1.70, 3.60, -.10), (0, 0, -90 * s)); g(rev([(.30, .0), (.70, .0), (.86, .08), (.88, .20), (.74, .30), (.50, .30)], 18, 90), "plush", INKY); g(rev([(.74, .26), (.76, .32), (.64, .52), (.30, .58), (0, .58)], 18, 70), "wood", ROSE); g(placed(rev([(.36, 0), (.33, .06), (0, .07)], 14, 60), (0, .56, 0)), "wood", PAPER); star(g, .24, (0, .64, 0), (-90, 0, 0), SUN); t(tube([(s * 1.92, 3.95, -.12), (s * 1.94, 4.25, -.15)], [.11, .10], 6), "tin", TIN)
@piece("toy_boss_juke_arm", 200)
def jukes_arm(m): t = Toy(m); t(rev([(.16, 0), (.14, .08), (0, .08)], 9, 60), "wood", INKY); t(tube([(0, .05, 0), (0, .40, .02), (-.05, .56, .12), (-.12, .60, .30)], [.045], 5, crease=90), "tin", TIN); t(placed(K.brick((.16, .12, .24), cut=.02), (-.14, .59, .38)), "wood", ROSE)
@piece("toy_boss_juke_boot", 1240)
def jukes_boot(m):                                             # roller skates
    t = Toy(m, (0, .20, .02)); f, me = shoe(400, .84, .48, .50); t(me, "leather", "E2588E"); sole(t, .50, .92, .74, .02, .15, PAPER); t(placed(rev([(.36, 0), (.40, .05), (.38, .14), (.28, .16)], 12, 85), (0, .66, -.22)), "plush", PAPER); t(hose((0, .55, -.20), (0, 1.0, -.20), .24, 3, 9), "knit", INKY)
    for k in range(3): q, n = pull_(f, [(x, .58 - .09 * k, .20 + .16 * k) for x in (-.18, 0, .18)], .03); t(K.both_sides(ribbon(q, n, .055)), "felt", PAPER)
    for x in (-.40, .40):
        for z in (-.42, .58): t(disc((x, -.01, z), (1, 0, 0), .19, .10, 11), "wood", SUN); t(disc((x * 1.27, -.01, z), (1, 0, 0), .07, .02, 6), "tin", TIN)
@both_fists("boss_juke", 1500)
def jukes_fist(t, s):                                          # a record in every hand
    f, me = mitt(s, 560, .085, .80); t(placed(me, (0, -.10, -.02)), "felt", GLOVE); g = t.on((0, .30, .52), (90, 0, 0)); prof = [(0, -.05), (1.10, -.05), (1.14, 0), (1.10, .05), (.92, .05), (.90, .03), (.74, .05), (.72, .03), (.56, .05), (.42, .05)]; g(rev(prof, 26, 35), "ceramic", "2E2A48"); g(rev([(.42, .05), (.40, .075), (0, .075)], 16, 50), "paper", "F0A93C"); g(rev([(.07, .07), (.05, .10), (0, .10)], 7, 60), "wood", PAPER); g(merged([ribbon([(np.sin(a) * .26, .085, np.cos(a) * .26) for a in np.linspace(q, q + 1.7, 6)], (0, 1, 0), .06) for q in (0, np.pi)]), "paper", RED)
    g(merged([fan([(np.sin(a) * .42, -.055, np.cos(a) * .42) for a in np.arange(14)[::-1] * TAU / 14], (0, -.07, 0))]), "paper", ROSE); cuff(t, "8050C0")
