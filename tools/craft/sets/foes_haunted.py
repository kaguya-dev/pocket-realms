"""Haunted Hollow's four common toys, one joke each. Bedsheet: stolen off the washing line, the pegs still on it. Jack Lantern: a pumpkin jester
in a toy box. Sweetwitch: rides a toothbrush, with all the sweets she eats. Mummy Bear: wrapped in a whole roll of toilet paper."""
from foes_haunted_kit import *
from shapes import _len

# --- Bedsheet -----------------------------------------------------------------------------------------------------------------
def sheet_f(p):
    a = np.arctan2(p[:, 0], p[:, 2]); k = step(1.25, .30, p[:, 1]); body = turned([(0, .22), (.86, .22), (.80, .42), (.68, .72), (.58, 1.05), (.555, 1.30), (.50, 1.52), (.36, 1.71), (.16, 1.795), (0, 1.80)], round=.02)
    q = p.copy(); q[:, 1] = q[:, 1] - k ** 2 * .075 * np.cos(a * 7); return (body(q) - k * .085 * np.sin(a * 7)) * .86
GHOST = join(sheet_f, twin(join(pill((.40, 1.10, .16), (.70, 1.20, .36), .17, .15), ball((.76, 1.23, .40), .15), k=.05)), k=.10)
@piece("toy_ghost", 2400)
def ghost(m):
    f = carve(GHOST, lambda p: sheet_f(p + [0, .10, 0]) + .075, k=.02); f = both(f, lambda p: .10 - p[:, 1]); sk = Skin(GHOST, (0, 1.0, 0)); g = np.random.default_rng(4); spots = []
    for y in (.52, .84, 1.16, 1.50):
        n = {.52: 9, .84: 8, 1.16: 7, 1.50: 5}[y]
        for k in range(n):
            a = TAU * (k + (.5 if y in (.84, 1.50) else 0)) / n + g.uniform(-.1, .1)
            if y > 1.1 and abs((a + np.pi) % TAU - np.pi) < .75: continue            # the face stays clean
            q, nn = onto(sheet_f, [(np.sin(a) * 1.3, y, np.cos(a) * 1.3)], (-np.sin(a), 0, -np.cos(a))); spots.append((q[0], np.array([np.cos(a), 0, -np.sin(a)]), (len(spots)) % 3))
    star5 = polygon_of(outline("star", .078, 5, .48))
    def paint(p, n, ao):
        c = shade(p, n, ao, "D3CAEE", "8F7FC8"); a = np.arctan2(p[:, 0], p[:, 2]); drop = p[:, 1] - step(1.25, .30, p[:, 1]) ** 2 * .075 * np.cos(a * 7)
        for at, x, kind in spots:
            q = p - at; near = _len(q) < .16
            if not near.any(): continue
            u, w = q[near] @ x, q[near][:, 1]
            if kind == 1: d = star5(np.c_[u, w]); col = "F0C24A"
            elif kind == 0: d = np.maximum(np.hypot(u, w) - .078, .070 - np.hypot(u - .038, w - .022)); col = "7D62C8"
            else: d = np.hypot(u, w) - .030; col = "E58FB4"
            c[near] = mix(c[near], rgb(col) * (.70 + .30 * ao[near])[:, None], step(.008, -.004, d))
        c = mix(c, rgb("7F62CC") * (.6 + .4 * ao)[:, None], step(.345, .335, drop) * step(.19, .20, drop)); t = (a * 26 / TAU) % 1; return mix(c, rgb("FFF0D0"), step(.012, .004, np.abs(drop - .375)) * (t < .6))
    sk.put(m, cut(f, 1900, .055, (-1.1, 0, -1.1), (1.1, 2, 1.1)), "felt", "", sk.bake(paint))
    for s in (-1, 1):                                                 # two clothes pegs, like ears; between them a bit of the line
        T = (-8, 0, -s * 24); go = lambda q: placed(q, (s * .30, 1.66, -.02), T)
        for z in (-1, 1): put(m, go(placed(slab([(.052, -.10), (.055, .10), (.040, .30), (-.040, .30), (-.055, .10), (-.052, -.10)], .030, .010), (0, 0, z * .045), (-z * 7, 0, 0))), "wood", "C98F55", wear=.25)
        put(m, go(placed(hoop(.062, .017, 8, 4), (0, .08, 0), (0, 0, 90))), "brass", "B9BCD0")
    put(m, tube([(-.62, 1.60, -.10), (-.42, 1.86, -.04), (-.30, 1.80, -.02), (0, 1.90, -.10), (.30, 1.80, -.02), (.46, 1.92, -.05), (.72, 1.74, -.16)], [.022], 5, 14, crease=120), "knit", "D9577F")
