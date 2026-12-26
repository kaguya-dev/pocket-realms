"""Things that lie about to be picked up, opened or smashed. They stand on y = 0 and look at +z.
Moving parts are pieces of their own with the pivot at the origin; where they sit is in build/craft/props_pivots.md."""
from weapons_new_kit import *
def prop(name, most=350): return piece("prop_" + name, most)
up = placed
def plank(w, h, half=.03, bevel=.018): return plate([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], half, bevel, 0, back=False)
def sides(m, far): return merged([up(up(m, (0, 0, far)), turn=(0, t, 0)) for t in (0, 90, 180, 270)])
def along_x(poly_zy, half, *a, **k):
    """An outline in (z, y), pushed along x."""
    return up(plate([(-z, y) for z, y in poly_zy], half, *a, **k), turn=(0, 90, 0))

# --- Money and loot -------------------------------------------------------------------------------------------------------
@prop("coin", 200)
def coin(m):
    # A chocolate coin: foil crimped at the edge, a star pressed in.
    a = np.arange(20) * 2 * np.pi / 20; r = np.where(np.arange(20) % 2, .222, .208)
    m.add(up(plate(np.c_[np.cos(a) * r, np.sin(a) * r], .042, .034, .012), (0, .22, 0)), "brass", "FFC93A"); m.add(up(decal(star(.135, 5, .5), .0440), (0, .22, 0)), "brass", "D98A1E")
@prop("gem", 100)
def gem(m):
    m.add(up(lathe([(0, -.38), (.27, .07), (.17, .24), (0, .25)], 6, 12), (0, .38, 0)), "glass", "35D8CC", tint=fade(1, [(0, "1FA9B8"), (.45, "46E3D4"), (.64, "C8FFF4")]))
    m.add(up(hoop(.272, .022, 6, 3, True), (0, .447, 0), (0, 30, 0)), "brass", BRASS)
def parcel(m, color, rank):
    """A little parcel; the ribbon has the colour of its rarity."""
    m.add(up(plate([(-.23, -.19), (.23, -.19), (.23, .19), (-.23, .19)], .23, .035), (0, .19, 0)), "paper", ("D9B078", "F2E6CC", "FBF1DF", "FFF6E2")[rank])
    for t in (0, 90): m.add(up(plate([(-.055, -.19), (.055, -.19), (.055, .195), (-.055, .195)], .238, .010), (0, .19, 0), (0, t, 0)), "felt", color)
    for s in (-1, 1): m.add(up(plate(smooth([(0, -.03), (s * .13, -.02), (s * .20, .10), (s * .08, .13)], 7), .050, .030, 0), (0, .39, 0), (0, 25, 0)), "felt", color)
    if rank >= 1: m.add(up(decal(star(.085, 5, .5), .2400), (0, .19, 0)), "tin" if rank == 1 else "brass", STEEL if rank == 1 else BRASS)
    if rank >= 2: m.add(up(knob(.062, 0, 7, .9, 4), (0, .43, 0)), "brass", BRASS)
    if rank == 3: m.add(up(hoop(.36, .016, 14, 3, True), (0, .24, 0), (10, 0, 6)), "glow", "FFC93C")
for k, c in enumerate(("B9986A", "6CC74A", "3FA6F0", "FF8F1F")): prop(f"loot_{k}", 300)(lambda m, c=c, k=k: parcel(m, c, k))
def heart(m, color, patch, cross):
    m.add(mesh(move(cut_out(outline("heart", .36), .150, .140), (0, .37, 0)), (-.4, 0, -.18), (.4, .75, .18), .095, .70), "felt", color)
    if cross:
        for b, z in ((bar(-.14, 0, .14, 0, .09), .162), (bar(0, -.14, 0, .14, .09), .164)): m.add(up(plate(b, z, .010), (0, .385, 0)), "felt", CREAM)
    else:
        m.add(up(both_faces(up(plank(.18, .18, .014, .010), (0, 0, .150), (0, 0, 8))), (.10, .42, 0)), "felt", patch)
        for t in (45, 135): m.add(up(decal(bar(-.06, 0, .06, 0, .022), .1660), (.10, .42, 0), (0, 0, t + 8)), "knit", CREAM)
