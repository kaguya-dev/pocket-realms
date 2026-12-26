"""The last old shapes of 0.7.0: gadgets, props of the ultimates, what bosses throw, coin pads. Same size, place and colour as the code
they replace (gadget_*.gd, ult_*.gd, boss_*.gd, desert_*.gd, frozen_*.gd, haunted_witch.gd). toy_ult_KEY: see UltProp.shape()."""
from weapons_new_kit import *
up = placed
CREAM_, GOLD_, NAVY_, TIN_, WOOD_, TEAL_, SUN_, INK_ = "FFF4DC", "FFC53D", "3B3F6B", "C3D3E2", "B57F4A", "4CC3B5", "FFF27A", "2A1B33"
DYES = {"toy_sweet": {0: "extra"}, "toy_d_blossom": {0: "extra"}, "toy_gadget_note": {0: "extra"}, "toy_gadget_plate": {0: "extra"}, "toy_ult_wagon": {0: "extra"}, "toy_present": {0: "extra"}, "toy_windup_key": {"brass": "extra"}}
def toy(name, most=350): return piece("toy_" + name, most)
def block(w, h, d, bevel=.05, **k): return plate([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], d / 2, bevel, **k)
def puff(shape, low, high, h=.12, keep=.6): return mesh(shape, low, high, h, keep)
def face(m, x, y, z, r, c=INK_, brow=None, tilt=16):
    """Two small eyes far apart, as on every toy; brows make it grumpy."""
    for s in (-1, 1):
        m.add(up(knob(r, 0, 7, 1.35, 4), (s * x, y, z), scale=(1, 1, .5)), "clay", c)
        if brow: m.add(up(block(r * 3.2, r * .75, r * .9, r * .2), (s * x, y + r * 2.5, z), (0, 0, s * tilt)), "clay", brow)
def coil(R, r, turns, tall, sides=5, steps=12):
    a = np.linspace(0, 2 * np.pi * turns, int(steps * turns) + 1); return tube([(np.cos(t) * R, tall * t / a[-1], np.sin(t) * R) for t in a], [r], sides, len(a))

# --- Gadgets ------------------------------------------------------------------------------------------------------------
@toy("gadget_bomb", 600)
def bomb(m):
    # A stuffed felt bomb that is cross about it: a patch, a tin collar where the key goes in.
    m.add(up(lathe([(np.cos(a) * .42, np.sin(a) * .41) for a in np.radians(np.linspace(-90, 90, 9))], 16, 80), scale=(1, .98, 1)), "felt", "5B4A78")
    m.add(up(lathe([(.17, .345), (.17, .43), (.11, .45), (0, .44)], 12, 40)), "brass", GOLD_)
    face(m, .150, .06, .375, .046, "FFF6DF", "FF6B52"); m.add(up(tube([(-.075, -.115, .398), (0, -.085, .410), (.075, -.115, .398)], [.015], 4, 5)), "knit", "FFF6DF")
    m.add(facing(block(.21, .19, .02, .01), (-.33, -.06, -.245), (-.8, -.1, -.6), 12), "felt", "FF8A5C")
    for t in (0, 90): m.add(facing(up(block(.10, .020, .012, .004), turn=(0, 0, t + 45)), (-.345, -.06, -.257), (-.8, -.1, -.6), 12), "knit", CREAM_)
@toy("gadget_foot", 160)
def foot(m):
    m.add(up(lathe([(0, 0), (.13, .0), (.15, .05), (.11, .13), (0, .16)], 10, 70), (0, -.12, .03), scale=(.95, 1.25, 1.35)), "felt", "FF6B52"); m.add(up(band(.10, 0, .06, 9, .03), (0, .04, -.03)), "knit", CREAM_)
@toy("windup_key", 300)
def key_(m):
    # Toy.wind_up_key(): the shaft from 0 along +z, two lobes across x. Takes its colour from who asks.
    m.add(up(lathe([(.10, -.06), (.10, .06), (.062, .09), (.062, .45), (0, .46)], 8, 40), turn=(90, 0, 0)), "brass", "FFFFFF")
    for s in (-1, 1): m.add(up(hoop(.150, .062, 12, 5), (s * .20, 0, -.02)), "brass", "FFFFFF")
@toy("gadget_coil", 420)
def spring(m): m.add(coil(.40, .055, 4.2, .42, 5, 9), "tin", "DFEAF6")
@toy("gadget_plate", 200)
def plate_(m):
    m.add(up(lathe([(0, -.05), (.46, -.05), (.52, 0), (.46, .06), (.40, .075), (0, .075)], 18, 40)), "wood", "FFFFFF"); m.add(up(decal(star(.22, 5, .55), 0, False), (0, .079, 0), (-90, 0, 0)), "felt", CREAM_)
