"""Sir Sandalot, Pharaoh Naptime, Genie Whoosh and Diggory Scoop, part by part, each lying where the old part lay (desert_knight_look.gd and the
boss_*_look.gd that extend it). `eyes` glow brighter with every phase; tower1 and tower-1 fall off."""
from foes_desert_kit import *
def both_towers(name, most):
    def keep(f): piece(f"toy_{name}_tower1", most)(lambda m: f(m, 1)); piece(f"toy_{name}_tower-1", most)(lambda m: f(m, -1)); return f
    return keep
def glow_eyes(m, eyes, r, color="F7C65A", tall=1.2):
    for c, z in eyes: b = placed(rev([(1, -.2), (.8, .45), (0, .65)], 12, 160), turn=(90, 0, 0)); add(m, facing((b[0] * (r, r * tall, r * .5), b[1], b[2]), c, z), "glow", color); add(m, facing((b[0] * (r * .66, r * .74 * tall, r * .34), b[1], b[2]), np.array(c, float) + np.array(z, float) / np.linalg.norm(z) * r * .24, z), "wood", INK)
def gate(m, w, h, c, half=.04): p = np.r_[[(-w, 0), (w, 0)], np.c_[np.cos(np.linspace(0, np.pi, 7)) * w, h + np.sin(np.linspace(0, np.pi, 7)) * w]]; return placed(plate(p, half), c[0], c[1])
def fingers(m, y, r, color, mat, z=.12, dx=.115, n=3): [el(m, ((k - (n - 1) / 2) * dx, y, z), (r, r * 1.15, r), color, mat, 8, 5) for k in range(n)]

# --- Sir Sandalot: a sandcastle that took a knight's vows ---------------------------------------------------------------------------------------
@piece("toy_d_knight_keep", 3000)
def keep_(m):
    dune(m, (0, -.02, 0), 1.18, 1.10, .20, 12, 6, 14); tower(m, (0, 0, 0), .90, .72, .56, teeth=11, ribs=11, turn=TAU / 44); g = (0, 0, 0)
    add(m, gate(m, .20, .24, ((0, .02, .845), (-14, 0, 0))), "clay", SHELL); add(m, gate(m, .155, .22, ((0, .02, .885), (-14, 0, 0))), "wood", OAK); [bx(m, (.022, .34, .02), (x, .17, .895), INK, turn=(-14, 0, 0)) for x in (-.07, 0, .07)]; el(m, (.10, .17, .92), .026, BRASS, "brass", 6, 4)
    for s in (1, -1):
        for k in range(2): a = s * (.66 + k * .75); z = (np.sin(a), .22, np.cos(a)); add(m, facing(gate(m, .058, .07, ((0, -.06, 0), g), .012), np.array([np.sin(a) * .80, .30, np.cos(a) * .80]), z), "wood", INK)
        shell(m, (np.sin(s * .36) * .90, .20, np.cos(s * .36) * .90), .12, BLUSH, (s * .36, .25, 1), 5)
    P = np.linspace(-2.2, 2.2, 5)[[0, 4]]; [add(m, placed(star(.13, .035, 1, .5), (np.sin(a) * .95, .20, np.cos(a) * .95), (-20, np.degrees(a), 0)), "felt", CORAL) for a in P]
@piece("toy_d_knight_chest", 2200)
def chest(m):
    w = flutes(9, .07); me = skin([loop(r, y, 18 if r else 1, w if 0 < r and y < .1 else None, turn=TAU / 36) for r, y in ((0, -.36), (.43, -.36), (.52, .06), (.55, .20), (.47, .33), (0, .40))], 60); add(m, me, "clay", DAMP, grade(-.4, .3, .72))
    cy(m, .465, .475, .11, (0, -.29, 0), CORAL, "leather", 18); bx(m, (.20, .16, .07), (0, -.29, .47), BRASS, "brass", .025); bx(m, (.11, .08, .08), (0, -.29, .475), CORAL, "leather")
    a = np.linspace(-.5, .5, 7); T = [np.array([np.sin(q) * r, y, np.cos(q) * r]) for y, r in ((.26, .555), (.02, .585), (-.24, .58), (-.50, .63)) for q in a]; t = [(i * 7 + j, i * 7 + j + 7, i * 7 + j + 8) for i in range(3) for j in range(6)] + [(i * 7 + j, i * 7 + j + 8, i * 7 + j + 1) for i in range(3) for j in range(6)]; tab = soften(np.array(T), np.array(t), 90)
    A, B = split(tab, lambda c: np.abs(np.arctan2(c[:, 0], c[:, 2])) < .34); add(m, both_sides(A), "knit", TEAL); add(m, both_sides(B), "knit", SHELL); add(m, facing(star(.20, .035, 1.2, .52), (0, .02, .60), (0, .06, 1)), "felt", SUN)
