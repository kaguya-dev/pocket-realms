"""The six landmarks of Frozen Music Box and what stands on its islets, in metres; the front is +z. Moving parts are pieces of their own."""
from scene_frozen_kit import *
from shapes import _len
M_ = "scene_frozen_"
def arch(w, h, n=7): a = np.linspace(0, np.pi, n); return np.r_[[(-w / 2, 0), (w / 2, 0)], np.c_[np.cos(a) * w / 2, h - w / 2 + np.sin(a) * w / 2]]
def blocks(m, size, c, rows=3, cols=4):
    """A wall of ice bricks: a block, and lighter bricks set into its front and sides."""
    c = np.array(c, float); w, h, d = size; frost(m, brick(size, c, .08), c[1] - h / 2, c[1] + h / 2, "6FAADB", "A9D5EC"); L = []
    for k in range(rows):
        y = -h / 2 + h * (k + .5) / rows
        for j in range(cols):
            if (j + k) % 2: continue
            x = -w / 2 + w * (j + .5) / cols; L.append(ribbon([(x - w / cols * .42, y, d / 2 + .012), (x + w / cols * .42, y, d / 2 + .012)], (0, 0, 1), h / rows * .80))
            for s in (-1, 1): z = -d / 2 + d * (j + .5) / cols; L.append(ribbon([(s * (w / 2 + .012), y, z - s * -1 * d / cols * .42), (s * (w / 2 + .012), y, z + s * -1 * d / cols * .42)], (s, 0, 0), h / rows * .80))
    add(m, placed(merged(L), c), "glass", "C9E6F3")
@piece(M_ + "palace", 3500)
def palace(m):                                                        # an ice palace whose towers wear bobble hats
    drift(m, 2.9, .28, 13); blocks(m, (3.0, 2.35, 2.0), (0, 1.35, 0), 4, 6); add(m, brick((3.25, .16, 2.25), (0, 2.56, 0), .05), "brass", BRASS)
    for k in range(6): x = (k - 2.5) * .54; add(m, brick((.36, .38, .28), (x, 2.80, .92), .05), "glass", PALE); cot(m, placed(rev([(.23, 0), (.20, .11), (0, .17)], 6, 130, squash=(1, .8)), (x, 2.98, .92)), 2.95, 3.1)
    cot(m, brick((3.1, .16, 1.7), (0, 2.68, -.12), .06), 2.6, 2.75)
    tower(m, (0, 2.6, -.30), .80, 1.75, NAVY, (.30, .10)); tower(m, (-1.75, .12, .50), .66, 2.75, RED, (-.34, .12)); tower(m, (1.75, .12, .50), .66, 3.45, "E0A23C", (.30, .06), courses=6)
    g = lambda q: placed(q, (0, .28, 1.02)); D = lambda w, h, z, d=.05: placed(plate(arch(w, h), d), (0, 0, z))
    add(m, g(D(1.36, 2.0, .0, .10)), "brass", BRASS); add(m, g(D(1.04, 1.76, .09)), "glow", WARM); add(m, g(merged([ribbon([(x, .02, .146), (x, h, .146)], (0, 0, 1), w) for x, h, w in ((0, 1.72, .07), (-.27, 1.5, .045), (.27, 1.5, .045))] + [ribbon([(-.5, y, .147), (.5, y, .147)], (0, 0, 1), .05) for y in (.55, 1.12)])), "wood", "9A5A3C")
    add(m, g(merged([placed(orb(.06, 5), (s * .10, .84, .17)) for s in (-1, 1)])), "brass", IVORY)
    add(m, placed(flakes(.36, .085), (0, 2.42, 1.215)), "felt", IVORY)
    for k in range(3): add(m, brick((1.9 - k * .22, .13, .40), (0, .30 - k * .02 - .07 * (2 - k) + .02, 1.40 + .30 * (2 - k)), .03), "wood", IVORY)
    for s in (-1, 1):                                                  # two round firs in red pots by the door
        c = np.array([s * 1.02, .24, 1.72]); add(m, placed(rev([(.17, 0), (.23, .28), (.19, .29)], 7, 50), c), "wood", RED); add(m, placed(rev([(.12, .25), (.34, .52), (.24, .90), (0, 1.12)], 7, 120), c), "plush", PINE, grade(.4, 1.2, .7)); cot(m, placed(rev([(.26, .86), (.15, 1.05), (0, 1.17)], 7, 130), c), 1.05, 1.35); add(m, merged([placed(orb(.06, 5), c + (np.sin(a) * .32, y, np.cos(a) * .32)) for a, y in ((-.5, .62), (.5, .74), (.1, .50))]), "glass", BRASS)
