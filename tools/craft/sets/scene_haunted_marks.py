"""The six landmarks of Haunted Hollow and the homes of its islets, in metres; the front is +z. Moving parts are pieces of their own."""
from scene_haunted_kit import *
from shapes import _len

def lit(m, c, turn, w, h, frame=BONE, shutters=ROOF, round_=False, dark=False):
    """A window with somebody up: frame, light, bars, shutters hanging a little askew."""
    g = lambda q: placed(q, c, turn); p = lambda w, h, z: placed(plate(np.r_[[(-w / 2, -h / 2), (w / 2, -h / 2)], np.c_[np.cos(np.linspace(0, np.pi, 5)) * w / 2, h / 2 - w * .28 + np.sin(np.linspace(0, np.pi, 5)) * w * .28]], .05), (0, 0, z))
    add(m, g(p(w + .20, h + .20, 0)), "wood", frame); add(m, g(p(w, h, .03)), "glow", "FFB73A"); add(m, g(merged([ribbon([(0, -h / 2, .092), (0, h / 2, .092)], (0, 0, 1), .05), ribbon([(-w / 2, -.02, .092), (w / 2, -.02, .092)], (0, 0, 1), .05)])), "wood", PLUM)
    if shutters:
        for s in (-1, 1): add(m, g(brick((.21, h + .06, .07), (s * (w / 2 + .20), -.02, .03), 0, (0, 0, s * 5))), "wood", shutters)
def sway(p, turn, by): e = euler(turn); return lambda q: e @ np.array(q, float) + np.array(by, float)

def house(m, full=True):
    """A toy house that leans like a tired witch: boards, a felt hat for a roof, and a tower that is a fat candle."""
    wall, line = "B598E4", "7C60B8"; low, high = (0, 0, 2.9), (0, 5.2, -4.0)
    add(m, brick((4.3, .3, 3.5), (0, .15, 0), .08), "wood", PLUM, grade(-.2, .4, .7))
    plank_wall(m, (3.3, 2.3, 2.6), (-.06, 1.45, 0), low, wall, line, 5); add(m, brick((3.75, .22, 3.05), (-.12, 2.68, 0), .06, low), "wood", BONE)
    plank_wall(m, (2.4, 1.75, 2.1), (-.29, 3.60, 0), high, "D0B8F0", "967AD0", 4); add(m, brick((2.75, .18, 2.45), (-.23, 4.50, 0), .05, high), "wood", BONE)
    tip = hat(m, (-.22, 4.58, 0), 1.62, 2.85, (-1.05, 0, .1), ROOF, 12, band="E8862F", stitched=False, square=True, turn=0, brim=.5, low=.60)
    for q, r, c in (((-.62, 6.02, .84), 12, "D9577F"), ((.16, 5.54, 1.10), -10, "F0B840")):          # patches on the roof
        z = np.array([0, .42, .90]); o = np.array([(-.22, -.20), (.20, -.22), (.23, .19), (-.19, .22)]); e = np.concatenate([[a * .8 + b * .2, a * .2 + b * .8] for a, b in zip(o * 1.12, np.roll(o * 1.12, -1, 0))]).reshape(4, 2, 2)
        add(m, facing(fan(np.c_[o, np.zeros(4)], (0, 0, .015), (0, 0, 1)), q, z, r), "felt", c); add(m, facing(merged([ribbon(np.c_[k, [.02, .02]], (0, 0, 1), .035) for k in e]), q, z, r), "wood", THREAD)
    add(m, brick((.42, 1.5, .42), (.72, 5.35, -.45), .04, (0, 0, -8)), "wood", "7C4F7C", grade(4.6, 6.0, .7)); add(m, brick((.58, .18, .58), (.82, 6.10, -.45), .04, (0, 0, -8)), "wood", BONE)
    # The tower: wax, with drips over its edge, and its own small hat.
    T = (0, 0, -3.5); g = lambda q: placed(q, (1.55, .3, .5), T); add(m, g(rev([(.92, 0), (.82, .3), (.78, 2.9), (.86, 3.16), (.80, 3.30), (.3, 3.30)], 14, 70)), "clay", "EBDCC9", lambda v: .66 + .34 * step(.2, 3.2, v[:, 1]))
    for a, l in ((-.35, .95), (.25, .50), (.85, 1.35), (1.6, .7), (2.6, 1.0), (4.2, .8), (5.3, .6)): d = np.array([np.sin(a), 0, np.cos(a)]); add(m, g(tube([d * .80 + (0, 3.20, 0), d * .83 + (0, 3.0, 0), d * .82 + (0, 3.2 - l, 0)], [.13, .11, .14], 5, crease=100)), "clay", "F7EBDA")
    top = euler(T) @ np.array([0, 3.42, 0]) + np.array([1.55, .3, .5]); hat(m, top, 1.02, 2.0, (.62, 0, .1), "4B9AA6", 11, band="E8862F", brim=.8, low=.62); lit(m, (1.70, 2.35, 1.31), (0, 5, -3.5), .46, .78, shutters=None)
    g = lambda q: placed(q, (-.36, .3, 1.30), low); D = lambda w, h, z, d=.05: placed(plate(arch_(w, h), d), (0, 0, z)); add(m, g(D(1.12, 1.72, 0, .09)), "wood", BONE); add(m, g(D(.84, 1.50, .08)), "wood", "6A3FA0"); add(m, g(merged([ribbon([(x, .05, .134), (x, 1.2, .134)], (0, 0, 1), .035) for x in (-.14, .14)])), "wood", "4A2B78"); add(m, g(placed(rev([(0, -.07), (.07, 0), (0, .07)], 6, 100), (.27, .68, .17))), "brass", GOLD)
    add(m, g(placed(fan(np.array([(-.12, .0, 0), (0, .09, 0), (.12, 0, 0), (0, -.09, 0)]), (0, 0, .01), (0, 0, 1)), (0, 1.12, .142))), "glow", "FFB73A")
    add(m, brick((1.3, .22, .62), (-.36, .24, 1.75), .05), "wood", SLATE); add(m, brick((1.65, .14, .95), (-.36, .07, 1.90), .04), "wood", "857BB0")
    rows = [(-.74, 0), (.74, 0)]; add(m, placed(brick((1.55, .11, .82), (0, 0, 0), .04), (-.44, 2.10, 1.66), (18, 0, 3)), "felt", "E8862F"); [add(m, stick((x - .40, .3, 1.98), (x - .46, 2.05, 1.93), .045, 5), "wood", BONE) for x in (-.68, .68)]
    lit(m, (-1.36, 1.72, 1.32), low, .50, .78); lit(m, (.52, 1.80, 1.32), low, .46, .78); z = euler(high); lit(m, z @ np.array([-.52, .06, 1.06]) + (-.29, 3.60, 0), high, .48, .84); lit(m, z @ np.array([.52, .06, 1.06]) + (-.29, 3.60, 0), high, .48, .84)
