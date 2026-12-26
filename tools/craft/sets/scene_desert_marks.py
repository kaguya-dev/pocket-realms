"""The landmarks of the Sandbox Desert and the homes of its islets, in metres; the front is +z. What turns is a piece of its own."""
from scene_desert_kit import *
from shapes import _len
def window(m, c, normal, w=.17, h=.27):
    """A thumb-pressed window with a lolly-stick sill."""
    p = np.c_[np.cos(np.linspace(0, np.pi, 5)) * w, h * .3 + np.sin(np.linspace(0, np.pi, 5)) * w]; p = np.r_[[(-w, -h), (w, -h)], p]; z = np.array(normal, float) / np.linalg.norm(normal); c = np.array(c, float)
    add(m, facing(fan(np.c_[p * 1.28, np.zeros(7)], (0, 0, .001), (0, 0, 1)), c, z), "clay", SHELL); add(m, facing(fan(np.c_[p, np.zeros(7)], (0, 0, .001), (0, 0, 1)), c + z * .02, z), "wood", INK)

# --- Bucket Castle ---------------------------------------------------------------------------------------------------------------
@piece("scene_desert_castle", 3500)
def castle(m):
    dune(m, (0, 0, 0), 3.3, 2.9, .34, 12, 6, 12, ridge=.05)
    for x in (-1.75, 1.75): tower(m, (x, 0, 1.25), .88, .64, 2.15, "DD9C5E", 7, 6); tower(m, (x * .95, 0, -1.3), .88, .64, 2.6, "D08F54", 7, 6); add(m, brick((.55, 1.3, 2.3), (x, .62, 0), .08), "clay", DAMP, grade(-.1, 1.3, .68))
    add(m, brick((3.2, 1.35, .55), (0, .66, 1.25), .08), "clay", DAMP, grade(-.1, 1.4, .68)); add(m, brick((3.2, 1.5, .55), (0, .75, -1.3), .08), "clay", DAMP, grade(-.1, 1.4, .68)); add(m, merged([brick((.36, .30, .5), (x, 1.46, 1.25), 0) for x in (-.9, -.3, .3, .9)]), "clay", "EDB87C")
    tower(m, (0, 0, -.35), 1.32, 1.04, 2.7, "E2A568", 9, 8); tower(m, (0, 2.68, -.35), .82, .60, 1.5, "EDB87C", 7, 5)
    for k in range(4): add(m, placed(plate([(-.115, 0), (.115, 0), (.115, .92), (.06, 1.0 + .06 * (k in (1, 2))), (-.06, 1.0 + .06 * (k in (1, 2))), (-.115, .92)], .05), (-.39 + k * .26, 0, 1.58)), "wood", (STICKC, "D9A668")[k % 2])
    add(m, brick((1.18, .13, .10), (0, .70, 1.67), 0), "wood", CORAL); add(m, bead((.34, .46, 1.68), .075, 6), "brass", BRASS)
    for k in range(5): x = -.60 + k * .30; shell(m, (x, 1.22 - abs(k - 2) * .09, 1.56), .15, (BLUSH, SHELL)[k % 2], (0, .1, 1), 3, -14 * (k - 2))
    for c, n in (((-1.75, 1.25, 2.02), (0, .1, 1)), ((1.75, 1.25, 2.02), (0, .1, 1)), ((0, 1.98, .79), (0, .1, 1)), ((0, 3.42, .34), (0, .12, 1)), ((.95, 2.05, .13), (1, .1, .52)), ((-.95, 2.05, .13), (-1, .1, .52))): window(m, c, n)
    flag(m, (0, 4.15, -.35), 1.75, CORAL, .60); flag(m, (-1.75, 2.12, 1.25), 1.15, TEAL, .58); flag(m, (1.75, 2.12, 1.25), 1.15, SUN, .58)
    pail(m, .42, .70, TEAL, SHELL, (2.75, .22, 1.55), (62, 30, 0), 9)