prop("heart")(lambda m: heart(m, "E8384A", "FF8F9A", False)); prop("heart_green")(lambda m: heart(m, "4FBF45", "", True))

# --- Useful things ---------------------------------------------------------------------------------------------------------------
@prop("oil_can")
def oil_can(m):
    red = "EE5A40"; at = (-.06, 0, 0)
    m.add(up(lathe([(0, 0), (.37, 0), (.385, .04), (.35, .38), (.12, .62), (.10, .66)], 12, 40), at), "tin", red); m.add(up(lathe([(.386, .11), (.366, .30)], 12), at), "paper", CREAM)
    m.add(up(band(.375, .045, .08, 12, .03), at), "brass", BRASS); m.add(up(lathe([(.10, .62), (.13, .66), (.12, .74), (0, .76)], 8, 50), at), "brass", BRASS)
    m.add(tube([(-.06, .72, 0), (.12, .84, 0), (.40, .98, 0)], [.060, .042, .026], 6), "brass", BRASS); m.add(up(hoop(.150, .036, 9, 3), (-.53, .33, 0), scale=(.85, 1.1, 1.2)), "tin", red)
    m.add(up(decal(smooth([(0, -.085), (.075, -.02), (0, .115), (-.075, -.02)], 8), 0, False), (-.06, .205, .383), (-6, 0, 0)), "paper", "E03A2C")
    m.add(up(lathe([(0, -.075), (.052, -.02), (0, .075)], 6, 90), (.44, .92, 0)), "tin", "7A4A22")
@prop("firecracker")
def firecracker(m):
    for (x, z), c, tall in (((-.20, .04), "E8443A", .62), ((.20, .04), "FFC53D", .56), ((0, -.20), "3FAE86", .78)):
        white = "FFF3D9"; t = fade(1, [(0, white), (.085, white), (.090, c), (tall - .09, c), (tall - .085, white), (tall, white)])
        m.add(up(lathe([(.172, 0), (.172, .085), (.172, .09), (.172, tall - .09), (.172, tall - .085), (.165, tall), (0, tall - .03)], 6, 65), (x, 0, z)), "paper", c, tint=t)
        m.add(tube([(x, tall - .04, z), (x + .03, tall + .10, z), (x + .11, tall + .19, z)], [.022, .020], 3), "knit", "8A6A50"); m.add(up(knob(.045, 0, 5, 1.2, 3), (x + .115, tall + .20, z)), "glow", "FF9C2C")
    m.add(up(lathe([(.36, .24), (.39, .30), (.36, .36)], 12, 90, (1.05, .92)), (0, 0, -.045)), "felt", "7A4FC0"); m.add(up(decal(star(.12, 5, .5), 0, False), (0, .30, .325)), "felt", "FFD75E")
@prop("candy")
def candy(m):
    turn = (0, 0, 14); at = np.array([0, .38, 0]); x = np.linspace(-90, 90, 10); green, cream = rgb("62C436"), rgb("FFF6D8")
    for k in range(9):      # a slice each, so the stripes stay sharp
        a = np.radians(x[[k, k + 1]]); m.add(up(lathe([(max(np.cos(q), 0) * .33 if abs(q) < 1.57 else 0, np.sin(q) * .33) for q in a], 11, 80), at, (0, 0, 14 - 90)), "clay", "FFF6D8" if k % 2 else "62C436")
    for s in (-1, 1):
        a = np.linspace(-58, 58, 7) * np.pi / 180; r = np.where(np.arange(7) % 2, .34, .27); fan = np.r_[[(0, -.04)], np.c_[np.cos(a) * r, np.sin(a) * r], [(0, .04)]] * [s, 1]
        m.add(up(up(plate(fan, .034, .024, 0), (s * .29, 0, 0)), at, turn), "paper", "8FE05A")