def arch_(w, h, n=6): a = np.linspace(0, np.pi, n); return np.r_[[(-w / 2, 0), (w / 2, 0)], np.c_[np.cos(a) * w / 2, h - w / 2 + np.sin(a) * w / 2]]
@piece("scene_haunted_dollhouse", 3500)
def dollhouse(m):
    house(m); gourd(m, .40, (-1.72, .60, 1.62), 8, rows=5); carved(m, .40, (-1.72, .60, 1.62), 8, yaw=8, n=9); gourd(m, .29, (.95, .52, 1.85), 7, "FF9A3E", 4); candle(m, (.45, .3, 1.55), .30, .10); candle(m, (.24, .3, 1.68), .18, .09)
@piece("scene_haunted_jack", 3500)
def jack(m):
    c = (0, 1.88, 0); gourd(m, 2.5, c, 12, rows=10, per=4, stem=False, stitched=True); carved(m, 2.5, c, 12, n=21, eyes=9)
    for s in (-1, 1):                                                 # brows of cord: one up, he is up to something
        q = gourd_at(np.linspace(.20, .62, 5) * s, np.array([.52, .60, .64, .62, .55]) + .06 * (s > 0), 2.5 * 1.045, 12); add(m, placed(tube(q, [.05, .10, .06], 5, crease=100), c), "wood", "7A3A22")
    add(m, tube([(-.35, 3.70, -.45), (-.42, 4.15, -.5), (-.75, 4.45, -.45), (-1.15, 4.42, -.35)], [.36, .22, .19, .24], 8, 7, crease=90), "wood", VINE, grade(3.6, 4.3, .66))
    T = (4, 0, -16); g = lambda q: placed(q, (.80, 3.62, .25), T); add(m, g(rev([(.5, -.04), (1.05, .06), (1.08, .14), (.62, .12)], 16, 60, wave=lambda a: (1, .10 * np.cos(a * 2)))), "felt", "443672"); add(m, g(rev([(.60, .10), (.57, .5), (.66, 1.30), (.60, 1.36), (0, 1.32)], 16, 60)), "felt", "4F4084", grade(3.6, 5, .72)); add(m, g(rev([(.625, .12), (.60, .42)], 16)), "wood", "B45FD8")
    add(m, g(placed(brick((.30, .26, .06), (0, .28, .62), 0), turn=(0, -18, 0))), "brass", GOLD); add(m, g(placed(fan(np.array([(-.19, -.17, 0), (.17, -.19, 0), (.20, .16, 0), (-.16, .19, 0)]), (0, 0, .01), (0, 0, 1)), (.30, .88, .60), (-4, 27, 8))), "felt", "D9577F")
    for x, z, r, y in ((-2.15, 1.65, .52, 25), (2.25, 1.45, .43, -20), (1.55, 2.2, .28, 10)): gourd(m, r, (x, r * .72, z), 8 if r > .4 else 6, "FF9A3E" if r < .5 else "E0702A", 5 if r > .4 else 4, yaw=y)
    carved(m, .52, (-2.15, .52 * .72, 1.65), 8, yaw=25, n=9)
    v = curve([(-2.4, .1, .4), (-2.75, .30, 1.7), (-1.3, .12, 2.75), (.2, .25, 2.5), (1.1, .1, 2.75)], 14); add(m, tube(v, [.12, .10, .05], 5, crease=100), "wood", VINE, lambda q: .75 + .25 * step(0, .3, q[:, 1]))
    L = []
    for p, a, s in ((v[5], 20, .42), (v[9], -40, .36), (v[2], 80, .40)): L.append(placed(both_sides(soften(np.array([(0, 0, 0), (-.8, .10, .5), (-.45, .05, 1.1), (0, .12, 1.35), (.45, .05, 1.1), (.8, .10, .5), (0, .16, .7)]) * s, np.array([(0, 6, 1), (1, 6, 2), (2, 6, 3), (3, 6, 4), (4, 6, 5), (5, 6, 0)]), 100)), p + (0, .1, 0), (-12, a, 0)))
    add(m, merged(L), "felt", "58A058")