# --- Building Block Pyramid ----------------------------------------------------------------------------------------------------------
@piece("scene_desert_pyramid", 3500)
def pyramid(m):
    g = np.random.default_rng(4); S = .98; paint = ["E3AA68", "CE7650", "E9C184", "3FA79B", "D9A05C", "E07E5E"]; dune(m, (0, 0, 0), 3.4, 3.1, .30, 12, 5, -30, ridge=.05)
    for row in range(5):
        many = 5 - row
        for x in range(many):
            for z in range(many):
                if 0 < x < many - 1 and 0 < z < many - 1: continue
                c = np.array([(x - (many - 1) / 2) * S, S * (row + .5) * .86, (z - (many - 1) / 2) * S]); d = g.random()
                if row in (1, 2, 3) and d < .07 and z < many - 1: continue
                if d > .86: f = c * (1, 0, 1); c = c + f / max(np.linalg.norm(f), .01) * .14
                col = paint[(row * 2 + (x + z) % 2 + int(d * 9) % 2 * 2) % 6] if row < 4 else TEAL; add(m, brick((S * .96, S * .84, S * .96), c, .055, (0, g.uniform(-3, 3), 0)), "wood", col, lambda v, y=c[1]: .80 + .20 * step(y - .4, y + .4, v[:, 1]))
                for out, t in (((0, 0, 1), (0, 0, 0)), ((1, 0, 0), (0, 90, 0))):                # letters nobody can read, on what one sees
                    if (z == many - 1 if out[2] else x == many - 1) and g.random() < .55 and not (row in (1, ) and abs((x if out[2] else z) - 1.5) < 1): letters(m, c + np.array(out) * S * .486 + (0, 0, 0), t, .24, (SHELL, INK)[row % 3 == 2], ("square", "tri", "round", "diamond")[int(g.integers(4))])
    for yaw, kind in ((0, "star"), (90, "round")):                       # a shape sorter: star and ball go in here
        q = lambda me: placed(me, turn=(0, yaw, 0)); add(m, q(brick((1.55, 1.35, .30), (0, 1.28, 2.06), .08)), "wood", STICKC); o = outline("star", .46, 5, .5) if kind == "star" else np.c_[np.cos(np.arange(12) * TAU / 12), np.sin(np.arange(12) * TAU / 12)] * .40
        add(m, q(placed(fan(np.c_[o * 1.16, 0 * o[:, 0]], (0, 0, .001), (0, 0, 1)), (0, 1.28, 2.215))), "wood", OAK); add(m, q(placed(fan(np.c_[o, 0 * o[:, 0]], (0, 0, .001), (0, 0, 1)), (0, 1.28, 2.235))), "wood", INK)
    add(m, placed(star(.48, .17, 1.2, .52), (-1.4, .40, 3.05), (-28, 24, 0)), "wood", SUN); add(m, placed(rev([(0, -.4), (.29, -.28), (.40, 0), (.29, .28), (0, .4)], 12, 170), (3.05, .34, .9)), "wood", CORAL, grade(0, .7, .76)); add(m, stick((0, 4.1, 0), (0, 5.42, 0), .07, 6), "wood", SHELL)
@piece("scene_desert_pinwheel", 200)
def pinwheel(m):                                                      # turns round z
    A, B = [], []
    for k in range(6): v = np.array([(0, 0, 0), (.46, -.02, .02), (.82, .36, .16), (.40, .42, .02)]); (A, B)[k % 2].append(placed(both_sides(soften(v, np.array([(0, 1, 3), (1, 2, 3)]), 30)), turn=(0, 0, 60 * k)))
    add(m, merged(A), "paper", CORAL); add(m, merged(B), "paper", SHELL); add(m, bead((0, 0, .08), .13, 7), "brass", BRASS)

