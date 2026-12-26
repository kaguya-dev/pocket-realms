"""The five armours. Each takes the place of top and arms (hands included); _1 to _3 are added on top of it by rarity."""
from clothes_new_outfits import *
from piece import _len
LINEN, SILVER, SEW = "F3E6CB", "DDE5EA", "FFF1D2"
SLEEVE = [(.12, .05), (.20, .098), (.30, .128), (.455, .110), (.57, .130), (.65, .112), (.69, .070)]
def linen_sleeves(m, color=LINEN, slot="top", shape=SLEEVE, steps=9, n=13): sides(m, sleeve(swept(shape, steps), n, gather), "felt", color, arm, slot, out(.10, .3, .80, 1.02), out(.58, .69, 1, .85))
def coat(b, ys, n, gap, off=0.0, thick=.034):
    """Cloth that is open in front: gap(y) is half the opening, in radians."""
    rows = []
    for k, y in enumerate([ys[0]] + list(ys)):
        g = gap(max(y, ys[0])); a = np.linspace(g, 2 * np.pi - g, n); a = np.r_[a[0], a, a[-1]]; o = np.r_[off - thick, np.full(n, off), off - thick]; rows.append(b.p(a, y, o - (thick if k == 0 else 0), 0 if k else -.012))
    return chin(grid(rows, closed=False))

# --- Felt vest: thick green felt with blanket stitches over a linen shirt ----------------------------------------
fv = Body([(.475, .445), (.56, .425), (.66, .400), (.74, .388), (.85, .402), (.96, .385), (1.07, .315), (1.15, .215), (1.19, .15)], lambda a, y: .010 * np.sin(a * 6 + .5) * step(.66, .45, y))
gape = lambda y: float(np.interp(y, [.47, .88, 1.00, 1.19], [.075, .085, .30, .85]))
@piece("armor_felt_vest", 2500)
def felt_vest(m):
    hands(m); linen_sleeves(m)
    shirt = Body(PEAR, soft(7, .016)); put(m, shirt.sheet([.385, .45, .52, .60], 34), "felt", LINEN, short, "top", high(.38, .52, 1.0, .72))
    put(m, grid([shirt.p(np.linspace(-1.0, 1.0, 9), y, .012) for y in (.55, .75, .90, 1.02, 1.12, 1.17)], closed=False), "felt", LINEN, short, "top", high(.5, 1.1, .8, 1.0))
    put(m, coat(fv, [.475, .53, .60, .68, .76, .85, .94, 1.03, 1.10, 1.16, 1.19], 30, gape), "felt", "5F9E58", short, "gear", high(.47, .8, .88, 1.05))
    put(m, fv.hemline(.488, .055, 30, 1.2, skip=lambda d: abs(d) < 9), "felt", SEW, short)
    put(m, fv.stitch([(s * (np.degrees(gape(y)) + 1.5), y, s * (np.degrees(gape(y)) + 9.5), y - .010) for y in np.arange(.57, 1.12, .075) for s in (-1, 1)]), "felt", SEW, short)
    for y in (.62, .77):
        p, n = fv.at(0, y, .030); put(m, placed(knob((0, 0, 0), (.030, .072, .026), 7, 5), p, (0, 0, 84)), "wood", "D9A05E", short)
        put(m, fv.strap([(-19, y), (0, y), (19, y)], .013, .016, 5), "felt", "7D4326", short)
    put(m, fv.patch([(-.085, .07), (-.080, -.05), (-.045, -.085), (.045, -.085), (.080, -.05), (.085, .07)], -46, .655, 1, .018), "felt", "4C8348", short, "gear")
    put(m, fv.patch(outline("heart", 1, steps=16), 40, .955, .078, .016, -10), "felt", "E0525C", short)
