"""Neon Skyworks, what moves, falls or hangs in the sky: the falling blocks, the speed pad, the hanging star, the planet, the delivery drone."""
from scene_future_kit import *
DYES = {"toy_future_block": {"felt": "extra"}, "scene_future_drone": {"felt": "extra"}}
WHITE = "FFFFFF"
def flat(shade): return lambda v: np.full(len(v), shade)

@piece("toy_future_block", 260)
def block(m):                                                  # one cell, 2.5 wide and 1.5 high: a foam cube, sewn round its edge, with a cardboard star of its own colour
    a = P(m); a(brick((2.46, 1.42, 2.46), (0, .73, 0), .16), "felt", WHITE, grade(-.4, 1.5, .74))
    a(brick((1.62, .16, 1.62), (0, 1.47, 0), .06), "felt", WHITE, flat(1.12)); a(rev([(.46, 1.54), (.46, 1.60), (.38, 1.64), (0, 1.64)], 12, 50), "wood", PAPER)
    s = .99; r = [(x * s, 1.449, z * s) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
    for p, q in zip(r, r[1:]):
        p, q = np.array(p), np.array(q)
        for t in np.linspace(.09, .91, 6): c = p + (q - p) * t; d = (q - p) / np.linalg.norm(q - p) * .11; a(ribbon([c - d, c + d], (0, 1, 0), .055), "knit", PAPER)

@piece("scene_future_pad", 420)
def pad(m):                                                    # the lid of a jar with a circuit board in it, and a hose of light round the board. 1.25 wide
    n = 24; a = P(m); a(rev([(1.24, 0), (1.27, .03), (1.25, .09), (1.17, .10), (1.13, .06)], n, 50), "tin", TIN); a(rev([(1.14, .062), (0, .062)], n), "wood", NAVY)
    a(rev([(1.12, .075), (1.085, .125), (1.00, .125), (.965, .075)], n, 95), "glow", LIGHTS[0])
    a(merged([ribbon([(s * .86, .07, z), (s * .62, .07, z), (s * .52, .07, z + .10)], (0, 1, 0), .035) for s in (1, -1) for z in (-.34, -.12, .10)]), "wood", TRACE)
    a(merged([fan([(s * .88 + np.sin(q) * .05, .074, z + np.cos(q) * .05) for q in np.arange(6) * TAU / 6], (s * .88, .085, z), (0, 1, 0)) for s in (1, -1) for z in (-.34, -.12, .10)]), "brass", SUN)

@piece("scene_future_pad_arrows", 120)
def arrows(m):                                                 # three arrows that glide over it, toward +z
    for z in (-.38, .02, .42):
        for s in (1, -1): add(m, placed(brick((.62, .06, .17), cut=0), (s * .2, .11, z), (0, s * np.degrees(.8), 0)), "glow", "FFD23F")

@piece("scene_future_star", 90)
def star(m):                                                   # gold foil over card, on a thread. 1 from the middle to a point
    q = [np.array((np.sin(TAU * k / 10), np.cos(TAU * k / 10), 0)) * (.48 if k % 2 else 1.0) for k in range(10)]; tris = []
    for s in (1, -1):
        mid = np.array((0, 0, .30 * s))
        for k in range(10): x, y = q[k], q[(k + 1) % 10]; tris.append((mid, y, x) if s > 0 else (mid, x, y))
    v = np.array(tris).reshape(-1, 3); i = np.arange(len(v)).reshape(-1, 3); f = np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]); f /= np.linalg.norm(f, axis=1)[:, None]; f *= np.sign((f * v[i].mean(1)).sum(1))[:, None]
    turn = (np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]) * f).sum(1) < 0; i[turn] = i[turn][:, ::-1]
    add(m, (v, np.repeat(f, 3, 0), i), "brass", "FFDE84"); add(m, stick((0, 1.0, 0), (0, 5.0, 0), .025, 3), "knit", PAPER); bulb(P(m), (0, -.98, 0), LIGHTS[1], .10, n=5)