# --- Forgotten Bucket -------------------------------------------------------------------------------------------------------------------
@piece("scene_desert_bucket", 1500)
def bucket(m):
    dune(m, (0, 0, 0), 2.75, 2.35, .46, 12, 6, 18, ridge=.055); T = (0, 0, 5); c = np.array([-.3, 0, -.3]); pail(m, 1.75, 2.9, CORAL, SHELL, c, T, 18); handle(m, 1.93, .085, c + euler(T) @ np.array([0, 2.72, 0]), 66, SHELL, T, 11)
    for k in range(3): a = (k - 1) * .75; d = np.array([np.sin(a), .10, np.cos(a)]); add(m, facing(star(.42, .10, 1.0, .5), c + euler(T) @ (d * (1.51, 0, 1.51) + (0, 1.36, 0)), euler(T) @ (d - (0, .28, 0))), "wood", (SUN, TEAL, SUN)[k])
    spade(m, (1.95, -.7, .6), 4.6, TEAL, (0, -14, -11)); dune(m, (1.9, 0, .65), 1.05, .8, .50, 5, 4, 60, ridge=.05)
@piece("scene_desert_mould", 300)
def mould(m): tower(m, (0, 0, 0), .52, .39, .82, teeth=6, ribs=6); shell(m, (.95, .06, .35), .30, BLUSH, (0, 1, .2), 5)

# --- Buried Truck ------------------------------------------------------------------------------------------------------------------------
@piece("scene_desert_truck", 3500)
def truck(m):                                                         # wooden, wheels of buttons, asleep under its own load
    T = (0, 0, 13.7); at = np.array([.3, .55, 0]); q = lambda me: placed(me, at, T); b = lambda s, c, cut=.08, t=(0, 0, 0): q(brick(s, c, cut, t)); up = lambda v: .74 + .26 * step(.3, 2.6, v[:, 1])
    dune(m, (-1.3, 0, -.1), 2.7, 2.2, 1.25, 11, 7, 8, ridge=.06); add(m, b((4.6, .35, 1.5), (0, .45, 0)), "wood", OAK, up)
    add(m, b((1.4, 1.5, 1.75), (1.35, 1.35, 0), .16), "wood", SUN, up); add(m, b((.85, .75, 1.65), (2.35, .95, 0), .14), "wood", SUN, up); add(m, b((1.62, .16, 1.95), (1.35, 2.15, 0), .05), "wood", CORAL); add(m, b((.25, .30, 1.9), (2.8, .55, 0), .08), "wood", SHELL)
    add(m, merged([b((.92, .62, .06), (1.42, 1.62, s * .875), 0) for s in (1, -1)] + [b((.06, .62, 1.36), (2.05, 1.64, 0), 0)]), "wood", INK); add(m, merged([b((.80, .50, .06), (1.42, 1.62, s * .90), 0) for s in (1, -1)] + [b((.06, .50, 1.22), (2.075, 1.64, 0), 0)]), "ceramic", "9ED8CE")
    for z in (-.5, .5): add(m, q(placed(rev([(.23, 0), (.23, .07), (.17, .10), (0, .09)], 10, 45), (2.76, 1.02, z), (0, 0, -90))), "brass", BRASS); add(m, q(placed(rev([(.15, .10), (0, .15)], 10, 90), (2.77, 1.02, z), (0, 0, -90))), "wood", INK if z > 0 else SHELL)      # one lamp has gone out
    add(m, merged([b((.06, .06, .5), (2.79, .84 + k * .13, 0), 0) for k in range(3)]), "wood", INK)
    add(m, b((2.7, .18, 1.9), (-.85, .85, 0), .05), "wood", CORAL, up); add(m, b((.16, 1.35, 1.9), (.48, 1.45, 0), .05), "wood", CORAL, up)
    for z in (-.95, .95): add(m, b((2.7, 1.1, .16), (-.85, 1.35, z), .05), "wood", CORAL, up); add(m, b((2.4, .20, .20), (-.85, 1.40, z), 0), "wood", SHELL); add(m, merged([q(placed(bead((0, 0, 0), .06, 5), (-1.9 + k * .7, 1.06, z + .08 * np.sign(z)))) for k in range(4)]), "brass", BRASS)
    dune(m, at + euler(T) @ np.array([-.85, 1.80, 0]), 1.25, .85, .62, 6, 5, 0, ridge=.05); spade(m, at + euler(T) @ np.array([-1.0, 1.9, .1]), 1.7, TEAL, (0, 30, 24))
    for x, z in ((1.75, 1.0), (1.75, -1.0), (-1.2, 1.0)):
        s = np.sign(z); w = lambda P, n=14: q(placed(rev(P, n, 45), (x, .35, z), (90 * s, 0, 0))); add(m, w([(.70, -.22), (.76, -.02), (.70, .20), (.50, .22)]), "wood", INK, lambda v: np.full(len(v), 1.15)); add(m, w([(.52, .20), (.46, .27), (.36, .23), (0, .23)]), "wood", TEAL)
        add(m, merged([q(placed(disc_(.075, .075, 6), (x + a * .15, .35 + b_ * .15, z + s * .245), (0, 0 if s > 0 else 180, 0))) for a in (-1, 1) for b_ in (-1, 1)]), "wood", INK)
    dune(m, (1.95, 0, 1.1), 1.2, .85, .42, 5, 4, -20, ridge=.05)

