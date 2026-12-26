from kit import *
from shapes import _len
m = Model("hero"); X = lambda f: twin(f)
SKIN, BLUE, RED, CREAM, LEATHER, BRASS, TIN = "F2B48E", "2F6FB5", "D23B3B", "F6E8CC", "7A4527", "E9A93A", "C9D2DA"
# head
skull = join(ball((0, 1.68, 0), (.485, .44, .45)), X(ball((.23, 1.52, .22), .19)), ball((0, 1.42, .16), (.2, .12, .2)), k=.12)
face = join(skull, ball((0, 1.60, .465), (.055, .045, .05)), k=.04)
face = join(face, X(ball((.485, 1.63, -.01), (.06, .095, .075))), k=.03)
def blush(v, c):
    d = np.hypot((np.abs(v[:, 0]) - .305) / .10, (v[:, 1] - 1.53) / .065); t = step(1.15, .35, d) * (v[:, 2] > .1)
    return c * (1 - .55 * t[:, None]) + rgb("EE6A5C") * .55 * t[:, None]
m.carve(face, (-.6, 1.2, -.55), (.6, 2.15, .6), .024, "vinyl", SKIN, "head", blush)
def on(f, x, y, z=.6):
    p = np.array([[x, y, z]])
    for _ in range(40): p = p - np.array([[0, 0, 1.]]) * f(p)[:, None] * .8
    return p[0], slope(f, p)[0]
for s in (1, -1):
    p, n = on(face, .185 * s, 1.665)
    eye = ball(p - n * .012, (.070, .098, .040))
    m.carve(eye, p - .12, p + .12, .011, "glass", "1B1420", "head", shade=False)
    for dx, dy, r in ((.022, .038, .021), (-.022, -.04, .011)):
        q, _ = on(eye, p[0] + dx, p[1] + dy)
        m.carve(ball(q, (r, r * 1.1, .008)), q - .04, q + .04, .006, "white", "FFFFFF", "head", shade=False)
    pts = [on(skull, s * x, y)[0] for x, y in ((.09, 1.805), (.18, 1.835), (.28, 1.80))]
    m.add(tube(pts, [.016, .026, .014], 8, 9, .8, (0, 0, 1)), "felt", "5B2F1C", "head")
m.add(tube([on(face, x, y)[0] for x, y in ((-.075, 1.485), (-.04, 1.462), (0, 1.454), (.04, 1.462), (.075, 1.485))], [.007, .013, .007], 8, 11), "vinyl", "7E2B2A", "head")
# hair: thick sculpted locks
rng = np.random.default_rng(4); locks = []
for x0, y0, x1, y1, z1, r in ((-.02, 1.98, -.20, 1.80, .47, .085), (.10, 1.98, .02, 1.83, .49, .08), (.20, 1.98, .23, 1.83, .45, .08), (.30, 1.95, .39, 1.77, .33, .08), (-.18, 1.98, -.36, 1.75, .36, .085)):
    locks.append(lock([(x0, y0, .33), ((x0 + x1) / 2, (y0 + y1) / 2 + .04, z1 + .015), (x1, y1, z1 - .02)], [r, r, .022], steps=20))
for k in range(15):
    a = np.radians(72 + k * 15.43); d = np.array([np.sin(a), 0, np.cos(a)])
    locks.append(lock([d * .40 + (0, 1.95, 0), d * .505 + (0, 1.70, 0), d * .50 + (0, 1.47, 0), d * .57 + (0, 1.36 + .03 * (k % 2), 0)], [.10, .105, .085, .025], steps=18))
hair = join(both(ball((0, 1.70, -.02), (.52, .47, .49)), half((0, 1.86, .10), (0, -.75, .66)), k=.05), *locks, k=.035)
m.carve(hair, (-.68, 1.28, -.68), (.68, 2.2, .6), .021, "hair", "8A4524", "head", lambda v, c: c * (.86 + .3 * step(1.35, 2.0, v[:, 1]))[:, None])
# thimble helmet
T = dict(by=(0, 1.93, -.035), turn=(-9, 0, -7))
cup = turned([(0, -.02), (.515, -.02), (.455, .42), (.42, .53), (.32, .60), (0, .625)], round=.012)
pits = []
for row in range(7):
    y = .115 + row * .068; R = .507 - .125 * y
    for k in range(30):
        a = 2 * np.pi * (k + .5 * (row % 2)) / 30; pits.append((np.sin(a) * R, y, np.cos(a) * R))
for R, c in ((.33, 18), (.23, 13), (.12, 7)):
    for k in range(c): a = 2 * np.pi * k / c; pits.append((np.sin(a) * R, .622 - .05 * (R / .33) ** 3, np.cos(a) * R))