@toy("gadget_drop", 90)
def drop(m): m.add(knob(.16, 0, 9, 1, 5), "glass", "D8FFF8")
@toy("gadget_note", 170)
def note1(m):
    m.add(up(knob(.17, 0, 9, .85, 5), (-.12, 0, 0), (0, 0, 18), scale=(1.25, 1, .75)), "felt", "FFFFFF"); m.add(up(block(.08, .62, .08, .02), (.05, .30, 0)), "wood", CREAM_)
    m.add(plate(smooth([(.03, .60), (.20, .52), (.32, .34), (.30, .55), (.10, .70)], 8), .035, .02), "wood", CREAM_)
@toy("music_box", 420)
def music_box(m):
    m.add(up(block(1.0, .50, .74, .07), (0, .32, 0)), "felt", "FF7EB0"); m.add(up(block(1.10, .13, .84, .04), (0, .09, 0)), "wood", "8A4A7C")
    m.add(up(plate(outline("heart", .17, steps=12), .03, .02, back=False), (0, .31, .375)), "brass", GOLD_)
    for x in (-.40, .40): m.add(up(block(.10, .52, .77, .015), (x, .32, 0)), "wood", "FFB3D2")
    m.add(up(block(.80, .02, .52, .005), (0, .575, 0)), "plush", "6B3560"); m.add(up(lathe([(.17, 0), (.17, .05), (0, .055)], 12, 40), (0, .585, 0)), "brass", GOLD_)
    # A mouse in a tutu, who dances.
    m.add(up(lathe([(.03, 0), (.05, .10), (.17, .12), (.06, .17), (.05, .26), (0, .28)], 9, 60), (0, .63, 0)), "felt", CREAM_); m.add(up(knob(.085, 0, 8, 1, 5), (0, .96, 0)), "felt", CREAM_)
    for s in (-1, 1): m.add(up(knob(.05, 0, 6, 1, 3), (s * .085, 1.03, 0), scale=(1, 1, .4)), "felt", "FF9CC4")
@toy("music_lid", 220)
def music_lid(m):
    m.add(up(block(1.04, .11, .78, .04), (0, .055, .37)), "felt", "FFB3D2"); m.add(up(decal(outline("heart", .20, steps=12), 0, False), (0, .1115, .37), (-90, 180, 0)), "brass", GOLD_); m.add(up(decal([(-.42, -.28), (.42, -.28), (.42, .28), (-.42, .28)], 0, False), (0, -.0015, .37), (90, 0, 0)), "glass", "BFE9FF")

# --- Ultimates -------------------------------------------------------------------------------------------------------------
@toy("ult_rocket", 260)
def rocket(m):
    # Nose down.
    m.add(lathe([(0, -.64), (.10, -.48), (.185, -.27), (.185, -.24)], 10, 60), "felt", SUN_); m.add(lathe([(.17, -.25), (.17, .10)], 10), "paper", CREAM_); m.add(lathe([(.172, .08), (.172, .30), (.12, .43), (0, .43)], 10, 40), "paper", TEAL_)
    for t in (0, 120, 240): m.add(up(up(plate([(.14, .04), (.33, .28), (.33, .50), (.14, .38)], .025, .012), turn=(0, t, 0))), "wood", NAVY_)
    m.add(up(block(.05, .8, .05, .01), (0, .75, 0)), "wood", WOOD_); m.add(up(decal(star(.085, 5, .5), 0, False), (0, -.06, .171)), "felt", "FF9FC8" if 0 else NAVY_)
