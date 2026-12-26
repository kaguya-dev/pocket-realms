"""The four toys that walk the Sandbox Desert, the Sand Turret, and what they throw. One joke each: a crab that borrowed a bucket, a snake
threaded like nursery beads, a cactus used as a pincushion, a camel that can only rock."""
from foes_desert_kit import *
CR, CR2 = "E8583F", "F6937A"
# --- Bucket Crab -------------------------------------------------------------------------------------------------------------------------
@piece("toy_d_crab", 2400)
def crab(m):
    f = join(ball((0, .42, .04), (.56, .32, .48)), ball((0, .40, .28), (.44, .27, .28)), k=.10); blob(m, f, (-.65, .05, -.5), (.65, .8, .65), .070, CR); el(m, (0, .28, .30), (.40, .17, .30), "F7B79C", n=12, rows=5)
    for s in (1, -1): tb(m, [(s * .20, .56, .34), (s * .25, .76, .44), (s * .27, .90, .47)], [.075, .065, .085], CR2, n=7); el(m, (s * .27, .95, .48), (.125, .13, .12), CR, n=10, rows=5)
    face(m, [((s * .28, .955, .585), (s * .10, .05, 1)) for s in (1, -1)], .056, INK, 20, 2.0, 1.7); smile(m, (0, .44, .572), .12, (0, .1, 1), -.45, .024); cheeks(m, .27, .42, .535, .065)
    thread(m, f, [(x, .60 - x * x * .5, .50) for x in np.linspace(-.42, .42, 9)], .055, .02)
@piece("toy_d_crab_legs", 900)
def crab_legs(m):
    for s in (1, -1):
        for k in range(3): z = .24 - k * .25; tb(m, [(s * .40, .08, z * .9), (s * .66, .10, z), (s * .80, -.08, z * 1.1), (s * .80, -.27, z * 1.15)], [.085, .10, .09, .035], CR, n=6, steps=2, lo=.7)
@piece("toy_d_crab_pail", 1400)
def crab_pail(m):
    pail_down(m, .54, .39, .80, TEAL, SUN); ri(m, .555, .026, (0, .02, 0), SHELL, "wood", 12, 5, (-40, 0, 0), a0=0, a1=np.pi); [el(m, (s * .59, .04, 0), .065, BRASS, "brass", 7, 4) for s in (1, -1)]
    el(m, (.04, .80, 0), (.30, .11, .28), SAND, n=10, rows=4); el(m, (-.08, .90, .03), (.13, .09, .12), "F2CB8C", n=8, rows=4)
    add(m, facing(star(.13, .03, 1.0, .5), (0, .32, .500), (0, .18, 1)), "wood", SHELL)
    f = lambda p: np.hypot(p[:, 0], p[:, 2]) - (.54 - .15 * p[:, 1] / .8); c = np.array([-.36, .22, -.36]); add(m, spot(f, c, .15, poly=np.array([(-1, -.8), (.9, -1), (1, .8), (-.8, 1)]), lift=.02), "felt", CORAL)
for s_ in (1, -1):
    @piece("toy_d_crab_claw%d" % s_, 900)
    def claw(m, s=s_):                                                    # a stuffed mitten with two fat fingers
        tb(m, [(0, 0, 0), (s * .08, .08, .10), (s * .14, .20, .24)], [.09, .10, .13], CR2, n=8)
        f = join(ball((s * .17, .30, .29), (.21, .22, .21)), pill((s * .27, .40, .31), (s * .25, .72, .38), .135, .055), k=.06); blob(m, f, (s * .22 - .32, .02, .02), (s * .22 + .32, .85, .6), .058, CR); tb(m, [(s * .06, .38, .33), (s * .0, .54, .36), (s * .07, .66, .39)], [.10, .085, .035], CR2, n=7)
        thread(m, f, [(s * .17 + x, .24, .55) for x in np.linspace(-.13, .13, 5)], .05, .018)
