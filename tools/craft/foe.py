from kit import *
from shapes import _len
m = Model("foe"); X = twin
BONE, DARK, BRASS, TIN = "EADFC3", "2A2130", "DE9A2F", "AEB8C2"
rng = np.random.default_rng(2); spots = rng.normal(size=(60, 3)); spots /= _len(spots)[:, None]
def worn(cy, amount=1.0):
    """Paint that wore off at the edges, over tin."""
    def f(v, c):
        q = v * 9; t = np.sin(q[:, 0] * 1.7 + np.sin(q[:, 1] * 2.3)) * np.sin(q[:, 1] * 1.9 + np.sin(q[:, 2] * 2.1)) * np.sin(q[:, 2] * 1.6 + 1)
        k = (step(.30, .62, t) * .28 * amount)[:, None]
        g = (.90 + .12 * step(cy - .5, cy + .5, v[:, 1]))[:, None]
        return (c * (1 - k) + rgb("B98A5C") * k) * g
    return f
# skull
dome = join(ball((0, 1.76, -.02), (.46, .42, .45)), X(ball((.24, 1.53, .19), (.17, .13, .17))), ball((0, 1.50, .24), (.20, .12, .17)), k=.10)
brow = X(pill((.07, 1.79, .395), (.30, 1.84, .32), .055, .06))
dome = join(dome, brow, k=.05)
sock = X(ball((.185, 1.665, .42), (.128, .135, .20)))
nose = move(cut_out([(0, .065), (.05, -.04), (0, -.018), (-.05, -.04)], .12, .01), (0, 1.545, .42))
c = np.array([(.18, 2.14, .14), (.24, 2.07, .23), (.21, 2.0, .31), (.29, 1.95, .31), (.27, 1.89, .37)])
crack = join(*[pill(a, b, .011) for a, b in zip(c[:-1], c[1:])])
skull = carve(dome, sock, nose, k=.025); skull = carve(skull, crack, k=.01)
m.carve(skull, (-.6, 1.33, -.6), (.6, 2.28, .6), .018, "paint", BONE, "head", worn(1.8), keep=.6)
m.carve(both(grow(dome, -.05), lambda p: sock(p) - .02), (-.35, 1.5, .1), (.35, 1.82, .5), .02, "paint", DARK, "head", shade=False)
for s in (1, -1):
    m.carve(ball((.182 * s, 1.655, .335), .067), (.18 * s - .1, 1.55, .2), (.18 * s + .1, 1.76, .43), .014, "bulb", "FFB02E", "head", shade=False)
    m.carve(can((.182 * s, 1.655, .30), .083, .025, .01, (0, 0, 1)), (.18 * s - .12, 1.54, .25), (.18 * s + .12, 1.77, .35), .013, "metal", BRASS, "head", shade=False)
    m.carve(can((.40 * s, 1.50, .03), .075, .05, .02, (1, 0, 0)), (.40 * s - .1, 1.4, -.08), (.40 * s + .1, 1.6, .14), .015, "metal", BRASS, "head")
    m.carve(can((.455 * s, 1.50, .03), .035, .012, .01, (1, 0, 0)), (.455 * s - .04, 1.45, -.03), (.455 * s + .04, 1.55, .09), .009, "metal", TIN, "head")
teeth = [box((x, 1.405, z), (.040, .050, .026), .016) for x, z in ((-.135, .345), (-.045, .385), (.045, .385), (.135, .345))]
m.carve(join(*teeth), (-.2, 1.33, .3), (.2, 1.47, .43), .012, "paint", "FFF6E0", "head")
jaw = both(join(ball((0, 1.30, .12), (.31, .135, .29)), X(pill((.37, 1.47, .03), (.27, 1.31, .13), .05, .06)), k=.05), below(1.50))
jaw = carve(jaw, ball((0, 1.385, .10), (.245, .10, .235)), k=.02)
m.carve(jaw, (-.45, 1.12, -.2), (.45, 1.54, .46), .018, "paint", BONE, "head", worn(1.3))
low = [box((x, 1.335, z), (.036, .042, .024), .015) for x, z in ((-.17, .285), (-.09, .335), (0, .352), (.09, .335), (.17, .285))]
m.carve(join(*low), (-.24, 1.27, .23), (.24, 1.39, .4), .012, "paint", "FFF6E0", "head")
# bottle-cap hat
cap_f = turned([(0, .0), (.37, .0), (.40, .02), (.36, .17), (.30, .20), (0, .205)], round=.012)
crimp = lambda p: .024 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 21) * step(.17, .03, p[:, 1]) * step(.2, .34, np.hypot(p[:, 0], p[:, 2]))
CT = dict(by=(-.07, 2.07, -.04), turn=(-7, 0, 13))
def capcol(v, c):
    q = (v - np.array(CT["by"])) @ euler(CT["turn"]); r = np.hypot(q[:, 0], q[:, 2]); top = q[:, 1] > .195
    a = np.arctan2(q[:, 0], q[:, 2]); star = r < .205 * (.72 + .28 * np.cos(5 * a))
    c = c.copy(); c[top & (r < .27) & (r > .245)] = rgb("FFF0D0"); c[top & star] = rgb("FFF0D0"); return c