def polygon_of(o): return lambda q: polygon(np.asarray(o, float), q)
def shade(p, n, ao, c, dark, deep=.80, much=1.7): B = rgb(c); D = rgb(dark); x = mix(mix(D, B, step(-.8, .30, n[:, 1] + .25)), B * .7 + .3, step(.35, .95, n[:, 1]) * .5); x = mix(x, D, .28 * step(.1, .8, noise(p, much))); return mix(x, D * deep, .85 * (1 - ao))
@piece("toy_ghost_face", 420)
def ghost_face(m):
    f = GHOST; eyes(m, f, .195, 1.385, .070, 1.55, lift=.014); mark(m, f, oval(0, 1.185, .058, .078), .014, NIGHT, "clay", 44, .02)
    for s in (-1, 1): mark(m, f, oval(s * .335, 1.245, .062, .038), .010, "E58FB4", "clay", 34, .02); mark(m, f, lambda p, s=s: seg(p * [1, 1, 0], (s * .13, 1.565 + .02 * (s > 0), 0), (s * .25, 1.59 + .05 * (s > 0), 0)) - .015, .014, "6B4FB0", "clay", 26, .016)

# --- Jack Lantern -------------------------------------------------------------------------------------------------------------------
BOXC, PUMP = "6E45BE", "EC7A22"
def crescent2(r, dx=.42, thin=.80): return lambda q: np.maximum(np.hypot(q[:, 0], q[:, 1]) - r, r * thin - np.hypot(q[:, 0] - r * dx, q[:, 1] - r * dx * .5))
@piece("toy_jack_box", 700)
def jack_box(m):
    put(m, K.brick((.94, .70, .94), (0, .46, 0), .05), "wood", BOXC, low=(.75, .15), wear=.30)
    for y, h, w in ((.10, .15, 1.04), (.81, .12, 1.04)): put(m, K.brick((w, h, w), (0, y, 0), .035), "wood", "D99A32", wear=.25)
    put(m, K.brick((.80, .03, .80), (0, .872, 0), 0), "wood", NIGHT)
    for x in (-1, 1):
        for z in (-1, 1): put(m, knob((x * .44, .03, z * .44), (.10, .075, .10), 7, 4), "wood", "C24F78")
    o, i = K_moon(.20); n = len(o)
    for k in range(4):
        v = np.r_[np.c_[o, np.full(n, .474)], np.c_[i, np.full(n, .474)]]; q = np.arange(n - 1); t = np.r_[np.c_[q, q + 1, q + n + 1], np.c_[q, q + n + 1, q + n]]; me = (v + (0, .46, 0), np.tile((0, 0, 1.0), (2 * n, 1)), t); put(m, placed(me, turn=(0, 90 * k, 0)), "wood", "F0D9A8")
        put(m, placed(merged([K.fan(np.c_[outline("star", r, 5, .5) + [x, y], np.full(10, .474)], (x, y, .482), (0, 0, 1)) for x, y, r in ((.27, .60, .055), (-.30, .32, .045))]), turn=(0, 90 * k, 0)), "wood", GOLD)