@piece("armor_felt_vest_1", 800)
def felt_1(m):
    """A cream shawl collar, a wide cream hem and front, and sewn flowers."""
    put(m, fv.band(.515, .046, .026, 16), "felt", "FFF4DC", short, "trim")
    for q in (-1, 1): put(m, fv.strap([(q * (np.degrees(gape(y)) + 5), y) for y in (.52, .70, .88, .98, 1.07)], .032, .030, 6), "felt", "FFF4DC", short, "trim")
    a = np.linspace(.42, 2 * np.pi - .42, 20); f = np.clip(np.cos(a), 0, 1) ** 1.5
    put(m, chin(grid([np.c_[np.sin(a) * r, y - f * d, np.cos(a) * r * .95 + f * .02] for r, y, d in ((.255, 1.085, .02), (.330, 1.045, .10), (.336, 1.070, .10), (.285, 1.130, .05), (.215, 1.178, 0))], closed=False)), "felt", "FFF4DC", "chest", "trim", high(.95, 1.17, 1.02, .90))
    for d, y, r in ((-34, .895, .066), (150, .60, .080), (210, .60, .080), (180, .72, .070), (84, .59, .066), (-88, .59, .066)):
        put(m, fv.patch(soft_leaf(5, .22, 10), d, y, r, .016, 10), "felt", "FFF4DC", short, "trim"); put(m, fv.patch(outline("circle", 1, steps=6), d, y, r * .36, .028, rings=(), low=.014), "felt", "FFB43D", short)
@piece("armor_felt_vest_2", 1000)
def felt_2(m):
    """A fluffy hem and round shoulder pads with brass piping."""
    put(m, tufts(.425, .505, 36, FLUFF, .93, .028), "plush", CREAM, short, "fixed", high(.40, .55, .76, 1.04))
    a = np.arange(14) * 2 * np.pi / 14; at = dict(by=(.345, 1.128, 0), turn=(0, 0, -14))
    sides(m, placed(grid([np.c_[np.sin(a) * r, np.full(14, y), np.cos(a) * r * 1.05] for r, y in ((.150, -.02), (.168, .01), (.140, .070), (.075, .104), (.004, .112))]), **at), "felt", "5F9E58", rides, "gear", high(1.08, 1.26, .9, 1.12))
    sides(m, placed(hoop(loop(.160, -.008, .168, 16), .026, 5), **at), "brass", BRASS, rides, "trim")
@piece("armor_felt_vest_3", 700)
def felt_3(m):
    """Glowing embroidered stars."""
    for d, y, r in ((180, .955, .120), (138, .84, .072), (222, .84, .072), (105, .76, .062), (-105, .76, .062), (66, .73, .070), (-62, .84, .070)): put(m, fv.patch(star(1, .5), d, y, r, .018, 8), "glow", "FFD966", short)
    sides(m, placed(facing(flat(star(1, .5), .075, .016), (0, .118, 0), (0, 1, .01)), (.345, 1.128, 0), (0, 0, -14)), "glow", "FFD966", rides)

# --- Button mail: a long coat of overlapping buttons ----------------------------------------------------------------
bm = Body([(.365, .455), (.48, .440), (.62, .400), (.70, .388), (.84, .400), (.96, .382), (1.07, .315), (1.15, .215), (1.18, .10)])
def coin(p, n, r, roll, k=12):
    """A light button: a rim, a dish and two holes."""
    a = np.arange(k) * 2 * np.pi / k; t = r * .22; v, nn, i = grid([np.c_[np.cos(a) * r * q, np.sin(a) * r * q, np.full(k, z)] for q, z in ((1, -t * .2), (.74, t), (0, t * .35))]); c, s = np.cos(np.radians(roll)), np.sin(np.radians(roll)); h = []
    for g in (-1, 1): o = np.array([c, s, 0]) * r * .28 * g; h.append((np.array([o + [r * .17 * np.cos(x), r * .17 * np.sin(x), t * .62] for x in (0, 2.1, 4.2)]), np.tile([0, 0, 1.0], (3, 1)), np.array([(0, 1, 2)])))
    q = np.hypot(v[:, 0], v[:, 1]) / r; return (*facing((v, nn, i), p, n), np.where(q < .5, .70, 1.06)), facing(merged(h), p, n)