@toy("ult_battery", 1100)
def battery(m):
    m.add(up(block(1.7, .44, 1.3, .05), (0, .25, 0)), "wood", WOOD_)
    for y in (.08, .42): m.add(up(block(1.80, .12, 1.40, .03), (0, y, 0)), "wood", "DDA35E")
    for i in range(9):
        c = (CREAM_, TEAL_)[i % 2]; at = ((i % 3 - 1) * .5, .45, (i // 3 - 1) * .38); m.add(up(lathe([(.18, 0), (.18, .64)], 9), at), "paper", c); m.add(up(lathe([(.18, .60), (.21, .64), (.21, .74), (.15, .76), (.13, .60), (0, .58)], 10, 40), at), "tin", NAVY_)
    m.add(up(plate(star(.21, 5, .55), .03, .02, back=False), (0, .25, .69)), "brass", SUN_)
def wheels(m):
    for z in (-.75, .75):
        for s in (-1, 1): m.add(up(lathe([(0, .11), (.10, .12), (.13, .07), (.30, .06), (.40, .10), (.40, -.08), (0, -.08)], 14, 40), (s * .62, .42, z), (0, 0, -s * 90)), "wood", GOLD_)
        m.add(up(block(1.2, .10, .10, .02), (0, .42, z)), "tin", TIN_)
@toy("ult_engine", 1500)
def engine(m):
    wheels(m); m.add(up(block(1.4, .30, 2.6, .06), (0, .70, 0)), "wood", NAVY_); m.add(up(block(1.32, 1.36, .95, .09), (0, 1.47, -.75)), "wood", TEAL_)
    m.add(up(plate(smooth([(-.86, -.10), (.86, -.10), (.74, .13), (0, .24), (-.74, .13)], 12), .64, .05), (0, 2.22, -.75)), "felt", CREAM_)
    for s in (-1, 1): m.add(up(block(.04, .46, .50, .01), (s * .665, 1.72, -.75)), "glass", "BFE9FF")
    # The boiler is a thread spool, the funnel a thimble.
    m.add(up(lathe([(.60, 0), (.60, .46), (.64, .50), (.64, .64), (.58, .68), (.58, 1.36), (.66, 1.40), (.66, 1.54), (.50, 1.62), (0, 1.64)], 16, 40), (0, 1.34, -.22), (90, 0, 0)), "wood", SUN_, tint=lambda v: np.where(((v[:, 2] > .455) & (v[:, 2] < 1.15))[:, None], rgb(NAVY_), np.where((v[:, 2] > 1.15)[:, None], rgb(TEAL_), rgb(SUN_))))
    m.add(up(lathe([(.16, 1.8), (.17, 2.18), (.32, 2.50), (.36, 2.60), (.28, 2.62), (.18, 2.40), (0, 2.40)], 12, 50), (0, 0, .85)), "tin", TIN_)
    face(m, .23, 1.45, 1.415, .070); m.add(up(knob(.13, 0, 8, 1, 5), (0, 1.28, 1.44)), "felt", "FF8A5C"); m.add(tube([(-.16, 1.07, 1.415), (0, 1.00, 1.42), (.16, 1.07, 1.415)], [.024], 4, 6), "knit", INK_)
    m.add(up(plate([(-.72, -.20), (.72, -.20), (.50, .20), (-.50, .20)], .10, .04), (0, .42, 1.42), (-14, 0, 0)), "wood", CREAM_)
@toy("ult_wagon", 1100)
def wagon(m):
    # A drawer full of pompoms. The first part takes the colour of its wagon.
    m.add(up(block(1.35, .74, 2.1, .08), (0, 1.02, 0)), "wood", "FFFFFF"); wheels(m); m.add(up(block(1.48, .16, 2.22, .05), (0, 1.42, 0)), "wood", CREAM_)
    for s in (-1, 1): m.add(up(knob(.11, 0, 8, 1, 4), (s * .70, 1.0, 0), scale=(.6, 1, 1)), "brass", GOLD_)
    for k, c in enumerate((SUN_, "8FD4FF", "B9A2FF")): m.add(up(knob(.38, 0, 10, .9, 6), (-.18 + .18 * k, 1.66, .62 - .62 * k)), "plush", c)
@toy("ult_soldier", 1000)
def soldier(m):
    b, d, sk = "4FB8FF", "2F86D6", "FFD9B0"
    for s in (-1, 1):
        m.add(up(lathe([(0, 0), (.13, 0), (.15, .08), (.105, .15), (.10, .44)], 8, 60), (s * .14, 0, 0), scale=(1, 1, 1.15)), "wood", CREAM_, tint=fade(1, [(0, NAVY_), (.13, NAVY_), (.15, CREAM_)]))
        m.add(tube([(s * .26, .92, 0), (s * .38, .72, .02), (s * .37, .54, .06)], [.095, .085, .085], 6, 5), "wood", b); m.add(up(knob(.09, 0, 6, 1, 4), (s * .365, .48, .07)), "felt", CREAM_)
    m.add(lathe([(.24, .42), (.29, .56), (.27, .86), (.16, .97), (0, .98)], 11, 60, (1, .78)), "wood", d); m.add(lathe([(.27, .55), (.32, .59), (.27, .64)], 11, 90, (1, .80)), "leather", GOLD_)
    for s in (-1, 1): m.add(up(block(.08, .40, .03, .01), (s * .07, .76, .20), (-8, 0, s * 32)), "felt", CREAM_)
    m.add(up(knob(.255, 0, 11, .95, 7), (0, 1.14, 0)), "wood", sk); face(m, .115, 1.15, .235, .030); m.add(up(knob(.045, 0, 6, 1, 3), (0, 1.09, .25)), "wood", "F0A080")
    m.add(plate(smooth([(-.16, 1.045), (0, 1.075), (.16, 1.045), (.10, 1.00), (0, 1.03), (-.10, 1.00)], 10), .03, .012), "felt", NAVY_) if 0 else m.add(up(plate(smooth([(-.15, -.02), (0, .025), (.15, -.02), (.08, -.05), (0, -.02), (-.08, -.05)], 9), .02, .01, back=False), (0, 1.045, .235)), "felt", NAVY_)
    m.add(lathe([(.265, 1.25), (.285, 1.29), (.25, 1.33), (.28, 1.74), (.24, 1.79), (0, 1.80)], 12, 50), "plush", NAVY_); m.add(up(plate(star(.12, 5, .55), .02, .015, back=False), (0, 1.52, .262)), "brass", GOLD_); m.add(up(knob(.10, 0, 7, 1, 4), (0, 1.86, 0)), "plush", CREAM_)
    m.add(up(block(.08, 1.1, .08, .02), (.37, 1.06, .17)), "wood", WOOD_)
@toy("ult_standard_bearer", 1300)
def bearer(m):
    soldier(m); m.add(up(lathe([(.045, 0), (.045, 2.9)], 6), (-.38, .15, .20)), "wood", WOOD_); m.add(up(knob(.12, 0, 8, 1, 5), (-.38, 3.12, .20)), "brass", GOLD_)
    z = np.linspace(.16, -1.05, 7); x = -.38 + np.sin((.16 - z) * 5) * .07
    for y0, y1, c, g in ((2.1, 3.0, "4FB8FF", .016), (2.42, 2.70, CREAM_, .030)):
        v, t = [], []
        for s in (-1, 1):
            k = len(v); v += [(a + s * g, y, b) for a, b in zip(x, z) for y in (y0, y1)]
            for i in range(6): q = k + i * 2; f = [(q, q + 1, q + 2), (q + 1, q + 3, q + 2)]; t += f if s < 0 else [w[::-1] for w in f]
        m.add(soften(np.array(v), np.array(t), 60), "felt", c)
@toy("ult_magnet", 700)
def magnet(m):
    a = np.linspace(0, np.pi, 11); pts = [(1.45, .62, 0), (1.45, 1.1, 0)] + [(np.cos(t) * 1.45, 1.5 + np.sin(t) * 1.35, 0) for t in a] + [(-1.45, 1.1, 0), (-1.45, .62, 0)]
    m.add(tube(pts, [.42], 8, 17), "wood", "2F86D6")
    for s in (-1, 1): m.add(up(lathe([(0, 0), (.40, 0), (.48, .08), (.48, .66), (.43, .74), (0, .74)], 12, 40), (s * 1.45, 0, 0)), "tin", TIN_); m.add(up(band(.44, .80, .14, 12, .05), (s * 1.45, 0, 0)), "knit", CREAM_)
    face(m, .34, 2.86, .40, .085, "FFF6DF", None); m.add(tube([(-.18, 2.62, .405), (0, 2.55, .41), (.18, 2.62, .405)], [.03], 4, 6), "knit", "FFF6DF")
@toy("ult_glove", 900)
def glove(m):
    fist = join(ball((.0, .02, .62), 1.02), ball((.42, .02, 1.02), .74), ball((-.38, .02, 1.02), .74), ball((0, .05, .1), .92), k=.35)
    m.add(puff(fist, (-1.6, -1.4, -1), (1.6, 1.4, 2.2), .26, .75), "leather", "FF8A5C"); m.add(up(knob(.50, 0, 9, 1, 6), (-1.0, .42, .55), (20, 0, 25), scale=(.85, .8, 1.35)), "leather", "FFA27C")
    m.add(up(lathe([(.70, 0), (.88, .08), (.90, .50), (.76, .60)], 14, 50), (0, 0, -.92), (90, 0, 0)), "knit", CREAM_); m.add(up(lathe([(.90, .20), (.94, .28), (.90, .36)], 14, 90), (0, 0, -.92), (90, 0, 0)), "felt", GOLD_)
    m.add(facing(plate(star(.34, 5, .55), .03, .02, back=False), (0, .93, .85), (0, 1, .25)), "felt", GOLD_)
@toy("ult_moon", 700)
def moon(m):
    a = np.radians(np.linspace(50, 310, 15)); b = np.radians(np.linspace(292, 68, 11)); o = np.r_[np.c_[np.cos(a) * 1.25, np.sin(a) * 1.25], np.c_[np.cos(b) * .92 + .62, np.sin(b) * .90]]
    m.add(up(plate(o, .22, .14), (0, -1.5, 0)), "plush", "FFE08A"); m.add(up(block(.03, .45, .03, .008), (.15, -.12, 0)), "knit", CREAM_)
    m.add(tube([(-.88, -1.34, .225), (-.74, -1.40, .235), (-.60, -1.34, .225)], [.026], 4, 5), "knit", NAVY_); m.add(up(knob(.09, 0, 7, .7, 4), (-.76, -1.62, .21)), "felt", "FF9FC8")
    m.add(up(lathe([(.36, 0), (.38, .08), (.33, .13)], 11, 70), (.02, -.42, 0), (0, 0, 18)), "plush", CREAM_); m.add(tube([(.0, -.40, 0), (-.10, .0, 0), (-.40, .12, 0), (-.62, -.10, 0)], [.31, .20, .11, .05], 8, 7), "felt", "8F9FF0"); m.add(up(knob(.11, 0, 7, 1, 4), (-.64, -.16, 0)), "plush", CREAM_)
@toy("ult_hung_0", 200)
def star_(m): m.add(up(plate(smooth(star(.47, 5, .55), 20), .11, .08), (0, -1.4, 0)), "felt", "FFE08A"); m.add(up(block(.03, .98, .03, .008), (0, -.49, 0)), "knit", CREAM_); m.add(up(button(.10, .02), (0, -1.4, .11)), "plastic", "FF9FC8")
@toy("ult_hung_1", 420)
def cloud(m):
    f = join(ball((-.36, -.88, 0), .25), ball((0, -.80, 0), .36), ball((.38, -.88, 0), .27), k=.08); m.add(puff(f, (-.8, -1.3, -.45), (.8, -.3, .45), .12, .75), "plush", "DFE6FF"); m.add(up(block(.03, .56, .03, .008), (0, -.24, 0)), "knit", CREAM_)
def note(m, c, pair):
    for s in ((-.2, .2) if pair else (0,)): m.add(up(knob(.16, 0, 8, .82, 5), (s - .08, 0, 0), (0, 0, 18), scale=(1.15, 1, .7)), "felt", c); m.add(up(block(.07, .62, .07, .015), (s + .06, .32, 0)), "felt", c)
    m.add(up(block(.50, .16, .08, .03), (.06, .60, 0), (0, 0, 8)), "felt", c) if pair else m.add(plate(smooth([(.03, .60), (.19, .52), (.30, .32), (.29, .54), (.10, .69)], 8), .035, .02), "felt", c)
for i, c in enumerate(("7FE0B8", CREAM_, "FF9FC8")):
    for odd in (0, 1): toy(f"ult_note_{i}_{odd}", 260)(lambda m, c=c, odd=odd: note(m, c, odd == 0))
@toy("ult_nightcap", 420)
def nightcap(m):
    m.add(lathe([(.46, -.02), (.55, .05), (.50, .16), (.44, .17)], 13, 70), "plush", CREAM_); t = lambda v: np.where((np.floor((v[:, 0] * .6 + v[:, 1]) / .14) % 2 < 1)[:, None], rgb("8F9FF0"), rgb(CREAM_))
    m.add(tube([(0, .10, 0), (.02, .38, 0), (.14, .66, 0), (.40, .62, 0), (.58, .32, 0), (.62, .08, 0)], [.46, .36, .24, .16, .10, .05], 10, 12), "felt", "8F9FF0", tint=t); m.add(up(knob(.15, 0, 8, 1, 5), (.62, .02, 0)), "plush", CREAM_)
@toy("ult_handle", 420)
def handle(m):
    m.add(up(plate(smooth([(-2.2, -.16), (0, -.27), (2.2, -.16), (2.2, .16), (0, .27), (-2.2, .16)], 14), .13, .06), turn=(-90, 0, 0)), "wood", WOOD_); m.add(up(plate(smooth([(-.17, -1.6), (.17, -1.6), (.27, 0), (.17, 1.6), (-.17, 1.6), (-.27, 0)], 14), .12, .06), (0, .19, 0), (-90, 0, 0)), "wood", "CF9A62")
    for x, y, z in ((-1.95, .10, 0), (1.95, .10, 0), (0, .28, -1.35), (0, .28, 1.35)): m.add(up(hoop(.13, .045, 7, 3, True), (x, y + .05, z)), "brass", GOLD_)
    m.add(up(button(.20, .04), (0, .31, 0), (-90, 0, 0)), "plastic", "7A4FC0")

# --- What bosses throw, and their traps ------------------------------------------------------------------------------------------
@toy("sweet", 350)
def sweet(m):
    m.add(up(knob(.36, 0, 11, 1, 6), (0, 0, 0)), "clay", "FFFFFF")
    for a in range(5): t = np.radians(a * 72); m.add(tube([(np.cos(t + u * 1.3) * .365 * np.sin(np.pi * (.12 + u * .76)), np.cos(np.pi * (.12 + u * .76)) * .365, np.sin(t + u * 1.3) * .365 * np.sin(np.pi * (.12 + u * .76))) for u in np.linspace(0, 1, 4)], [.030], 3, 4), "clay", "FFF0D2")
    for s in (-1, 1): a = np.radians(np.linspace(-55, 55, 7)); r = np.where(np.arange(7) % 2, .36, .27); m.add(up(plate(np.r_[[(0, -.05)], np.c_[np.cos(a) * r, np.sin(a) * r], [(0, .05)]] * [1, 1], .03, .02), (s * .30, 0, 0), (0, 0 if s > 0 else 180, 0)), "paper", "FFF0D2")
@toy("d_blossom", 260)
def blossom(m):
    m.add(merged([up(knob(.24, 0, 7, .5, 4), (np.sin(a) * .33, 0, np.cos(a) * .33), (0, np.degrees(a), 0), scale=(.8, 1, 1.25)) for a in np.arange(6) * np.pi / 3]), "felt", "FFFFFF"); m.add(up(knob(.24, 0, 9, .8, 5), (0, .05, 0)), "plush", "FFC94F")
def white_flag(m, k):
    # A handkerchief on a stick, with a hole and a patch: whoever waves it means it.
    m.add(lathe([(.030 * k, 0), (.024 * k, 1.1), (0, 1.11)], 6, 50), "wood", "C98A4E"); m.add(up(knob(.05 * k, 0, 7, 1, 4), (0, 1.12, 0)), "brass", GOLD_)
    n = 7; x = np.linspace(.02, .52 * k, n); z = np.sin(x / k * 13) * .035 * k; v, t = [], []
    for s in (-1, 1):
        q0 = len(v); v += [(a, y, b + s * .010) for a, b in zip(x, z) for y in (1.07 - .40 * k - a * .12, 1.07 - a * .12)]
        for i in range(n - 1): q = q0 + i * 2; f = [(q, q + 1, q + 2), (q + 1, q + 3, q + 2)]; t += f if s < 0 else [w[::-1] for w in f]
    m.add(soften(np.array(v), np.array(t), 70), "felt", "FFFFFF"); m.add(both_faces(up(block(.12, .11, .012, .004), (.27 * k, .84, .055), (0, -10, 12))), "felt", "FFB9A6")
toy("d_white_flag", 220)(lambda m: white_flag(m, 1.7)); toy("t_white_flag", 220)(lambda m: white_flag(m, 1.7))
@toy("d_spout", 900)
def spout(m):
    # Sand bursting up like a fountain of plush: a twisted trunk, five curls.
    s, p = "F2D08A", "D9A860"; a = np.linspace(0, 2 * np.pi, 11)[:-1]
    m.add(lathe([(.62, 0), (.50, .25), (.40, .9), (.36, 1.6), (.44, 2.2), (.36, 2.7), (0, 2.95)], 12, 80), "plush", s, tint=lambda v: np.where((np.sin(np.arctan2(v[:, 2], v[:, 0]) * 3 + v[:, 1] * 3) > .2)[:, None], rgb(s), rgb(p)))
    for i in range(5):
        t = 2 * np.pi * i / 5; h = .75 + .3 * (i % 2); q = lambda o: (np.sin(t) * o, 2.2 + h * (1 - (o - .6) ** 2 * 2.6), np.cos(t) * o); m.add(tube([q(o) for o in (.1, .4, .7, 1.0)], [.34, .27, .20, .10], 7, 7), "plush", "F8DFA6"); m.add(up(knob(.13, 0, 6, 1, 4), q(1.2)), "plush", "FFEFC8")
@toy("d_lens", 520)
def lens(m):
    m.add(up(hoop(1.12, .14, 24, 6, True)), "brass", "F2694A"); m.add(up(lathe([(.11, 0), (.10, .15), (.16, .5), (.14, 1.1), (.18, 1.4), (.12, 1.52), (0, 1.54)], 10, 60), (1.22, 0, 0), (0, 0, -90)), "wood", "22A99C")
    for x, w in ((1.26, .19), (2.55, .17)): m.add(up(band(w, 0, .16, 10, .04), (x, 0, 0), (0, 0, 90)), "brass", "FFC94F")
@toy("d_surge", 700)
def surge(m):
    # One metre of wave, curling forward (+z); the game stretches it.
    prof = smooth([(-.95, 0), (-.72, .45), (-.30, .88), (.16, 1.02), (.50, .84), (.48, .62), (.22, .66), (.12, .40), (.42, 0)], 14)
    for i, (x, k) in enumerate(((-.40, .74), (-.20, .90), (0, 1.0), (.20, .88), (.40, .72))):      # five rolls of plush side by side, the middle one ahead
        m.add(up(plate(np.c_[-prof[:, 0], prof[:, 1] * k], .115, .05), (x, 0, .10 * k - .1), (0, 90, 0)), "plush", "D9A860", tint=fade(1, [(0, ("CF9C54", "DDAE66")[i % 2]), (.45, ("DDAE66", "EBC581")[i % 2]), (.80 * k, "FFE9B8")])); m.add(up(knob(.135, 0, 7, .9, 4), (x, .80 * k, .46 * k)), "plush", "FFF6DF")
@toy("frozen_clock", 900)
def clock(m):
    R = lambda q, at=(0, 0, 0): up(q, at, (90, 0, 0))
    m.add(R(lathe([(0, -.10), (.30, -.09), (.38, -.02), (.38, .06), (.33, .10), (.30, .075), (0, .075)], 20, 40)), "brass", "FFC53D"); m.add(up(decal(outline("circle", .305, steps=18), .078, False)), "paper", "FFF4DC")
    for k in range(12): a = k * np.pi / 6; m.add(up(decal(bar(0, .225, 0, .275, .034 if k % 3 else .055), .0800, False), turn=(0, 0, -k * 30)), "paper", INK_)
    for deg, l, w in ((-(11 + 55 / 60) * 30, .16, .045), (-330, .235, .030)): m.add(up(plate(bar(0, -.02, 0, l, w), .008, .004, back=False), (0, 0, .092), (0, 0, deg)), "tin", INK_)
    m.add(up(button(.036, .012), (0, 0, .105)), "plastic", "E8443A")
    for s in (-1, 1):
        m.add(up(lathe([(.16, 0), (.15, .07), (.09, .13), (0, .15)], 10, 60), (s * .23, .33, 0), (0, 0, -s * 34)), "tin", "C3D3E2"); m.add(up(knob(.035, 0, 6, 1, 3), (s * .32, .47, 0)), "brass", "E8443A"); m.add(up(lathe([(.05, 0), (.035, .14)], 6), (s * .23, -.44, 0), (0, 0, s * 25)), "wood", "8A5230")
    m.add(up(tube([(0, .36, 0), (0, .50, 0)], [.018], 5, 2)), "tin", "C3D3E2"); m.add(up(knob(.05, 0, 6, .8, 4), (0, .52, 0)), "wood", "8A5230")
@toy("frozen_note", 240)
def f_note(m):
    m.add(up(knob(.30, 0, 10, .85, 6), turn=(0, 0, 20), scale=(1.15, 1, .72)), "brass", "FFC53D"); m.add(up(block(.10, .78, .10, .02), (.27, .40, 0)), "brass", "FFC53D"); m.add(plate(smooth([(.24, .80), (.44, .72), (.60, .48), (.58, .74), (.34, .92)], 8), .05, .03), "felt", "E8443A")
def snowball(m, R, rows, n, twigs, h):
    f = bumpy(ball((0, 0, 0), R), lambda p: .035 * R * (np.sin(p[:, 0] * 5 / R) * np.sin(p[:, 1] * 4 / R + 1) + np.sin(p[:, 2] * 5 / R + p[:, 0] * 2 / R))) if 0 else ball((0, 0, 0), R)
    g = join(f, *[ball(np.array(q) / np.linalg.norm(q) * R * .80, R * .34) for q in ((1, .3, .4), (-.6, .8, .3), (.2, -.7, .8), (-.8, -.4, -.4), (.3, .5, -1), (-.2, .1, 1))], k=.12 * R)
    m.add(puff(g, (-1.3 * R,) * 3, (1.3 * R,) * 3, h, .7), "plush", "F4FAFF", tint=lambda v: rgb("F8FCFF") * step(-1.1 * R, .5 * R, v[:, 1])[:, None] + rgb("BFDDF5") * (1 - step(-1.1 * R, .5 * R, v[:, 1]))[:, None])
    for q in twigs: q = np.array(q, float); q /= np.linalg.norm(q); m.add(tube([q * R * .9, q * R * 1.3, q * R * 1.5 + (0, .08 * R, 0)], [.055 * R, .04 * R, .02 * R], 5, 4), "wood", "8A5A3C")
@toy("boss_snowball", 1000)
def big_ball(m): snowball(m, 1.0, 9, 14, ((1, .2, .3), (-.6, .7, -.5), (.1, -.8, .7)), .20); m.add(facing(button(.15, .04), (-.35, .45, .88), (-.35, .45, .85)), "plastic", "E8443A")
@toy("frozen_snowball", 330)
def small_ball(m): snowball(m, .34, 5, 8, (), .125); m.add(up(knob(.085, 0, 7, 1, 4), (0, .30, -.16)), "clay", "E8443A")
@toy("boss_flake", 720)
def flake(m):
    # Cut from felt, lying flat; a button holds the layers together. Two metres to the tips.
    arm_ = [(-.13, 0), (-.11, 1.0), (-.52, 1.38), (-.40, 1.54), (-.10, 1.30), (-.10, 1.66), (0, 1.98), (.10, 1.66), (.10, 1.30), (.40, 1.54), (.52, 1.38), (.11, 1.0), (.13, 0)][::-1]
    m.add(merged([up(up(plate(np.array(arm_), .13, .06), turn=(0, 0, t)), turn=(-90, 0, 0)) for t in range(0, 360, 60)]), "felt", "C8F0FF"); m.add(up(plate(outline("star", .72, 6, .6), .20, .02), turn=(-90, 0, 0)), "felt", "FFFFFF"); m.add(up(button(.24, .05, 8), (0, .20, 0), (-90, 0, 0)), "plastic", "4FB8FF")
@toy("boss_twister", 1100)
def twister(m):
    # A rope of sand wound into a funnel.
    a = np.linspace(0, 2 * np.pi * 6.5, 72); w = np.linspace(.42, 1.32, 72); m.add(tube(np.c_[np.cos(a) * w, .12 + a / a[-1] * 3.2, np.sin(a) * w], np.linspace(.17, .31, 72), 5, 72), "plush", "E8C078", tint=lambda v: np.where((np.sin(np.arctan2(v[:, 2], v[:, 0]) * 2 + v[:, 1] * 2) > 0)[:, None], rgb("F6DFA8"), rgb("DDAE66")))
    for i in range(6): t = i * 2.3; r = .66 + i * .14; m.add(up(plate(star(.16, 5, .55), .04, .03) if i % 2 else button(.14, .04), (np.sin(t) * r, .4 + i * .55, np.cos(t) * r), (0, np.degrees(t), 0)), "felt" if i % 2 else "plastic", ("22A99C", "F2694A", "FFC94F")[i % 3])
@toy("boss_wall", 420)
def wall(m):
    m.add(up(block(.90, 1.86, 1.80, .06), (0, .93, 0)), "wood", "D9A860"); m.add(up(block(1.02, .32, 1.90, .07), (0, 1.99, 0)), "wood", "F2D08A"); m.add(up(block(.98, .22, 1.86, .05), (0, .13, 0)), "wood", "B98246")
    for s in (-1, 1):
        T = lambda q, y, x: up(q, (s * x, y, 0), (0, s * 90, 0)); m.add(T(plate(outline("circle", .34, steps=14), .04, .02, back=False), 1.25, .46), "clay", "22A99C"); m.add(T(plate(star(.21, 5, .55), .03, .02, back=False), 1.25, .52), "clay", "FFC94F"); m.add(T(block(1.3, .12, .04, .01), .58, .455), "wood", "B98246")
@toy("boss_trap", 420)
def trap(m):
    m.add(block(1.5, .17, 2.1, .04), "wood", "C98A4E")
    for z in (-.78, .82): m.add(up(block(1.54, .18, .16, .03), (0, .005, z)), "felt", "A5506A")
    # The cheese.
    m.add(up(plate([(-.42, -.30), (.42, -.30), (.0, .42)], .19, .05), (0, .29, .42), (-90, 0, 0)), "clay", "FFD23F"); m.add(merged([up(knob(.085, 0, 6, .45, 3), (x, .475, z)) for x, z in ((-.17, .58), (.13, .50), (.0, .24))]), "clay", "E59A24")
    m.add(up(coil(.10, .035, 3, .62, 4, 7), (-.31, .12, -.90), (0, 0, -90)), "tin", "8FA2B8")
@toy("boss_trap_bar", 220)
def trap_bar(m): m.add(tube([(-.62, 0, 0), (-.62, 0, -.55), (-.55, 0, -.90), (.55, 0, -.90), (.62, 0, -.55), (.62, 0, 0)], [.075], 6, 16), "tin", "DFE8F4")

# --- Coins and presents ------------------------------------------------------------------------------------------------------------
@toy("coin_spot_coin", 340)
def spot_coin(m):
    a = np.arange(28) * 2 * np.pi / 28; r = np.where(np.arange(28) % 2, .64, .605); m.add(up(plate(np.c_[np.cos(a) * r, np.sin(a) * r], .045, .04, .02, back=False), (0, .045, 0), (-90, 0, 0)), "brass", GOLD_); m.add(up(hoop(.48, .028, 20, 3, True), (0, .092, 0)), "brass", "FFE08A")
    m.add(up(plate(star(.33, 5, .55), .02, .02, back=False), (0, .105, 0), (-90, 180, 0)), "brass", "F08A2C")
@toy("pad", 1300)
def pad(m):
    # A trampoline in an embroidery hoop.
    n = 24; stripes = lambda v: np.where((np.floor((np.arctan2(v[:, 2], v[:, 0]) + np.pi) / (2 * np.pi) * n + .5) % 2 < 1)[:, None], rgb("FF6B52"), rgb("FFF0D2")); parts = []
    for k in range(n): a = np.linspace(k, k + 1, 3) * 2 * np.pi / n; m.add(tube([(np.cos(t) * 1.58, .10, np.sin(t) * 1.58) for t in a], [.125], 5, 2), "plush", ("FF6B52", "FFF0D2")[k % 2])
    m.add(lathe([(1.22, .05), (1.20, .11), (.6, .085), (0, .075)], 24, 70), "felt", "4F93B4"); m.add(up(hoop(1.18, .035, 20, 3, True), (0, .11, 0)), "knit", "BFE3F2")
    for i in range(16): t = np.pi * 2 * i / 16; m.add(up(block(.09, .06, .34, .015), (np.sin(t) * 1.36, .115, np.cos(t) * 1.36), (0, np.degrees(t), 0)), "tin", "C9D6E2")
    for s in (0, .5): m.add(up(plate([(-.56, -.24), (0, .16), (.56, -.24), (.56, .02), (0, .42), (-.56, .02)][::1], .02, .015, back=False), (0, .115, -.20 + s), (90, 0, 0), scale=(1, 1, 1)), "felt", GOLD_)
@toy("present", 420)
def present(m):
    # The paper takes the colour of its present.
    m.add(merged([up(block(.80, .56, .80, .05), (0, .29, 0)), up(block(.90, .20, .90, .05), (0, .68, 0))]), "paper", "FFFFFF")
    for t in (0, 90): m.add(up(block(.19, .54, .825, .012), (0, .29, 0), (0, t, 0)), "felt", "FFF0D2"); m.add(up(block(.19, .215, .925, .012), (0, .68, 0), (0, t, 0)), "felt", "FFF0D2")
    for s in (-1, 1): m.add(up(plate(smooth([(0, -.03), (s * .22, -.05), (s * .36, .08), (s * .22, .22), (0, .05)][::1], 9), .09, .05), (0, .83, 0), (0, 25, 0)), "felt", GOLD_)
    m.add(up(knob(.095, 0, 7, 1, 4), (0, .87, 0)), "felt", "F08A2C")