@piece(M_ + "organ", 3500)
def organ(m):                                                         # the pipes are pieces of their own
    drift(m, 2.8, .26, 13, squash=(1, .8)); y = grade(.1, 1.6, .72); add(m, brick((4.0, 1.5, 1.3), (0, .87, -.2), .10), "wood", NAVY, y); add(m, brick((4.3, .18, 1.6), (0, 1.63, -.2), .05), "brass", BRASS)
    for x in (-1.36, 1.36): add(m, placed(plate(arch(.95, 1.12), .05), (x, .32, .48)), "wood", "5A70B4"); add(m, placed(flakes(.33, .06), (x, .92, .545)), "wood", BRASS)
    for k in range(2):
        add(m, brick((1.62, .12, .42), (0, 1.0 + k * .24, .72 - k * .22), .03), "wood", IVORY); add(m, merged([brick((.09, .05, .22), ((j - 4) * .17, 1.08 + k * .24, .66 - k * .22), 0) for j in range(9) if j % 7 not in (2, 6)]), "wood", INK)
    add(m, placed(brick((1.0, .6, .05), cut=0), (0, 2.0, .28), (-14, 0, 0)), "paper", IVORY); add(m, placed(merged([ribbon([(-.4, .20 - k * .12, .03), (.4, .20 - k * .12, .03)], (0, 0, 1), .02) for k in range(4)] + [placed(dot(.055, 6), (x, q, .035)) for x, q in ((-.25, .02), (-.02, .14), (.22, -.06))]), (0, 2.0, .28), (-14, 0, 0)), "wood", INK)
    add(m, placed(rev([(.36, .2), (.12, .30), (.12, .62)], 9, 60), (0, 0, 1.75)), "wood", NAVY); add(m, placed(rev([(.40, .60), (.46, .72), (.38, .86), (0, .88)], 10, 100), (0, 0, 1.75)), "felt", RED)
    for s in (-1, 1):
        candle(m, (s * .98, 1.72, .35), .34, .10); add(m, placed(rev([(.16, 1.70), (.17, 1.76)], 7), (s * .98, 0, .35)), "brass", BRASS); c = np.array([s * 1.95, 1.72, .30]); cot(m, placed(rev([(.34, 0), (.28, .13), (0, .18)], 8, 130, squash=(1, .7)), c), 1.7, 1.86)
    for k in range(5): crystal(m, ((k - 2) * 1.08, .05, -1.15 - .15 * (k % 2)), .38, 2.5 + .75 * (k % 2), (-5, 20 * k, (2 - k) * 4), *((ICE, PALE) if k % 2 else ("9584D6", "D3CBF2")))
    for x, z, r, c in ((-2.1, 1.0, .26, RED), (2.15, .95, .22, "E0A23C"), (1.72, 1.3, .16, BLUE)): bauble(m, (x, r + .12, z), r, c, 8)
for k_ in range(5):
    def pipe_(m, k=k_):                                               # frosted glass with a brass foot and lip; stands on 0,0,0
        tall = 3.4 - .36 * k; add(m, rev([(.09, 0), (.20, .42)], 9, 60), "brass", BRASS); frost(m, rev([(.20, .42), (.20, tall - .12)], 9, 60), .4, tall, "6FAADB", "CDE8F4"); add(m, rev([(.235, tall - .13), (.245, tall), (.17, tall), (0, tall - .12)], 9, 50), "brass", BRASS); add(m, placed(fan(np.c_[arch(.22, .24, 6), np.zeros(8)], (0, .10, .02), (0, 0, 1)), (0, .56, .20)), "wood", INK)
        cot(m, rev([(.21, tall * .58), (.235, tall * .58 + .06), (.21, tall * .58 + .12)], 9, 130), tall * .5, tall * .6, low=RED if k % 2 else NAVY, high=RED if k % 2 else "5A70B4", mat="knit")
    piece(M_ + f"pipe_{k_}", 140)(pipe_)