@prop("spare_key")
def spare_key(m):
    blue = "3FA9F2"; m.add(up(knob(.35, 0, 10, .34, 6), (0, .115, 0), scale=(1.05, 1, .72)), "felt", "E0567A")
    m.add(up(lathe([(.062, .16), (.062, .52), (.100, .54), (.100, .60), (0, .63)], 7, 40)), "brass", blue)
    for s in (-1, 1): m.add(up(hoop(.150, .056, 11, 4), (s * .175, .77, 0)), "brass", blue)
    m.add(up(plate([(0, -.05), (.13, -.05), (.13, .0), (.08, .0), (.08, .05), (0, .05)], .030, .010), (.05, .34, 0)), "brass", blue)
@prop("pocket")
def pocket(m):
    m.add(plate(smooth([(0, 0), (.32, .05), (.44, .34), (.40, .66), (0, .70), (-.40, .66), (-.44, .34), (-.32, .05)], 14), .17, .11, .04), "felt", "C9587A")
    m.add(up(plate(smooth([(0, .36), (.26, .44), (.45, .62), (.40, .76), (0, .80), (-.40, .76), (-.45, .62), (-.26, .44)], 12), .045, .030, back=False), (0, 0, .165)), "felt", "9C3A5E")
    m.add(up(button(.095, .022), (0, .50, .225)), "plastic", "FFD064"); m.add(up(holes(.095, .0235), (0, .50, .225)), "plastic", INK)
    for a in np.linspace(-1.1, 1.1, 7): c, s = np.cos(a), np.sin(a); m.add(decal(bar(s * .29 - c * .035, .37 - c * .25 - s * .035, s * .29 + c * .035, .37 - c * .25 + s * .035, .022), .1725, False), "knit", "FFD9C0")
@prop("bundle")
def bundle(m):
    m.add(up(plate([(-.40, 0), (.40, 0), (.42, .52), (-.42, .52)], .21, .02)), "paper", "D9AE72"); m.add(up(decal([(-.36, -.17), (.36, -.17), (.36, .17), (-.36, .17)], 0, False), (0, .5205, 0), (-90, 0, 0)), "paper", "5E3B2A")
    zig = np.array([(-.44 + k * .088, .60 if k % 2 else .54) for k in range(11)]); rim = np.r_[[(-.44, .46), (.44, .46)], zig[::-1]]
    for s in (-1, 1): m.add(up(plate(rim, .014, .006), (0, 0, s * .215)), "paper", "F0CB92")
    m.add(up(plank(.13, .46, .012, .008), (0, .23, .210)), "felt", "D9453C")
    for s in (-1, 1): m.add(up(plate(smooth([(0, -.02), (s * .13, -.07), (s * .18, .03), (s * .12, .08), (0, .02)], 7), .040, .026, 0), (0, .34, .250)), "felt", "D9453C")
    m.add(up(knob(.040, 0, 6, 1, 4), (0, .34, .285)), "felt", "FF7A66")

# --- Chests --------------------------------------------------------------------------------------------------------------------------------
def dome(r, tall, n): return [(.46 + np.cos(a) * r, np.sin(a) * tall) for a in np.linspace(0, np.pi, n)]
def chest_body(m, paint, trim, grand):
    m.add(up(plate([(-.68, .03), (.68, .03), (.70, .62), (-.70, .62)], .46, .035)), "wood", paint)
    m.add(up(decal([(-.60, -.36), (.60, -.36), (.60, .36), (-.60, .36)], 0, False), (0, .6205, 0), (-90, 0, 0)), "felt", "2C1833")
    belt = [((0, .575, .46), 0, 1.44), ((0, .575, -.46), 180, 1.44), ((.695, .575, 0), 90, .98), ((-.695, .575, 0), -90, .98)]
    m.add(merged([up(plank(w, .13, .05, .02), at, (0, t, 0)) for at, t, w in belt]), "brass", trim)
    m.add(merged([up(plank(.19, .50, .036, .016), (x, .27, z), (0, 0 if z > 0 else 180, 0)) for x in (-.50, .50) for z in (-.46, .46)]), "brass", trim)
    # Chocolate coins, seen once the lid is open.
    for x, z, t in ((-.32, .06, 16), (.02, -.10, -14), (.33, .08, 20)): m.add(up(lathe([(.17, -.02), (.17, .05), (0, .055)], 8, 40), (x, .632, z), (t, 0, t * .6)), "brass", ("FFD65A" if x < .3 else "F2B02E") if x else "FFC93A")
    if grand: m.add(merged([up(decal(star(.13, 5, .5), 0, False), (x, .27, .4655)) for x in (-.24, .24)]), "brass", trim)
