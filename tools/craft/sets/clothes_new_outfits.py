"""The four everyday outfits: tin soldier, fur barbarian, star mage and forest rogue. Tops, arms with hands, legs with boots."""
from clothes_new_kit import *
CREAM, BRASS, TIN, LEATHER, DARK = "F4E6C8", "E9AE3C", "B9C4CC", "7E4A2C", "4A3A44"
PEAR = [(.39, .420), (.50, .412), (.64, .362), (.72, .345), (.84, .368), (.96, .352), (1.07, .285), (1.15, .175), (1.185, .04)]
ROWS = [.39, .45, .52, .60, .68, .74, .81, .90, .99, 1.06, 1.12, 1.165, 1.185]
def soft(waves=7, much=.020, phase=.6, pinch=.008):
    """Folds that open under the belt, small gathers at the waist."""
    return lambda a, y: much * np.sin(a * waves + phase) * step(.68, .42, y) + pinch * np.sin(a * 14 + 1) * np.exp(-((y - .70) / .09) ** 2)
def valley(b, k=6.0, low=.80):
    """Darker down in the folds, under the arms and at the belt."""
    return lambda v: np.clip(1 + k * b.folds(np.arctan2(v[:, 0], v[:, 2] / b.deep), v[:, 1]), low, 1.12) * (1 - .22 * np.exp(-((v[:, 1] - .71) / .06) ** 2))
def side(m, mesh_, s, mat, color, bone, slot="fixed", *by): put(m, mesh_ if s > 0 else flipped(mesh_), mat, color, bone, slot, *by)
def collar(R=.205, y=1.150, r=.055, n=24, k=8, tilt=-.02): return chin(hoop(loop(R, y - .045, R * .95, n, .01, tilt), r, k))
PUFF = [(.12, .05), (.20, .098), (.31, .126), (.455, .106), (.57, .128), (.65, .112), (.69, .070)]
gather = lambda a, x: .008 * np.sin(a * 6) * step(.52, .66, x) - .006 * np.sin(a * 5 + 1) * step(.30, .16, x)
def pair(name, arm_=None, leg_=None):
    for s, t in ((1, "left"), (-1, "right")):
        if arm_: piece(f"arm_{t}_{name}", 1100)(lambda m, s=s: arm_(m, s))
        if leg_: piece(f"leg_{t}_{name}", 1100)(lambda m, s=s: leg_(m, s))
low = lambda s: "lowerleg." + ("l" if s > 0 else "r")

# --- Knight: a tin soldier in padded grey felt, red tabard with a heart, tin epaulettes -----------------------
GREY, RED = "9DB0C4", "CF3B40"
kn = Body(PEAR, soft())
quilt = lambda v: 1 - .13 * np.exp(-((np.modf(np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi) * 22 + 22)[0] - .5) / .14) ** 2)
@piece("top_knight", 3300)
def top_knight(m):
    put(m, kn.sheet(ROWS, 48), "felt", GREY, short, "top", valley(kn), high(.39, .6, .90, 1.03))
    put(m, kn.hemline(.415, .045, 36), "felt", CREAM, short)
    # The tabard: front and back, ending in a soft point
    for d in (0, 180):
        w = lambda t: np.interp(t, [0, .3, .62, 1], [.215, .200, .185, .130]); P = []
        for t in np.linspace(0, 1, 11):
            y = 1.10 + (.46 - 1.10) * (1 - t); u = np.array([-1.0, -.97, -.5, 0, .5, .97, 1.0]); dip = -.055 * (1 - np.abs(u)) * (1 - step(0, .35, t)); R = np.interp(y, kn.y, kn.r)
            P.append(kn.p(np.radians(d) + u * w(t) / R, y + dip, np.array([.0, .020, .023, .024, .023, .020, .0]) + np.array([0, 1, 1, 1, 1, 1, 0]) * .016 * step(.66, .54, y)))
        P.insert(0, P[0] - (P[0] - [0, 1, 0] * P[0]) * .06); put(m, grid(P, closed=False), "felt", RED, short, "fixed", high(.42, 1.1, .92, 1.06))
        edge = [(d + k * np.degrees(np.interp((y - .46) / .64, [0, .3, .62, 1], [.215, .200, .185, .130]) * .84 / np.interp(y, kn.y, kn.r)), y - .018, d + k * np.degrees(np.interp((y - .46) / .64, [0, .3, .62, 1], [.215, .200, .185, .130]) * .84 / np.interp(y, kn.y, kn.r)), y + .018) for k in (-1, 1) for y in (.49, .55, .61, .80, .86, .92, .98)]
        put(m, kn.stitch(edge[:3] + edge[7:10], off=.043), "felt", CREAM, short); put(m, kn.stitch(edge[3:7] + edge[10:], off=.027), "felt", CREAM, short)
    g_, w_ = stiff([kn.patch(outline("heart", 1, steps=18), 0, .925, .088, .048, rings=(.7,), low=.026)], short); put(m, g_, "felt", CREAM, w_)
    put(m, kn.band(.705, .048, .036), "leather", "5E3F38", short, "fixed", .98)
    p, n = kn.at(0, .705, .040); sewn(m, p, n, .082, "tin", "DDE4E8", "spine", holes=4, sides_=16)
    put(m, collar(.200, 1.150, .058), "felt", RED, "chest", "fixed", high(1.09, 1.2, .82, 1.05))