@piece(M_ + "globe", 1500)
def globe(m):                                                         # the foot; glass and village come on top
    drift(m, 2.7, .26, 13); add(m, rev([(1.78, .15), (1.62, .88)], 22, 60), "felt", RED, grade(.1, .9, .72)); add(m, rev([(1.74, .86), (1.80, .94), (1.78, 1.10), (1.62, 1.16)], 22, 70), "brass", BRASS); cot(m, rev([(1.68, 1.10), (1.45, 1.22), (0, 1.30)], 18, 130), 1.0, 1.2)
    for k in range(6): a = TAU * k / 6 + .5; add(m, placed(flakes(.25, .06), (np.sin(a) * 1.735, .53, np.cos(a) * 1.735), (-12, np.degrees(a), 0)), "felt", IVORY)
    for k in range(12): a = TAU * (k + .5) / 12 + .5; add(m, placed(orb(.055, 5), (np.sin(a) * 1.79, 1.02, np.cos(a) * 1.79)), "wood", RED)
    snow = [((-1.95, .12, 1.15), .40), ((-1.95, .62, 1.15), .28), ((-1.95, .97, 1.15), .21)]          # and somebody who looks in
    for c, r in snow: cot(m, placed(orb(r, 9, .92), np.array(c) + (0, .22, 0)), c[1], c[1] + r)
    n = np.array([-1.95, 1.19, 1.15]); add(m, placed(rev([(.16, -.17), (.25, -.14), (.24, -.07), (.15, -.05)], 9, 100), n), "knit", BLUE); beanie(m, n + (0, .09, 0), .20, RED, 1.2, 6); z = np.array([.62, .15, .77]); add(m, placed(rev([(.045, 0), (0, .24)], 5, 120), n + z * .18, (76, 39, 0)), "clay", "F0913C"); s = np.array([.77, 0, -.62]); add(m, merged([facing(dot(.028, 6), n + z * .205 + s * q * .085 + (0, .055, 0), z) for q in (-1, 1)]), "wood", INK)
def cottage(m, c, yaw, wall, roof):
    g = lambda q: placed(q, c, (0, yaw, 0)); add(m, g(brick((.62, .55, .50), (0, .27, 0), .04)), "felt", wall); add(m, g(plate_roof(.80, .46, .74, .50)), "felt", roof); cot(m, g(plate_roof(.66, .36, .76, .64)), .7, 1.6); add(m, g(brick((.12, .32, .12), (.18, .88, .05), 0)), "wood", BARK); add(m, g(merged([brick((.15, .24, .04), (-.13, .24, .25), 0), brick((.13, .14, .04), (.14, .32, .25), 0)])), "glow", LAMP)
def plate_roof(w, h, d, y): return placed(plate([(-w / 2, 0), (w / 2, 0), (0, h)], d / 2), (0, y, 0))
@piece(M_ + "globe_town", 1100)
def town(m):                                                          # turns round y inside the glass; its ground is y = 0
    for a, r, w, f in ((.3, .85, "E58A6A", RED), (2.4, .92, "6AA5D6", NAVY), (4.3, .88, "E6BC68", MINT)): cottage(m, (np.sin(a) * r, 0, np.cos(a) * r), np.degrees(a), w, f)
    for k, (y, R, h) in enumerate(((.12, .60, .75), (.55, .47, .68), (.98, .32, .60))): me = skin([loop(R, y, 12, puffs(6, .2)), loop(R * .5, y + h * .5, 6), loop(.04, y + h, 4)], 100); add(m, me, "felt", PINE, grade(y, y + h * .6, .74)); cot(m, skin([loop(R * .70, y + h * .33, 12, puffs(6, .25)), loop(R * .06, y + h * 1.04, 4)], 120), y + h * .2, y + h * .6)
    add(m, placed(star(.19, .07), (0, 1.72, 0)), "glow", LAMP)