# --- Wigglesnake -----------------------------------------------------------------------------------------------------------------------------
@piece("toy_d_snake", 2400)
def snake(m):                                                             # a sock puppet's head on a string of beads
    f = join(ball((0, .10, .0), (.40, .33, .38)), ball((0, .02, .32), (.36, .22, .28)), k=.12); blob(m, f, (-.5, -.3, -.5), (.5, .55, .7), .066, TEAL); el(m, (0, -.13, .26), (.33, .13, .32), SHELL, n=12, rows=5)
    face(m, [((s * .215, .235, .318), (s * .38, .42, 1)) for s in (1, -1)], .058, "14655F", 16, 2.0, 1.8); cheeks(m, .29, .04, .485, .055, out=.8); [el(m, (s * .075, .10, .587), .020, INK, "wood", 6, 4) for s in (1, -1)]
    smile(m, (0, -.045, .603), .17, (0, -.1, 1), .32, .018); [cy(m, .032, .0, .10, (s * .13, -.085, .565), "FFF3DC", "ceramic", 6, (180, 0, 0)) for s in (1, -1)]
    q = np.array([(-.035, 0), (.035, 0), (.035, .20), (.11, .34), (.05, .33), (0, .25), (-.05, .33), (-.11, .34), (-.035, .20)]); add(m, placed(plate(q, .012), (.03, -.075, .58), (75, 0, 0)), "felt", CORAL)
    add(m, facing(placed(plate(np.array([(0, -.15), (.10, 0), (0, .15), (-.10, 0)]), .016), roll_ := (0, 0, 0)), (0, .425, .04), (0, 1, .12)), "felt", SUN); thread(m, f, [(0, .40 - .3 * t * t, -.10 - .32 * t) for t in np.linspace(0, 1, 5)], .05, .02)
for i_, c_ in enumerate((TEAL, SUN, TEAL, CORAL, TEAL, SUN)):
    @piece("toy_d_link%d" % i_, 700)
    def link(m, i=i_, c=c_):                                                # a turned bead with a painted belt
        r = .29 - i * .022; T = (90, 0, 0); f = lambda v: .74 + .26 * step(-r, r * .7, v[:, 1]); b = lambda P: placed(rev([(q * r, h * r) for q, h in P], 14, 60), turn=T)
        add(m, b([(.30, -.92), (.72, -.72), (.98, -.24)]), "wood", c, f); add(m, b([(1.04, -.24), (1.09, 0), (1.04, .24)]), "wood", SHELL, f); add(m, b([(.98, .24), (.72, .72), (.30, .92)]), "wood", c, f); el(m, (0, 0, r * 1.0), r * .36, OAK, "wood", 8, 4); el(m, (0, 0, -r * .95), r * .30, OAK, "wood", 8, 4)
        if i == 5:                                                            # a baby's rattle for a tail
            cy(m, .045, .045, .22, (0, .05, -.26), SHELL, turn=(78, 0, 0), n=8)
            for k in range(3): el(m, (0, .10 + k * .05, -.40 - k * .145), np.array([1, 1, .72]) * (.165 - k * .032), (CORAL, SHELL, CORAL)[k], "wood", 11, 6)
# --- Pricklepot --------------------------------------------------------------------------------------------------------------------------------
GR, PK = "5FA866", "EE86AE"
@piece("toy_d_pot", 1500)
def pot(m):
    n = 18; f = grade(0, .7, .70); add(m, rev([(0, .08), (.35, .08), (.50, .56)], n, 45), "clay", CLAY, f); add(m, rev([(.565, .54), (.60, .58), (.62, .70), (.58, .74), (.50, .73), (.48, .67), (0, .69)], n, 45), "clay", "D67450", lambda v: np.where(np.hypot(v[:, 0], v[:, 2]) < .5, .62, 1.0))
    a = np.arange(17) * TAU / 16; R = lambda y: .345 + .312 * (y - .08) + .012; ys = np.where(np.arange(17) % 2 == 0, .26, .43); add(m, ribbon(np.c_[np.sin(a) * R(ys), ys, np.cos(a) * R(ys)], np.c_[np.sin(a), -.2 + 0 * a, np.cos(a)], .05), "clay", SHELL)
    for s in (1, -1): el(m, (s * .24, .07, .17), (.18, .11, .26), "8F452F", n=10, rows=5)
    for k in range(5): el(m, (np.sin(k * 1.3) * .44, .74, np.cos(k * 1.3) * .44), (.07, .045, .07), SHELL, "clay", 7, 4)