@piece("scene_future_planet", 1200)
def planet(m):                                                 # a stuffed ball of felt stripes with rings of cardboard. Radius 1; the game makes it 13
    n = 22; ys = np.sin(np.linspace(-np.pi / 2, np.pi / 2, 10)); col = ("FFB08A", "F98AAC", "FFD0A0", "EE78B4", "FFB08A", "FF9EC4")
    for k in range(9):
        lo, hi = ys[k], ys[k + 1]; mid = (lo + hi) / 2; R = lambda y: np.sqrt(max(1 - y * y, 0)); puff = lambda y: R(y) * 1.012 + (.006 if k in range(1, 8) else 0)
        add(m, rev([(R(lo) * .985, lo), (puff(mid), mid), (R(hi) * .985, hi)], n, 60), "felt", col[k % 6])
    for r, R, c, e in ((1.35, 1.54, "FFE6B0", "D8B070"), (1.585, 1.74, "9FE6FF", "5CA8CC")):
        add(m, rev([(r, -.012), (R, -.012)][::-1], 24, 40), "paper", e); add(m, rev([(r, .012), (R, .012)][::-1], 24, 40), "paper", c); add(m, rev([(R, -.012), (R, .012)], 24, 40), "paper", e)
    add(m, merged([spot_(t, .30) for t in (.4, 2.2, 4.4)]), "felt", "FFF0D8")

def spot_(t, y):                                               # a round patch sewn on
    c = np.array((np.sin(t) * np.sqrt(1 - y * y), y, np.cos(t) * np.sqrt(1 - y * y))); u = np.cross((0, 1, 0), c); u /= np.linalg.norm(u); w = np.cross(c, u); r = .13
    rim = [(lambda p: p / np.linalg.norm(p) * 1.028)(c + (u * np.cos(q) + w * np.sin(q)) * r) for q in np.arange(10) * TAU / 10]; return fan(rim, c * 1.035, c)

@piece("scene_future_moon", 330)
def moon(m):                                                   # a pincushion. Radius 1; the game makes it 4.5
    add(m, rev([(np.cos(q) * (1 + .0), np.sin(q)) for q in np.linspace(-np.pi / 2, np.pi / 2, 9)], 16, 95, lambda a: (1 - .035 * np.cos(a * 8) ** 8, 0)), "felt", "BFF0E0"); add(m, placed(rev([(.20, 0), (.16, .07), (0, .08)], 8, 60), (0, .98, 0)), "wood", PAPER)

@piece("scene_future_drone", 340)
def drone(m):                                                  # a walnut-sized postman: a thimble body, two buttons for rotors, a parcel, beads of light behind
    a = P(m); a(placed(rev([(0, -.15), (.13, -.12), (.20, -.02), (.19, .06), (.10, .14), (0, .16)], 9, 95), scale=1.0), "wood", PAPER); a(rev([(.205, -.03), (.205, .02)], 9), "felt", WHITE)
    a(placed(rev([(.10, 0), (.10, .05), (.07, .08), (0, .08)], 8, 60), (0, .0, .16), (90, 0, 0)), "wood", INKY); a(placed(rev([(.05, 0), (.03, .03), (0, .035)], 6, 90), (.0, .01, .235), (90, 0, 0)), "glow", LIGHTS[0])
    for s in (1, -1): a(stick((s * .16, .05, 0), (s * .42, .08, 0), .025, 4), "tin", TIN); a(placed(rev([(.15, 0), (.165, .02), (.15, .04), (0, .035)], 9, 60), (s * .42, .07, 0)), "felt", WHITE)
    a(brick((.18, .13, .18), (0, -.21, 0), 0), "paper", CARD)
    for k in range(4): r = .085 - k * .017; a(placed(rev([(0, -r), (r, 0), (0, r)], 5, 95), (0, .02, -.42 - k * .27)), "glow", LIGHTS[1])

@piece("toy_future_rope", 130)
def rope(m):                                                   # what the big claw hangs on: 2.75 of twisted cord, downward
    n = 16; add(m, tube([(0, -2.75 * k / 4, 0) for k in range(5)], [.095], 6, crease=95), "knit", INKY); t = np.linspace(0, 1, n); add(m, merged([ribbon(np.c_[np.sin(t * TAU * 2 + q) * .10, -2.75 * t, np.cos(t * TAU * 2 + q) * .10], np.c_[np.sin(t * TAU * 2 + q), t * 0, np.cos(t * TAU * 2 + q)], .055) for q in (0, np.pi)]), "knit", SUN)
