"""The workshop's room and Tic's stall: calm, a little dark, big shapes, so that the toys in front stand out. No ink line.
Everything lies where it stands in the game (lobby_stage.gd, shop_stall.gd), so each piece is one mesh at the origin."""
from lobby_things import *
PIECES.clear()
WALL, FRAME, BENCH, SHELF = "3E7476", "E2CFA6", "A5683E", "A3643C"
def tone(c): return lambda v: np.full(len(v), c)
def board(x0, x1, y0, y1, z, gap=.07):
    """An upright board with a groove on either side."""
    return quads([((x0, y0, z), (x1 - gap, y0, z), (x1 - gap, y1, z), (x0, y1, z), (0, 0, 1)), ((x1 - gap, y0, z), (x1, y0, z - gap), (x1, y1, z - gap), (x1 - gap, y1, z), (1, 0, 1)), ((x0, y0, z), (x0, y1, z), (x0 - .001, y1, z - gap), (x0 - .001, y0, z - gap), (-1, 0, 1))], 20)
def pleats(x0, x1, y0, y1, z, folds, deep, pinch=None, n=5):
    """A hanging cloth, folds soft as a fan; pinch = (height, share of its width, side) where it is tied back."""
    u = np.linspace(0, 1, folds * n + 1); P = []
    for y in np.linspace(y1, y0, 9):
        k, w, mid = 1.0, 1.0, .5
        if pinch: h, share, mid = pinch; q = np.exp(-((y - h) / 1.1) ** 2) if y > h else .55 + .45 * np.exp(-((y - h) / .8) ** 2); w = 1 - (1 - share) * q
        x = x0 + (x1 - x0) * (mid + (u - mid) * w); P.append(np.c_[x, np.full(len(u), y), z + np.sin(u * folds * TAU) * deep * (.6 + .4 * w)])
    P = np.array(P); r, c = P.shape[:2]; v = P.reshape(-1, 3); a = (np.arange(r - 1)[:, None] * c + np.arange(c - 1)).ravel(); return soften(v, np.r_[np.c_[a, a + c, a + 1], np.c_[a + 1, a + c, a + c + 1]], 180)
def fold_shade(z, deep): return lambda v: .72 + .30 * step(z - deep, z + deep, v[:, 2])

@piece("scene_lobby_wall", 1400)
def wall(m):
    for i in range(26):
        x = -24.95 + i * 1.9; c = (.97, 1.03, .93, 1.0, .96, 1.05)[i % 6]; dim = lambda v, c=c: c * (.70 + .30 * step(-.5, 5.5, v[:, 1]))
        for y0, y1 in (((-6, 1.45), (8.05, 14)) if -11.4 < x < -4.0 else ((-6, 14),)): add(m, board(x, x + 1.9, y0, y1, -7.85), "wood", WALL, dim)
    add(m, quads([((-11.2, 1.4, -7.86), (-11.2, 8.1, -7.86), (-11.2, 8.1, -8.2), (-11.2, 1.4, -8.2), (1, 0, 0)), ((-3.3, 1.4, -7.86), (-3.3, 8.1, -7.86), (-3.3, 8.1, -8.2), (-3.3, 1.4, -8.2), (-1, 0, 0))]), "wood", WALL)
@piece("scene_lobby_window", 2300)
def window(m):
    g = lambda v: .86 + .14 * step(1, 8, v[:, 1])
    for s, c in (((7.9, .46, .5), (-7.25, 8.15, -7.72)), ((.46, 6.9, .5), (-11.0, 4.8, -7.72)), ((.46, 6.9, .5), (-3.5, 4.8, -7.72)), ((7.9, .40, .5), (-7.25, 1.52, -7.72))): add(m, brick(s, c, .09), "wood", FRAME, g)
    add(m, brick((.22, 6.5, .22), (-7.25, 4.8, -7.8), .06), "wood", FRAME, g); add(m, brick((7.4, .22, .20), (-7.25, 5.0, -7.8), .06), "wood", FRAME, g)
    add(m, brick((8.7, .26, 1.35), (-7.25, 1.22, -7.4), .08), "wood", FRAME); add(m, brick((8.1, .22, .3), (-7.25, .99, -7.6), .06), "wood", FRAME, tone(.82))
    # Curtains of an old skirt, tied back with a ribbon and a button; between them the fairy lights.
    for s, x0, x1 in ((-1, -12.2, -9.9), (1, -4.6, -2.3)):
        mid = 0.12 if s < 0 else .88; add(m, pleats(x0, x1, 1.75, 8.5, -7.25, 5, .13, (3.6, .42, mid)), "felt", "B2645C", fold_shade(-7.25, .13)); xm = x0 + (x1 - x0) * (mid + (.5 - mid) * .42)
        a = np.arange(12) * TAU / 12; add(m, sweep(np.c_[xm + np.cos(a) * .56, 3.6 - np.cos(a) * s * .10, -7.25 + np.sin(a) * .26], np.c_[np.cos(a), 0 * a, np.sin(a)], np.array([(.11, 0), (.09, .03), (-.09, .03), (-.11, 0)]), True), "felt", "DDB05A"); add(m, dome((xm, 3.6, -6.97), (.13, .13, .05), (0, 0, 1), 12, 1), "wood", CREAM)
    add(m, stick((-12.5, 8.55, -7.3), (-2.0, 8.55, -7.3), .09, 8), "wood", OAK)
    for x in (-12.5, -2.0): add(m, egg((x, 8.55, -7.3), (.2, .2, .2), 10, 6), "wood", OAK)