def K_moon(R, n=8): a = np.linspace(.28, 1.72, n) * np.pi; o = np.c_[np.cos(a), np.sin(a)] * R; t = np.linspace(0, 1, n); return o, o * (1 - .46 * np.sin(t * np.pi))[:, None] + np.c_[.10 * R * np.sin(t * np.pi), 0 * t]
@piece("toy_jack_lid", 160)
def jack_lid(m):
    put(m, K.brick((1.00, .09, .98), (0, 0, .48), .03), "wood", "D99A32", wear=.25); put(m, K.brick((.72, .125, .70), (0, .012, .48), .03), "wood", BOXC, wear=.3); put(m, K.fan(np.c_[outline("star", .17, 5, .5)[:, 0], np.full(10, .080), .48 - outline("star", .17, 5, .5)[:, 1]], (0, .09, .48), (0, 1, 0)), "wood", GOLD)
@piece("toy_jack_spring", 420)
def jack_spring(m): put(m, coil(.235, .040, 4.0, .48, 40, 5), "tin", "AFC3D6", wear=.2)
def pumpkin_f(p):
    a = np.arctan2(p[:, 0], p[:, 2]); return (ball((0, 0, 0), (.70, .535, .67))(p) + .075 * (1 - np.abs(np.cos(a * 4.0))) ** 1.6 * step(.02, .30, np.hypot(p[:, 0], p[:, 2])) + .16 * np.exp(-(np.hypot(p[:, 0], p[:, 2]) / .20) ** 2) * (p[:, 1] > 0)) * .85
JACK_EYES = [[(-.40, .10), (-.13, .035), (-.155, .15), (-.33, .285)], [(.40, .115), (.355, .30), (.165, .16), (.13, .035)]]
def grin(grow=0.0):
    x = np.linspace(-1, 1, 15); top = -.075 - .115 * (1 - x ** 2); low = -.075 - .315 * (1 - x ** 2) ** .75; w = .43 + grow * .8
    if not grow: top = top - .055 * np.isin(np.arange(15), (4, 5, 9)); low = low + .060 * np.isin(np.arange(15), (7, 11))
    return np.r_[np.c_[x * w, low - grow], np.c_[x * w, top + grow][::-1]]
def face_f(grow):
    e = [polygon_of(q) for q in JACK_EYES]; g = polygon_of(grin(grow)); return lambda p: np.min([e[0](p[:, :2]) - grow, e[1](p[:, :2]) - grow, g(p[:, :2]), polygon_of([(-.05, -.045), (.05, -.045), (0, .04)])(p[:, :2]) - grow], 0)
@piece("toy_jack_head", 2600)
def jack_head(m):
    f = pumpkin_f; a_ = lambda v: np.arctan2(v[:, 0], v[:, 2]); me = cut(f, 900, .065, (-1, -1, -1), (1, 1, 1)); put(m, me, "felt", PUMP, extra=lambda v: .85 * (1 - np.abs(np.cos(a_(v) * 4))) ** 1.5 * step(.1, .4, np.hypot(v[:, 0], v[:, 2])), low=(-.1, -.5), high=.16)
    mark(m, f, face_f(.034), .010, "7E2E1C", "felt", 420, .030)
    for s in (-1, 1):                                                 # one brow up: he knows something
        q, n = onto(f, [(s * x, y + .05 * (s > 0), 1.2) for x, y in ((.12, .235), (.22, .315), (.35, .320))], (0, 0, -1)); put(m, tube(q + n * .02, [.022, .042, .020], 5, 5, crease=120), "felt", "6A2A20")
    # A leaf for a jester's cap, a bell on every tip.
    for a, L, d in ((-1.9, .62, -.26), (1.7, .66, -.20), (3.3, .50, -.05)):
        o = np.array([np.sin(a), 0, np.cos(a)]); c = curve([(0, .47, 0), o * L * .55 + (0, .66, 0), o * L + (0, .56, 0), o * L * 1.22 + (0, .56 + d, 0)], 7); put(m, tube(c, [.17, .16, .10, .035], 7, crease=120, flat=.62), "felt", "4F9440" if a < 0 else "66A648"); put(m, knob(c[-1] - (0, .03, 0), .068, 8, 5), "brass", GOLD)
    put(m, tube([(0, .42, 0), (.02, .62, 0), (.10, .78, .02), (.21, .82, .03)], [.12, .075, .070, .085], 7, 6, crease=120), "wood", "7C6A34")
    for k in range(2):                                                # the ruff
        n = 9; w = lambda a, k=k: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, .84, 1.08), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, .045, -.03)); R = (.50, .38)[k]; y = (-.50, -.42)[k]; me = K.skin([K.loop(.12, y - .05, n * 2), K.loop(R, y - .015, n * 2, w, turn=k * .2), K.loop(R * .98, y + .035, n * 2, w, turn=k * .2), K.loop(.12, y + .10, n * 2)], 60); put(m, me, "felt", ("C94A7E", "EFDDBE")[k])