pits = np.array(pits)
def dimple(p):
    d = np.full(len(p), 9.)
    near = np.abs(cup(p)) < .08
    q = p[near]; d[near] = np.sqrt(((q[:, None] - pits[None]) ** 2).sum(-1).min(1))
    return -.017 * step(.026, .006, d)
helm = join(bumpy(cup, dimple), ring((0, 0, 0), .52, .036), ring((0, .068, 0), .508, .012), k=.012)
m.carve(move(helm, **T), (-.64, 1.78, -.68), (.64, 2.66, .62), .0125, "metal", TIN, "head", keep=.45)
R = euler(T["turn"]); put = lambda q: np.array(q, float) @ R.T + np.array(T["by"])
tuft = []
for k in range(46):
    a, b = rng.uniform(0, 6.28), rng.uniform(0, 1) ** .6
    d = np.array([np.sin(a) * b, 0, np.cos(a) * b])
    tuft.append(tube([put((0, .66, 0) + d * .03), put((0, .80, -.04) + d * .10), put((0, .84 - .05 * b, -.17) + d * .15), put((0, .70 - .12 * b, -.30) + d * .17)], [.016, .02, .018, .011], 5, 8))
m.add(merged(tuft), "wool", RED, "head"); m.solid.append(move(ball((0, .78, -.12), (.13, .1, .16)), **T))
m.carve(move(can((0, .645, 0), .055, .045, .012), **T), put((0, .645, 0)) - .1, put((0, .645, 0)) + .1, .012, "metal", BRASS, "head")
# tunic
prof = [(0, .40), (.385, .40), (.375, .52), (.325, .70), (.315, .86), (.29, 1.02), (.21, 1.15), (0, 1.17)]
fold = lambda p: .016 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9) * step(.72, .42, p[:, 1])
tunic = bumpy(turned(prof, round=.02), fold)
m.carve(tunic, (-.45, .36, -.45), (.45, 1.22, .45), .023, "felt", BLUE, trunk)
m.add(stitches(tunic, around(.40, .455, 160), .036, .7, .009, slant=.75), "wool", CREAM, trunk)
belt = both(grow(tunic, .022), below(.80), lambda p: .70 - p[:, 1], k=.012)
m.carve(belt, (-.42, .66, -.42), (.42, .84, .42), .018, "leather", LEATHER, trunk)
p, n = on(belt, 0, .75)
m.carve(move(carve(box((0, 0, 0), (.085, .072, .02), .02), box((0, 0, 0), (.045, .034, .05), .01), k=.01), p + n * .012), p - .13, p + .13, .009, "metal", BRASS, "spine")
m.carve(box(p + (.03, 0, .02), (.05, .010, .012), .008), p - .1, p + .12, .008, "metal", BRASS, "spine")
# heart patch, stitched on
p, n = on(tunic, .135, .965)
m.add(facing(slab(outline("heart", .078), .012, .008), p + n * .006, n), "felt", RED, "chest")
m.add(stitches(tunic, [p + np.array([x * 1.3, y * 1.3, 0]) for x, y in np.r_[outline("heart", .078), outline("heart", .078)[:1]]], .016, .8, .0045), "wool", CREAM, "chest")
# scarf
knit = lambda p: .010 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 17 + p[:, 1] * 46))
scarf = bumpy(join(move(ring((0, 0, 0), .215, .078), (0, 1.185, .01), (7, 0, 0)), move(ring((0, 0, 0), .235, .066), (0, 1.125, .02), (-5, 0, 6)), k=.02), knit)
m.carve(scarf, (-.36, 1.02, -.36), (.36, 1.32, .38), .017, "wool", RED, "chest")
tail = bumpy(lock([(-.10, 1.14, -.26), (-.17, 1.02, -.37), (-.22, .82, -.43), (-.25, .62, -.47)], [.07, .085, .09, .09], flat=((.25, .1, 1), .38), steps=9), lambda p: .009 * np.abs(np.sin(p[:, 1] * 60)))
m.carve(tail, (-.42, .5, -.6), (.05, 1.25, -.15), .018, "wool", RED, trunk)
m.add(merged([tube([(-.25 + x, .60, -.47), (-.26 + x * 1.2, .53, -.48), (-.26 + x * 1.3, .47, -.475)], [.014, .013, .008], 5, 4) for x in np.linspace(-.08, .08, 6)]), "wool", CREAM, trunk)
# limbs
for s in (1, -1):
    sleeve = bumpy(pill((.17 * s, 1.09, 0), (.60 * s, 1.106, 0), .118, .100), lambda p, s=s: .007 * np.sin(p[:, 0] * s * 62) * step(.25, .4, p[:, 0] * s))
    m.carve(sleeve, (min(.03 * s, .74 * s), .94, -.16), (max(.03 * s, .74 * s), 1.26, .16), .021, "wool", CREAM, arm(s))
    cuff = can((.665 * s, 1.106, 0), .122, .048, .03, (1, 0, 0))
    m.carve(cuff, (.665 * s - .1, .96, -.15), (.665 * s + .1, 1.25, .15), .016, "leather", "93562F", arm(s))
    mitt = join(ball((.80 * s, 1.095, .0), (.125, .115, .112)), pill((.77 * s, 1.12, .07), (.84 * s, 1.13, .155), .05, .043), k=.035)
    m.carve(mitt, (.80 * s - .17, .95, -.15), (.80 * s + .17, 1.24, .23), .018, "leather", "A9683B", arm(s))
    knee = pill((.165 * s, .50, 0), (.168 * s, .2, -.005), .128, .115)
    m.carve(knee, (.165 * s - .15, .1, -.16), (.165 * s + .15, .64, .16), .024, "felt", "4A4058", leg(s))
    boot = join(pill((.17 * s, .235, -.02), (.17 * s, .10, -.01), .135, .13), ball((.178 * s, .085, .13), (.142, .108, .17)), k=.07)
    boot = both(boot, lambda p: .02 - p[:, 1], k=.02)
    m.carve(boot, (.17 * s - .19, 0, -.2), (.17 * s + .19, .4, .34), .021, "leather", LEATHER, f"foot.{'l' if s > 0 else 'r'}")
    m.carve(ring((.17 * s, .285, -.02), .118, .040), (.17 * s - .19, .22, -.2), (.17 * s + .19, .35, .17), .017, "wool", CREAM, f"lowerleg.{'l' if s > 0 else 'r'}")
    sole = both(grow(boot, .013), below(.042), k=.01)
    m.carve(sole, (.17 * s - .2, -.02, -.2), (.17 * s + .2, .08, .35), .018, "leather", "3A231B", f"foot.{'l' if s > 0 else 'r'}")