lap = short
@piece("armor_button_mail", 2500)
def button_mail(m):
    rng = np.random.default_rng(11); hands(m); linen_sleeves(m, steps=6, n=10)
    put(m, bm.sheet([.365, .50, .70, .86, 1.04, 1.18], 16, 0), "leather", "6B4A38", lap, "gear", .92)
    kinds = [("C9985F", "gear", 1.0), ("C9985F", "gear", 1.16), ("C9985F", "gear", .84), (SILVER, "trim", 1), ("F2766B", "fixed", 1), ("66B9DE", "fixed", 1), ("FFD36B", "fixed", 1), ("FBF1DF", "fixed", 1)]; bag = {}; holes = []; spots = []
    for row, (y, c, r) in enumerate(((.445, 9, .152), (.590, 8, .146), (.830, 8, .146), (.975, 7, .132))):
        last = -1
        for k in range(c):
            d = 360 * (k + .5 * (row % 2)) / c; q = rng.choice(8, p=[.24, .20, .18, .10, .07, .07, .07, .07])
            while q == last: q = rng.integers(8)
            last = q; p, n = bm.at(d, y, .016 + .006 * (k % 2)); a, h = coin(p, n + [0, .26, 0], r, rng.uniform(0, 180)); bag.setdefault(q, []).append(a); holes.append((*h, 0)); spots.append(a[0].mean(0))
    for q, ms in sorted(bag.items()): g_, w_ = stiff(ms, lap); put(m, g_, "plastic", kinds[q][0], w_, kinds[q][1], kinds[q][2], high(.36, .5, .90, 1.0), np.concatenate([g[3] for g in ms]))
    c = np.repeat(np.array(spots), 6, 0); put(m, merged([h[:3] for h in holes]), "plastic", "4A2E2A", lambda v: lap(c))
    top = [coin(np.array([x, 1.098 + np.sin(a) * .112, np.cos(a) * .128]), np.array([.25, np.sin(a), np.cos(a)]), .082, 40 * a) for x, a in ((.38, .35), (.41, 1.57), (.38, 2.8))]
    sides(m, merged([t[0] for t in top]), "plastic", "C9985F", arm, "gear", np.tile(np.concatenate([t[0][3] for t in top]), 2))
    put(m, bm.band(.705, .044, .044, 16), "leather", LEATHER, lap)
    p, n = bm.at(0, .705, .046); sewn(m, p, n, .100, "plastic", "F0BE3C", "spine", "trim", holes=4, sides_=12)
    put(m, collar(.215, 1.150, .058, 14, 5), "felt", LINEN, "chest", "top", high(1.09, 1.2, .82, 1.02))
@piece("armor_button_mail_1", 600)
def mail_1(m):
    """A wide silver hem, one huge button on each shoulder and red thread crossed over the chest."""
    put(m, bm.band(.405, .050, .040, 20), "tin", SILVER, short, "trim")
    b, h = button((.465, 1.140, 0), (.55, 1, 0), .135, 16, 4, .20); sides(m, b, "tin", SILVER, rides, "trim"); sides(m, h, "plastic", "3A2430", rides)
    for q in (-1, 1): put(m, bm.strap([(-30 * q, .77), (0, .895), (34 * q, 1.02)], .021, .052, 9), "knit", "E5484D", short)
@piece("armor_button_mail_2", 900)
def mail_2(m):
    """A brass ruffle at the hem and a heavy collar of brass buttons."""
    n = 48; a = np.arange(n) * 2 * np.pi / n; w = np.cos(a * 12); put(m, grid([np.c_[np.sin(a) * (r + w * g), np.full(n, y), np.cos(a) * (r + w * g) * .93] for r, y, g in ((.42, .295, .02), (.505, .262, .032), (.512, .278, .032), (.462, .350, .012), (.440, .400, 0))]), "felt", "F2BE45", skirt, "trim", lambda v: .80 + .28 * step(.44, .52, np.hypot(v[:, 0], v[:, 2] / .93)))
    ms = [coin(np.array([np.sin(t) * .325, 1.125 - .060 * np.cos(t), np.cos(t) * .325]), np.array([np.sin(t), .55, np.cos(t)]), .062, 0, 7)[0] for t in np.radians(np.arange(0, 360, 32.73))]; put(m, merged(ms), "brass", "F2BE45", "chest", "trim")
@piece("armor_button_mail_3", 700)
def mail_3(m):
    """Glowing jewel buttons over the heart, on the back and on the shoulders."""
    for d in (0, 180):
        p, n = bm.at(d, .905, .062); b, _ = button(p, n, .118, 14, 0, .26); put(m, b, "brass", BRASS, "chest", "trim"); put(m, facing(flat(outline("circle", 1, steps=8), .078, .022, .6), p + n * .030, n), "glow", "57DCFF", "chest")
    n = np.array([.50, 1, 0]); n /= _len(n); sides(m, facing(flat(outline("circle", 1, steps=8), .088, .022, .6), np.array([.465, 1.140, 0]) + n * .032, n), "glow", "57DCFF", rides)