@piece("scene_haunted_graveyard", 3500)
def graveyard(m):                                                     # everybody here is only asleep: cushions for stones, blankets for mounds
    o = np.array([.2, 0, -1.5]); g = lambda q: (q[0] + o, q[1], q[2]); add(m, g(brick((2.35, .25, 1.95), (0, .12, 0), .05)), "wood", PLUM); add(m, g(brick((1.8, 1.72, 1.5), (0, 1.08, 0), .07)), "clay", "8F85BC", grade(0, 2, .66)); out = []
    for y in (.65, 1.10, 1.55):
        out += [ribbon([(-.88, y, .756), (.88, y, .756)], (0, 0, 1), .03)] + [ribbon([(s * .906, y, .7 * s), (s * .906, y, -.7 * s)], (s, 0, 0), .03) for s in (1, -1)]
    add(m, g(merged(out)), "clay", "6A6098")
    for x in (-.80, .80): add(m, g(placed(rev([(.22, .2), (.15, .36), (.15, 1.68), (.24, 1.84), (0, 1.86)], 8, 50), (x, 0, .86))), "clay", BONE, grade(0, 1.8, .74))
    add(m, g(brick((2.35, .2, 2.15), (0, 2.0, .1), .05)), "clay", BONE); hat(m, o + (0, 2.10, .1), 1.32, 1.65, (.55, 0, .05), ROOF, 11, band="E8862F", low=.6); add(m, g(placed(plate(arch_(1.0, 1.52), .06), (0, .24, .77))), "wood", "4A3A6E"); add(m, g(placed(plate(arch_(.78, 1.34), .05), (0, .24, .80))), "glow", "5FD99C")
    add(m, g(merged([stick((x, .25, .88), (x, 1.5 - abs(x) * .7, .88), .028, 4) for x in (-.2, 0, .2)] + [stick((-.36, .85, .88), (.36, .85, .88), .028, 4)])), "wood", IRON)
    f = o + (0, 1.0, .862); add(m, merged([facing(rev([(0, .0), (.045, .01), (0, .02)], 7, 100)[0:3], f + (s * .10, .06, 0), (0, 0, 1)) for s in (-1, 1)]), "wood", NIGHT)      # who is in there?
    C = (("7A55A8", "F0B840", "D9577F"), ("2F8F88", "E9DCCB", "F0893A"), ("C24F78", "F3C9A8", "8E70CC"), ("D0803A", "4B9AA6", "F3E6D8"))
    for k, (x, z, tilt) in enumerate(((-1.85, -.2, 7), (-1.2, 1.35, -4), (.9, 1.5, 5), (2.05, .3, -7))):
        slate(m, 1.30, 1.05, .30, (x, 0, z), (-7, 0, tilt), ("A79DD0", "B8AFDC", "A79DD0", "9C92C8")[k], n=9, piping="D6CDF0"); W, L, n, l = .62, .52, 6, 4
        U, V = np.meshgrid(np.linspace(-1, 1, n + 1), np.linspace(-1, 1, l + 1), indexing="ij"); H = .05 + .30 * np.sqrt(np.clip(1 - np.abs(U) ** 2.6, 0, 1)) * np.sqrt(np.clip(1 - np.abs(V) ** 4, 0, 1)); P = np.stack([x + U * W, H, z + .66 + V * L], -1).reshape(-1, 3); i = np.array([t for a in range(n) for b in range(l) for q in [a * (l + 1) + b] for t in ((q, q + 1, q + l + 2), (q, q + l + 2, q + l + 1))])
        me = soften(P, i, 110); mid = P[i].mean(1); cell = (np.floor((mid[:, 0] - x + W) / (2 * W) * 3).clip(0, 2) + np.floor((mid[:, 2] - z - .66 + L) / (2 * L) * 2).clip(0, 1) + k).astype(int) % 3; me2, col = dyed(me, lambda q: np.array([rgb(C[k][c]) for c in cell])); add(m, me2, "knit", col, lambda v: .62 + .38 * step(.02, .30, v[:, 1]))
        h = lambda u, v: .05 + .30 * np.sqrt(max(1 - abs(u) ** 2.6, 0)) * np.sqrt(max(1 - abs(v) ** 4, 0)) + .012; st = [ribbon([(x + u * W, h(u, a), z + .66 + a * L), (x + u * W, h(u, b), z + .66 + b * L)], (0, 1, 0), .035) for u in (-1 / 3, 1 / 3) for a, b in ((-.8, -.55), (-.3, -.05), (.2, .45), (.6, .8))]; add(m, merged(st), "wood", THREAD)
        add(m, placed(tube([(-.60, .16, 0), (-.3, .36, .03), (0, .41, .03), (.3, .36, .03), (.60, .16, 0)], [.085], 5, 7, crease=100), (x, 0, z + .20)), "knit", "FFF3E2")        # the sheet turned down
    for x, z, h in ((-2.35, 1.3, .35), (2.25, 1.55, .42), (-.15, .75, .30), (-.02, .92, .18)): candle(m, (x, 0, z), h, .11)
    add(m, tube([(-2.5, 0, -1.6), (-2.42, .7, -1.6), (-2.6, 1.4, -1.55), (-2.3, 2.1, -1.5)], [.20, .13, .10, .05], 6, crease=100), "wood", BARK, grade(0, 2, .7)); add(m, tube([(-2.55, 1.3, -1.55), (-2.95, 1.7, -1.4), (-2.9, 2.0, -1.3)], [.08, .03], 4, crease=100), "wood", BARK); add(m, tube([(-2.45, 1.7, -1.55), (-2.0, 1.9, -1.4), (-1.75, 1.75, -1.35)], [.07, .03], 4, crease=100), "wood", BARK)