def chest_lid(m, paint, trim, grand):
    m.add(along_x(dome(.455, .41, 9), .665, .03), "wood", paint)
    for x in (-.50, .50): m.add(up(along_x(dome(.500, .455, 8), .095, .012), (x, 0, 0)), "brass", trim)
    if grand: m.add(along_x(dome(.490, .445, 8), .10, .03), "felt", "FFF0D2"); m.add(up(knob(.105, 0, 7, .9, 4), (0, .50, .46)), "brass", trim)
for name, paint, grand in (("chest", "2BB8AE", False), ("chest_grand", "A24FD0", True), ("chest_coins", "E2574C", False)):
    prop(name)(lambda m, p=paint, g=grand: chest_body(m, p, "FFC53D", g)); prop(name + "_lid")(lambda m, p=paint, g=grand: chest_lid(m, p, "FFC53D", g))
@prop("chest_lock", 120)
def chest_lock(m):
    m.add(plate(smooth([(-.16, -.17), (.16, -.17), (.19, .06), (0, .19), (-.19, .06)], 10), .085, .035, back=False), "brass", "FFF0D2")
    m.add(merged([decal(outline("circle", .055, steps=7) + [0, .03], .0870, False), decal([(-.022, .02), (-.040, -.10), (.040, -.10), (.022, .02)], .0875, False)]), "tin", INK)
@prop("coin_box", 200)
def coin_box(m):
    m.add(plate([(-.25, 0), (.25, 0), (.25, .62), (-.25, .62)], .21, .04), "wood", "FFC53D"); m.add(plate([(-.30, .61), (.30, .61), (.28, .74), (-.28, .74)], .26, .04), "wood", "FFF0D2")
    m.add(up(decal(bar(-.15, 0, .15, 0, .08), 0, False), (0, .7415, 0), (-90, 0, 0)), "tin", INK)
    m.add(up(plate(outline("circle", .13, steps=10), .02, .02, 0, back=False), (0, .34, .211)), "brass", "F08A2C"); m.add(up(decal(star(.08, 5, .5), 0, False), (0, .34, .2325)), "brass", "FFE08A")

# --- To be smashed ------------------------------------------------------------------------------------------------------------------------------
def crate_side(w, wood, light):
    out = [(up(plank(w * .96, w * .30, .030, .016), (0, (k - 1) * w * .315, 0)), wood[k]) for k in range(3)]
    return out + [(up(plank(w * .14, w * .98, .034, .016), (x * w * .42, 0, .026)), light) for x in (-1, 1)] + [(up(plank(w * .98, w * .115, .026, .014), (0, 0, .018), (0, 0, 40)), light)]
@prop("crate")
def crate(m):
    w = .92; m.add(plate([(-w * .48, .01), (w * .48, .01), (w * .48, w * .98), (-w * .48, w * .98)], w * .48, .01), "wood", "6E4227")
    for side, c in crate_side(w, ("C98545", "D6934F", "BE7A3D"), "F0BC78"): m.add(up(sides(side, w * .485), (0, w / 2, 0)), "wood", c)
    for k in range(3): m.add(up(plank(w * 1.02, w * .32, .034, .016), (0, w * .975, (k - 1) * w * .335), (-90, 0, 0)), "wood", ("E0A05A", "CD8B49", "E0A05A")[k])