@both_towers("d_knight", 1100)
def shoulder(m, s): el(m, (0, 0, 0), (.31, .20, .31), DAMP, "clay", 14, 6); tower(m, (0, .06, 0), .27, .21, .44, "E8B474", 5, 5); add(m, facing(gate(m, .05, .07, ((0, -.06, 0), (0, 0, 0)), .012), (0, .27, .235), (0, .12, 1)), "wood", INK); flag(m, (0, .42, 0), .62, CORAL if s > 0 else TEAL, .62)
@piece("toy_d_knight_helmet", 3000)
def helmet(m):
    el(m, (0, .12, 0), (.42, .33, .41), DAMP, "clay", 14, 6); pail_down(m, .55, .41, .86, CORAL, SHELL, .06, 20); ri(m, .60, .032, (0, .06, 0), SHELL, "wood", 14, 5, (24, 0, 0), a0=0, a1=np.pi); [el(m, (s * .61, .08, 0), .075, BRASS, "brass", 9, 5) for s in (1, -1)]
    a = np.linspace(-.80, .80, 9); L = lambda y, r: np.c_[np.sin(a) * r, 0 * a + y, np.cos(a) * r]; slit = ribbon(L(.385, .515), np.c_[np.sin(a), 0 * a + .1, np.cos(a)], .20); add(m, slit, "wood", INK)
    for y, r in ((.275, .535), (.505, .505)): add(m, tube(L(y, r), [.03, .044, .03], 6, crease=120), "brass", BRASS)
    for s in (1, -1): add(m, tube([(s * .37, .27, .385), (s * .372, .39, .372), (s * .355, .51, .36)], [.04], 6, crease=120), "brass", BRASS); tb(m, [(0, .165, .60), (s * .15, .13, .60), (s * .30, .14, .53), (s * .41, .25, .46)], [.075, .095, .07, .02], "3F8F68", "plush", 8, 3)       # a seaweed moustache
    for k in range(6): el(m, (0, 1.00 + k * .085, -.03 - k * k * .020), np.array([.07, .13, .17]) * (1 - k * .07), (TEAL, "57BBAE")[k % 2], "felt", 8, 5, (-14 * k, 0, 0))
@piece("toy_d_knight_eyes", 200)
def knight_eyes(m): glow_eyes(m, [((s * .165, .385, .505), (s * .3, .1, 1)) for s in (1, -1)], .066)
@piece("toy_d_knight_arm", 400)
def karm(m): el(m, (0, 0, 0), .175, DAMP, "clay", 12, 6); cy(m, .135, .16, .26, (0, .12, 0), "E2A568", "clay", 12); cy(m, .168, .168, .05, (0, .12, 0), DARK, "leather", 12)
@piece("toy_d_knight_fist", 800)
def kfist(m): el(m, (0, 0, 0), .14, DAMP, "clay", 10, 5); cy(m, .14, .185, .24, (0, .13, 0), "E2A568", "clay", 12); cy(m, .215, .215, .085, (0, .25, 0), CORAL, "leather", 14); el(m, (0, .39, 0), (.215, .20, .21), SAND, "felt", 13, 7); fingers(m, .48, .078, "F2CB8C", "felt"); el(m, (.17, .38, .10), (.07, .10, .07), "F2CB8C", "felt", 7, 5)
@piece("toy_d_knight_spade", 1000)
def kspade(m):
    a = np.linspace(np.pi, 0, 8); b = np.r_[[(.34, 1.08), (.12, 1.02), (-.12, 1.02), (-.34, 1.08)], np.c_[np.cos(a) * .34, 1.55 + np.sin(a) * .42]][::-1]; add(m, plate(b, .05, .03), "tin", "4DB5A8", lambda v: .86 + .14 * step(1, 1.9, v[:, 1])); [bx(m, (.07, .56, .15), (x, 1.36, 0), TEAL, "plastic") for x in (-.31, 0, .31)]
    cy(m, .058, .058, 1.40, (0, .35, 0), SHELL, "wood", 9); cy(m, .13, .10, .24, (0, .99, 0), TEAL, "plastic", 10); cy(m, .06, .06, .40, (0, -.38, 0), TEAL, "plastic", 9, (0, 0, 90)); [add(m, stick((s * .17, -.38, 0), (0, -.18, 0), .046, 7), "plastic", TEAL) for s in (1, -1)]; el(m, (.03, 1.84, 0), (.25, .13, .11), SAND, "felt", 10, 5); [cy(m, .066, .066, .05, (0, y, 0), CORAL, "leather", 9) for y in (.02, .12)]