# --- Acorn plate: a carved nut, acorn caps on shoulders and wrists, bark petals ------------------------------------------
nut_ = Body([(.600, .405), (.66, .442), (.76, .466), (.88, .458), (.99, .405), (1.08, .325), (1.16, .215), (1.19, .12)], lambda a, y: .060 * np.exp(-(np.angle(np.exp(1j * a)) / .40) ** 2) * step(.82, .60, y), deep=.95)
tip = lambda a: -.150 * np.exp(-(np.angle(np.exp(1j * a)) / .36) ** 2)          # the nut's point, in front
def nutshine(v):
    """A polished nut: fine grain lines, a long highlight on one side."""
    a = np.arctan2(v[:, 0], v[:, 2]); grain = 1 - .05 * np.abs(np.cos(a * 4 + .4)) ** 16
    return grain * (1 + .34 * np.exp(-(np.angle(np.exp(1j * (a + .62))) / .20) ** 2 - ((v[:, 1] - .90) / .14) ** 2)) * (.80 + .26 * step(.52, .98, v[:, 1]))
def cap(n=14):
    """An acorn's cap with criss-cross scales."""
    a = np.arange(n) * 2 * np.pi / n; rows = []
    for j, (r, y, g) in enumerate(((.150, -.035, 0), (.205, -.030, 0), (.222, .005, .010), (.205, .055, .012), (.165, .110, .012), (.100, .148, .008), (.030, .160, 0), (.026, .215, 0), (.002, .222, 0))):
        s = g * (((np.arange(n) + j) % 2) * 2 - 1); rows.append(np.c_[np.sin(a) * (r + s), np.full(n, y) + s * .5, np.cos(a) * (r + s)])
    v, nn, i = grid(rows); shade = np.concatenate([1 + 9 * g * (((np.arange(n) + j) % 2) * 2 - 1) + (.10 if j < 2 else 0) for j, g in enumerate((0, 0, .010, .012, .012, .008, 0, 0, 0))]); return (v, nn, i), np.r_[shade]
CAP_AT = dict(by=(.405, 1.090, 0), turn=(0, 0, -16))
@piece("armor_acorn_plate", 2500)
def acorn_plate(m):
    hands(m, "leather", "8A5A3A", "fixed"); linen_sleeves(m, "6B5644", shape=[(.20, .05), (.24, .112), (.40, .116), (.50, .108), (.56, .10)], steps=5, n=11)
    put(m, nut_.sheet([.60, .64, .70, .78, .87, .96, 1.05, 1.12, 1.18], 39, .0, cut=tip), "wood", "A9612E", short, "gear", nutshine)
    b = Body([(.36, .455), (.62, .400)]); put(m, Body([(.40, .405), (.62, .36)]).sheet([.40, .62], 20, .02), "felt", "6B5644", short, "top", .8)
    ms = []; kind = []
    for k in range(8):
        p, n = b.at(k * 45 + 22.5, .505, .016 * (k % 2)); ms.append(facing(flat(LEAF_SHAPE * (1.25, 1), .148, .016, .5), p, n + [0, -.16, 0])); kind.append(k % 2)
    for q in (0, 1):
        g_, w_ = stiff([g for g, t_ in zip(ms, kind) if t_ == q], short, -.05); put(m, g_, "felt", ("7FA83F", "5E8A34")[q], w_, "gear", high(.37, .62, .86, 1.10))
    p, n = nut_.at(0, .975, .036); put(m, facing(merged([knob((0, 0, 0), (.084, .050, .040), 9, 5), strip([(0, .0, .02), (-.008, .064, .050), (.048, .102, .056)], [.034, .027, .024], (1, -.3, 0), .016, 5)]), p, n + [0, .25, 0]), "wood", "6E3C1E", "chest", "fixed")
    c, t = cap(); sides(m, placed(c, **CAP_AT, scale=.84), "wood", "C69A5E", rides, "gear", np.r_[t, t])
    sides(m, sleeve([(.52, .10), (.505, .118), (.525, .140), (.60, .148), (.685, .138), (.715, .112), (.71, .07)], 12), "wood", "C69A5E", arm, "gear", out(.52, .70, .85, 1.15))