@prop("barrel")
def barrel(m):
    n = 20; prof = [(.350, 0), (.425, .25), (.443, .465), (.425, .68), (.355, .93)]; v, tri = [], []
    for r, y in prof:
        for k in range(n): a = 2 * np.pi * k / n; q = r * (.955 if k % 2 else 1); v.append((np.sin(a) * q, y, np.cos(a) * q))
    for i in range(4):
        for k in range(n): a, b = i * n + k, i * n + (k + 1) % n; tri += [(a, b, a + n), (b, b + n, a + n)]
    ys = [y for _, y in prof]; rs = [r for r, _ in prof]
    m.add(soften(np.array(v), np.array(tri), 50), "wood", "C98A4E", tint=lambda p: np.where((np.hypot(p[:, 0], p[:, 2]) < np.interp(p[:, 1], ys, rs) * .98)[:, None], rgb("7A4526"), rgb("D9924F")))
    for y, r in ((.17, .405), (.76, .408)): m.add(band(r + .012, y, .10, 14, .022), "tin", "8FA2B8")
    m.add(lathe([(.345, .93), (.31, .93), (.30, .885), (0, .885)], 12, 30), "wood", "E8B06C"); m.add(up(lathe([(.05, .885), (.05, .93), (0, .935)], 6, 40), (.12, 0, .08)), "wood", "8A5230")
@prop("pot")
def pot(m):
    c = "F07A4A"; m.add(lathe([(.24, 0), (.43, .20), (.465, .34)], 14, 70), "clay", c); m.add(lathe([(.465, .34), (.455, .47)], 14, 70), "clay", "FFF0D2"); m.add(lathe([(.455, .47), (.38, .61), (.23, .73), (.245, .78)], 14, 70), "clay", c)
    m.add(lathe([(.245, .77), (.33, .80), (.33, .865), (.24, .87), (.20, .72), (0, .72)], 14, 40), "clay", "FF9A6C", tint=lambda v: np.where((v[:, 1] < .74)[:, None], rgb("6E3350"), rgb("FF9A6C")))
    m.add(merged([facing(decal(outline("heart", .058, steps=8), 0, False), (np.sin(a) * .463, .405, np.cos(a) * .463), (np.sin(a), 0, np.cos(a))) for a in np.arange(5) * 2 * np.pi / 5]), "clay", "3E9BC0")
# The crates of the worlds that have their own, in the colours of their crate_mesh(0).
def block(w, h, d, bevel=.03, **k): return plate([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], d / 2, bevel, **k)
def bow(m, y, color, s=1.0, n=8, nut=(6, 4)):
    for q in (-1, 1): m.add(up(plate(smooth([(0, -.02), (q * .13, -.04), (q * .21, .06), (q * .12, .13), (0, .03)], n), .055, .035, 0), (0, y, 0), scale=s), "felt", color)
    m.add(up(knob(.050, 0, nut[0], 1, nut[1]), (0, y + .02, 0), scale=s), "felt", color)
@prop("crate_desert")
def crate_desert(m):
    # A painted building block.
    m.add(up(block(.88, .88, .88, .07), (0, .44, 0)), "wood", "ECC48A"); face, gem_ = plank(.66, .66, .012, .012), plank(.30, .30, .012, .010)
    for t, c in ((0, "22A99C"), (90, "F2694A"), (180, "22A99C"), (270, "F2694A")): m.add(up(up(face, (0, 0, .442)), (0, .44, 0), (0, t, 0)), "clay", c); m.add(up(up(up(gem_, turn=(0, 0, 45)), (0, 0, .456)), (0, .44, 0), (0, t, 0)), "clay", "FFF0D2")
    m.add(up(face, (0, .882, 0), (-90, 0, 0)), "clay", "FFC53D"); m.add(up(gem_, (0, .896, 0), (-90, 45, 0)), "clay", "FFF0D2")