@piece("toy_jack_face", 520)
def jack_face(m): mark(m, pumpkin_f, face_f(0), .022, "FFB52E", "glow", 460, .026, tint=lambda v: rgb("FFD056") * .55 * (1 - step(-.3, .2, v[:, 1]))[:, None] + rgb("FFA024") * (.45 + .55 * step(-.3, .2, v[:, 1]))[:, None])

# --- Sweetwitch -------------------------------------------------------------------------------------------------------------------------------
DRESS, HAT, SKIN, HAIR = "6A41AE", "4B3192", "93C456", "E8742E"
WHEAD = join(ball((0, 1.47, .02), (.445, .395, .41)), ball((0, 1.35, .06), (.36, .24, .34)), k=.08)
@piece("toy_witch", 6200)
def witch(m):
    # The toothbrush: bristles and a good helping of toothpaste behind her.
    f = join(box((0, .50, .20), (.085, .045, .86), .04), box((0, .50, -1.06), (.17, .05, .34), .045), k=.10); f = join(f, ball((0, .50, 1.02), (.13, .055, .16)), k=.08); soft(m, f, 420, "2F9C94", "clay", .05, wear=.18)
    for k in range(4):
        for x in (-.085, .085): z = -.82 - .155 * k; put(m, along([(.070, 0), (.080, 1), (0, 1.02)], (x, .53, z), (x * 1.25, .755 + .02 * (k % 2), z - .02), 6), "plush", ("E9E4F2", "7FC4E8")[k % 2], deep=.7)
    a = np.linspace(0, 1, 13); put(m, tube(np.c_[.075 * np.sin(a * 9), .80 + .045 * a + .03 * np.sin(a * 12), -.76 - .56 * a], [.07, .105, .10, .085, .03], 7, crease=120), "clay", "F2EFF8", deep=.7); put(m, tube(np.c_[.075 * np.sin(a * 9), .885 + .045 * a + .03 * np.sin(a * 12), -.78 - .50 * a], [.030, .046, .042, .02], 5, crease=120), "clay", "DE5B8E")
    # Dress, a pocket full of sweets, striped stockings.
    w = lambda a, y, r: np.where(r > .3, .05 * np.sin(a * 6) * step(.80, .50, y), 0); body = turned([(0, .47), (.56, .47), (.50, .66), (.37, .92), (.29, 1.12), (.20, 1.22), (0, 1.22)], round=.02)
    put(m, fluted([(.30, .49), (.55, .47), (.57, .52), (.46, .74), (.36, .95), (.30, 1.12), (.17, 1.24)], 24, w, 100), "felt", DRESS, low=(.75, .45)); put(m, fluted([(.555, .475), (.59, .50), (.565, .565), (.52, .575)], 24, w, 80), "felt", "E9A93A"); put(m, placed(lathe([(.28, 1.10), (.35, 1.12), (.30, 1.20), (.16, 1.25)], 14, 90)), "felt", "E9A93A")
    put(m, facing(pad(.30, .22, .07, .025), *[q for q in lay(body, (.05, .76, 1.2))]), "felt", "8C62D0"); q, n = lay(body, (.05, .87, 1.2)); [put(m, knob(q + (x, .02 + h, .045), r, 7, 4), "clay", c) for x, h, r, c in ((-.09, .02, .062, "D9547F"), (.02, .045, .070, "F0B540"), (.11, .015, .058, "3FA79C"))]
    for s in (-1, 1):
        P = [(s * .24, .60, .18), (s * .28, .40, .34), (s * .27, .20, .40), (s * .27, .07, .42)]
        c = curve(P, 9)
        for k in range(8): put(m, along([(.098, 0), (.098, 1)], c[k], c[k + 1], 8), "knit", ("E9DCC4", HAIR)[k % 2])
        sh = join(ball((s * .28, .06, .46), (.125, .10, .16)), pill((s * .29, .05, .55), (s * .31, .13, .74), .085, .035), k=.05); soft(m, sh, 150, "3A2670", "leather", .045); put(m, disc((s * .285, .13, .56), (0, .6, 1), .042, .02, 8), "brass", GOLD)
        arm = join(pill((s * .27, 1.10, .02), (s * .50, 1.04, .26), .10, .145), k=0); soft(m, arm, 130, DRESS, "felt", .05); put(m, hoop(.125, .032, 10, 4, (s * .50, 1.04, .26), (55, s * 40, 0)), "felt", "E9A93A"); h = join(ball((s * .575, 1.06, .355), (.115, .11, .115)), pill((s * .53, 1.10, .40), (s * .53, 1.18, .45), .042, .038), k=.03); soft(m, h, 130, SKIN, "felt", .04)
    # The face: small eyes, a crooked nose with a wart, one tooth.
    f = join(WHEAD, move(ball((0, 0, 0), (.085, .075, .15)), (0, 1.405, .47), (12, 0, 0)), pill((0, 1.40, .56), (.015, 1.345, .665), .055, .035), k=.05); soft(m, f, 760, SKIN, "felt", .05, low=(1.35, 1.1)); put(m, knob((.045, 1.42, .575), .024, 6, 4), "clay", "5E8A34")
    eyes(m, WHEAD, .185, 1.535, .046, 1.4, lift=.012)
    for s in (-1, 1):
        q, n = onto(WHEAD, [(s * x, y, 1.2) for x, y in ((.105, 1.625), (.19, 1.668), (.285, 1.655 + .02 * s))], (0, 0, -1)); put(m, tube(q + n * .01, [.014, .030, .012], 5, 5, crease=120), "felt", "A8481E"); mark(m, WHEAD, oval(s * .30, 1.40, .060, .040), .010, "D98A5C", "clay", 30, .022)
        hair = join(ball((s * .43, 1.42, -.04), (.16, .24, .17)), ball((s * .57, 1.14, .0), (.125, .17, .13)), ball((s * .60, .955, .03), (.07, .10, .075)), k=.045); soft(m, hair, 300, HAIR, "plush", .05); put(m, hoop(.095, .034, 9, 4, (s * .535, 1.265, -.01), (0, 0, s * 20)), "felt", "3FA79C")
        soft(m, join(ball((s * .20, 1.72, .27), (.20, .085, .14)), ball((s * .35, 1.62, .17), (.09, .14, .14)), k=.05), 130, HAIR, "plush", .045)
    q = [(-.13, 1.265), (-.05, 1.232), (.05, 1.235), (.14, 1.29)]; mark(m, WHEAD, lambda p: line(p * [1, 1, 0], np.c_[np.array(q), np.zeros(4)]) - .013, .012, NIGHT, "clay", 60, .016); put(m, placed(pad(.050, .062, .028, .010), (.045, 1.208, .425), (12, 0, -4)), "clay", "F7EFD8")
    # A hat that has seen weather, a liquorice band, a candy corn for a tip.
    br = lambda a, y, r: np.where(r > .5, .035 * np.sin(a * 2 + .7), 0); T = (-7, 0, 4); g = lambda q: placed(q, (0, 1.78, 0), T)
    b = fluted([(.40, -.02), (.80, -.075), (.845, -.045), (.80, -.005), (.42, .06)], 26, br, 70); v = b[0].copy(); r = np.hypot(v[:, 0], v[:, 2]); a = np.arctan2(v[:, 0], v[:, 2]); v[:, 1] += step(.4, .85, r) * (.075 * np.sin(a * 2 + .5) + .03 * np.sin(a * 3)); put(m, g((v, b[1], b[2])), "felt", HAT, wear=.22)
    q = v[(r > .78) & (v[:, 1] > -.2)]; e = np.linspace(0, TAU, 27)[:-1]; rim = np.c_[np.sin(e) * .825, -.042 + .075 * np.sin(e * 2 + .5) + .03 * np.sin(e * 3), np.cos(e) * .825]; put(m, g(tube(np.r_[rim, rim[:1]], [.026], 4, crease=120)), "felt", "8E62DC")
    P = np.array([(0, .0, 0), (0, .20, -.01), (-.02, .42, -.03), (-.09, .64, -.08), (-.24, .82, -.12), (-.42, .84, -.14), (-.54, .74, -.15)]); R = [.455, .40, .30, .225, .165, .105, .075]; put(m, g(tube(curve(P, 13), R, 14, crease=130)), "felt", HAT, wear=.22)
    put(m, g(tube([(0, .055, 0), (0, .115, 0), (0, .175, -.005)], [.468, .466, .435], 16, crease=60)), "felt", "D9547F"); put(m, g(placed(hoop(.085, .024, 4, 4, turn=(90, 0, 45)), (.0, .12, .46), (-6, 0, 0))), "brass", GOLD)
    c = P[-1]; d = P[-1] - P[-2]; d /= np.linalg.norm(d)
    for (r0, r1, t0, t1), col in zip(((.095, .115, -.02, .08), (.115, .080, .08, .19), (.080, .0, .19, .30)), ("EDB137", "E8742E", "F4EAD6")): put(m, g(along([(r0, 0), (r1, 1)] if r1 else [(r0, 0), (r0 * .55, .7), (0, 1)], c + d * t0, c + d * t1, 9, 120)), "clay", col)
    put(m, g(placed(pad(.17, .16, .02, .006), (.27, .30, .245), (-12, 46, 10))), "felt", "3FA79C")