POT = [(0, .42), (.80, .48), (1.36, .92), (1.58, 1.50), (1.46, 2.0), (1.30, 2.18)]
@piece("scene_haunted_cauldron", 3500)
def cauldron(m):                                                       # an old soup pot on a fire of giant matches
    P = [tuple(p) for p in curve(POT, 10)]; add(m, rev(P + [(1.52, 2.30), (1.64, 2.40), (1.60, 2.52), (1.40, 2.52), (1.32, 2.30)], 22, 70), "wood", "50457A", lambda v: np.where(v[:, 1] > 2.22, 1.0, .58 + .42 * step(.3, 1.9, v[:, 1]))); add(m, rev([(1.53, 2.29), (1.665, 2.40), (1.62, 2.535), (1.40, 2.535)], 22, 80), "wood", "9A7BDC")
    wob = lambda a: (1, .025 * np.sin(a * 5)); add(m, rev([(1.36, 2.36), (.95, 2.41), (.45, 2.40), (0, 2.43)], 18, 100, wob), "glow", "3FC47E", lambda v: .72 + .28 * step(1.4, .3, np.hypot(v[:, 0], v[:, 2])))
    for a in (-.9, -.1, .75, 2.3, 4.0): d = np.array([np.sin(a), 0, np.cos(a)]); l = .55 + .35 * ((a * 7) % 1); add(m, tube([d * 1.45 + (0, 2.52, 0), d * 1.68 + (0, 2.42, 0), d * 1.60 + (0, 2.1, 0), d * 1.62 + (0, 2.15 - l, 0)], [.10, .15, .11, .15], 6, crease=100), "glow", "3FC47E")
    for s in (-1, 1): add(m, placed(tube(np.c_[np.cos(np.linspace(0, TAU, 10)) * .30, np.sin(np.linspace(0, TAU, 10)) * .34, 0 * np.linspace(0, 1, 10)], [.075], 5, crease=100), (s * 1.72, 1.72, 0), (0, 0, s * 12)), "brass", GOLD)
    for k in range(3): a = TAU * k / 3 + .5; d = np.array([np.sin(a), 0, np.cos(a)]); add(m, tube([d * .95 + (0, .85, 0), d * 1.32 + (0, .38, 0), d * 1.18 + (0, 0, 0)], [.22, .17, .20], 6, crease=100), "wood", "4A3F72")
    q, z = pull(turned([(0, .4), *P, (0, 2.2)]), [(-.25, 1.42, 1.5)], .0); add(m, facing(fan(np.array([(-.30, -.24, 0), (.27, -.27, 0), (.30, .23, 0), (-.26, .27, 0)]), (0, 0, .05), (0, 0, 1)), q[0] + z[0] * .035, z[0]), "wood", "8A6CD0"); add(m, merged([facing(placed(rev([(.035, 0), (0, .03)], 5, 80), turn=(90, 0, 0)), q[0] + z[0] * .05 + np.array([x, y, 0]), z[0]) for x in (-.20, .20) for y in (-.17, .17)]), "brass", GOLD)
    for k in range(6):                                                 # matches
        a = k * TAU / 6 + .2; d = np.array([np.sin(a), 0, np.cos(a)]); y = .10 + .12 * (k % 2); p, e = d * .25 + (0, y + .10, 0), d * 1.72 + (0, y, 0); add(m, placed(brick((.17, .17, 1.45), cut=0), (p + e) / 2, (3, np.degrees(a), 0)), "wood", "E2BC86"); add(m, placed(placed(rev([(0, -.17), (.13, -.08), (.14, .06), (0, .17)], 6, 100), turn=(90, 0, 0)), e, (0, np.degrees(a), 0)), "wood", "C8453C")
    for k in range(7): a = TAU * k / 7 + .3; d = np.array([np.sin(a), 0, np.cos(a)]) * (.74 + .16 * (k % 2)); h = .62 + .22 * (k % 2); add(m, placed(rev([(0, 0), (.19, .16), (.13, h * .55), (0, h)], 6, 100), d + (0, .10, 0)), "glow", ("FF8A2E", "FFC040")[k % 2])
    for k, (y, c, t) in enumerate(((.13, "C24F78", 12), (.36, "2F8F88", -16), (.59, "7A55A8", 6))): add(m, placed(brick((.86, .20, .66), cut=.02), (-1.98, y, 1.05), (0, t, 0)), "wood", c); add(m, placed(brick((.80, .13, .64), (.05, 0, .025), cut=0), (-1.98, y, 1.05), (0, t, 0)), "paper", BONE)
    for (x, y, z), c, s in (((-1.98, .69, 1.05), "F06CA4", 1.0), ((1.85, 0, 1.42), "5FB8F0", 1.25), ((2.28, 0, 1.0), "F5933C", 1.0)):
        g = lambda q: placed(q, (x, y, z), scale=s); add(m, g(rev([(.18, 0), (.25, .13), (.22, .28), (.09, .42), (.075, .46)], 9, 80)), "glow", c, lambda v: np.full(len(v), .8)); add(m, g(rev([(.085, .43), (.085, .53), (.11, .55), (.09, .66), (0, .67)], 7, 50)), "wood", BARK); add(m, g(ribbon([(-.10, .19, .255), (.10, .19, .255)], (0, 0, 1), .12)), "paper", "FFF3E2")
    T = (-6, 0, 16); g = lambda q: placed(q, (2.05, .85, -.62), T); add(m, g(tube([(0, -.1, 0), (.04, 1.2, 0), (-.03, 2.6, 0)], [.075, .065], 6, 5, crease=100)), "wood", "C08A58"); w = lambda a: (1 + .10 * np.sin(a * 6), .06 * np.sin(a * 5)); add(m, g(rev([(.44, -.85), (.42, -.45), (.15, .02), (.10, .10)], 12, 80, w)), "wood", "E0A83C", grade(0, .9, .66)); add(m, g(rev([(.25, -.14), (.18, -.03)], 10, 80)), "wood", "C24F78")