@piece("scene_lobby_shelf", 1850)
def shelf(m):
    add(m, brick((14.2, .36, 2.0), (8.3, 2.27, -6.95), .10), "wood", SHELF); add(m, brick((14.0, .10, .05), (8.3, 2.27, -5.94), .02), "wood", "C48A56")
    for x in (2.2, 6.5, 13.0):
        t = np.linspace(0, np.pi / 2, 9); p = np.c_[np.full(9, x), 2.05 - 1.15 * np.sin(t), -6.15 - 1.35 * (1 - np.cos(t))]; add(m, tube(p, [.12, .15, .13], 7), "wood", "7E4E36"); add(m, brick((.34, 1.5, .16), (x, 1.36, -7.72), .05), "wood", "7E4E36"); add(m, egg((x, .92, -7.52), (.16, .16, .16), 9, 5), "wood", "7E4E36")
    # Tools on their pegs, seldom seen.
    add(m, brick((7.4, .30, .14), (11.7, 7.5, -7.75), .05), "wood", SHELF)
    for k in range(4): add(m, stick((8.9 + k * 1.9, 7.5, -7.7), (8.9 + k * 1.9, 7.56, -7.35), .06, 7), "wood", "E3B47C")
    x = 8.9; ring_ = lambda c: sweep(np.c_[c[0] + np.cos(np.arange(16) * TAU / 16) * .30, c[1] + np.sin(np.arange(16) * TAU / 16) * .36, np.full(16, c[2])], np.c_[np.cos(np.arange(16) * TAU / 16), np.sin(np.arange(16) * TAU / 16), np.zeros(16)], wire(.085, 6), True)
    for s in (-1, 1): add(m, ring_((x + s * .33, 7.18, -7.5)), "wood", "B8544A"); add(m, placed(plate(np.array([(-.10, .9), (.10, .9), (.13, -.6), (0, -1.15), (-.10, -.6)])[::-1], .03), (x + s * .02, 6.0, -7.5 + s * .035), (0, 0, s * 13)), "tin", "AEB6BE")
    x = 10.8; add(m, stick((x, 7.35, -7.5), (x, 5.4, -7.5), .10, 8, .13), "wood", OAK); add(m, brick((1.0, .40, .36), (x, 5.3, -7.5), .08), "tin", "8E98A4")
    x = 12.7; add(m, ring_((x, 7.15, -7.5)), "wood", "D0A24A"); add(m, stick((x, 6.8, -7.5), (x, 5.0, -7.5), .07, 7, .02), "tin", "AEB6BE")
    x = 14.6; a = np.arange(20) * TAU / 20; add(m, sweep(np.c_[x + np.cos(a) * .55, 6.8 + np.sin(a) * .55, 0 * a - 7.5], np.c_[np.cos(a), np.sin(a), 0 * a], np.array([(.10, -.04), (.10, .04), (-.10, .04), (-.10, -.04)]), True), "felt", "D9AE4A")