LEAF_SHAPE = np.array([(0, -1.1), (.55, -.62), (.45, -.15), (.85, .22), (.38, .58), (0, 1.0), (-.38, .58), (-.85, .22), (-.45, -.15), (-.55, -.62)])
@piece("armor_acorn_plate_1", 950)
def plate_1(m):
    """Polished rims."""
    sides(m, placed(hoop(loop(.215, -.022, .215, 14), .027, 4), **CAP_AT, scale=.88), "tin", SILVER, rides, "trim"); sides(m, hoop(wrist(.690, .142, 12), .021, 4, 0), "tin", SILVER, arm, "trim")
    a = np.arange(40) * 2 * np.pi / 40; put(m, grid([nut_.p(a, y + tip(a), o) for y, o in ((.604, .0), (.610, .030), (.672, .034), (.680, .002))]), "tin", SILVER, short, "trim"); b = Body([(.36, .455), (.62, .400)])
    put(m, merged([facing(flat(outline("circle", 1, steps=6), .032, .012), *b.at(k * 45 + 22.5, .465, .034 + .018 * (k % 2))) for k in range(8)]), "tin", SILVER, short, "trim")
@piece("armor_acorn_plate_2", 900)
def plate_2(m):
    """A wreath of golden oak leaves on chest and back, and a fan of them on each shoulder."""
    put(m, merged([nut_.patch(LEAF_SHAPE, d0 + s * d, y, .086, .024, s * r) for d0 in (0, 180) for s in (-1, 1) for d, y, r in ((13, .725, -66), (26, .790, -36), (30, .885, -8))]), "felt", "F2BE45", short, "trim")
    sides(m, merged([facing(flat(LEAF_SHAPE, .135, .014), (.535, 1.185, z), (1, .75, z * 5), r) for z, r in ((.085, -24), (-.085, 24))]), "felt", "F2BE45", rides, "trim")
@piece("armor_acorn_plate_3", 700)
def plate_3(m):
    """Glowing amber on chest and back, and a living sprout on each shoulder."""
    for d in (0, 180):
        p, n = nut_.at(d, .880, .022); put(m, facing(placed(hoop(loop(.088, 0, .088, 14), .022, 5), turn=(90, 0, 0)), p, n), "brass", BRASS, short, "trim"); put(m, facing(flat(outline("circle", 1, steps=10), .080, .028, .7), p, n), "glow", "FFA62B", short)
    stem = strip([(.510, 1.215, 0), (.575, 1.255, 0), (.625, 1.262, .0)], [.016, .013, .012], (0, 0, 1), .014, 4); leaves = [placed(facing(flat(leafy(), .085, .012), (0, .070, 0), (0, .35, 1), 0), (.622, 1.262, 0), (0, 0, t)) for t in (-112, -40)]
    sides(m, merged([stem] + leaves), "glow", "8FE05A", rides)

# --- Ribbon cloak: a light doublet, a scalloped capelet and streaming ribbons ----------------------------------------------
rc = Body([(.415, .430), (.52, .415), (.64, .372), (.72, .356), (.84, .378), (.96, .360), (1.07, .29), (1.15, .18), (1.185, .04)], soft(7, .016)); SKY = "4DA6E2"
def capelet(r, y, z, n=40, points=8, deep=.055, up=.075, thick=.022):
    """Rows of a little cape around the shoulders: r, y, z from collar to hem."""
    a = np.arange(n) * 2 * np.pi / n; o = np.clip(1 - np.abs(np.angle(np.exp(1j * a))) / .40, 0, 1); c = np.abs(np.sin(a * points)); rows = []
    for t in (1.0, 1.0, .66, .33, .0): rows.append((t, 0))
    f = lambda t, d: np.c_[np.sin(a) * (np.interp(t, [0, .35, .7, 1], r) - d), np.interp(t, [0, .35, .7, 1], y) - deep * c * t ** 3 + .03 * np.sin(a) ** 2 * t + up * o * t, np.cos(a) * (np.interp(t, [0, .35, .7, 1], z) - d)]
    return grid([f(.72, .035), f(1.0, thick), f(1.0, 0), f(.70, 0), f(.36, 0), f(0, 0), f(0, .19)]), f(1.0, 0)