@piece("scene_haunted_ladle", 200)
def ladle(m):                                                          # a wooden spoon that stirs by itself, turns round y
    add(m, tube([(.80, 2.05, 0), (.62, 2.7, 0), (.34, 3.4, 0), (.12, 3.95, 0)], [.10, .085, .08, .10], 7, 6, crease=100), "wood", "C98F58"); add(m, placed(rev([(0, -.16), (.17, -.06), (.17, .08), (0, .17)], 8, 100), (.09, 4.04, 0)), "wood", "D9577F")
@piece("scene_haunted_bubble", 70)
def bubble(m): add(m, rev([(0, -1), (.72, -.70), (1, 0), (.72, .70), (0, 1)], 8, 120), "glow", "58D690")
@piece("scene_haunted_clock", 3500)
def clock(m):                                                          # a grandfather clock in a witch's hat, thirteen hours on its face
    wood = "8A5590"; line = "6A3E74"; add(m, brick((2.5, .5, 1.7), (0, .25, 0), .08), "wood", "6E4478", grade(-.1, .5, .7)); add(m, brick((2.2, .85, 1.5), (0, .88, 0), .08), "wood", wood, grade(0, 1.2, .7)); add(m, brick((1.62, 2.45, 1.15), (0, 2.42, 0), .07), "wood", wood, grade(1.0, 3, .78)); add(m, brick((2.3, .22, 1.6), (0, 3.65, 0), .06), "brass", GOLD)
    a = np.linspace(-np.pi, np.pi, 17)[:-1]; add(m, brick((2.15, 2.0, 1.36), (0, 4.70, 0), .16), "wood", "9C64A2", grade(3.6, 5.2, .80)); add(m, brick((2.45, .20, 1.66), (0, 5.74, 0), .05), "brass", GOLD); hat(m, (0, 5.84, 0), 1.34, 2.1, (.95, 0, .05), ROOF, 12, band="E8862F", low=.6)
    add(m, placed(brick((1.22, 2.1, .10), cut=.04), (0, 2.42, .56)), "brass", GOLD); add(m, brick((1.0, 1.88, .06), (0, 2.42, .60), 0), "wood", "2A2052")
    F = (90, 0, 0); g = lambda q: placed(q, (0, 4.70, .68), F); add(m, g(rev([(1.0, 0), (1.02, .10), (.90, .16), (.84, .08)], 22, 60)), "brass", GOLD); add(m, g(rev([(.86, .07), (0, .09)], 22, 90)), "glow", "F3CF88", lambda v: .86 + .14 * step(.9, .2, np.hypot(v[:, 0], v[:, 1] - 4.7)))
    out = []
    for k in range(13): b = TAU * k / 13; d = np.array([np.sin(b), np.cos(b), 0]); s = .13 if k % 3 == 0 else .07; out.append(ribbon([(0, 4.7, .785) + d * (.76 - s), (0, 4.7, .785) + d * .78], (0, 0, 1), .075))
    add(m, merged(out), "wood", "4A2B5E"); 
    for s in (-1, 1): add(m, facing(rev_eye(.075, .10), (s * .26, 4.86, .80), (0, 0, 1)), "wood", "4A2B5E")               # it has a face, of course
    u = np.linspace(-.30, .30, 7); add(m, ribbon(np.c_[u, 4.40 + .55 * u * u - .02, np.full(7, .795)], (0, 0, 1), .05), "wood", "4A2B5E")
    for s in (-1, 1): add(m, placed(rev([(.05, -.10), (.09, -.02), (.28, .04), (.26, .20), (.13, .32), (0, .35)], 10, 80), (s * 1.02, 5.92, .55), (0, 0, -s * 10)), "brass", GOLD); add(m, facing(fan(np.array([(-.10, -.10, 0), (.10, -.10, 0), (.10, .10, 0), (-.10, .10, 0)]), (0, 0, .01), (0, 0, 1)), (s * .86, 1.0, .765), (0, 0, 1), 45), "brass", GOLD)
    for (x, y, z), r, c, t in (((-1.55, .12, 1.0), .62, "E9B23A", 0), ((1.62, .12, .85), .46, LILAC, 10), ((1.22, .32, 1.28), .32, "F5812C", 25)): cog(m, (x, y, z), r, c, t)
    candle(m, (-.62, .5, .66), .30, .10); candle(m, (.72, .5, .68), .20, .09)