def arm_knight(m, s):
    side(m, sleeve(swept(PUFF, 11), 16, gather), s, "felt", GREY, arm(s), "top", out(.10, .3, .80, 1.02), out(.58, .69, 1, .85))
    side(m, sleeve([(.625, .06), (.615, .125), (.630, .142), (.655, .138), (.735, .108), (.755, .112), (.765, .095), (.758, .05)], 16), s, "tin", TIN, arm(s))
    hand(m, s, "felt", "F7EFDF", "fixed")
    # Epaulette: a tin dome with a brass fringe
    a = np.arange(16) * 2 * np.pi / 16; dome = grid([np.c_[np.sin(a) * r, np.full(16, y), np.cos(a) * r * .95] for r, y in ((.125, -.012), (.148, -.004), (.146, .016), (.112, .058), (.06, .083), (.004, .090))]); at = dict(by=(.330, 1.150, 0), turn=(0, 0, -14))
    side(m, placed(dome, **at), s, "tin", "CBD5DB", rides(s))
    q = np.arange(28) * 2 * np.pi / 28; z = np.arange(28) % 2; side(m, placed(grid([np.c_[np.sin(q) * r, y + dy * z, np.cos(q) * r * .95] for r, y, dy in ((.120, -.045, .015), (.150, -.058, .030), (.140, .0, 0))]), **at), s, "brass", BRASS, rides(s))
def leg_knight(m, s):
    side(m, trouser(), s, "felt", "4B5468", leg(s), "legs", high(.2, .5, .85, 1.05))
    side(m, boot(.255), s, "leather", "667C90", bootw()(s), "boots", high(.0, .16, .72, 1.02))
    side(m, hoop(loop(.128, .302, .128, 16) + [.171, 0, -.02], .036, 6), s, "felt", RED, low(s))
    side(m, knob((.175, .285, .142), (.066, .062, .036), 10, 5), s, "tin", "CBD5DB", low(s))
pair("knight", arm_knight, leg_knight)