CL = ([.205, .36, .470, .520], [1.190, 1.180, 1.075, .935], [.205, .315, .385, .425])
@piece("armor_ribbon_cloak", 2500)
def ribbon_cloak(m):
    hands(m); linen_sleeves(m, "FBF1DF", shape=[(.12, .05), (.20, .098), (.30, .125), (.455, .114), (.58, .138), (.66, .112), (.69, .070)], steps=7, n=11)
    put(m, rc.sheet([.415, .50, .62, .73, .88, 1.08], 24), "felt", "FBF1DF", short, "top", valley(rc), high(.41, .6, .88, 1.02))
    put(m, rc.hemline(.435, .05, 22), "felt", SKY, short, "gear")
    put(m, rc.stitch([(-k * 11, y, k * 11, y + .055) for y in (.79, .86) for k in (-1, 1)], .012, .010), "felt", SKY, short, "gear")
    put(m, rc.band(.690, .058, .032, 24), "felt", SKY, short, "gear", .95); sides(m, hoop(wrist(.690, .088, 10), .031, 4, 0), "felt", SKY, arm, "gear")
    c, _ = capelet(*CL); put(m, chin(c, 1.125), "felt", SKY, over_arms, "gear", high(.90, 1.18, 1.08, .90))
    for k in range(7):          # long ribbons down the back, light and dark in turn
        a = np.radians(180 + (k - 3) * 18); x, z = np.sin(a), np.cos(a); end = .20 + .055 * abs(k - 3) + .03 * (k % 2); light = k % 2
        put(m, strip([(x * .40, 1.06, z * .36), (x * .475, .86, z * .425), (x * .52, .58, z * .45), (x * .60, end, z * .54)], [.055, .072, .080, .074], (np.cos(a), 0, -np.sin(a)), .012, 6), "felt", "FFF6E4" if light else SKY, hangs, "fixed" if light else "gear", high(.2, 1.0, 1.05, .82))
    p, n = rc.at(-60, .690, .045); put(m, facing(bow(.80, False), p, n), "felt", SKY, "hips", "gear", 1.08)
@piece("armor_ribbon_cloak_bow", 500)
def cloak_bow(m): put(m, placed(bow(1.30), (0, 1.075, .385), (-12, 0, 0)), "felt", "FF7F9F", "chest", "trim", high(.80, 1.2, .88, 1.05))
@piece("armor_ribbon_cloak_bow_3", 100)
def cloak_bow_3(m): put(m, facing(flat(outline("circle", 1, steps=8), .054, .020, .7), (0, 1.085, .458), (0, .15, 1)), "glow", "7DEBFF", "chest")
@piece("armor_ribbon_cloak_1", 1000)
def cloak_1(m):
    """Ribbons tied around the arms and a piped capelet."""
    sides(m, hoop(wrist(.50, .118, 12), .024, 5, 0), "felt", "FF7F9F", arm, "trim")
    sides(m, merged([strip([(.50, 1.0, z * .5), (.52, .90, z - .02), (.50, e, z - .04)], [.028, .042, .042], (0, .1, 1), .009, 5) for z, e in ((-.05, .78), (.045, .84))]), "felt", "FF7F9F", lambda s: ("upperarm.l" if s > 0 else "upperarm.r"), "trim")
    _, e = capelet(*CL, n=48); put(m, hoop(e, .038, 4), "felt", "FFF4DC", over_arms, "trim"); put(m, rc.band(.455, .044, .030, 18), "felt", "FFF4DC", short, "trim")
@piece("armor_ribbon_cloak_2", 1000)
def cloak_2(m):
    """Bows on the shoulders and rosettes on the capelet."""
    sides(m, placed(bow(1.0, False), (.450, 1.140, .06), (-58, 0, -22)), "felt", "FF7F9F", lambda s: over_arms, "trim")
    for d in (112, 150, 210, 248):
        a = np.radians(d); p, n = np.array([np.sin(a) * .475, 1.050, np.cos(a) * .390]), np.array([np.sin(a), .55, np.cos(a)]); put(m, facing(flat(soft_leaf(8, .10, 16), .072, .014), p, n), "felt", "FF7F9F", over_arms, "trim"); put(m, facing(knob((0, 0, .016), (.032, .032, .018), 7, 4), p, n), "brass", BRASS, over_arms)