def rev_eye(rx, ry, n=9): a = np.arange(n) * TAU / n; return fan(np.c_[np.cos(a) * rx, np.sin(a) * ry, np.zeros(n)], (0, 0, .01), (0, 0, 1))
def cog(m, c, r, color, turn):
    n = 8; a = np.arange(n * 4) * TAU / (n * 4); f = np.where(np.arange(n * 4) % 4 < 2, 1.18, .92); o = np.c_[np.sin(a) * r * f, np.cos(a) * r * f]; q = placed(plate(o, .10), turn=(-90, 0, 0)); add(m, placed(q, c, (0, turn, 6)), "wood", color); add(m, placed(rev([(r * .36, 0), (r * .36, .03), (r * .26, .035), (0, -.02)], 8, 50), np.array(c) + (0, .10, 0), (0, turn, 6)), "wood", "4A3A5E")
@piece("scene_haunted_clock_hand_long", 60)
def hand_long(m): add(m, plate([(-.05, -.12), (.05, -.12), (.035, .42), (.11, .46), (0, .66), (-.11, .46), (-.035, .42)], .025), "wood", "C24F78")
@piece("scene_haunted_clock_hand_short", 60)
def hand_short(m): add(m, plate([(-.06, -.12), (.06, -.12), (.045, .22), (.13, .26), (0, .46), (-.13, .26), (-.045, .22)], .025), "wood", "C24F78")
@piece("scene_haunted_pendulum", 150)
def pendulum(m):                                                       # hangs from its pivot at 0,0,0: a button on a rod
    add(m, brick((.07, 1.15, .05), (0, -.58, 0), 0), "brass", GOLD); g = lambda q: placed(q, (0, -1.3, 0), (90, 0, 0)); add(m, g(rev([(0, -.05), (.30, -.04), (.31, .05), (.24, .07), (.22, .04), (0, .04)], 12, 50)), "brass", GOLD); add(m, merged([facing(rev_eye(.045, .045, 6), (x, -1.3 + y, .05), (0, 0, 1)) for x in (-.08, .08) for y in (-.08, .08)]), "wood", "5A3A20")