@prop("crate_frozen")
def crate_frozen(m):
    # A present in blue paper.
    m.add(up(block(.86, .66, .86, .04), (0, .33, 0)), "paper", "5FA8E8"); m.add(up(block(.93, .20, .93, .04), (0, .73, 0)), "paper", "93CBFA")
    for t in (0, 90): m.add(up(block(.17, .67, .885, .012), (0, .335, 0), (0, t, 0)), "felt", "FFF0D8"); m.add(up(block(.17, .215, .955, .012), (0, .73, 0), (0, t, 0)), "felt", "FFF0D8")
    bow(m, .845, "FFF0D8", 1.25)
@prop("crate_future")
def crate_future(m):
    # A supply case with four little lamps.
    m.add(up(block(.96, .90, .96, .10), (0, .46, 0)), "plastic", "FFB347"); m.add(up(block(1.02, .17, 1.02, .04), (0, .48, 0)), "plastic", "F8F4FF")
    m.add(up(sides(plate(outline("circle", .165, steps=10), .030, .030, back=False), .505), (0, .48, 0)), "plastic", "343C86"); m.add(up(sides(decal(outline("circle", .115, steps=10), 0, False), .5365), (0, .48, 0)), "glow", "4FDCFF")
    m.add(tube([(-.22, .89, 0), (-.18, 1.0, 0), (.18, 1.0, 0), (.22, .89, 0)], [.042, .042], 6), "plastic", "343C86")
@prop("crate_library")
def crate_library(m):
    # Three books, returned by post and tied with string.
    for k, (c, t) in enumerate((("3F8A62", -5), ("35568C", 0), ("2F8088", 5))):
        y = .125 + k * .25
        for me, mat, col in ((up(block(.60, .16, .76, .005, edge=0, crease=20), (.03, y, 0)), "paper", "F6EAD0"), (up(block(.70, .86, .024, .020, edge=0), (0, y - .100, 0), (90, 0, 0)), "leather", c), (up(block(.70, .86, .024, .020, edge=0), (0, y + .100, 0), (90, 0, 0)), "leather", c), (up(block(.86, .24, .050, .022, edge=0), (-.325, y, 0), (0, -90, 0)), "leather", c)): m.add(up(me, turn=(0, t, 0)), mat, col)
    m.add(up(block(.80, .775, .045, .005, edge=0), (0, .387, 0)), "knit", "FFF6E0"); m.add(up(block(.045, .775, .94, .005, edge=0), (0, .387, 0)), "knit", "FFF6E0"); bow(m, .785, "FFF6E0", .95, 5, (5, 3))
def suit(k, r):
    """Heart, club, diamond, spade."""
    foot = [(-.35 * r, -r), (.35 * r, -r), (0, -.1 * r)]
    if k == 0: return decal(outline("heart", r, steps=10), 0, False)
    if k == 1: return merged([decal(outline("circle", .46 * r, steps=7) + np.array(q) * r, 0, False) for q in ((0, .48), (-.44, -.20), (.44, -.20))] + [decal(foot, .0005, False)])
    if k == 2: return decal([(0, -r), (.72 * r, 0), (0, r), (-.72 * r, 0)], 0, False)
    return merged([decal(outline("heart", r * .95, steps=10) * [1, -1], 0, False), decal(foot, .0005, False)])
@prop("crate_table")
def crate_table(m):
    # Two board games on top of each other, a card on top.
    for (w, h, d), y, c, lid, t in (((.92, .40, .76), .20, "3F5F94", "5F82BC", 0), ((.80, .34, .66), .57, "4B9270", "6BB890", 17)):
        turn = (0, t, 0); m.add(up(block(w, h, d, .02), (0, y, 0), turn), "paper", c); m.add(up(block(w * 1.05, h * .52, d * 1.05, .025), (0, y + h * .25, 0), turn), "paper", lid)
        for q in range(4): out = (d if q % 2 == 0 else w) * .525 + .003; m.add(up(up(suit(q, .085), (0, h * .25, out)), (0, y, 0), (0, t + q * 90, 0)), "paper", "FFF2D8")
    m.add(up(up(block(.42, .56, .016, .006, edge=0), turn=(-90, 0, 0)), (0, .755, 0), (0, 30, 0)), "paper", "FFF2D8"); m.add(up(up(suit(0, .15), turn=(-90, 0, 0)), (0, .765, 0), (0, 30, 0)), "paper", "C23F6B")