@piece(M_ + "sleigh", 3500)
def sleigh(m):
    drift(m, 2.7, .30, 13, squash=(1, .75)); L = np.array([(-2.1, 1.0), (-1.9, 2.35), (-1.55, 2.5), (-1.25, 1.75), (-.4, 1.5), (.7, 1.45), (1.5, 1.7), (2.0, 2.2), (2.3, 2.1), (2.15, 1.3), (1.6, .75), (-1.7, .65)])
    from kit import slab
    for z in (-.85, .85):
        me = placed(slab(L, .08, .03), (0, 0, z)); add(m, me, "wood", RED, grade(.6, 2.2, .74)); P = np.c_[L, np.full(len(L), z)]; add(m, tube(np.r_[P, P[:1]], [.075], 4, crease=100), "brass", BRASS)
        R = curve([(-2.3, .32, z), (0, .32, z), (1.7, .32, z), (2.4, .5, z), (2.75, .95, z), (2.55, 1.35, z), (2.25, 1.2, z)], 14); add(m, tube(R, [.09], 5, crease=100), "brass", BRASS); add(m, merged([stick((x, .32, z), (x, .85, z), .06, 4) for x in (-1.4, 0, 1.3)]), "brass", BRASS)
        q = .845 + .09; s = np.sign(z); f = flakes(.27, .06); f = f if s > 0 else placed(f, turn=(0, 180, 0)); add(m, placed(f, (-.95, 1.22, s * q)), "felt", IVORY); add(m, placed(f, (.25, 1.12, s * q), (0, 0, 0), .8), "felt", IVORY); add(m, placed(f, (1.45, 1.26, s * q), (0, 0, 0), .8), "felt", IVORY)
        add(m, placed(rev([(.05, -.12), (.17, -.08), (.17, .0)], 6, 60), (2.15, 2.30, z)), "wood", NAVY); add(m, placed(rev([(.13, 0), (.17, .10), (.12, .26)], 6, 100), (2.15, 2.30, z)), "glow", LAMP); cot(m, placed(rev([(.20, .25), (.15, .36), (0, .42)], 6, 130), (2.15, 2.30, z)), 2.5, 2.7)
    add(m, brick((3.5, .12, 1.6), (-.1, .78, 0), 0), "wood", NAVY); add(m, brick((.14, 1.5, 1.6), (-1.85, 1.6, 0), .04, (0, 0, 6)), "felt", "A63A50"); cot(m, placed(rev([(.12, -.92), (.17, -.4), (.14, .1), (.17, .5), (.12, .92)], 7, 130), (-1.74, 2.50, 0), (90, 0, 0)), 2.35, 2.6)
    for c, s, a, b, t in (((-1.1, .85, -.3), .9, BLUE, IVORY, 12), ((-.85, .85, .42), .62, MINT, "F2C268", -17), ((-.05, .85, .05), .8, LILAC, "F3CBDD", 28), ((-1.0, 1.75, -.2), .62, "F0BC58", RED, 45), ((.8, .85, .2), .6, "E77D8C", "F7E3B8", -28)): gift(m, c, s, a, b, t)
    for c, t, l in (((-.32, 1.55, -.45), -14, 1.25), ((.35, 1.35, -.40), 16, 1.05)):          # candy canes among them
        p = np.array([(0, -.5, 0), (0, 0, 0), (0, .5, 0), (.08, .72, 0), (.24, .78, 0), (.36, .66, 0)]) * l; me = tube(curve(p, 11), [.075], 5, crease=100); me, col = dyed(me, lambda q: np.where((np.floor((q[:, 1] + q[:, 0]) / l * 5.5) % 2 == 0)[:, None], rgb(RED), rgb(IVORY))); add(m, placed(me, c, (0, 25, t)), "clay", col)
    b = np.array([.78, 1.45, .2]); cot(m, placed(rev([(.26, 0), (.32, .22), (.22, .46)], 9, 130), b), .9, 1.6, low="9A6A4C", high="C99266"); add(m, placed(rev([(.17, .40), (.29, .56), (.27, .80), (0, .95)], 9, 130), b), "plush", "C99266", grade(1.5, 2.3, .8))          # a bear who stayed with his sleigh
    add(m, merged([placed(orb(.11, 6), b + (s * .22, .90, 0)) for s in (-1, 1)] + [placed(orb(.10, 6, 1.5), b + (s * .29, .28, .12), (-50, 0, s * 20)) for s in (-1, 1)]), "plush", "B07C54"); add(m, placed(orb(.13, 7, .75), b + (0, .60, .23)), "plush", "EBD3AE"); add(m, merged([facing(dot(.032, 6), b + (s * .11, .73, .262), (s * .3, .15, 1)) for s in (-1, 1)] + [facing(dot(.045, 6, .7), b + (0, .655, .36), (0, .3, 1))]), "wood", INK); add(m, placed(rev([(.20, .38), (.27, .43), (.20, .50)], 9, 100), b), "knit", BLUE)
