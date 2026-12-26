"""Wind-up keys. The plate stands where the doll's key stands (KEY), the shaft points into the back; they turn around z."""
from extras_new_kit import *
from extras_new_kit import _len
GOLD, DEEP = "E9AC3A", "C98A2E"
def key(m, *lobes):
    at = lambda q: placed(q, KEY); flat = [q[0] if isinstance(q[0], tuple) else q for q in lobes]; k = .27 / max(np.hypot(q[0][:, 0], q[0][:, 1]).max() for q in flat)      # no key reaches further than this from its axis: the hair begins there
    m.add(at(placed(lathe([(0, -.02), (.038, -.02), (.038, .31), (0, .31)], 9), turn=(90, 0, 0))), "brass", DEEP, "chest")
    m.add(at(placed(lathe([(.036, .055), (.066, .062), (.066, .098), (.036, .105)], 10), turn=(90, 0, 0))), "brass", GOLD, "chest")
    for q, g in zip(lobes, flat): m.add(at(placed(g, scale=(k, k, 1))), "brass", q[1] if isinstance(q[0], tuple) else GOLD, "chest")
def cookie(f, R, most, h=.022): return sculpt(f, (-R, -R, -.07), (R, R, .07), h, most)
hub = can((0, 0, 0), .082, .050, .03, (0, 0, 1))

@piece("key_classic", 650)
def classic(m): key(m, cookie(join(twin(ring((.172, 0, 0), .102, .046, (0, 0, 1))), hub, k=.04), .34, 520))
@piece("key_heart", 650)
def heart(m): key(m, cookie(carve(cut_out(outline("heart", .33) + [0, .02], .046, .034), cut_out(outline("heart", .165) + [0, .035], .2), k=.02), .38, 520))
@piece("key_star", 650)
def star(m): key(m, cookie(carve(cut_out(outline("star", .355, 5, .50), .044, .032), *[can((np.sin(a) * .150, np.cos(a) * .150, 0), .036, .2, 0, (0, 0, 1)) for a in np.radians(np.arange(5) * 72)], k=.015), .38, 440), (dome((0, 0, -.036), (.062, .062, .032), (0, 0, -1), 10, 3), "F6D27A"))
@piece("key_clover", 650)
def clover(m): key(m, cookie(join(*[ring((np.sin(a) * .175, np.cos(a) * .175, 0), .088, .044, (0, 0, 1)) for a in np.radians([0, 120, 240])], hub, k=.03), .34, 540))
@piece("key_cog", 650)
def cog(m): key(m, cookie(carve(cut_out(outline("gear", .33, 8, .76), .044, .022), *[can((np.sin(a) * .150, np.cos(a) * .150, 0), .058, .2, 0, (0, 0, 1)) for a in np.radians([0, 90, 180, 270])], k=.012), .37, 540))
@piece("key_acorn", 650)
def acorn(m):
    nut = cut_out([(np.sin(a) * .215, .0 + np.cos(a) * (.10 if np.cos(a) > 0 else .33)) for a in np.linspace(0, 2 * np.pi, 26)[:-1]], .042, .030)
    cap = cut_out([(-.285, .02), (-.27, .12), (-.18, .205), (-.05, .240), (-.045, .335), (.045, .335), (.05, .240), (.18, .205), (.27, .12), (.285, .02), (.25, -.03), (-.25, -.03)], .066, .032)
    cross = lambda p: .012 * (np.abs(np.sin((p[:, 0] + p[:, 1]) * 24)) + np.abs(np.sin((p[:, 0] - p[:, 1]) * 24)) - 1.2)
    key(m, cookie(carve(nut, can((0, -.165, 0), .062, .2, 0, (0, 0, 1)), k=.02), .37, 230), (cookie(bumpy(cap, cross), .37, 320), DEEP))
@piece("key_bolt", 650)
def bolt(m):
    b = np.array([(.02, .095), (.19, .235), (.165, .085), (.385, .125), (.190, -.095), (.215, .030), (.02, -.095)]); f = lambda p: np.maximum(np.minimum(polygon(b, p[:, :2]), polygon(-b, p[:, :2])), np.abs(p[:, 2]) - .036) - .016
    key(m, cookie(join(f, hub, k=.03), .42, 470))
@piece("key_snowflake", 650)
def snowflake(m):
    arms = []
    for a in np.radians(np.arange(6) * 60):
        d, s = np.array([np.sin(a), np.cos(a), 0]), np.array([np.cos(a), -np.sin(a), 0]); arms.append(pill(d * .05, d * .335, .036, .034)); arms += [pill(d * .185, d * .275 + s * q * .088, .031, .029) for q in (-1, 1)]
    key(m, cookie(join(*arms, hub, k=.012), .38, 540, .021))
@piece("key_pawn", 650)
def pawn(m):
    side = [(0, .02), (.150, .03), (.155, .095), (.075, .150), (.048, .235), (0, .24)]; b = np.array(side + [(-x, y) for x, y in side[-2:0:-1]])
    half_ = lambda s: (lambda p: np.maximum(polygon(b[::int(s)] * [1, s], p[:, :2]), np.abs(p[:, 2]) - .036) - .014)
    key(m, placed(cookie(join(*[join(half_(s), can((0, s * .325, 0), .100, .050, .03, (0, 0, 1)), k=.02) for s in (1, -1)], can((0, 0, 0), .06, .05, .03, (0, 0, 1))), .44, 540), turn=(0, 0, 90)))
@piece("key_moon", 650)
def moon(m):
    c = carve(can((0, 0, 0), .335, .046, .032, (0, 0, 1)), can((.142, .085, 0), .245, .2, 0, (0, 0, 1)), k=.02)
    key(m, cookie(join(c, pill((-.08, -.05, 0), (.10, .05, 0), .036), k=.02), .36, 370), (cookie(cut_out(outline("star", .155, 5, .5) + [.165, .105], .044, .018), .34, 170, .020), "F6D27A"))
@piece("key_ghost", 650)
def ghost(m):
    top = [(np.cos(q) * .25, .08 + np.sin(q) * .25) for q in np.linspace(0, np.pi, 14)]; hem = [(-.25 + .50 * q, -.265 - .055 * np.cos(q * 6 * np.pi)) for q in np.linspace(0, 1, 19)]
    holes = [move(can((0, 0, 0), .050, .2, 0, (0, 0, 1)), (s * .098, .105, 0)) for s in (-1, 1)] + [can((0, -.045, 0), .046, .2, 0, (0, 0, 1))]
    key(m, cookie(carve(join(cut_out(np.array(top + hem), .046, .030), *[pill((s * .22, -.02, 0), (s * .345, .09, 0), .052, .042) for s in (-1, 1)], k=.03), *holes, k=.012), .42, 540))