@piece("scene_lobby_bench", 2200)
def bench(m):
    for i in range(9):
        z = -6.6 + i * 1.4; c = (1.0, .92, 1.05, .96)[i % 4]; h = -.012 * (i % 3); q = [((-22, h, z - .68), (22, h, z - .68), (22, h, z + .62), (-22, h, z + .62), (0, 1, 0)), ((-22, h, z + .62), (22, h, z + .62), (22, h - .07, z + .70), (-22, h - .07, z + .70), (0, 1, 1))]
        add(m, quads(q, 20), "wood", BENCH, lambda v, c=c: c * (.80 + .20 * step(-7.2, -2.0, v[:, 2])))
    # The front edge is a ruler.
    add(m, brick((44, 1.06, .5), (0, -.5, 5.42), .09), "wood", "D9AC55"); add(m, brick((44, 5, .4), (0, -3.5, 5.3), 0), "wood", "74442F")
    add(m, merged([quads([((x - .03, -.07 - l, 5.676), (x + .03, -.07 - l, 5.676), (x + .03, -.07, 5.676), (x - .03, -.07, 5.676), (0, 0, 1))]) for i in range(81) for x, l in ((-16 + i * .4, .50 if i % 5 == 0 else .26),)]), "wood", INK)
    # The cutting mat under the party.
    r = .35; o = np.concatenate([np.c_[sx * (6.85 - r) + r * np.cos(q), sz * (2.4 - r) + r * np.sin(q)] for sx, sz, q0 in ((1, 1, 0), (-1, 1, 1), (-1, -1, 2), (1, -1, 3)) for q in (np.linspace(0, np.pi / 2, 5) + q0 * np.pi / 2,)])
    flat = lambda k, y: np.c_[o[:, 0] * k[0], np.full(len(o), y), o[:, 1] * k[1] + .2]; add(m, skin([flat((1.004, 1.01), .0)[::-1], flat((1, 1), .05)[::-1]], 30), "clay", "2F6F63"); add(m, fan(flat((1, 1), .05), (0, .05, .2), (0, 1, 0)), "clay", "3B8271")
    line = lambda x0, x1, z0, z1: quads([((x0, .056, z0), (x1, .056, z0), (x1, .056, z1), (x0, .056, z1), (0, 1, 0))])
    add(m, merged([line(-6 + i - .014, -6 + i + .014, -1.9, 2.3) for i in range(13)] + [line(-6.5, 6.5, -1.3 + i - .014, -1.3 + i + .014) for i in range(4)]), "clay", "5B9C89")
    # Traces of work: a scrap with a star cut out of it, the star, a few pins, a drop of paint.
    p = np.array([(-.75, -.45), (.62, -.55), (.80, .30), (.15, .52), (-.66, .40)]); add(m, placed(plate(p, .012), (-9.1, .02, 3.1), (-90, 20, 0)), "felt", "7D6BA6"); add(m, placed(plate(outline("star", .30, 5, .5), .02), (-8.0, .03, 3.75), (-90, 30, 0)), "felt", "E0B04A")
    for x, z, t in ((6.0, 3.6, 30), (6.5, 3.9, -50), (-5.7, 3.8, 70)): d = np.array([np.sin(np.radians(t)), 0, np.cos(np.radians(t))]) * .42; add(m, tube([np.array([x, .04, z]) - d, np.array([x, .07, z]) + d], [.012, .016], 4), "tin", "C6CDD8"); add(m, egg((x + d[0], .08, z + d[2]), (.08, .08, .08), 8, 5), "ceramic", "C9564A")
    a = np.arange(14) * TAU / 14; add(m, fan(np.c_[8.7 + np.sin(a) * (.42 + .10 * np.sin(a * 3)), 0 * a + .012, 1.5 + np.cos(a) * (.34 + .07 * np.sin(a * 4))], (8.7, .016, 1.5), (0, 1, 0)), "clay", "B8584A")

# --- The stall ---------------------------------------------------------------------------------------------------------------------
HIGH, LOW, COUNTER = 4.42, 2.62, 1.72
@piece("scene_lobby_stall_wall", 700)
def stall_wall(m):
    for i in range(20): x = -11 + i * 1.02; c = (.96, 1.04, .92, 1.0)[i % 4]; add(m, board(x, x + 1.02, -4, 10, -1.0, .05), "wood", "5D4670", lambda v, c=c: c * (.80 + .20 * step(1.0, 5.5, v[:, 1])))
    add(m, quads([((-2.6, .9, -.94), (4.4, .9, -.94), (4.4, 5.9, -.94), (-2.6, 5.9, -.94), (0, 0, 1))]), "felt", "77548A", lambda v: .80 + .20 * step(1.7, 5.0, v[:, 1]))