@piece("armor_ribbon_cloak_3", 700)
def cloak_3(m):
    """Glowing stars at the ribbon ends and jewels in the bows."""
    ms = []
    for k in range(7):
        a = np.radians(180 + (k - 3) * 18); end = .20 + .055 * abs(k - 3) + .03 * (k % 2); ms.append(facing(flat(star(1, .5), .080, .014), (np.sin(a) * .60, end, np.cos(a) * .545), (np.sin(a), .1, np.cos(a))))
    put(m, merged(ms), "glow", "FFE680", hangs); sides(m, facing(flat(outline("circle", 1, steps=8), .042, .018, .7), (.457, 1.175, .078), (.2, 1, .5)), "glow", "7DEBFF", lambda s: over_arms)

# --- Patchwork robe: puffy patches from a dozen old coats, down to the boots -------------------------------------------------
pr = Body([(.180, .555), (.30, .510), (.45, .445), (.60, .392), (.70, .372), (.84, .392), (.96, .372), (1.07, .305), (1.15, .20), (1.19, .10)], lambda a, y: .022 * np.sin(a * 8) * step(.60, .25, y))
CLOTH = [("7D62C4", "gear", 1.0), ("7D62C4", "gear", .82), ("7D62C4", "gear", 1.18), ("4F8FD0", "top", 1.0), ("F2B45C", "fixed", 1), ("E9797B", "fixed", 1), ("6FC0AB", "fixed", 1), ("F6E6C4", "fixed", 1)]
@piece("armor_patchwork_robe", 2500)
def patchwork_robe(m):
    rng = np.random.default_rng(23); hands(m); rows = [.195, .345, .505, .665, .850, 1.02, 1.185]; cols = 8; seen = {}; bag = {}; sew = []
    for r in range(6):
        for c in range(cols):
            near = {seen.get((r, c - 1)), seen.get((r - 1, c)), seen.get((r - 1, (c + 1) % cols)), seen.get((r - 1, c - 1)), seen.get((r, 0)) if c == cols - 1 else None}; can = [k for k in range(8) if k not in near]; w = np.array([.19, .16, .16, .13, .10, .09, .09, .08])[can]; k = seen[(r, c)] = int(rng.choice(can, p=w / w.sum()))
            d0 = 45 * c + 22.5 * (r % 2); u = np.array([0, .12, .5, .88, 1]); t = np.array([0, .5, 1]); puff = .020 if r < 5 else .010
            P = [pr.p(np.radians(d0 + 45 * u), rows[r] + (rows[r + 1] - rows[r]) * q, puff * np.minimum(1, np.minimum(u, 1 - u) * 9) * (0 < q < 1)) for q in t]; bag.setdefault(k, []).append(grid(P, closed=False))
            if r < 5:
                y = (rows[r] + rows[r + 1]) / 2; sew += [(d0 - 4.2, y + g - .008, d0 + 4.2, y + g + .008) for g in (-.040, .040)]
                if r not in (0, 3): sew += [(d0 + 45 * g - 1, rows[r] - .028, d0 + 45 * g + 1, rows[r] + .028) for g in (.33, .67)]
    for k, ms in sorted(bag.items()): put(m, merged(ms), "felt", CLOTH[k][0], skirt, CLOTH[k][1], CLOTH[k][2], high(.18, .7, .88, 1.05))
    put(m, pr.stitch(sew, .009, .020), "felt", SEW, skirt)
    a = np.arange(32) * 2 * np.pi / 32; put(m, grid([pr.p(a, y, o) for y, o in ((.190, -.05), (.166, .012), (.205, .024), (.225, .0))]), "felt", "F4E3C0", skirt, "trim")
    bell = [(.12, .05), (.20, .100), (.32, .122), (.50, .126), (.64, .146), (.705, .154), (.70, .128), (.58, .095)]
    sides(m, sleeve(swept(bell, 9), 13, sag=.10), "felt", "7D62C4", arm, "gear", out(.1, .3, .8, 1.04), lambda v: np.where((np.abs(v[:, 0]) > .55) & (np.hypot(v[:, 1] - 1.1, v[:, 2]) < .14), .5, 1.0))
    for x, d, g in ((.44, 40, "F2B45C"), (.55, 100, "6FC0AB")):
        t = np.radians(d); q = np.interp(x, [.32, .50, .66], [.122, .128, .148]) + .004; sides(m, facing(flat([(-.075, -.065), (.068, -.075), (.075, .066), (-.066, .074)], 1, .010), (x, 1.103 + np.sin(t) * q, np.cos(t) * q), (-.18, np.sin(t), np.cos(t)), 12), "felt", g, arm)
    put(m, collar(.235, 1.135, .078, 16, 5), "felt", "7D62C4", "chest", "gear", high(1.06, 1.2, .74, 1.0))
    put(m, hoop(pr.p(np.arange(24) * 2 * np.pi / 24, .675, .026), .032, 4, 1, lambda i, k: .006 * ((i + k) % 2 * 2 - 1)), "knit", "F4E3C0", short, "trim")
    p, _ = pr.at(20, .672, .055); put(m, merged([knob(p, .046, 7, 4)] + [strip([p, p + [x, -.13, .035], p + [x * 1.6, e, .05]], [.014, .014, .034], (1, 0, 0), .014, 4) for x, e in ((-.03, -.26), (.04, -.31))]), "knit", "F4E3C0", skirt, "trim")