@piece("toy_d_cactus", 2600)
def cactus(m):
    n = 9; w = flutes(n, .13); P = [(.34, -.02, w), (.46, .16, w), (.50, .48, w), (.45, .82, w), (.27, 1.05, w), (0, 1.11, None)]; me = skin([loop(r, y, 2 * n if r else 1, q, turn=TAU / 36) for r, y, q in P], 150); an = np.arctan2(me[0][:, 0], me[0][:, 2]) - TAU / 36
    s_ = (.70 + .30 * step(0, .8, me[0][:, 1])) * np.where((np.round(an * n * 2 / TAU).astype(int) % 2 != 0) & (me[0][:, 1] < 1.08), .78, 1.0); add(m, me, "felt", GR, lambda _: s_)
    el(m, (0, .56, .20), (.37, .34, .315), "79BE78", n=14, rows=8, lo=.86); face(m, [((s * .165, .64, .485), (s * .36, .2, 1)) for s in (1, -1)], .056, "2F6B45", -12, 2.0, 1.7); smile(m, (0, .455, .497), .075, (0, -.2, 1), -.5, .02); cheeks(m, .24, .51, .445, .055, PK, .8)
    P = []; [pin(P, (np.sin(a) * .47, y, np.cos(a) * .47), (np.sin(a), .25, np.cos(a)), .16, .052) for a, y in ((.95, .75), (1.5, .35), (2.3, .72), (3.0, .38), (3.7, .75), (-1.0, .30), (-1.5, .70), (.85, .22))]; heads = P[::2]
    add(m, merged(heads[::2]), "ceramic", CORAL); add(m, merged(heads[1::2]), "ceramic", SUN); add(m, merged(P[1::2]), "brass", BRASS); bloom(m, (0, 1.10, 0), .36, PK, (0, 1, .12), 7); bloom(m, (0, 1.14, 0), .22, "F9BFD3", (0, 1, .12), 6)
for s_ in (1, -1):
    @piece("toy_d_cactus_arm%d" % s_, 500)
    def cactus_arm(m, s=s_): tb(m, [(-s * .06, 0, 0), (s * .14, -.02, 0), (s * .28, .06, 0), (s * .31, .28, 0), (s * .29, .46, 0)], [.13, .15, .17, .165, .09], GR, n=9, steps=2, lo=.74); el(m, (s * .29, .47, 0), .09, GR, n=8, rows=4); bloom(m, (s * .29, .54, 0), .13, PK, (0, 1, .1), 5); P = []; pin(P, (s * .38, .26, .10), (s, .2, .8), .11, .042); add(m, merged(P), "brass", BRASS)