@piece("scene_lobby_stall", 5100)
def stall(m):
    for y in (HIGH, LOW):
        add(m, brick((6.95, .17, 1.15), (.88, y - .085, -.42), .05), "wood", "B47746"); add(m, brick((6.8, .05, .04), (.88, y - .085, .165), .015), "wood", "DDA765")
        for x in (-2.0, .88, 3.8): add(m, tube([(x, y - .17, .0), (x, y - .30, -.35), (x, y - .62, -.80)], [.055, .075, .055], 6), "wood", "8A5636")
    for x in (-2.62, 4.38): add(m, brick((.24, 6.6, 1.2), (x, 3.0, -.42), .06), "wood", "8F5939"); add(m, egg((x, 1.98, .20), (.10, .10, .05), 9, 5), "brass", BRASS)
    add(m, brick((18, .18, 1.75), (-1, COUNTER - .09, 1.22), .06), "wood", "BE8450"); add(m, brick((18, 5, 1.4), (-1, COUNTER - 2.7, 1.1), 0), "wood", "77462F")
    # Flaps along the counter and the awning: thick felt, every one with its own row of stitches.
    def flaps(y, z, body, drop, colors, sew):
        for k in (0, 1):
            many, thread_ = [], []
            for i in range(k, 24, 2):
                x = -9.6 + i * .74; a = np.linspace(0, np.pi, 8); arc = lambda r, dy=0: np.c_[np.cos(a) * r, -np.sin(a) * r * .95 - drop + dy]; poly = np.r_[[(.365, body)], arc(.365), [(-.365, body)]][::-1]; many.append(placed(plate(poly, .035, .02), (x, y, z + (.012 if k else 0))))
                q = arc(.285); thread_ += [ribbon([(x + s[0], y + s[1], z + .052) for s in (q[j] * .8 + q[j + 1] * .2, q[j] * .2 + q[j + 1] * .8)], (0, 0, 1), .016) for j in range(0, 7)]
            add(m, merged(many), "felt", colors[k]); add(m, merged(thread_), "felt", sew[k])
    flaps(COUNTER - .53, 2.12, .36, .0, ("E8D3A2", "B8443C"), ("C08E5E", "E8D3A2")); flaps(6.26, 1.34, .25, .0, ("E8D9B4", "2F8576"), ("C08E5E", "E8D9B4"))
    c, s = np.cos(-.9), np.sin(-.9); at = lambda x, t: (x, 6.95 + t * c, .75 + t * s)
    for k in (0, 1): add(m, merged([quads([(at(x - .37, -.76), at(x, -.76), at(x, .75), at(x - .37, .75), (-.25, -s, c)), (at(x, -.76), at(x + .37, -.76), at(x + .37, .75), at(x, .75), (.25, -s, c))], 180) for i in range(k, 24, 2) for x in (-9.6 + i * .74,)]), "felt", ("E8D9B4", "2F8576")[k], tone(.93))
    # The clock that stopped. Tic never mentions it.
    C = np.array([-4.62, 5.5, -.9]); go = lambda me: placed(me, C, (90, 0, 0)); add(m, go(rev([(.66, -.02), (.68, .05), (.62, .16), (.53, .15), (.51, .10), (0, .10)], 30, 45)), "wood", "9C6238"); add(m, go(rev([(.515, .105), (.50, .112), (0, .112)], 26, 60)), "paper", "F0DFB8")
    a = np.arange(24) * TAU / 24; add(m, sweep(np.c_[C[0] + np.sin(a) * .53, C[1] + np.cos(a) * .53, 0 * a + C[2] + .16], np.c_[np.sin(a), np.cos(a), 0 * a], wire(.028, 5), True), "brass", BRASS)
    for i in range(12): q = i * TAU / 12; add(m, dome(C + (np.sin(q) * .41, np.cos(q) * .41, .112), (.036 if i % 3 == 0 else .02,) * 2 + (.012,), (0, 0, 1), 7, 1), "wood", INK)
    for l, w, q in ((.33, .022, .18), (.23, .032, -1.05)): d = np.array([np.sin(q), np.cos(q), 0]); add(m, tube([C + (0, 0, .135) - d * .06, C + (0, 0, .135) + d * l], [w, w * .7], 5), "wood", INK)
    add(m, dome(C + (0, 0, .13), (.05, .05, .04), (0, 0, 1), 9, 2), "brass", BRASS)