@piece("armor_patchwork_robe_1", 600)
def robe_1(m):
    """A wide pale hem, silver moons and stars sewn on the skirt, and a trimmed sleeve edge."""
    a = np.arange(20) * 2 * np.pi / 20; put(m, grid([pr.p(a, y, o) for y, o in ((.215, .004), (.222, .030), (.300, .034), (.312, .006))]), "felt", SILVER, skirt, "trim")
    for d, y, r, s in ((48, .41, .095, 1), (-45, .42, .100, 0), (180, .42, .125, 0), (128, .40, .090, 1), (-128, .40, .090, 1)): put(m, pr.patch(star(1, .5), d, y, r, .034, 12, rings=(), low=.014) if s else pr.moon(d, y, r * 1.15, .018, -15, .016), "felt", SILVER, skirt, "trim")
    n = 10; a = np.arange(n) * 2 * np.pi / n; q = .153 * (1 + .10 * (np.sin(a) < 0)); sides(m, hoop(np.c_[np.full(n, .704), 1.103 + np.sin(a) * q, np.cos(a) * q], .040, 4, 0), "felt", SILVER, arm, "trim")
@piece("armor_patchwork_robe_2", 1100)
def robe_2(m):
    """A pointed mantle over the shoulders with brass bobbles."""
    n = 48; a = np.arange(n) * 2 * np.pi / n; z = 1 - np.abs(np.modf(a / (2 * np.pi) * 8)[0] * 2 - 1); f = lambda r, y, g, d=0: np.c_[np.sin(a) * (r - d), y - .085 * z * g, np.cos(a) * (r - d) * .84]
    put(m, chin(grid([f(.500, 1.045, .8, .04), f(.525, 1.000, 1, .018), f(.525, 1.004, 1), f(.440, 1.105, .4), f(.345, 1.185, .1), f(.235, 1.215, 0)]), 1.125), "felt", "7D62C4", over_arms, "gear", high(.92, 1.2, 1.18, .95))
    put(m, hoop(f(.522, 1.004, 1), .018, 3), "felt", "F2BE45", over_arms, "trim"); e = f(.525, .985, 1); put(m, merged([knob(e[k * 6 + 3], .036, 6, 4) for k in range(8)]), "brass", "F2BE45", over_arms, "trim")
@piece("armor_patchwork_robe_3", 600)
def robe_3(m):
    """Patches that hum with light, and a jewel at the collar."""
    for k, (d, y, r) in enumerate(((22, .29, .070), (80, .30, .080), (152, .28, .070), (-152, .28, .070), (-80, .30, .080), (-20, .30, .070), (180, .765, .105))): put(m, pr.patch(star(1, .42, 4), d, y, r, .036, 0, low=.012), "glow", ("7DEBFF", "FFE680", "FF9BD8")[k % 3], skirt)
    p = np.array([0, 1.095, .345]); put(m, facing(flat(outline("circle", 1, steps=9), .066, .026, .7), p, (0, .3, 1)), "glow", "7DEBFF", "chest"); put(m, facing(placed(hoop(loop(.070, 0, .070, 12), .018, 5), turn=(90, 0, 0)), p, (0, .3, 1)), "brass", BRASS, "chest")