@piece("toy_d_burr", 400)
def burr(m):
    el(m, (0, 0, 0), .21, "B9CF63", "felt", 10, 6)
    for w in ((0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (1, 1, 1), (-1, -1, 1), (1, -1, -1), (-1, 1, -1)): d = np.array(w, float); d /= np.linalg.norm(d); add(m, stick(d * .14, d * .39, .062, 5, .006), "wood", SHELL)
# --- Rocking Camel ------------------------------------------------------------------------------------------------------------------------------------
WD, LT, MN = "D99A58", "F3D5A4", "93532F"
@piece("toy_d_camel", 4200)
def camel(m):
    a = np.linspace(-.80, .80, 13)
    for s in (1, -1):
        p = np.c_[0 * a + s * .36, 1.62 - np.cos(a) * 1.53, np.sin(a) * 1.53]; q = np.concatenate([np.c_[p[:, 0] + dx, 1.62 - np.cos(a) * (1.53 + dr), np.sin(a) * (1.53 + dr)][None] for dx, dr in ((-.07, -.08), (.07, -.08), (.07, .08), (-.07, .08))]); k = len(a); t = []
        for j in range(4):
            for i in range(k - 1): u, v_ = j * k + i, (j + 1) % 4 * k + i; t += [(u, v_, v_ + 1), (u, v_ + 1, u + 1)]
        t += [(0, 2 * k, k), (0, 3 * k, 2 * k), (k - 1, 2 * k - 1, 3 * k - 1), (k - 1, 3 * k - 1, 4 * k - 1)]; me = soften(q.reshape(-1, 3), np.array(t), 40); e = me[0][me[2]]; out = (np.cross(e[:, 1] - e[:, 0], e[:, 2] - e[:, 0]) * (e.mean(1) - [s * .36, 0, 0]) * (1, 0, 0)).sum(1).sum(); me = me if out > 0 else (me[0], -me[1], me[2][:, ::-1])
        add(m, me, "wood", TEAL, grade(0, .5, .80)); [el(m, p[j] * (1, 1, 1) + (0, .02, 0), .115, SUN, "wood", 9, 5) for j in (0, 12)]
        for z in (-.36, .40): tb(m, [(s * .27, .80, z * .9), (s * .31, .50, z), (s * .355, .20, z * 1.1)], [.16, .115, .13], WD, "wood", 9, lo=.76); el(m, (s * .36, .20, z * 1.12), (.15, .095, .18), MN, "wood", 9, 5)
    for z in (-.92, .92): cy(m, .055, .055, .80, (0, .36, z), SUN, turn=(0, 0, 90), n=8)
    f = join(ball((0, .92, 0), (.43, .36, .64)), ball((0, 1.28, -.32), (.24, .30, .23)), ball((0, 1.28, .27), (.24, .30, .23)), k=.12); blob(m, f, (-.55, .45, -.75), (.55, 1.7, .75), .078, WD, "wood"); el(m, (0, .75, .02), (.34, .24, .52), LT, "wood", 12, 6)
    [el(m, (0, 1.53, z), (.17, .12, .16), MN, "plush", 9, 5) for z in (-.32, .27)]
    for i, c in enumerate((CORAL, SHELL, TEAL, SUN, CORAL)):                       # the blanket, stripe by stripe over the back
        for s in (1, -1): bx(m, (.055, .135, .46), (s * (.435 + .008 * i), 1.17 - i * .118, -.02), c, "knit", .015, (0, 0, s * 4))
    bx(m, (.90, .06, .40), (0, 1.235, -.02), CORAL, "knit"); [el(m, (s * .475, .60, -.19 + k * .115), (.035, .075, .035), SHELL, "knit", 6, 4) for s in (1, -1) for k in range(4)]
    tb(m, [(0, 1.0, -.60), (0, .90, -.76), (0, .74, -.80)], [.05, .04, .04], WD, "wood", 6); el(m, (0, .65, -.81), (.085, .16, .085), MN, "plush", 7, 5); thread(m, f, [(0, .92 + .0 * t, .66) for t in (0, 1)], .05)if 0 else None
@piece("toy_d_camel_head", 2800)
def camel_head(m):
    f = join(pill((0, .02, .08), (0, .44, .44), .20, .155), pill((0, .44, .44), (0, .82, .50), .155, .17), ball((0, .90, .55), (.27, .25, .29)), k=.07); blob(m, f, (-.35, -.25, -.2), (.35, 1.2, .95), .062, WD, "wood"); el(m, (0, .77, .84), (.235, .185, .25), LT, "wood", 13, 7, lo=.82)
    [el(m, (s * .085, .85, 1.055), (.026, .036, .02), INK, "wood", 6, 4) for s in (1, -1)]; smile(m, (0, .705, 1.075), .11, (0, -.1, 1), .30, .018); cheeks(m, .222, .775, .93, .045, out=3)
    face(m, [((s * .185, .985, .758), (s * .62, .22, 1)) for s in (1, -1)], .054, MN, -16, 1.75, 2.0, thick=.6)                                  # heavy lids: it has all day
    for s in (1, -1): el(m, (s * .27, 1.06, .44), (.065, .13, .055), WD, "wood", 8, 5, (0, 0, -s * 38))
    for k in range(3): el(m, ((k - 1) * .11, 1.14 - .02 * abs(k - 1), .54 - .02 * k), (.12, .10, .12), MN, "plush", 8, 5)
    ri(m, .245, .028, (0, .80, .70), CORAL, "knit", 16, 5, (83, 0, 0), (1, 1, .86)); ri(m, .185, .035, (0, .46, .46), TEAL, "knit", 14, 5, (8, 0, 0)); el(m, (0, .37, .655), .085, BRASS, "brass", 9, 5); cy(m, .10, .10, .02, (0, .345, .655), INK, "wood", 8)
# --- Sand Turret and loose sand ---------------------------------------------------------------------------------------------------------------------------
@piece("toy_d_tower", 1600)
def turret(m):
    dune(m, (0, 0, 0), .92, .86, .20, 7, 5, 15); tower(m, (0, 0, 0), .68, .50, 1.15, teeth=6, ribs=7, turn=TAU / 28); face(m, [((s * .20, .76, .555), (s * .3, .22, 1)) for s in (1, -1)], .070, DARK, 20, 2.0, 1.7); smile(m, (0, .50, .605), .14, (0, .2, 1), -.4, .026); cheeks(m, .32, .56, .515, .065, "EE9A74", .6)
    shell(m, (0, .20, .70), .14, BLUSH, (0, .3, 1), 5); flag(m, (-.3, 1.12, -.3), .85, CORAL)
@piece("toy_d_sandball", 400)
def sandball(m): me, d = pom((0, 0, 0), .44, "big", .12, 1.0, (10, 20, 0), .76, under=-2); add(m, me, "felt", DAMP, lambda _: d)
@piece("toy_d_mound", 400)
def mound(m): dune(m, (0, -.02, 0), 1.06, 1.0, .46, 8, 6, 20, ridge=.055)