# --- Stranded Duck ----------------------------------------------------------------------------------------------------------------------------
@piece("scene_desert_duck", 2200)
def duck(m):                                                          # stuffed, in sunglasses, very far from the bath
    skin_ = "F2BC3A"; dune(m, (0, 0, -.1), 2.5, 2.3, .50, 11, 6, -15, ridge=.05)
    body = join(ball((0, .98, -.25), (1.66, 1.22, 1.85)), ball((0, 1.75, -1.95), (.52, .42, .62)), ball((0, 1.75, .55), (.85, .8, .7)), k=.45); add(m, mesh(body, (-1.9, .1, -2.8), (1.9, 2.7, 1.9), .30, .8), "felt", skin_, grade(.2, 2.3, .70))
    head = ball((0, 2.80, .66), (1.14, 1.03, 1.05)); add(m, mesh(head, (-1.3, 1.6, -.5), (1.3, 4.0, 1.9), .27, .85), "felt", "F6C84A", grade(1.7, 3.2, .78))
    for s in (1, -1): w = placed(rev([(0, -1), (.72, -.7), (1, 0), (.72, .7), (0, 1)], 9, 130), (s * 1.58, 1.20, -.40), (100, 0, -14 * s), (.30, .92, .60)); add(m, w, "felt", "FBD468", grade(.6, 1.8, .80)); add(m, dashes(ball((s * 1.58, 1.20, -.40), (.32, .60, .94)), [(s * 1.95, 1.38 - .3 * t * t, -.40 + t * .75) for t in np.linspace(-.9, .9, 9)], .14, .9, .045, .03), "wood", THREAD)
    bill = lambda y, k, sc: placed(rev([(0, -1), (.75, -.62), (1, 0), (.75, .62), (0, 1)], 9, 90), (0, y, 1.68), (k, 0, 0), sc); add(m, bill(2.56, -6, (.60, .17, .50)), "felt", CORAL); add(m, bill(2.40, 10, (.48, .12, .38)), "felt", "C8503A")
    for s in (1, -1):
        n = np.array([s * .36, .06, 1.0]); c = np.array([s * .45, 3.00, 1.63]); p = np.array([(-.40, .24), (.40, .27), (.40, -.02), (.24, -.27), (-.14, -.27), (-.36, -.05)][::-1]) * (s, 1); p = p if s > 0 else p[::-1]
        add(m, facing(plate(p * 1.12, .06), c, n), "wood", TEAL); add(m, facing(plate(p * .84, .08), c, n), "ceramic", INK); add(m, facing(ribbon([(-.16, .10, .09), (.02, -.08, .09)], (0, 0, 1), .075), c, n), "wood", "BFE6DE"); add(m, tube([(s * .82, 3.10, 1.46), (s * 1.12, 3.08, .95), (s * 1.12, 2.98, .40)], [.055], 4, crease=100), "wood", TEAL)
    add(m, brick((.20, .10, .10), (0, 3.08, 1.70), 0), "wood", TEAL)
    for k in range(3): add(m, tube([(0, 3.72, .50 - k * .10), (.06 * (k - 1), 4.0, .36 - k * .20), (.12 * (k - 1), 4.12 - k * .05, .06 - k * .26)], [.15, .12, .03], 5, crease=100), "felt", "FBD468")