@piece("scene_haunted_carousel", 900)
def carousel(m):                                                       # the foot stands still: a cake stand
    w = lambda a: (np.where(np.round(a * 36 / TAU).astype(int) % 2 == 0, .955, 1.0), 0); add(m, rev([(2.80, 0), (2.92, .06), (2.92, .20), (2.74, .30)], 36, 50, w), "wood", "7A5698", grade(-.1, .3, .72)); add(m, rev([(2.78, .28), (2.78, .40), (0, .40)], 26, 50), "brass", "E9B23A")
@piece("scene_haunted_carousel_ride", 2600)
def ride(m):                                                           # turns round y
    S = ["7E58C8", "F3E6D8"]; n = 16
    add(m, rev([(2.60, .40), (2.62, .50), (.70, .53)], 26, 50), "wood", "8FB6DC", lambda v: .80 + .20 * step(1, 2.6, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.72, .5), (.72, .66), (.48, .90)], 14, 60), "brass", GOLD)
    turns = []
    for k in range(5): turns.append(loop(.45, .9 + k * .69, 16, turn=k * TAU / 16))          # stripes that wind up the pole: every row turned by one side
    me = skin(turns, 80); me2, col = dyed(me, lambda q: np.where((np.floor(np.arctan2(q[:, 0], q[:, 2]) / TAU * 16 - (q[:, 1] - .9) / .69 + 1e-3) % 4 < 2)[:, None], rgb(S[0]), rgb(S[1]))); add(m, me2, "wood", col)
    P = [(2.30, 3.76), (2.42, 3.80), (2.36, 3.98), (1.40, 4.58), (.55, 5.12)]; sag = lambda a: (1 - .05 * (np.round(a * n * 2 / TAU).astype(int) % 2 == 0), 0); me = skin([loop(r, y, n * 2, sag) for r, y in P], 80); me2, col = dyed(me, lambda q: np.where((np.floor(np.arctan2(q[:, 0], q[:, 2]) / TAU * n) % 2 == 0)[:, None], rgb(S[0]), rgb(S[1]))); add(m, me2, "felt", col, lambda v: .78 + .22 * step(3.7, 4.8, v[:, 1]))
    add(m, rev([(0, 3.74), (2.30, 3.76)][::-1], 16, 80), "felt", "4A3A76"); add(m, rev([(.45, 3.45), (.85, 3.76)], 12, 80), "brass", GOLD); hat(m, (0, 5.02, 0), .74, 1.75, (.55, 0, 0), "6A45B0", 10, band="E8862F", low=.7)
    V = [[], []]
    for k in range(n):
        a, b = TAU * k / n, TAU * (k + 1) / n; p = lambda t, r, y: np.array([np.sin(t) * r, y, np.cos(t) * r]); q = np.array([p(a, 2.41, 3.82), p(b, 2.41, 3.82), p(a * .25 + b * .75, 2.44, 3.52), p((a + b) / 2, 2.45, 3.40), p(a * .75 + b * .25, 2.44, 3.52)]); d = p((a + b) / 2, 1, 0); d = d / np.linalg.norm(d); V[k % 2].append(both_sides((q, np.tile(d, (5, 1)), np.array([(0, 4, 1), (4, 2, 1), (4, 3, 2)]))))
    for k in (0, 1): add(m, merged(V[k]), "felt", S[1 - k])
    add(m, merged([placed(rev([(0, -.12), (.10, 0), (0, .12)], 6, 120), (np.sin(TAU * k / 8) * 2.46, 3.86, np.cos(TAU * k / 8) * 2.46)) for k in range(8)]), "glow", "FFC04A")