@piece("toy_d_knight_shield", 900)
def kshield(m):                                                                # a sand mould; faces +x
    n = 20; w = lambda a: (np.where(np.round(a * n / TAU).astype(int) % 2 == 0, 1.0, .88), 0); T = (0, 0, -90); f = lambda v: .80 + .20 * step(-.5, .4, v[:, 1]); add(m, placed(skin([loop(0, -.05, 1), loop(.50, -.05, n, w), loop(.56, .03, n, w), loop(.46, .09, n, w), loop(.38, .05, n), loop(0, .07, 1)], 50), turn=T), "plastic", SUN, f); add(m, facing(star(.30, .045, 1.3, .52), (.085, 0, 0), (1, 0, 0)), "felt", CORAL)

# --- Pharaoh Naptime: a mummy in pyjama stripes, half out of his pyramid ---------------------------------------------------------------------------
GO, BL, WR, LI, FA = "F0B63A", "2F67B8", "F6E6CB", "CFAE80", "66B296"
def wound(m, r0, r1, h, y, turns, n=14):
    cy(m, r0, r1, h, (0, y + h / 2, 0), WR, "felt", n)
    for k in range(turns): t = (k + .5) / turns; ri(m, r0 + (r1 - r0) * t, .032, (0, y + h * t, 0), (LI, "FFF4DF")[k % 2], "felt", n, 5, (8 * np.sin(k * 2.0), 0, 8 * np.cos(k * 2.0)))
@piece("toy_pharaoh_keep", 2200)
def steps_(m):
    dune(m, (0, -.02, 0), 1.32, 1.25, .16, 12, 6, 14)
    for k in range(3): w = 1.62 - k * .30; bx(m, (w, .20, w), (0, .10 + k * .20, 0), ("E2A568", DAMP)[k % 2], "clay", .03); bx(m, (w + .07, .06, w + .07), (0, .20 + k * .20, 0), "F2CB8C", "clay", .02); [bx(m, (.018, .13, .01), (x * w * .5, .085 + k * .20, w * .5 + .003), DARK, "clay", 0) for x in ((-.62, -.36, .36, .62), (-.7, .1, .65), (-.4, .4))[k]]
    add(m, gate(m, .21, .22, ((0, 0, .82), (0, 0, 0)), .05), "wood", GO); add(m, gate(m, .145, .20, ((0, 0, .85), (0, 0, 0)), .04), "wood", INK); [button_(m, (s * .50, .11, .812), (0, 0, 1), .10, BL) for s in (1, -1)]
    el(m, (.0, .66, .30), (.46, .10, .26), "E98AA0", "felt", 14, 6); bx(m, (.70, .05, .40), (0, .70, .12), SHELL, "knit")                                                                  # his pillow came too
@piece("toy_pharaoh_chest", 2600)
def wrapped(m):
    wound(m, .39, .49, .68, -.40, 6, 16)
    for k, c in enumerate((GO, BL, CORAL, GO)): cy(m, .66 - k * .09, .58 - k * .09, .085, (0, .12 + k * .068, .02), c, "felt", 20, (7, 0, 0))
    el(m, (0, .06, .615), (.11, .13, .06), CORAL, "ceramic", 10, 6); el(m, (0, -.20, .46), (.14, .17, .08), BL, "ceramic", 12, 6)
    for s in (1, -1): el(m, (s * .20, -.17, .42), (.17, .07, .04), GO, "brass", 9, 5, (0, s * 22, s * 24))
    add(m, both_sides(ribbon([(-.26, -.30, .47), (-.33, -.52, .52), (-.27, -.72, .50), (-.36, -.88, .56)], (0, .1, 1), .12)), "felt", WR)
@both_towers("pharaoh", 1200)
def jar(m, s):
    N = "4B3B6B"; el(m, (0, 0, 0), (.28, .15, .28), GO, "brass", 14, 6); add(m, rev([(.15, .04), (.23, .22), (.24, .36), (.17, .42)], 14, 60), "clay", SHELL, grade(0, .4, .76)); cy(m, .245, .245, .07, (0, .31, 0), BL, "clay", 14); el(m, (0, .56, 0), (.225, .19, .20), N, "felt", 13, 7, lo=.85); el(m, (0, .515, .195), (.03, .022, .02), "E98AA0", "felt", 6, 4)
    for q in (1, -1): cy(m, .085, 0, .20, (q * .14, .76, 0), N, "felt", 6, (0, 0, -q * 12)); add(m, facing(disc_(.040, .026, 8), (q * .09, .585, .194), (q * .4, .05, 1)), "glow", "FFE07A")