@piece("scene_desert_towel", 300)
def towel(m):                                                         # its towel, and a drink with a straw
    for k in range(6): add(m, placed(brick((.27, .06, 1.7), (0, 0, 0), 0), (1.62 + k * .26, .05 + .015 * (k % 2), 1.95 - k * .03)), "knit", (TEAL, SHELL)[k % 2])
    add(m, placed(rev([(.20, 0), (.28, .62)], 9, 50), (-2.0, 0, 2.0)), "clay", SHELL); add(m, placed(rev([(.215, .14), (.26, .42)], 9, 50), (-2.0, 0, 2.0), scale=(1.05, 1, 1.05)), "clay", CORAL); add(m, placed(rev([(.28, .60), (0, .61)], 9, 50), (-2.0, 0, 2.0)), "ceramic", "F0A050"); add(m, stick((-2.0, .4, 2.0), (-1.84, 1.12, 2.0), .035, 4), "wood", TEAL)

# --- Dino Dig -----------------------------------------------------------------------------------------------------------------------------------
BONE = "F2DFBF"
SPINE = [np.array([-2.7 + t * 4.5, .25 + 1.75 * np.sin(t * np.pi * .62) + max(t - .72, 0) * 5.0, -.3 + np.sin(t * 3) * .15]) for t in np.arange(15) / 14]
@piece("scene_desert_dino", 3500)
def dino(m):                                                          # whittled bones on a wire: big friendly head, felt plates
    dune(m, (-.3, 0, -.4), 2.9, 2.3, .50, 12, 6, 10, ridge=.055); add(m, tube(SPINE, [.10], 5, crease=100), "wood", OAK); shade = grade(0, 3, .80)
    for i, p in enumerate(SPINE):
        r = .15 + .19 * np.sin(i / 14 * np.pi); d = SPINE[min(i + 1, 14)] - SPINE[max(i - 1, 0)]; d /= np.linalg.norm(d); tilt = np.degrees(np.arctan2(d[1], d[0]))
        add(m, placed(rev([(0, -.62 * r), (.88 * r, -.45 * r), (1.0 * r, 0), (.88 * r, .45 * r), (0, .62 * r)], 7, 60), p, (0, 0, tilt - 90)), "wood", BONE, shade)
        if 1 < i < 14: add(m, placed(plate(np.array([(-.9, 0), (.9, 0), (.55, 1.1), (0, 1.75), (-.55, 1.1)]) * r, .055), p + np.array([-np.sin(np.radians(tilt)), np.cos(np.radians(tilt)), 0]) * r * .75, (0, 0, tilt)), "felt", (CORAL, TEAL)[i % 2])
    for i in range(4, 10):
        deep = .98 - abs(i - 6.5) * .10
        for s in (-1, 1): p = SPINE[i]; add(m, tube([p, p + (.04, -deep * .22, s * deep * .66), p + (.08, -deep * .80, s * deep * .74), p + (.12, -deep * 1.22, s * deep * .40)], [.10, .095, .085, .07], 5, crease=100), "wood", BONE, shade)
    for i, out in ((4, .55), (9, .5)):
        for s in (-1, 1): hip = SPINE[i] + (0, -.1, s * .42); knee = hip + (.42, -hip[1] * .45, s * .18); foot = np.array([hip[0] + .10, .10, knee[2]]); add(m, tube([hip, (hip + knee) / 2, knee, (knee + foot) / 2, foot], [.18, .12, .17, .11, .17], 6, crease=100), "wood", BONE, shade); add(m, placed(rev([(0, -.13), (.30, -.10), (.33, .02), (.16, .16), (0, .18)], 8, 80, squash=(1.35, .95)), foot + (.14, .02, 0)), "wood", BONE, shade)
    H = SPINE[-1] + (.38, .30, .12); T = (6, 44, 0); q = lambda me: placed(me, H, T); f = join(ball((0, .06, 0), (.66, .60, .66)), box((0, -.12, .72), (.46, .24, .50), .20), k=.22); add(m, q(mesh(f, (-.8, -.7, -.8), (.8, .8, 1.4), .17, .85)), "wood", BONE, lambda v: .84 + .16 * step(2.6, 3.4, v[:, 1])); add(m, q(brick((.76, .17, 1.0), (0, -.50, .58), .07, (7, 0, 0))), "wood", "E4CDA6")
    for s in (-1, 1):
        n = np.array([s * .62, .22, .78]); n /= np.linalg.norm(n); (c,), (z,) = pull(f, [(s * .42, .22, .48)], .012); add(m, q(facing(disc_(.17, .20, 9), c, z)), "wood", INK); add(m, q(facing(disc_(.05, .06, 6), c + z * .02 + (.02, .06, 0), z)), "wood", SHELL); add(m, q(placed(disc_(.055, .075, 6), (s * .17, .0, 1.225))), "wood", INK)
        for k in range(4): add(m, q(placed(rev([(0, -.12), (.075, 0)], 5, 60), (s * .36, -.34, .42 + k * .23))), "ceramic", "FFF3DC")
    add(m, q(placed(plate([(-.24, -.07), (.24, -.07), (.24, .07), (-.24, .07)], .012), (.40, .52, .28), (-52, 34, 26))), "felt", CORAL)                      # a plaster
    P = [(-2.7, 0, 1.6), (.2, 0, 2.1), (2.6, 0, 1.3)]; [crayon(m, c, .62, p, 5, .1) for p, c in zip(P, (CORAL, SUN, TEAL))]
    for a, b in zip(P, P[1:]): a, b = np.array(a) + (0, .46, 0), np.array(b) + (0, .46, 0); add(m, tube([a + (b - a) * t - (0, .48 * t * (1 - t), 0) for t in np.linspace(0, 1, 5)], [.028], 3, crease=100), "knit", THREAD)
    add(m, brick((1.35, .86, .10), (-1.5, 1.0, 1.95), .04), "wood", STICKC); add(m, stick((-1.5, 0, 1.87), (-1.5, .9, 1.87), .065, 5), "wood", OAK)