# --- Barbarian: blue wool, a big fur collar and hem, a wide belt with a wooden toggle ----------------------------
WOOL, FUR, HIDE = "4C80AE", "EADFC9", "8A4F32"
ba = Body([(.42, .410), (.52, .408), (.64, .372), (.72, .355), (.84, .378), (.96, .358), (1.07, .285), (1.15, .175), (1.185, .04)], soft(6, .016))
def tufts(R, y, n, shape, deep=.95, jag=.03, z=0, seed=0):
    """Fur: a ring whose section is `shape` (outward, up), pulled into tufts."""
    a = np.arange(n) * 2 * np.pi / n; k = np.arange(n); rows = []
    for j, (o, h, g) in enumerate(shape):
        t = ((k + j) % 2 * 2 - 1) * jag * g * (.65 + .7 * rand(k // 2 + 9 * j, seed)); rows.append(np.c_[np.sin(a) * (R + o + t * .55), np.full(n, y + h) - np.abs(t) * (h < 0) * ((k + j) % 2), np.cos(a) * (R + o + t * .55) * deep + z])
    return grid(rows)
FLUFF = [(-.04, -.03, 0), (.045, -.078, 1.5), (.084, -.035, 1.0), (.084, .008, .8), (.052, .040, .6), (0, .050, .3), (-.05, .035, 0)]
@piece("top_barbarian", 3300)
def top_barbarian(m):
    put(m, ba.sheet(ROWS[1:], 44), "felt", WOOL, short, "top", valley(ba), high(.42, .7, .86, 1.03))
    put(m, tufts(.395, .455, 44, FLUFF, .93, .030), "plush", FUR, short, "fixed", high(.35, .50, .74, 1.04))
    mantle = [(-.045, -.10, 0), (.080, -.128, 1.6), (.104, -.075, 1.2), (.085, -.025, 1.0), (.030, .030, .8), (-.050, .070, 0)]
    put(m, chin(tufts(.262, 1.095, 40, mantle, .95, .034, .0, 3)), "plush", FUR, "chest", "fixed", high(.95, 1.14, .74, 1.05))
    put(m, ba.strap([(-62, .98), (-28, .90), (8, .79), (40, .68)], .039, .026, 12), "leather", HIDE, short, "fixed", 1.12)
    put(m, ba.strap([(132, .68), (165, .78), (200, .90), (240, .99)], .039, .026, 12), "leather", HIDE, short, "fixed", 1.12)
    put(m, ba.band(.690, .053, .034), "leather", HIDE, short, "fixed", .92)
    put(m, ba.stitch([(d, .729, d + 7, .729) for d in range(-170, 190, 14)] + [(d, .651, d + 7, .651) for d in range(-170, 190, 14)], .007, .042), "felt", CREAM, short)
    p, n = ba.at(0, .690, .046); sewn(m, p, n, .098, "wood", "D9A05E", "spine", holes=2, sides_=14, roll=20)
def arm_barbarian(m, s):
    side(m, sleeve(swept([(.12, .05), (.20, .100), (.32, .130), (.47, .122), (.56, .128), (.60, .10)], 10), 16, gather), s, "felt", WOOL, arm(s), "top", out(.10, .3, .8, 1.02), out(.5, .6, 1, .86))
    side(m, sleeve([(.55, .05), (.56, .100), (.62, .106), (.70, .098), (.735, .06)], 14), s, "leather", HIDE, arm(s), "fixed", 1.1)
    n = 20; k = np.arange(n); jag = lambda i, j: .018 * (((i + j) % 2) * 2 - 1) * (.6 + .8 * rand(i // 2 + j * 5))
    side(m, hoop(wrist(.650, .098, n), .052, 7, 0, jag), s, "plush", FUR, arm(s), "fixed", lambda v: .80 + .24 * step(1.0, 1.2, v[:, 1]))
    hand(m, s, "leather", "A5653F", "fixed")
def leg_barbarian(m, s):
    side(m, trouser(.138, .126, puff=.008), s, "felt", "B59A7A", leg(s), "legs", high(.2, .5, .84, 1.04))
    side(m, boot(.245, .140), s, "leather", "7A5138", bootw()(s), "boots", high(.0, .16, .74, 1.04))
    n = 20; jag = lambda i, j: .017 * (((i + j) % 2) * 2 - 1) * (.6 + .8 * rand(i // 2 + j * 5))
    side(m, hoop(loop(.130, .296, .130, n) + [.171, 0, -.02], .046, 7, 1, jag), s, "plush", FUR, low(s), "fixed", high(.26, .37, .78, 1.05))
pair("barbarian", arm_barbarian, leg_barbarian)

# --- Mage: a long violet robe with sewn stars, a teal sash and wide sleeves ---------------------------------------
VIOLET, TEAL, GOLD = "5D50B0", "2FA39B", "F2C14A"
ma = Body([(.235, .485), (.32, .458), (.45, .415), (.58, .372), (.70, .338), (.84, .362), (.96, .350), (1.07, .285), (1.15, .175), (1.185, .04)], lambda a, y: .026 * np.sin(a * 7 + .4) * step(.66, .28, y) + .007 * np.sin(a * 14 + 1) * np.exp(-((y - .70) / .08) ** 2))
@piece("top_mage", 3300)
def top_mage(m):
    f = lambda v: np.clip(1 + 6 * ma.folds(np.arctan2(v[:, 0], v[:, 2] / .93), v[:, 1]), .80, 1.14)
    put(m, ma.sheet([.235, .30, .38, .46, .54, .62, .69, .76, .86, .96, 1.06, 1.13, 1.18], 46), "felt", VIOLET, skirt, "top", f, high(.24, .60, .84, 1.06))
    a = np.arange(48) * 2 * np.pi / 48; put(m, grid([ma.p(a, y, o) for y, o in ((.232, -.01), (.236, .016), (.285, .016), (.290, .0))]), "felt", GOLD, skirt, "fixed", f)
    for d, y, r, t in ((-26, .50, .060, 10), (20, .42, .078, -12), (70, .53, .058, 14), (116, .41, .075, 0), (150, .42, .066, -10), (214, .43, .076, 8), (252, .53, .058, 4), (298, .41, .070, -8), (-32, .93, .052, 12)):
        put(m, ma.patch(star(1, .5), d, y, r, .014, t), "felt", "FBE9A8", skirt)
    put(m, ma.moon(180, .55, .105, .016, -20), "felt", "FBE9A8", skirt)
    put(m, ma.band(.690, .060, .034, 40, lambda a: .012 * np.sin(a)), "felt", TEAL, skirt, "fixed", lambda v: 1 + .10 * np.sin(v[:, 1] * 130))
    tail = ma.strap([(17, .66), (20, .56), (21, .46), (23, .345)], .046, .030, 9, [.75, 1, 1.15, 1.25]); put(m, tail, "felt", TEAL, skirt, "fixed", high(.33, .66, 1.08, .86))
    p, n = ma.at(16, .690, .050); put(m, facing(flat(star(1, .55), .088, .020), p, n, 8), "brass", BRASS, "spine")
    # A wide turned-down collar with a point in front and behind
    n = 36; a = np.arange(n) * 2 * np.pi / n; dip = .075 * np.abs(np.cos(a)) ** 3; put(m, chin(grid([np.c_[np.sin(a) * r, y - dip * g, np.cos(a) * r * .97 + dip * g * np.sign(np.cos(a)) * .3] for r, y, g in ((.27, 1.035, .8), (.345, 1.020, 1), (.350, 1.045, .95), (.285, 1.115, .5), (.215, 1.175, 0), (.16, 1.185, 0))])), "felt", TEAL, "chest", "fixed", high(.95, 1.15, 1.08, .92))
    put(m, knob((0, 1.055, .350), (.036, .036, .026), 8, 5), "brass", BRASS, "chest")
def arm_mage(m, s):
    bell = [(.12, .05), (.20, .098), (.31, .122), (.44, .128), (.56, .152), (.66, .180), (.715, .190), (.725, .182), (.70, .155), (.60, .115)]
    side(m, sleeve(swept(bell, 14), 18, lambda a, x: .010 * np.sin(a * 5 + .5) * step(.45, .7, x), sag=.22), s, "felt", VIOLET, arm(s), "top", out(.10, .3, .8, 1.02), lambda v: np.where((np.abs(v[:, 0]) > .55) & (np.hypot(v[:, 1] - 1.1, v[:, 2]) < .13), .55, 1.0))
    n = 18; a = np.arange(n) * 2 * np.pi / n; r = .190 + .010 * np.sin(a * 5 + .5); r = r * (1 + .22 * (np.sin(a) < 0) * 1.0); side(m, hoop(np.c_[np.full(n, .714), 1.103 + np.sin(a) * r, np.cos(a) * r], .021, 6, 0), s, "felt", GOLD, arm(s))
    side(m, sleeve([(.55, .07), (.66, .082), (.74, .080), (.752, .05)], 12), s, "felt", CREAM, arm(s)); hand(m, s)
def leg_mage(m, s):
    side(m, trouser(.128, .118), s, "felt", "3F3A72", leg(s), "legs", high(.2, .5, .85, 1.05))
    curl = lambda b: join(b, pill((.186, .095, .24), (.190, .175, .330), .060, .030), k=.05)
    side(m, boot(.215, .130, extra=curl), s, "leather", "A9613F", bootw()(s), "boots", high(.0, .16, .74, 1.04))
    side(m, hoop(loop(.120, .262, .120, 16) + [.171, 0, -.02], .036, 6), s, "felt", TEAL, low(s))
    side(m, knob((.191, .195, .345), .034, 8, 5), s, "brass", BRASS, "foot.l" if s > 0 else "foot.r")
pair("mage", arm_mage, leg_mage)

# --- Rogue: two layers of leaves, a hood on the back, laces and a pouch --------------------------------------------
LEAF_, MOSS, TAN = "3FA05C", "1F6B55", "B9794B"
ro = Body([(.44, .408), (.52, .405), (.64, .362), (.72, .345), (.84, .368), (.96, .352), (1.07, .285), (1.15, .175), (1.185, .04)], soft(8, .012))
saw = lambda count, deep: (lambda a: deep * (np.abs(np.modf(a / (2 * np.pi) * count + 1e-6)[0] * 2 - 1) ** 1.2))
@piece("top_rogue", 3300)
def top_rogue(m):
    under = Body([(.355, .425), (.50, .398), (.62, .35)], soft(8, .012)); n = 48; cut = lambda a: .075 * np.abs(np.cos(a * 4 + .01))
    put(m, under.sheet([.355, .43, .51, .60], n, .024, cut=lambda a: saw(12, .085)(a + np.pi / 12)), "felt", MOSS, short, "fixed", high(.35, .55, 1.08, .75))
    put(m, ro.sheet([.44, .50, .56, .62, .68, .74, .81, .90, .99, 1.06, 1.12, 1.165, 1.185], n, .026, cut=saw(12, .085)), "felt", LEAF_, short, "top", valley(ro), high(.42, .7, 1.05, 1.0))
    veins = [(d, .475, d, .575) for d in range(15, 360, 30)]; put(m, ro.stitch(veins, .007, .005), "felt", "BFE08A", short)
    put(m, ro.band(.700, .045, .034), "leather", "7A452A", short)
    p, n_ = ro.at(0, .700, .042); sewn(m, p, n_, .078, "wood", "E0AC6A", "spine", holes=4, sides_=14)
    # Laces on the chest
    put(m, ro.patch([(-.045, -.13), (.045, -.13), (.075, .13), (-.075, .13)], 0, .905, 1, .010), "felt", CREAM, short)
    put(m, ro.stitch([(-k * 10, y, k * 10, y + .055) for y in (.80, .865, .93) for k in (-1, 1)], .011, .018), "leather", "7A452A", short)
    # Pouch on the hip
    p, n_ = ro.at(-58, .625, .055); pouch = blob(join(box((0, -.02, 0), (.085, .075, .05), .045), k=.01), (-.1, -.11, -.06), (.1, .07, .06), .040, .7); put(m, facing(pouch, p, n_), "leather", TAN, "hips", "fixed", 1.0)
    put(m, facing(flat([(-.092, .05), (-.085, -.02), (0, -.055), (.085, -.02), (.092, .05)], 1, .012), p + n_ * .050 + [0, .012, 0], n_ + [0, .15, 0]), "leather", "7A452A", "hips"); put(m, facing(knob((0, 0, 0), .020, 6, 4), p + n_ * .066 + [0, -.022, 0], n_), "wood", "E0AC6A", "hips")
    # The hood, folded down
    n = 30; a = np.arange(n) * 2 * np.pi / n; b = np.clip(-np.cos(a), 0, 1) ** 1.5; f = np.clip(np.cos(a), 0, 1) ** 4
    put(m, chin(grid([np.c_[np.sin(a) * (r + b * bx * .5), y - b * dy - f * .05 * (r > .22), np.cos(a) * r * .97 - b * bx] for r, y, bx, dy in ((.21, 1.055, .03, .15), (.285, 1.060, .085, .17), (.315, 1.105, .10, .11), (.285, 1.165, .075, .03), (.225, 1.190, .035, 0), (.165, 1.165, .0, 0))])), "felt", MOSS, "chest", "fixed", high(.93, 1.17, .82, 1.12))
    p = np.array([.0, 1.035, .325]); put(m, facing(flat(leafy(), .070, .012), p + [.05, 0, 0], (.25, .1, 1), 60), "felt", "BFE08A", "chest"); put(m, facing(flat(leafy(), .070, .012), p - [.05, 0, 0], (-.25, .1, 1), -60), "felt", "BFE08A", "chest"); put(m, knob(p + [0, 0, .022], .027, 8, 5), "wood", "E0AC6A", "chest")
def arm_rogue(m, s):
    side(m, sleeve(swept([(.12, .05), (.20, .098), (.31, .126), (.455, .108), (.55, .116), (.61, .085)], 10), 16, gather), s, "felt", LEAF_, arm(s), "top", out(.10, .3, .80, 1.02), out(.58, .69, 1, .85))
    # A leaf-shaped shoulder cap
    n = 16; a = np.arange(n) * 2 * np.pi / n; j = np.arange(n) % 2; side(m, placed(grid([np.c_[np.sin(a) * (r + dr * j), y - .035 * j * g, np.cos(a) * (r + dr * j)] for r, y, dr, g in ((.130, -.035, .025, 1), (.146, -.025, .03, 1), (.120, .035, .008, .3), (.07, .068, 0, 0), (.004, .078, 0, 0))]), by=(.325, 1.158, 0), turn=(0, 0, -14)), s, "felt", MOSS, rides(s), "fixed", high(1.1, 1.25, .95, 1.12))
    side(m, sleeve([(.575, .06), (.565, .122), (.580, .134), (.60, .130), (.70, .104), (.735, .106), (.745, .09), (.735, .05)], 16), s, "leather", TAN, arm(s), "fixed", 1.0)
    side(m, merged([tube([(.60, 1.103 + z, .128), (.66, 1.103 - z, .118)], [.009, .009], 4) for z in (-.035, .035)] + [tube([(.66, 1.103 + z, .118), (.715, 1.103 - z, .106)], [.009, .009], 4) for z in (-.030, .030)]), s, "leather", "7A452A", arm(s))
    hand(m, s, "leather", "8B5434", "fixed")
def leg_rogue(m, s):
    side(m, trouser(), s, "felt", "8C5A40", leg(s), "legs", high(.2, .5, .85, 1.05))
    side(m, boot(.250), s, "leather", TAN, bootw()(s), "boots", high(.0, .16, .74, 1.03))
    n = 18; a = np.arange(n) * 2 * np.pi / n; j = np.arange(n) % 2; side(m, grid([np.c_[.171 + np.sin(a) * r, y - .030 * j * g, np.cos(a) * r - .02] for r, y, g in ((.130, .285, 1), (.166, .275, 1), (.164, .335, .2), (.140, .350, 0), (.105, .330, 0), (.02, .325, 0))]), s, "leather", "7A452A", low(s), "fixed", 1.08)
pair("rogue", arm_rogue, leg_rogue)