@piece("toy_pharaoh_helmet", 3800)
def nemes(m):                                                                  # a striped towel for a royal headcloth, and a night mask pushed up
    el(m, (0, .36, .10), (.38, .43, .38), FA, "felt", 18, 9, lo=.80); a = np.linspace(-np.pi, np.pi, 25)
    rows = [(.10, .98, .20), (.36, .93, .30), (.48, .80, .40), (.52, .64, .50), (.64, .44, .66), (.72, .22, .78), (.74, .02, .84), (.66, -.12, .80)]; R = []
    for r, y, w in rows: x = np.sin(a) * r; z = np.cos(a) * r * .74 - .13; z = np.where(z > .10, np.minimum(z, .16 if y < .62 else 9), z); R.append(np.c_[x, 0 * a + y, z])
    keep = 25; v = np.concatenate(R); t = []
    for i in range(len(rows) - 1):
        for j in range(24):
            if rows[i + 1][1] < .60 and abs(a[j] + .13) < .98 and abs(a[j + 1] - .13) < 1.12: continue
            p, q = i * keep + j, (i + 1) * keep + j; t += [(p, q, q + 1), (p, q + 1, p + 1)]
    me = soften(v, np.array(t), 60); st = lambda c: np.floor((c[:, 1] + 9) / .088).astype(int) % 2 == 0; m2 = me; k = np.repeat(np.arange(len(t)) // 48 % 2 == 0, 1)
    A, B = split(me, lambda c: np.array([rows[int(np.argmin([abs(y - (rows[i][1] + rows[i + 1][1]) / 2) for i in range(7)]))][1] for y in c[:, 1]]) * 0 + (np.array([int(np.argmin([abs(y - (rows[i][1] + rows[i + 1][1]) / 2) for i in range(7)])) for y in c[:, 1]]) % 2) == 0)
    for q, c in ((A, GO), (B, BL)): add(m, both_sides(q), "felt", c, lambda v: .78 + .22 * step(-.1, .7, v[:, 1]))
    for s in (1, -1):
        for k in range(6): bx(m, (.25 - k * .012, .115, .10), (s * .49, .08 - k * .108, .20 + k * .045), (GO, BL)[k % 2], "felt", .03, (-20, 0, 0))
    ri(m, .435, .055, (0, .70, .0), "FFD36B", "brass", 20, 6, (-6, 0, 0), (1.0, 1, .98)); tb(m, [(0, .66, .46), (0, .80, .55), (0, .92, .50), (0, 1.04, .52)], [.06, .065, .06, .085], GO, "brass", 8, 3); [el(m, (s * .04, 1.06, .60), .017, INK, "wood", 5, 4) for s in (1, -1)]
    for s in (1, -1): el(m, (s * .17, .455, .433), (.108, .060, .06), "4C937A", "felt", 10, 5, (0, s * 22, s * -6)); tb(m, [(s * .06, .545, .47), (s * .17, .575, .45), (s * .28, .54, .39)], [.02, .034, .018], INK, "felt", 5)
    el(m, (0, .20, .463), (.075, .058, .03), INK, "wood", 10, 5); cheeks(m, .25, .27, .43, .055, "8CCBAF", .7); ri(m, .39, .042, (0, .13, .10), WR, "felt", 18, 5, (14, 0, 0)); [cy(m, .070 + k * .012, .066 + k * .012, .10, (0, .03 - k * .095, .50 + k * .014), (GO, BL)[k % 2], "felt", 10) for k in range(4)]
@piece("toy_pharaoh_eyes", 200)
def sleepy(m): glow_eyes(m, [((s * .165, .395, .452), (s * .38, -.05, 1)) for s in (1, -1)], .060, "F7D27A", .8)
@piece("toy_pharaoh_arm", 700)
def parm(m): el(m, (0, 0, 0), .18, WR, "felt", 12, 6); wound(m, .14, .16, .28, 0, 3, 12)
@piece("toy_pharaoh_fist", 1100)
def pfist(m): el(m, (0, 0, 0), .14, WR, "felt", 10, 5); wound(m, .14, .16, .22, .02, 2, 12); cy(m, .20, .20, .11, (0, .26, 0), GO, "brass", 14); cy(m, .207, .207, .04, (0, .26, 0), BL, "ceramic", 14); el(m, (0, .40, 0), (.19, .18, .19), FA, "felt", 12, 7); fingers(m, .49, .070, "84C8AE", "felt", .11)
@piece("toy_pharaoh_spade", 1400)
def crook(m):
    a = np.linspace(np.pi, -np.pi * .28, 13); P = np.r_[[(0, y, 0) for y in np.linspace(-.52, 1.50, 11)], np.c_[0 * a, 1.55 + np.sin(a) * .38, .38 + np.cos(a) * .38]]; G, B = [], []
    for k in range(len(P) - 1): (G if k % 2 else B).append(tube(P[k:k + 2], [.078 if k < 10 else .092], 8, crease=60))
    add(m, merged(G), "wood", GO); add(m, merged(B), "wood", BL); el(m, P[-1], .11, CORAL, "ceramic", 9, 5); el(m, P[0], .10, GO, "brass", 9, 5)
@piece("toy_pharaoh_shield", 1200)
def pfan(m):
    for k in range(7): a = (k - 3) * .42; el(m, (0, np.cos(a) * .42, np.sin(a) * .42), (.045, .37, .155), (TEAL, BL)[k % 2], "felt", 9, 6, (np.degrees(a), 0, 0))
    cy(m, .22, .22, .09, (.03, .02, 0), GO, "brass", 16, (0, 0, -90)); el(m, (.075, .02, 0), (.03, .075, .12), SHELL, "ceramic", 10, 5); el(m, (.10, .02, 0), (.025, .055, .05), INK, "ceramic", 8, 5)

# --- Genie Whoosh: all chest and turban, wool smoke below ---------------------------------------------------------------------------------------------
SK, SM, VE, SI = "4F86D6", "B3A2EC", "CF4468", "F8EAD2"
@piece("toy_genie_keep", 3200)
def lamp_(m):
    dune(m, (0, -.02, 0), 1.12, 1.05, .15, 11, 6, 14); add(m, placed(rev([(.30, .0), (.42, .05), (.68, .16), (.70, .26), (.56, .36), (.40, .41), (.44, .45), (.36, .47)], 20, 60), (0, 0, .10), scale=(1.05, 1, .85)), "brass", GO, grade(0, .45, .72)); ri(m, .70, .035, (0, .21, .10), VE, "ceramic", 20, 5, scale=(1.06, 1, .86))
    tb(m, [(.60, .17, .10), (.82, .20, .10), (1.0, .36, .10), (1.16, .46, .10)], [.17, .13, .085, .10], GO, "brass", 9, 3); ri(m, .20, .045, (-.83, .28, .10), GO, "brass", 14, 6, (90, 0, 0)); [button_(m, (np.sin(a) * .72, .215, .10 + np.cos(a) * .60), (np.sin(a), 0, np.cos(a)), .055, TEAL) for a in (-.7, 0, .7)]
    P = [(np.sin(t * 9) * .24 * (1 - t * .6), .36 + t * 1.0, np.cos(t * 9) * .24 * (1 - t * .6)) for t in np.linspace(0, 1, 9)]
    for k, p in enumerate(P): t = k / 8; c = rgb(SM) * (1 - t * .6) + rgb(SK) * t * .6; h = "%02X%02X%02X" % tuple(int(x * 255) for x in c); me, d = pom(p, .19 + .20 * t, "big" if k > 3 else "small", .10, .74, (0, 50 * k, 0), .80, under=-2); add(m, me, "plush", h, lambda _, d=d: d)
@piece("toy_genie_chest", 2800)
def torso(m):
    f = join(ball((0, .16, 0), (.60, .32, .46)), pill((0, -.32, 0), (0, .05, 0), .33, .42), ball((.22, .15, .26), (.24, .18, .20)), ball((-.22, .15, .26), (.24, .18, .20)), k=.10); blob(m, f, (-.75, -.7, -.6), (.75, .6, .6), .085, SK, "felt"); cy(m, .39, .37, .18, (0, -.34, 0), SI, "knit", 18); bx(m, (.22, .20, .09), (0, -.34, .375), GO, "brass", .03); el(m, (0, -.34, .43), .065, VE, "ceramic", 9, 5)
    add(m, both_sides(ribbon([(-.20, -.38, .39), (-.25, -.58, .44), (-.20, -.76, .42)], (0, .1, 1), .15)), "knit", SI)
    for s in (1, -1):
        g = grow(f, .035); v = both(g, half((s * .27, 0, .1), (-s, 0, -.12))); blob(m, v, (-.8, -.42, -.65), (.8, .42, .65), .080, VE, "felt"); p, nrm = pull(g, [(s * (.27 + .05 * np.sin(t * 3)), .36 - .70 * t, .5) for t in np.linspace(0, 1, 7)], .015); add(m, tube(p, [.032], 5, crease=120), "brass", GO)
    ri(m, .37, .045, (0, .36, .08), GO, "brass", 18, 6, (26, 0, 0)); el(m, (0, .19, .485), (.085, .11, .05), TEAL, "ceramic", 10, 6)
@both_towers("genie", 900)
def pad(m, s): el(m, (0, 0, 0), (.32, .17, .32), GO, "brass", 14, 6); [el(m, c, np.array([1, .88, 1]) * r, col, "plush", 9, 5, lo=.82) for c, r, col in (((.13, .18, .08), .17, SM), ((-.13, .18, .08), .17, "BFB0F0"), ((0, .19, -.13), .18, SM), ((.03, .36, .02), .17, "C6B8F2"), ((.05, .55, 0), .10, "D9CEF8"))]
@piece("toy_genie_helmet", 4100)
def turban(m):
    H = "37254F"; cy(m, .22, .25, .20, (0, -.06, 0), "4275BE", "felt", 12); f = join(ball((0, .35, .04), (.43, .45, .43)), ball((0, .14, .10), (.36, .24, .32)), k=.1); blob(m, f, (-.55, -.2, -.5), (.55, .9, .6), .078, SK, "felt", .82)
    for k in range(5): ri(m, .46 - k * .058, .145 - k * .008, (0, .77 + k * .115, -.05), (SI, "F0C898")[k % 2], "felt", 18, 8, (5, 0, 9 * (1 if k % 2 else -1)))
    el(m, (0, 1.27, -.07), (.28, .20, .28), SI, "felt", 12, 6); button_(m, (0, 1.46, -.07), (0, 1, 0), .11, VE); el(m, (0, .86, .54), (.15, .17, .07), GO, "brass", 12, 6); el(m, (0, .86, .595), (.095, .115, .06), TEAL, "ceramic", 10, 6)
    for k in range(6): el(m, (0, 1.06 + k * .135, .46 - .024 * k * k), np.array([.13 + .02 * k, .13, .05]) * (1 if k < 5 else .7), (VE, "E0708E")[k % 2], "felt", 9, 5, (-8 * k, 0, 0))
    add(m, facing(plate(np.r_[[(-.17, .03)], [(x, -.10 * (1 - (x / .17) ** 2) + .03) for x in np.linspace(-.12, .12, 6)], [(.17, .03)]], .012), (0, .145, .437), (0, .0, 1)), "wood", H); bx(m, (.22, .035, .02), (0, .158, .452), "FFF3DC", "ceramic", .008); el(m, (0, .325, .485), (.075, .07, .06), "6B9DE4", "felt", 10, 6)
    tb(m, [(0, .01, .39), (0, -.13, .45), (0, -.30, .52)], [.10, .07, .012], H, "plush", 8, 2)
    for s in (1, -1): tb(m, [(s * .02, .235, .49), (s * .15, .205, .48), (s * .29, .24, .42), (s * .36, .36, .37), (s * .29, .42, .41)], [.05, .055, .042, .030, .012], H, "plush", 7, 3); el(m, (s * .435, .33, .03), (.06, .13, .085), SK, "felt", 8, 5); tb(m, [(s * .09, .555, .455), (s * .19, .60, .43), (s * .30, .565, .36)], [.022, .040, .018], H, "felt", 6)
    ri(m, .085, .024, (.485, .15, .03), GO, "brass", 12, 5, (90, 90, 0)); cheeks(m, .27, .275, .405, .055, "7FA9E8", .8)
@piece("toy_genie_eyes", 200)
def merry(m): glow_eyes(m, [((s * .175, .445, .437), (s * .40, .15, 1)) for s in (1, -1)], .060, "F9D68A", 1.2)
@piece("toy_genie_arm", 700)
def garm(m): el(m, (0, 0, 0), .235, SK, "felt", 13, 7); el(m, (0, .15, 0), (.205, .25, .205), "5D93E0", "felt", 13, 7); ri(m, .205, .035, (0, .10, 0), GO, "brass", 14, 6)
@piece("toy_genie_fist", 900)
def gfist(m): el(m, (0, 0, 0), .175, SK, "felt", 11, 6); cy(m, .17, .215, .26, (0, .12, 0), SK, "felt", 12); cy(m, .24, .24, .16, (0, .25, 0), GO, "brass", 15); [el(m, (np.sin(a) * .235, .25, np.cos(a) * .235), (.045, .045, .045), VE, "ceramic", 7, 4) for a in (0, 1.6, 3.1, 4.7)]; el(m, (0, .44, 0), (.24, .22, .24), "5D93E0", "felt", 13, 7); fingers(m, .55, .090, "75A5EA", "felt", .14, .14)
@piece("toy_genie_spade", 1200)
def palm_(m):
    cy(m, .058, .058, 1.6, (0, .45, 0), GO, "wood", 9); el(m, (0, -.37, 0), .105, VE, "ceramic", 9, 5); [ri(m, .062, .018, (0, y, 0), VE, "knit", 10, 4) for y in (.05, .12, 1.02)]
    for k in range(7): a = (k - 3) * .36; el(m, (np.sin(a) * .52, 1.28 + np.cos(a) * .52, .012 * (-1) ** k), (.145, .49, .045), ("4FAE74", "2F8F6A")[k % 2], "felt", 9, 6, (0, 0, -np.degrees(a)), .82)
    el(m, (0, 1.24, 0), (.19, .155, .13), GO, "brass", 12, 6)
@piece("toy_genie_shield", 200)
def bangle(m): ri(m, .165, .05, (-.3, -.1, 0), GO, "brass", 14, 6)

# --- Diggory Scoop: a wooden excavator with a driver nobody has ever seen --------------------------------------------------------------------------------
PA, DK, ST, GL, RE = "F0AE33", "463F63", "AEB9CC", "35506F", "E4583F"
@piece("toy_digger_keep", 3400)
def tracks(m):
    a = np.linspace(0, TAU, 21)[:-1]; o = np.c_[np.cos(a) * .25 + np.sign(np.cos(a)) * .60 * (np.abs(np.cos(a)) > .01), np.sin(a) * .25 + .27]; o = o[np.argsort(np.arctan2(o[:, 1] - .27, o[:, 0]))]
    for s in (1, -1):
        x = s * .62; add(m, placed(plate(o, .22, .03), (x, 0, 0), (0, 90, 0)), "leather", DK, grade(0, .5, .80))
        for z in (-.60, 0, .60): cy(m, .155, .155, .50, (x, .27 - .02 * (z == 0), z), PA, "wood", 13, (0, 0, 90)); button_(m, (x + s * .25, .27 - .02 * (z == 0), z), (s, 0, 0), .10, SHELL)
        for k in range(7): bx(m, (.48, .05, .09), (x, .535, (k - 3) * .20), "6A6289", "leather"); 
        for e in (1, -1): [bx(m, (.48, .05, .09), (x, .27 + np.sin(q) * .265, e * (.60 + np.cos(q) * .265)), "6A6289", "leather", turn=(-e * np.degrees(q) + 90 * e, 0, 0)) for q in (.75, 0, -.75)]
    bx(m, (.92, .24, 1.0), (0, .36, 0), "C98C28", "wood", .04); cy(m, .43, .43, .20, (0, .56, 0), ST, "tin", 18); bx(m, (.86, .20, .12), (0, .30, .56), PA, "wood", .03); [add(m, both_sides(ribbon([(x - .05, .215, .625), (x + .05, .385, .625)], (0, 0, 1), .10)), "wood", DK) for x in (-.33, -.11, .11, .33)]
@piece("toy_digger_chest", 1500)
def engine(m):
    bx(m, (1.06, .62, .88), (0, -.08, -.05), PA, "wood", .08); bx(m, (1.13, .12, .95), (0, .25, -.05), "FBC95C", "wood", .04); bx(m, (1.12, .10, .94), (0, -.38, -.05), DK, "wood", .03); bx(m, (.62, .34, .08), (0, -.10, .40), DK, "wood", .03); [bx(m, (.54, .032, .05), (0, -.215 + k * .078, .435), ST, "tin", .01) for k in range(4)]
    for s in (1, -1): cy(m, .09, .09, .05, (s * .43, .02, .40), BRASS, "brass", 12, (90, 0, 0)); el(m, (s * .43, .02, .42), (.06, .06, .04), "FFE9A8", "ceramic", 9, 5); el(m, (s * .43, -.20, .40), (.045, .045, .03), RE, "ceramic", 8, 4); [el(m, (s * .535, y, z), .035, BRASS, "brass", 7, 4) for y in (.10, -.26) for z in (-.38, .28)]
    el(m, (0, -.08, -.47), (.52, .32, .26), DK, "leather", 14, 7); add(m, facing(star(.16, .03, 1.2, .5), (0, -.02, -.735), (0, .1, -1)), "wood", PA)
@both_towers("digger", 700)
def exhaust(m, s): el(m, (0, 0, 0), (.24, .15, .24), "C98C28", "wood", 12, 6); cy(m, .12, .12, .5, (0, .26, 0), ST, "tin", 12); cy(m, .15, .175, .13, (0, .55, 0), DK, "wood", 12); [add(m, pom((.08 * k, .70 + k * .17, -.08 * k), .11 + k * .03, "small", .10, .9, (0, 40 * k, 0), .86, under=-2)[0], "plush", c) for k, c in enumerate(("A99FC4", "C0B7D6", "D6CFE6"))]
@piece("toy_digger_helmet", 2000)
def cab(m):
    bx(m, (1.0, .22, .88), (0, .10, 0), PA, "wood", .06); bx(m, (.86, .60, .72), (0, .46, 0), GL, "ceramic", .04); bx(m, (1.10, .16, 1.0), (0, .83, .02), PA, "wood", .06); bx(m, (.90, .07, .82), (0, .93, .01), "FBC95C", "wood", .03)
    for x in (1, -1):
        for z in (1, -1): bx(m, (.11, .62, .11), (x * .43, .46, z * .36), PA, "wood", .025)
        tb(m, [(x * .09, .665, .40), (x * .20, .705, .415), (x * .33, .725, .40)], [.026, .044, .026], DK, "felt", 6); add(m, stick((x * .48, .62, .30), (x * .70, .62, .30), .024, 6), "tin", ST); el(m, (x * .72, .55, .30), (.085, .15, .055), ST, "tin", 10, 6)
    t = np.linspace(-1, 1, 9); add(m, tube(np.c_[t * .25, .065 + t * t * .075, 0 * t + .448], [.018, .032, .018], 5, crease=120), "wood", DK); cheeks(m, .36, .13, .447, .05, RE, 0); cy(m, .18, .18, .07, (0, .99, 0), DK, "wood", 14); el(m, (0, 1.05, 0), (.16, .19, .16), RE, "ceramic", 12, 7); el(m, (-.06, 1.15, .09), .035, "FFE3D6", "ceramic", 6, 4)
    add(m, both_sides(ribbon([(-.40, .66, .372), (-.28, .28, .372)], (0, 0, 1), .05)), "ceramic", "56779A")
@piece("toy_digger_eyes", 200)
def lights(m): glow_eyes(m, [((s * .19, .47, .375), (0, 0, 1)) for s in (1, -1)], .080, "F9D27A", 1.2)
@piece("toy_digger_arm", 500)
def boom(m): cy(m, .205, .205, .30, (0, 0, 0), DK, "wood", 14, (90, 0, 0)); bx(m, (.25, .40, .25), (0, .17, 0), PA, "wood", .05); cy(m, .05, .05, .34, (0, .16, .17), ST, "tin", 8); [button_(m, (0, 0, z * .15), (0, 0, z), .11, BRASS) for z in (1, -1)]
@piece("toy_digger_fist", 600)
def joint(m): cy(m, .175, .175, .28, (0, 0, 0), DK, "wood", 13, (90, 0, 0)); bx(m, (.22, .36, .22), (0, .17, 0), PA, "wood", .045); cy(m, .045, .045, .30, (0, .16, .15), ST, "tin", 8); cy(m, .165, .165, .30, (0, .38, 0), DK, "wood", 13, (90, 0, 0)); [button_(m, (0, .38, z * .15), (0, 0, z), .09, BRASS) for z in (1, -1)]
@piece("toy_digger_spade", 1200)
def scoop(m):
    bx(m, (.21, 1.2, .21), (0, .45, 0), PA, "wood", .05); cy(m, .05, .05, .8, (0, .6, -.17), ST, "tin", 8); cy(m, .175, .175, .36, (0, 1.08, 0), DK, "wood", 13, (0, 0, 90)); bx(m, (.94, .13, .62), (0, 1.18, .16), RE, "plastic", .04); bx(m, (.94, .74, .13), (0, 1.5, -.14), RE, "plastic", .04, (7, 0, 0)); [bx(m, (.11, .66, .54), (s * .43, 1.46, .12), "C94A36", "plastic", .04) for s in (1, -1)]
    [cy(m, .085, .012, .28, (x * .25, 1.97, -.08), ST, "tin", 7) for x in (-1.5, -.5, .5, 1.5)]; el(m, (0, 1.42, .12), (.38, .29, .25), SAND, "felt", 13, 7); el(m, (.18, 1.63, .28), .125, "F2CB8C", "felt", 8, 5); bx(m, (.95, .07, .03), (0, 1.30, .455), SHELL, "plastic")if 0 else None
@piece("toy_digger_shield", 600)
def sign(m):
    cy(m, .045, .045, .7, (-.06, -.3, 0), ST, "tin", 8); a = (np.arange(8) + .5) * TAU / 8; o = np.c_[np.cos(a), np.sin(a)]; add(m, placed(plate(o * .45, .035, .015), (0, .12, 0), (0, 90, 0)), "wood", SHELL); add(m, placed(plate(o * .385, .05, .015), (0, .12, 0), (0, 90, 0)), "wood", RE); bx(m, (.13, .13, .50), (0, .12, 0), SHELL, "wood", .02)