# --- Sand Mill --------------------------------------------------------------------------------------------------------------------------------------
@piece("scene_desert_mill", 2000)
def mill(m):
    dune(m, (0, 0, 0), 2.3, 1.95, .38, 10, 5, 14, ridge=.05); add(m, brick((2.8, .32, 1.55), (0, .30, 0), .10), "wood", TEAL, grade(0, .5, .75))
    for x in (-1.18, 1.18): add(m, plate([(x - .14, .4), (x + .14, .4), (x + .14, 4.5), (x - .14, 4.5)], .17), "wood", SUN, grade(.2, 3.5, .78)); add(m, merged([placed(rev([(.13, 0), (.10, .05), (0, .06)], 7, 50), (x, y, .17), (90, 0, 0)) for y in (1.6, 2.95)]), "brass", BRASS)
    add(m, brick((2.95, .26, .52), (0, 4.5, 0), .07), "wood", SUN); add(m, merged([stick((x, y, 0), (-x, y, 0), .05, 5) for x, y in ((1.15, 1.6), (1.15, 2.95))]), "wood", OAK)
    add(m, placed(rev([(.17, 3.75), (.23, 4.12), (1.15, 5.0)], 14, 50), (0, 0, 0)), "tin", "B9C4C6"); add(m, rev([(1.15, 5.0), (1.28, 5.02), (1.28, 5.18), (1.10, 5.18)], 14, 45), "wood", CORAL); dune(m, (0, 5.12, 0), 1.12, 1.12, .52, 6, 5, 20, ridge=.05)
    for c, h in (((0, 3.8, 0), .55), ((.5, 2.75, .05), .80), ((-.40, 1.42, .05), .85)): add(m, placed(rev([(.12, -h), (.065, 0)], 5, 90), c), "felt", "F0C88A")
    dune(m, (-.35, .42, .05), .85, .62, .62, 5, 4, 0, ridge=.04)