for name, wood, light in (("shop_crate", ("C98545", "BE7A3D", "C98545"), "E8B06C"), ("shop_crate_gold", ("F0B93C", "E3A62C", "F0B93C"), "FFE08A")):
    def side_(m, wood=wood, light=light, mat="brass" if name.endswith("gold") else "wood"):
        for me, c in crate_side(.92, wood, light)[:5]: m.add(up(me, (0, .5, 0)), mat, c)
        for x in (-.386, .386):
            for y in (.14, .86): m.add(up(knob(.030, 0, 5, 1, 3), (x, y, .062)), "tin", INK)
    def lid_(m, wood=wood, light=light, mat="brass" if name.endswith("gold") else "wood"):
        for k in range(3): m.add(up(plate([(-.50, -.155), (.50, -.155), (.50, .155), (-.50, .155)], .036, .016), (0, .036, (k - 1) * .33), (-90, 0, 0)), mat, light if k == 1 else wood[0])
    prop(name + "_side", 150)(side_); prop(name + "_lid", 150)(lid_)

# --- Shields on the workshop wall, and the archer's darts -----------------------------------------------------------------------------------------------
@prop("shield_round")
def shield_round(m):
    # A saucepan lid. Like today's shields it is centred on the origin and faces +z.
    m.add(up(lathe([(0, -.03), (.42, -.03), (.45, .0), (.44, .04), (.39, .045)], 18, 40), turn=(90, 0, 0)), "tin", STEEL); m.add(up(lathe([(.39, .045), (.34, .085), (.18, .125), (0, .135)], 18, 60), turn=(90, 0, 0)), "tin", "E8503C")
    m.add(up(lathe([(.045, .12), (.045, .16), (.100, .18), (.085, .23), (0, .24)], 9, 50), turn=(90, 0, 0)), "wood", "3B2A33")
@prop("shield_spikes")
def shield_spikes(m):
    # A crown cap from a bottle, with push pins.
    a = np.arange(26) * 2 * np.pi / 26; r = np.where(np.arange(26) % 2, .495, .440); m.add(plate(np.c_[np.cos(a) * r, np.sin(a) * r], .075, .075, .02), "tin", "C6D2DE"); m.add(decal(outline("circle", .355, steps=14), .0765, False), "tin", "3F78CC")
    for t in np.radians([90, 210, 330]): m.add(up(lathe([(.075, 0), (.040, .05), (.055, .10), (0, .20)], 6, 40), (np.cos(t) * .22, np.sin(t) * .22, .075), (90, 0, 0)), "plastic", "FFC53D")
    m.add(up(lathe([(.10, 0), (.055, .06), (.075, .12), (0, .25)], 7, 40), (0, 0, .075), (90, 0, 0)), "plastic", "E8443A")
def dart(m, cup, dark):
    m.add(up(lathe([(0, -.55), (.050, -.545), (.045, .30)], 6, 50), turn=(90, 0, 0)), "wood", "E0A45C"); m.add(up(lathe([(.050, .22), (.080, .30), (.19, .47)], 10, 60), turn=(90, 0, 0)), "clay", cup); m.add(up(lathe([(.19, .47), (.05, .41), (0, .41)], 10, 60), turn=(90, 0, 0)), "clay", dark)
    for t in (0, 120, 240): m.add(up(up(plate([(-.32, .03), (-.26, .13), (-.44, .20), (-.56, .20), (-.52, .03)], .016, .010, 0), turn=(0, -90, 0)), turn=(0, 0, t)), "paper", cup if t == 0 else CREAM)
prop("dart", 200)(lambda m: dart(m, "4FCB82", "2C7A4E")); prop("dart_gold", 200)(lambda m: dart(m, "FFCB30", "B07A10"))