@piece(M_ + "fir", 3500)
def great_fir(m):
    drift(m, 2.6, .28, 13); add(m, rev([(.90, .2), (1.05, .86)], 14, 60), "wood", RED, grade(.2, .9, .74)); add(m, rev([(1.08, .84), (1.14, .92), (1.0, 1.0), (0, .98)], 14, 60), "brass", BRASS); add(m, rev([(.34, .9), (.28, 1.8)], 8), "wood", BARK, grade(.8, 1.8, .7)); G = []
    T = [(1.30, 2.20, 1.95, 11), (2.48, 1.80, 1.75, 10), (3.58, 1.35, 1.55, 9), (4.55, .90, 1.45, 8)]
    for k, (y, R, h, n) in enumerate(T):
        w = puffs(n, .20, h * .12); t = k * .4; mid = y + h * .5; shade = lambda v, y=y, h=h: .66 + .34 * step(y, y + h * .7, v[:, 1])
        add(m, skin([loop(R * .42, y + h * .16, n, turn=t), loop(R, y, 2 * n, w, turn=t), loop(R * .97, y + .09, 2 * n, w, turn=t), loop(R * .52, mid, n, turn=t), loop(R * .12, y + h, 6, turn=t)], 100), "felt", PINE, shade); q = puffs(n, .28, h * .08)
        cot(m, skin([loop(R * .70, y + h * .33, 2 * n, q, turn=t), loop(R * .64, y + h * .43, n, turn=t), loop(R * .14, y + h * 1.03, 6, turn=t)], 120), y + h * .1, y + h * .5)
        for j in range(n):
            a = TAU * j / n + t; p = np.array([np.sin(a) * R * .97, y, np.cos(a) * R * .97])
            if (j + k) % 2: bauble(m, p + (0, -.15, 0), .17, (RED, "F0B447", BLUE, "E88FB0")[(j // 2 + k) % 4], 6, False)
            else: add(m, placed(rev([(.05, .02), (.045, .28)], 5), p), "clay", IVORY); G.append(placed(rev([(0, .27), (.065, .37), (0, .55)], 5, 120), p))
        a = np.linspace(0, TAU, 2 * n + 1); y1 = y + h * .22; r1 = R * .80; add(m, tube(np.c_[np.sin(a + t) * r1 * (1.02 - .06 * (np.arange(2 * n + 1) % 2)), y1 - .05 * (np.arange(2 * n + 1) % 2), np.cos(a + t) * r1 * (1.02 - .06 * (np.arange(2 * n + 1) % 2))], [.04], 3, crease=100), "knit", "F2C268")
    add(m, merged(G), "glow", WARM)
    for c, s, a, b, t in (((-1.75, .15, 1.2), .75, BLUE, IVORY, 23), ((1.6, .15, 1.4), .6, "F0BC58", RED, -17), ((.75, .15, 1.95), .45, LILAC, "F3CBDD", 50)): gift(m, c, s, a, b, t)
@piece(M_ + "fir_star", 60)
def fir_star(m): add(m, star(.62, .20), "glow", LAMP)
@piece(M_ + "works", 2200)
def works(m):
    drift(m, 2.9, .26, 13, squash=(1, .8)); add(m, brick((4.6, .35, 2.6), (0, .36, 0), .08), "wood", RED, grade(.1, .5, .76)); add(m, brick((4.75, .12, 2.75), (0, .55, 0), .04), "brass", BRASS)
    for x in (-1.9, 1.9): add(m, brick((.28, 1.9, .7), (x, 1.5, -.35), .07), "brass", BRASS, grade(.5, 2.4, .76)); cot(m, placed(rev([(.32, 0), (.28, .14), (0, .22)], 9, 130, squash=(.8, 1.35)), (x, 2.44, -.35)), 2.4, 2.6)
    add(m, brick((3.3, .24, .55), (0, 1.0, 1.1), .05), "brass", "D08A3A"); add(m, brick((3.0, .34, .40), (0, .74, 1.15), 0), "wood", NAVY); T = [[], []]
    for k in range(15): l = .95 - k * .03; T[k % 2].append(brick((.17, .07, l), ((k - 7) * .215, 1.22, 1.15 - l / 2), 0))
    add(m, merged(T[0]), "glass", "CDE8F4"); add(m, merged(T[1]), "glass", "7DB8E2"); add(m, merged([placed(rev([(.12, 0), (.10, .07), (0, .08)], 7, 60), (x, 1.12, 1.24)) for x in (-1.2, 0, 1.2)]), "wood", RED)
    m_ = np.array([-1.62, .61, .95]); cot(m, placed(orb(.17, 8, .95), m_ + (0, .15, 0)), .6, .85, low="8E94B8", high="C6CCE2"); cot(m, placed(orb(.13, 8, .95), m_ + (0, .38, .04)), .9, 1.1, low="8E94B8", high="C6CCE2")          # a mouse who came for the music
    add(m, merged([placed(rev([(0, -.03), (.10, 0), (0, .03)], 8, 60), m_ + (s * .12, .50, .0), (75, 0, s * -12)) for s in (-1, 1)]), "felt", "E9A9B8"); add(m, merged([facing(dot(.02, 5), m_ + (s * .055, .41, .165), (s * .3, .2, 1)) for s in (-1, 1)] + [facing(dot(.024, 5), m_ + (0, .355, .175), (0, 0, 1))]), "wood", INK); add(m, placed(rev([(.09, .25), (.14, .28), (.09, .31)], 8, 100), m_), "knit", RED)
@piece(M_ + "drum", 900)
def drum(m):                                                          # lies along x and turns round it, middle at 0,0,0
    g = lambda q: placed(q, turn=(0, 0, 90)); add(m, g(rev([(.95, -1.66), (.95, 1.66)], 18, 40)), "brass", BRASS, lambda v: .86 + .14 * (np.abs(v[:, 0]) < 1.5)); add(m, g(rev([(0, -1.70), (.86, -1.72), (.96, -1.64)], 18, 50)), "wood", "B9742F"); add(m, g(rev([(.96, 1.64), (.86, 1.72), (0, 1.70)], 18, 50)), "wood", "B9742F"); add(m, merged([g(rev([(.955, y - .05), (.975, y), (.955, y + .05)], 18, 100)) for y in (-1.5, 1.5)]), "felt", RED); L = []
    for k in range(48): a = TAU * ((k * 5) % 24) / 24; o = np.array([0, np.cos(a), np.sin(a)]); L.append(facing(rev_z(.055, .10), o * .93 + (((k * 7) % 15 - 7) * .20, 0, 0), o))
    add(m, merged(L), "wood", IVORY)
def rev_z(r, h): return placed(rev([(r, 0), (r * .8, h), (0, h * 1.15)], 4, 60), turn=(90, 0, 0))
def cog(m, r, thick, teeth, color):                                    # stands in the y-z plane
    n = teeth * 4; a = np.arange(n) * TAU / n; f = np.where(np.arange(n) % 4 < 2, 1.06, .84); add(m, placed(plate(np.c_[np.sin(a) * r * f, np.cos(a) * r * f], thick / 2), turn=(0, 90, 0)), "wood", color); add(m, placed(rev([(r * .40, 0), (r * .36, .06), (0, .07)], 10, 50), (thick / 2, 0, 0), (0, 0, -90)), "wood", IVORY)
@piece(M_ + "cog_big", 260)
def cog_big(m): cog(m, .85, .2, 12, "E0A23C")
@piece(M_ + "cog_small", 200)
def cog_small(m): cog(m, .5, .2, 8, "E88577")
# --- On the islets, for one of 2.7 m ------------------------------------------------------------------------------------------
@piece(M_ + "islet_tower", 900)
def islet_tower(m): drift(m, 1.15, .16, 9, rows=1); tower(m, (0, .05, 0), .62, 2.0, RED, (.25, .05), courses=4); gift(m, (.95, .05, .5), .42, BLUE, IVORY, 20)
@piece(M_ + "islet_ice", 500)
def islet_ice(m): drift(m, 1.3, .18, 9, rows=1); [crystal(m, *q) for q in (((0, .05, 0), .46, 2.7, (0, 0, 3)), ((.72, .03, .12), .36, 1.9, (4, 30, -14), "9584D6", "D9D0F4"), ((-.68, .03, .16), .32, 1.6, (6, 0, 16)), ((.18, .02, .62), .24, 1.0, (18, 0, -6)))]; bauble(m, (-.30, .30, .85), .24, RED, 8)