m.carve(move(bumpy(cap_f, crimp), **CT), (-.56, 1.9, -.5), (.42, 2.42, .42), .0125, "enamel", "7B3FA8", "head", capcol)
# body: spring spine, ribs, gear heart
a = np.linspace(0, 2 * np.pi * 9, 170)
m.add(tube(np.c_[np.sin(a) * .098, np.linspace(.52, 1.22, 170), np.cos(a) * .098 - .03], [.024], 8), "metal", TIN, trunk)
m.solid.append(can((0, .85, -.03), .09, .38))
for y, R, d in ((1.09, .245, .80), (.955, .265, .80), (.825, .235, .80)):
    rib = move(lambda p, R=R, d=d: ring((0, 0, 0), R, .042)(p / np.array([1.12, 1, d])) * .85, (0, y, -.01), (14, 0, 0))
    rib = carve(rib, box((0, y - .07, .3), (.075, .1, .2), .02), k=.03)
    m.carve(rib, (-.38, y - .15, -.32), (.38, y + .15, .32), .0175, "paint", BONE, "chest", worn(1))
collar = join(pill((-.21, 1.13, .0), (.21, 1.13, .0), .062), pill((0, 1.13, 0), (0, 1.25, 0), .075), k=.05)
m.carve(collar, (-.3, 1.04, -.1), (.3, 1.34, .1), .02, "paint", BONE, "chest", worn(1))
gear = slab(outline("gear", .155, 10, .80), .030, .008)
m.add(placed(gear, (.0, .945, .13), (4, 0, 9)), "metal", BRASS, "chest"); m.solid.append(can((0, .945, .13), .13, .03, 0, (0, 0, 1)))
m.add(placed(slab(outline("gear", .088, 8, .74), .024, .006), (-.155, .80, .13), (0, 0, 12)), "metal", TIN, "chest")
m.carve(can((0, .945, .165), .05, .02, .012, (0, 0, 1)), (-.07, .87, .12), (.07, 1.02, .2), .011, "enamel", "E2453C", "chest")
pelvis = join(ball((0, .50, -.01), (.20, .105, .14)), X(ball((.155, .535, 0), (.10, .10, .11))), k=.05)
m.carve(pelvis, (-.3, .36, -.2), (.3, .68, .2), .02, "paint", BONE, "hips", worn(.5))
def stick(a, b, r, e): return join(pill(a, b, r), ball(a, e), ball(b, e), k=.035)
for s in (1, -1):
    t = "l" if s > 0 else "r"; box_ = lambda x0, x1, y0, y1, z0, z1: ((min(x0 * s, x1 * s), y0, z0), (max(x0 * s, x1 * s), y1, z1))
    m.carve(stick((.25 * s, 1.107, 0), (.42 * s, 1.107, -.012), .042, .068), *box_(.15, .52, 1.0, 1.21, -.1, .1), .017, "paint", BONE, f"upperarm.{t}", worn(1.1))
    m.carve(stick((.50 * s, 1.107, -.012), (.68 * s, 1.107, 0), .042, .064), *box_(.40, .78, 1.0, 1.21, -.1, .1), .017, "paint", BONE, f"lowerarm.{t}", worn(1.1))
    m.carve(can((.462 * s, 1.107, -.012), .040, .078, .012, (0, 0, 1)), *box_(.38, .55, 1.02, 1.19, -.12, .1), .013, "metal", BRASS, f"lowerarm.{t}")
    hand = join(ball((.79 * s, 1.10, 0), (.075, .058, .08)), *[lock([(.83 * s, 1.105, z), (.905 * s, 1.105, z * 1.15), (.925 * s, 1.045, z * 1.15)], [.034, .033, .03], steps=5) for z in (-.055, .0, .055)], pill((.79 * s, 1.09, .06), (.85 * s, 1.04, .115), .033), k=.018)
    m.carve(hand, *box_(.68, .99, .98, 1.19, -.13, .17), .014, "paint", BONE, f"hand.{t}", worn(1.1))
    m.carve(stick((.171 * s, .48, 0), (.171 * s, .345, .005), .045, .07), *box_(.06, .28, .25, .58, -.11, .11), .017, "paint", BONE, f"upperleg.{t}", worn(.4))
    m.carve(stick((.171 * s, .26, .005), (.171 * s, .16, -.015), .043, .065), *box_(.06, .28, .07, .35, -.11, .11), .017, "paint", BONE, f"lowerleg.{t}", worn(.3))
    m.carve(can((.171 * s, .30, .008), .04, .08, .012, (1, 0, 0)), *box_(.07, .27, .24, .36, -.05, .07), .013, "metal", BRASS, f"lowerleg.{t}")
    foot = both(join(ball((.178 * s, .06, .10), (.125, .10, .19)), ball((.171 * s, .10, -.03), .085), *[ball((.178 * s + x, .045, .255), (.05, .05, .06)) for x in (-.075, 0, .075)], k=.03), lambda p: .008 - p[:, 1], k=.02)
    m.carve(foot, *box_(.03, .33, -.01, .22, -.15, .34), .017, "paint", BONE, f"foot.{t}", worn(.1))
# ragged felt scarf
rag = bumpy(move(ring((0, 0, 0), .185, .052), (0, 1.185, .0), (6, 0, 4)), lambda p: .012 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7 + p[:, 1] * 25))
m.carve(rag, (-.32, 1.05, -.3), (.32, 1.29, .32), .018, "felt", "7B3FA8", "chest")
wind_key(m, "chest", .95, -.24, 1.05, "D9822B")
# a dessert fork
hx, hy = -.883, 1.049
tines = [lock([(hx, hy + y * .75, .60), (hx + .015, hy + y, .72), (hx - .01, hy + y * .98, 1.02)], [.024, .024, .011], steps=7) for y in (-.105, -.035, .035, .105)]
fork = join(pill((hx, hy, -.30), (hx, hy, .46), .030, .024), ball((hx, hy, -.32), (.026, .055, .075)), ball((hx, hy, .56), (.026, .125, .10)), *tines, k=.03)
m.carve(fork, (hx - .08, hy - .18, -.45), (hx + .08, hy + .18, 1.06), .0125, "metal", TIN, "handslot.r")
m.save(sys.argv[1])