@piece("toy_witch_candy", 700)
def witch_candy(m):
    put(m, tube([(0, -.10, 0), (0, .70, 0)], [.036], 6, crease=60), "wood", "EADFCB"); c = np.array([0, .87, 0]); n = 10; R = ((.0, .100, 0), (.13, .095, .42), (.24, .080, .80), (.32, .0, 1.05)); P, I, C = [], [], []
    for z in (1, -1):                                                 # twisted slices, each a clean strip from the middle to the rim
        for k in range(n):
            b = len(P); q = [(np.cos(TAU * (k + e) / n + w) * r, np.sin(TAU * (k + e) / n + w) * r, d * z) for r, d, w in R for e in (0, 1)]; P += q; C += [rgb(("D9447C", "F1E0D2")[k % 2])] * len(q)
            for j in range(3): t = [(b + 2 * j, b + 2 * j + 2, b + 2 * j + 3), (b + 2 * j, b + 2 * j + 3, b + 2 * j + 1)][0 if j else 0:]; I += [x if z > 0 else x[::-1] for x in t if not (j == 0 and x[1] - x[0] == 3)]
    P = np.array(P); N = P * (2.6, 2.6, 0) + np.c_[np.zeros((len(P), 2)), np.where(np.arange(len(P)) < len(P) // 2, 1, -1) * (1.05 - _len(P[:, :2]) * 2.6)]; N /= _len(N)[:, None]; m.add((P + c, N, np.array(I)), "clay", "FFFFFF", tint=lambda v: np.array(C))
    put(m, merged([along([(0, 0), (.075, .45), (.03, 1)], (0, .52, 0), (s * .19, .60 - .06 * s, .02), 6) for s in (-1, 1)] + [knob((0, .52, .02), .045, 6, 4)]), "felt", "3FA79C")

# --- Mummy Bear ----------------------------------------------------------------------------------------------------------------------------------------
FUR, BELLY = "9C6440", "CF9A66"
BODY = join(ball((0, -.27, .02), (.60, .52, .53)), ball((0, .04, 0), (.44, .32, .39)), k=.14)
@piece("toy_bear_body", 2000)
def bear_body(m):
    soft(m, BODY, 580, FUR, "plush", .065, low=(-.3, -.75), wear=.3); belly = lambda p: np.maximum(np.maximum(BODY(p) - .020, oval(0, -.36, .34, .33)(p)), .10 - p[:, 2]); soft(m, belly, 170, BELLY, "plush", .045)
    q, n = onto(BODY, [(0, y, 1.4) for y in (-.20, -.26, -.34, -.40, -.46, -.52)], (0, 0, -1)); put(m, merged([K.ribbon(q[k:k + 2] + n[k:k + 2] * .034, n[k:k + 2], .028) for k in (0, 2, 4)]), "plush", "6B3E2A")
    paper(m, BODY, .13, .17, (.3, 2.4, -1.5), tilt=(6, 13), seed=1); paper(m, BODY, -.06, .18, (.9, -.5, 3.0), tilt=(-7, -10), seed=2, lift=.03); paper(m, BODY, -.60, .19, (.2, 1.7, -1.9), tilt=(4, 8), seed=4)
    q, n = lay(BODY, (.23, -.07, 1.5)); put(m, facing(placed(slab(outline("heart", .105, steps=8), .026, .012)), q + n * .055, n, 8), "felt", "CC4668"); s = np.array([(-.22, -.62), (-.05, -.62)]); q, n = onto(BODY, [(.34, -.62, 1.4), (.36, -.80, 1.4)], (0, 0, -1)); L = np.array([q[0] + n[0] * .05, q[0] + (.03, -.14, .10), q[0] + (.10, -.30, .06), q[0] + (.09, -.36, .15)]); put(m, K.both_sides(K.ribbon(curve(L, 7), np.array([.25, .1, 1.0]), .17)), "paper", "E6DABF")
BHEAD = join(ball((0, .40, 0), (.58, .51, .50)), ball((0, .27, .10), (.46, .33, .42)), k=.08)
SNOUT = join(BHEAD, ball((0, .25, .44), (.235, .175, .20)), k=.05)
@piece("toy_bear_head", 2800)
def bear_head(m):
    ear = twin(move(ball((0, 0, 0), (.20, .20, .105)), (.43, .82, -.02), (0, 0, -20))); f = join(BHEAD, ear, k=.05); soft(m, f, 600, FUR, "plush", .068, low=(.25, 0), wear=.3)
    put(m, placed(knob((0, 0, 0), (.125, .125, .05), 10, 5), (-.44, .82, .07), (0, -8, 20)), "plush", "C97A6A"); soft(m, both(SNOUT, ball((0, .25, .47), (.265, .20, .22)), k=.02), 220, BELLY, "plush", .05); nose = join(ball((0, .325, .625), (.095, .062, .05)), ball((0, .285, .625), (.05, .045, .04)), k=.03); soft(m, nose, 90, NIGHT, "leather", .035)
    mark(m, SNOUT, lambda p: np.minimum(line(p * [1, 1, 0], [(0, .29, 0), (0, .20, 0)]), np.minimum(line(p * [1, 1, 0], [(0, .20, 0), (-.06, .165, 0), (-.13, .185, 0)]), line(p * [1, 1, 0], [(0, .20, 0), (.06, .165, 0), (.13, .205, 0)]))) - .012, .012, NIGHT, "clay", 90, .018, box=((-.3, .05, .3), (.3, .4, 1)))
    q, n = lay(BHEAD, (.235, .505, 1.5)); g = lambda e: facing(e, q + n * .012, n); put(m, g(placed(lathe([(.105, 0), (.112, .03), (.090, .045), (.082, .030), (0, .030)], 14, 50), turn=(90, 0, 0))), "clay", "E3B23C"); put(m, g(merged([placed(disc((x, y, .034), (0, 0, 1), .017, .006, 6)) for x in (-.032, .032) for y in (-.032, .032)])), "clay", NIGHT)      # the good eye
    put(m, facing(pad(.23, .055, .045, .015), *lay(BHEAD, (.24, .665, 1.5)), 14), "felt", "3E2216")
    paper(m, BHEAD, .50, .22, (-.05, 1.2, -2.2), tilt=(2, -20), at=(0, 0, 0), seed=3, lift=.030); paper(m, BHEAD, .715, .16, (.9, -.9, 2.6), tilt=(-12, 12), seed=0)
    q, n = onto(SNOUT, [(-.23, .485, 1.3)], (0, 0, -1)); z = q[0] + n[0] * .060; put(m, facing(merged([pad(.040, .15, .014, .005, turn=(0, 0, t)) for t in (45, -45)]), z, n[0]), "clay", "7B4A5C")         # a cross drawn where the other eye should be
    # What is left of the roll sits on one ear like a hat.
    T = (-10, 0, -24); g = lambda e: placed(e, (.44, .84, -.02), T); put(m, g(lathe([(.10, -.02), (.245, -.02), (.262, .03), (.262, .30), (.245, .345), (.10, .345)], 14, 50)), "paper", "E6DABF", deep=.62, high=.12); put(m, g(lathe([(.115, .32), (.118, .355), (.085, .355), (.085, .10), (0, .10)], 12, 50)), "paper", "A8794C"); c = np.linspace(0, 2.0 * TAU, 20); put(m, g(tube(np.c_[np.sin(c) * np.linspace(.135, .235, 20), np.full(20, .348), np.cos(c) * np.linspace(.135, .235, 20)], [.008], 3, crease=120)), "paper", "B49E78")
    L = curve([(.62, .98, .10), (.72, .82, .16), (.66, .58, .12), (.74, .36, .16), (.67, .16, .10)], 10); put(m, K.both_sides(K.ribbon(L, np.array([.75, .1, .65]), .19)), "paper", "E6DABF")
@piece("toy_bear_arm", 420)
def bear_arm(m):
    f = ball((0, .11, 0), (.215, .27, .215)); soft(m, f, 170, FUR, "plush", .07, wear=.3); paper(m, f, .17, .13, (.4, 2.5, -1.7), n=11, tilt=(9, 8))
@piece("toy_bear_paw", 680)
def bear_paw(m):
    f = join(ball((0, .13, 0), (.235, .28, .235)), ball((0, .39, 0), (.275, .24, .265)), k=.06); soft(m, f, 230, FUR, "plush", .07, wear=.3); paper(m, f, .06, .13, (.4, 2.5, -1.7), n=11, tilt=(8, -8)); paper(m, f, .19, .10, (1.4, -.6, 3.0), n=11, tilt=(-8, 6), seed=2)
    put(m, merged([knob((np.sin(a) * .19, .555, np.cos(a) * .19), (.052, .050, .052), 6, 4) for a in np.arange(6) * TAU / 6]), "leather", "4A2C24")
@piece("toy_bear_leg", 620)
def bear_leg(m):
    f = join(ball((0, .14, 0), (.245, .29, .245)), both(ball((0, .40, -.10), (.245, .17, .33)), lambda p: p[:, 1] - .505, k=.03), k=.05); soft(m, f, 230, FUR, "plush", .07, wear=.3); paper(m, f, .22, .13, (.4, 2.5, -1.7), n=11, tilt=(8, 6))
    put(m, merged([disc((x, .512, z), (0, 1, 0), r, .012, 7) for x, z, r in ((0, -.02, .10), (-.12, -.27, .05), (0, -.33, .05), (.12, -.27, .05))]), "leather", "C97A6A")
@piece("toy_lash", 200)
def lash(m):                                                           # one metre of paper, thrown out along z and stretched
    z = np.linspace(0, 1, 15); v = np.r_[np.c_[np.full(15, .31), np.sin(z * 26) * .07, z], np.c_[np.full(15, -.31), np.sin(z * 26) * .07, z]]; k = np.arange(14); me = soften(v, np.r_[np.c_[k + 15, k + 1, k], np.c_[k + 15, k + 16, k + 1]], 150); put(m, K.both_sides(me), "paper", "EADFC6", deep=.7); put(m, K.both_sides(merged([K.ribbon([(x, np.sin(q * 26) * .07 + .008, q), (x + .10, np.sin(q * 26) * .07 + .008, q)], (0, 1, 0), .012) for q in (.27, .52, .77) for x in (-.29, -.13, .03, .19)])), "paper", "A8926C")
from foes_haunted_show import *