wind_key(m, "chest", .93, -.36, 1.05)
# weapon in the right hand (points forward), button shield on the left
hx, hy = -.883, 1.049
blade = [(0, .98), (.05, .93), (.083, .82), (.075, .20), (-.075, .20), (-.083, .82), (-.05, .93)]
b = bumpy(cut_out(blade, .022, .012, (1, 2, 0)), lambda p: 0)
g = lambda p: carve(b, pill((.024, 0, .24), (.024, 0, .74), .014), pill((-.024, 0, .24), (-.024, 0, .74), .014), k=.008)(p - np.array([hx, hy, 0]))
m.carve(g, (hx - .05, hy - .11, .16), (hx + .05, hy + .11, 1.02), .0125, "metal", TIN, "handslot.r")
guard = join(box((hx, hy, .175), (.032, .15, .034), .028), ball((hx, hy + .165, .175), .045), ball((hx, hy - .165, .175), .045), ball((hx, hy, -.165), .056), k=.02)
m.carve(guard, (hx - .08, hy - .24, -.25), (hx + .08, hy + .24, .24), .014, "metal", BRASS, "handslot.r")
m.carve(bumpy(can((hx, hy, 0), .033, .15, .005, (0, 0, 1)), lambda p: .006 * np.abs(np.sin(p[:, 2] * 110 + np.arctan2(p[:, 1] - hy, p[:, 0] - hx)))), (hx - .06, hy - .06, -.18), (hx + .06, hy + .06, .18), .0095, "wool", RED, "handslot.r")
sx = .845; C = np.array([sx, .985, .02])                 # hangs below the forearm in the T pose = in front of the toy
disc = turned([(0, -.035), (.36, -.035), (.40, .0), (.385, .045), (.335, .055), (.30, .022), (0, .012)], round=.012)
holes = [can((x, 0, z), .042, .2) for x in (-.085, .085) for z in (-.085, .085)]
btn = carve(disc, *holes, k=.014)
turn = dict(by=(.62, 1.265, 0), turn=(0, 0, 0))
m.carve(move(btn, **turn), (.18, 1.18, -.45), (1.08, 1.38, .45), .0165, "paint", "F2C230", "lowerarm.l")
th = []
for k in range(4):
    for z0, z1, dx in ((-.085, .085, 0),):
        off = (k - 1.5) * .017
        th += [tube([(-.085 + off, -.03, -.085), (-.05 + off * .8, .042 + .006 * k, -.05), (.05 + off * .8, .042 + .006 * k, .05), (.085 + off, -.03, .085)], [.0105], 6, 9), tube([(.085 + off, -.03, -.085), (.05 + off * .8, .056 + .006 * k, -.05), (-.05 + off * .8, .056 + .006 * k, .05), (-.085 + off, -.03, .085)], [.0105], 6, 9)]
m.add(placed(merged(th), **turn), "wool", RED, "lowerarm.l")
m.save(sys.argv[1])