for n_, c_, d_ in (("a", "E98AA0", SHELL), ("b", TEAL, SUN)):
    @piece("scene_desert_mill_wheel_" + n_, 400)
    def wheel(m, c=c_, d=d_):                                           # turns round z: a cotton reel with six spoons
        add(m, placed(rev([(0, -.14), (.30, -.14), (.24, 0), (.30, .14), (0, .14)], 10, 45), turn=(90, 0, 0)), "wood", c); add(m, placed(rev([(.12, .13), (.09, .21), (0, .22)], 6, 50), turn=(90, 0, 0)), "brass", BRASS)
        for k in range(6): g = lambda q: placed(q, turn=(0, 0, 60 * k)); add(m, g(brick((.13, .50, .34), (0, .45, 0), 0)), "wood", (c, d)[k % 2]); add(m, g(brick((.36, .10, .40), (.12, .70, 0), 0)), "wood", (c, d)[k % 2])

# --- Homes on the islets, at 2.7 m ------------------------------------------------------------------------------------------------------------------------
@piece("scene_desert_islet_castle", 700)
def i_castle(m): dune(m, (0, 0, 0), 2.1, 1.8, .26, 7, 4, 15); tower(m, (-.54, 0, 0), .97, .73, 1.67, teeth=7, ribs=6); tower(m, (.90, 0, .55), .64, .48, 1.08, "E2A568", 5, 5); flag(m, (-.54, 1.6, 0), 1.15, CORAL); window(m, (-.54, 1.0, .86), (0, .1, 1), .15, .22)
@piece("scene_desert_islet_duck", 700)
def i_duck(m):
    ell = lambda c, r, n, col: add(m, placed(rev([(0, -1), (.70, -.72), (1, 0), (.70, .72), (0, 1)], n, 170), c, (0, 0, 0), r), "felt", col, lambda v: .74 + .26 * step(c[1] - r[1], c[1] + r[1] * .4, v[:, 1])); dune(m, (0, 0, 0), 1.7, 1.5, .28, 7, 4, -15)
    ell((0, .66, -.15), (1.10, .78, 1.20), 12, "F2BC3A"); ell((0, 1.78, .40), (.72, .68, .70), 12, "F6C84A"); ell((0, 1.62, 1.10), (.38, .13, .34), 8, CORAL); [ell((s * 1.02, .82, -.2), (.22, .42, .62), 7, "FBD468") for s in (-1, 1)]; ell((0, 1.15, -1.30), (.32, .30, .42), 6, "F2BC3A")
    for s in (-1, 1): add(m, brick((.50, .34, .14), (s * .29, 1.94, 1.01), .04, (0, s * 18, 0)), "wood", INK); add(m, tube([(s * .54, 1.98, .92), (s * .72, 1.94, .25)], [.04], 3), "wood", TEAL)
@piece("scene_desert_islet_bucket", 700)
def i_bucket(m): dune(m, (0, 0, 0), 2.0, 1.7, .30, 7, 4, 20); pail(m, .85, 1.45, TEAL, SUN, (-.54, 0, 0), (0, 0, 4), 11); handle(m, .93, .05, (-.60, 1.36, 0), 66, SHELL, (0, 0, 4), 7); spade(m, (.95, -.3, .54), 2.55, CORAL, (0, 0, -14))