@piece("scene_haunted_horse", 600)
def horse(m):                                                          # a bedsheet ghost of a hobby horse on its brass pole; five of them ride
    coat = "BFE2F2"; n = 14; hem = lambda a: (np.where(np.round(a * n / TAU).astype(int) % 2 == 0, .93, 1.06), np.where(np.round(a * n / TAU).astype(int) % 2 == 0, .10, 0)); rows = [(.52, (0, -.62, -.08), n, hem, (0, 0), 0), (.46, (0, -.28, -.02), n, None, (0, 0), 0), (.40, (0, .06, .02), n, None, (-8, 0), 0), (.30, (0, .32, .18), 10, None, (24, 0), 0), (.21, (0, .56, .38), 10, None, (38, 0), 0), (.20, (0, .74, .50), 10, None, (60, 0), 0), (0, (0, .92, .52), 1, None, (0, 0), 0)]
    v, nn, i = rows_at(rows, 120); v = v * (1, 1, 1); add(m, ((v - (0, 0, 0)) * np.where(v[:, 1:2] < .1, (.86, 1, 1.25), (1, 1, 1)), nn, i), "felt", coat, lambda q: .74 + .26 * step(-.6, .3, q[:, 1]))
    add(m, placed(rev([(0, -.24), (.16, -.20), (.175, -.06), (.135, .16), (.165, .34), (.12, .46), (0, .50)], 9, 120), (0, .74, .56), (112, 0, 0)), "felt", coat); add(m, merged([placed(rev([(0, 0), (.085, .08), (0, .33)], 5, 100), (s * .11, .85, .46), (-10, 0, -s * 14)) for s in (-1, 1)]), "felt", "E3F4FB")
    add(m, merged([facing(rev_eye(.042, .062, 7), (s * .160, .775, .66), (s, .22, .25)) for s in (-1, 1)] + [facing(rev_eye(.022, .028, 5), (s * .07, .60, 1.035), (s * .3, .1, 1)) for s in (-1, 1)]), "wood", NIGHT); M = [((0, .92, .40), .13), ((0, .74, .24), .14), ((0, .53, .08), .14), ((0, .94, .60), .10)]
    add(m, merged([placed(rev([(0, -1), (.9, -.2), (.8, .5), (0, 1)], 6, 120), c, (-35, 0, 0), (r * .75, r, r)) for c, r in M]), "plush", "A583E0"); add(m, tube([(0, .02, -.52), (0, .16, -.76), (0, -.08, -.98), (0, -.34, -.94)], [.08, .13, .12, .02], 6, crease=100), "plush", "A583E0")
    add(m, placed(brick((.60, .16, .42), cut=.05), (0, .17, -.10), (-8, 0, 0)), "felt", "E0669A"); add(m, tube([(-.155, .60, .74), (-.15, .74, .82), (0, .79, .84), (.15, .74, .82), (.155, .60, .74)], [.022], 3), "wood", "E0669A"); add(m, merged([stick((0, -.95, 0), (0, -.55, 0), .045, 5), stick((0, .26, 0), (0, 2.6, 0), .045, 5)]), "brass", GOLD)

# --- The home island and the islets far away ------------------------------------------------------------------------------------------------------
@piece("scene_haunted_home", 3500)
def home(m):
    house(m); gourd(m, 1.25, (-3.7, .95, 2.2), 10, rows=7, floor=0); carved(m, 1.25, (-3.7, .95, 2.2), 10, yaw=6, n=13); gourd(m, .70, (3.7, .52, 2.6), 8, "FF9A3E", 5); carved(m, .70, (3.7, .52, 2.6), 8, yaw=-6, n=9)
    for x, z, t in ((4.6, -1.6, 7), (-4.6, -1.2, -8), (2.4, -4.4, 6), (-2.6, -4.5, -5)): slate(m, 1.2, 1.0, .30, (x, 0, z), (0, np.degrees(np.arctan2(x, z)), t), SLATE)
@piece("scene_haunted_islet_house", 900)
def islet_house(m):                                                    # the crooked house as one sees it from far; at the size of an islet, 2.7 m
    add(m, brick((1.5, 1.05, 1.25), (0, .52, 0), .04, (0, 0, 3)), "wood", "8E70CC", grade(0, 1, .7)); add(m, brick((1.70, .10, 1.45), (-.03, 1.10, 0), 0, (0, 0, 3)), "wood", BONE); add(m, brick((1.1, .8, 1.0), (-.12, 1.54, 0), .04, (0, 4, -4)), "wood", "A98BE0", grade(1, 2, .8)); hat(m, (-.1, 1.96, 0), .74, 1.3, (-.48, 0, 0), ROOF, 8, band="E8862F", brim=.6, stitched=False, square=True, low=.6)
    add(m, placed(rev([(.40, 0), (.35, 1.45), (.39, 1.55), (.1, 1.55)], 9, 60), (.72, 0, .22)), "clay", "EBDCC9", grade(0, 1.4, .7)); hat(m, (.72, 1.58, .22), .48, .95, (.28, 0, 0), "4B9AA6", 8, brim=.8, stitched=False)
    add(m, placed(plate(arch_(.44, .72), .04), (-.16, .02, .64)), "wood", "5A3590"); w = [((-.52, .70, .655), 3), ((.20, .72, .655), 3), ((-.38, 1.56, .52), -4), ((.12, 1.54, .52), -4), ((.74, 1.05, .60), 0)]; add(m, merged([placed(brick((.27, .40, .05), cut=0), c, (0, 0, t)) for c, t in w]), "wood", BONE); add(m, merged([placed(brick((.19, .31, .07), cut=0), c, (0, 0, t)) for c, t in w]), "glow", "FFB73A")
@piece("scene_haunted_islet_jack", 900)
def islet_jack(m):                                                     # or somebody big and orange lives there
    gourd(m, .98, (0, .74, .10), 9, rows=6); carved(m, .98, (0, .74, .10), 9, n=11, eyes=5); hat(m, (.18, 1.42, .05), .50, 1.0, (.42, 0, 0), "6A45B0", 9, band="E8862F", low=.7)
@piece("scene_haunted_islet_rest", 200)
def islet_rest(m): slate(m, .52, .45, .15, (0, 0, 0), (0, 0, -7), SLATE); candle(m, (-.55, 0, .10), .30, .11, light=True); candle(m, (-.36, 0, .22), .18, .09, light=True)
