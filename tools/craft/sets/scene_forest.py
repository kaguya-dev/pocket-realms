"""The forest's scenery, light. Foliage, petals and grass are nearly white ("felt" or "plush" in tree_*, bush, flower_*, tuft) and
take the palette's colour as a multiplier; everything that keeps its colour in those pieces is "wood" or "knit"."""
from scene_forest_kit import *
from shapes import _len
LEAF = "FFFFFF"
def leaf(m, me, shade, mat="felt"): return add(m, me, mat, LEAF, shade if callable(shade) else (lambda v: shade))

# --- Trees: modelled at size 4.2 (the middle of 3.4 to 5.0) -------------------------------------------
def scallop(n, deep, drop, per=3):
    """n round lobes, per points each: the first of them lies in the fold."""
    def w(a):
        f = np.round(a * n * per / TAU).astype(int) % per == 0; return np.where(f, 1 - deep, 1.0), np.where(f, drop, 0.0)
    return w
def skirt(m, y, R, h, lobes, turn, top=0.0, dark=.70):
    w = scallop(lobes, .13, R * .10); hem, up = loop(R, y, lobes * 3, w, turn=turn), loop(R * .55, y + h * .46, lobes, turn=turn + TAU / lobes / 2)
    me = skin([hem, loop(R * .97, y + R * .11, lobes * 3, w, turn=turn), up, loop(top, y + h, lobes, turn=turn + TAU / lobes / 2)], 85)
    fold = lambda v: np.abs(((np.arctan2(v[:, 0], v[:, 2]) - turn) * lobes / TAU + .5) % 1 - .5) * 2     # 0 in a fold, 1 on a lobe
    leaf(m, me, lambda v: (dark + (1.0 - dark) * step(y - .1, y + h * .8, v[:, 1])) * (1 - .16 * step(.6, 0, fold(v)) * step(y + h * .5, y, v[:, 1])))
    edge = loop(R * .97, y + R * .11, lobes * 3, w, turn=turn); out = []
    for k in range(lobes):
        a, b, u = edge[k * 3 + 1], edge[k * 3 + 2], up[k]; n = np.cross(b - a, u - a); n /= np.linalg.norm(n); p = a * .72 + u * .28; q = b * .72 + u * .28; out.append(ribbon([p * .9 + q * .1 + n * .015, q * .9 + p * .1 + n * .015], n, .06))
        for a, b in ((edge[k * 3], a), (b, edge[(k * 3 + 3) % len(edge)])):          # the sides of the lobe
            w_ = up[k]; n = np.cross(b - a, w_ - a); n /= np.linalg.norm(n); p = a * .72 + w_ * .28; q = b * .72 + w_ * .28; out.append(ribbon([p * .85 + q * .15 + n * .02, q * .9 + p * .1 + n * .02], n, .06))
    add(m, merged(out), "wood", "FFF3DC")
def star(m, y, r, color="FFC53D"):
    o = outline("star", r, 5, .5); front = fan(np.c_[o, np.zeros(10)], (0, 0, r * .32)); add(m, placed(merged([front, placed(front, turn=(0, 180, 0))]), (0, y, 0), (-62, 0, 0)), "wood", color)
@piece("scene_forest_tree_a", 500)
def fir(m):
    spool(m, .30, .62, RED, 7)
    for k, (y, R, h, n) in enumerate(((.50, 1.20, 1.75, 8), (1.55, .93, 1.55, 7), (2.60, .66, 1.55, 6))): skirt(m, y, R, h, n, k * .4, .0 if k == 2 else .16)
    star(m, 4.24, .36)
@piece("scene_forest_tree_b", 500)
def cushion_tree(m):
    add(m, rev([(.17, -.1), (.13, 1.3)], 6), "wood", STICK, grade(-.2, .8)); add(m, rev([(.36, 0), (.30, .14), (0, .16)], 8), "wood", TEAL); n = 7
    w = lambda deep: lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1 - deep, 1.0), 0)
    prof = [(.0, 1.02, 0), (.62, .98, .10), (1.18, 1.35, .17), (1.36, 1.95, .19), (1.14, 2.75, .19), (.66, 3.55, .16), (.20, 4.02, .0), (0, 4.05, 0)]
    me = skin([loop(r, y, n * 2, w(d)) for r, y, d in prof], 95); R = lambda v: np.hypot(v[:, 0], v[:, 2]); big = lambda y: np.interp(y, [q[1] for q in prof], [q[0] for q in prof])
    leaf(m, me, lambda v: (.76 + .24 * step(.9, 3.2, v[:, 1])) * np.where((R(v) < big(v[:, 1]) * .93) & (v[:, 1] < 3.9) & (v[:, 1] > 1.2), .74, 1.0))
    rows = [loop(r, y, n * 2, w(d)) for r, y, d in prof]; out = []
    for k in range(n):                                          # a seam stitched across every fold
        for j in (3, 4):
            a, b = rows[j][2 * k], rows[j + 1][2 * k]; o = np.array([a[0], 0, a[2]]); o /= np.linalg.norm(o); s = np.cross((0, 1, 0), o)
            for t in (.25, .75): p = a + (b - a) * t + o * .07; out.append(ribbon([p - s * .12, p + s * .12], o, .05))
    add(m, merged(out), "wood", "FFF3DC"); button(m, (0, 4.0, 0), .27, "button_gold", 12, .28)
@piece("scene_forest_tree_c", 500)
def pom_tree(m):
    pencil(m, 1.9, .17, "F0B52F", tip=False); add(m, rev([(.30, 0), (.30, .16), (0, .18)], 7), "wood", RED)
    B = [((0, 2.60, 0), 1.16, "big", .92, 1.0), ((.86, 1.98, .42), .66, "small", .95, .90), ((-.84, 2.16, -.18), .62, "small", .95, .97), ((-.05, 3.60, .12), .66, "big", .95, 1.0)]
    for c, r, n, s, t in B: me, d = pom(c, r, n, .10, s, (20, 50 * r, 10), .84, [q[:2] for q in B if q[0] != c], -.35); leaf(m, me, d * t, "plush")
@piece("scene_forest_tree_d", 500)
def stack_tree(m):
    spool(m, .30, .55, TEAL, 7); add(m, rev([(.10, .5), (.10, 1.4)], 5), "wood", STICK)
    for k, (y, R, h, n) in enumerate(((1.10, 1.32, .95, 9), (1.92, 1.05, .88, 8), (2.66, .80, .78, 7), (3.30, .52, .62, 6))):
        w = lambda deep: lambda a, n=n: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1 - deep, 1.0), 0); t = k * .35
        me = skin([loop(R * .5, y, n, turn=t + TAU / n / 2), loop(R * .95, y + h * .26, n * 2, w(.15), turn=t), loop(R * .95, y + h * .62, n * 2, w(.15), turn=t), loop(R * .42, y + h, n, turn=t + TAU / n / 2)] + [np.array([[0, y + h * 1.03, 0]])], 100)
        leaf(m, me, lambda v, y=y, h=h, R=R, k=k: (.70 + .06 * k + (.30 - .06 * k) * step(y, y + h * .8, v[:, 1])) * np.where(np.hypot(v[:, 0], v[:, 2]) < R * .86, .88, 1))
    add(m, rev([(.10, 3.85), (.20, 4.02), (.20, 4.14), (0, 4.30)], 7, 80), "wood", GOLD)

# --- Small plants ------------------------------------------------------------------------------------
@piece("scene_forest_bush", 200)
def bush(m):
    B = [((0, .34, 0), .50, 1.0, "big"), ((.43, .21, .12), .35, .90, "small"), ((-.38, .21, .20), .33, .97, "small")]
    for c, r, t, n in B: me, d = pom(c, r, n, .12, .88, (15, 70 * r, 0), .76, [q[:2] for q in B if q[0] != c], -.10); leaf(m, me, d * t, "plush")
    f = join(ball((0, .34, 0), (.51, .46, .51)), ball((.43, .21, .12), .35), ball((-.38, .21, .20), .33)); add(m, merged([spot(f, c, .09, 8, .03, .02) for c in ((-.06, .74, .22), (.50, .40, .36))]), "wood", CREAM)
arc = lambda *p, n=30: curve(p, n)
@piece("scene_forest_rock_a", 200)
def rock_a(m): pebbles(m, [((-.05, .12, 0), (.62, .24, .54), 12), ((.50, .09, .28), (.24, .17, .22), 8)], "B9A8CC", arc((-.5, .2, .25), (-.1, .3, .3), (.30, .3, .1), (.42, .25, -.2)))
@piece("scene_forest_rock_b", 200)
def rock_b(m): pebbles(m, [((-.14, .26, -.03), (.50, .38, .46), 12), ((.42, .14, .20), (.27, .22, .26), 8)], "A99BC6", arc((-.55, .4, .2), (-.3, .62, .2), (.0, .62, .15), (.2, .5, .1)))
@piece("scene_forest_rock_c", 200)
def rock_c(m): pebbles(m, [((-.10, .42, -.10), (.50, .52, .48), 11), ((.40, .20, .24), (.33, .28, .31), 8), ((-.46, .11, .32), (.24, .18, .22), 7)], "C2AFD0", arc((-.5, .55, .2), (-.25, .85, .2), (.05, .85, .15), (.28, .6, .15)))
@piece("scene_forest_rock_d", 200)
def rock_d(m): pebbles(m, [((.05, .58, -.02), (.40, .24, .37), 9), ((0, .22, 0), (.62, .29, .55), 10)], "B0A2CC", arc((-.3, .6, .2), (0, .75, .25), (.25, .72, .2), (.4, .6, 0)))
def stem(m, h=.3): v = np.array([(-.03, 0, 0), (.03, 0, 0), (0, h, 0), (0, 0, -.03), (0, 0, .03)], float); m.add((v, np.tile((0, 1.0, 0), (5, 1)), np.array([(0, 1, 2), (3, 4, 2)])), "wood", "7FBF4A")
@piece("scene_forest_flower_a", 60)
def daisy(m):
    stem(m); v, t = [], []
    for k in range(5):
        a = TAU * k / 5; w = np.array([np.sin(a), 0, np.cos(a)]); s = np.array([w[2], 0, -w[0]]); b = len(v); v += [(0, .30, 0), *(w * .13 - s * .10 + (0, .33, 0), w * .235 - s * .045 + (0, .345, 0), w * .235 + s * .045 + (0, .345, 0), w * .13 + s * .10 + (0, .33, 0))]; t += [(b, b + 1, b + 2), (b, b + 2, b + 3), (b, b + 3, b + 4)]
    v = np.array(v, float); leaf(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), lambda v: .80 + .20 * step(.02, .14, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.07, .325), (.055, .37), (0, .385)], 6, 90), "wood", GOLD)
@piece("scene_forest_flower_b", 60)
def bell(m):
    stem(m, .28); w = lambda a: (np.where(np.round(a * 12 / TAU).astype(int) % 2 == 0, .72, 1.0), np.where(np.round(a * 12 / TAU).astype(int) % 2 == 0, .0, .03))
    leaf(m, skin([loop(.0, .27, 1), loop(.21, .35, 12, w)], 100), lambda v: .78 + .22 * step(.02, .15, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.075, .315), (.075, .345), (0, .36)], 6, 50), "wood", "FFF3DC")
@piece("scene_forest_tuft", 20)
def tuft(m):
    v, t, c = [], [], []
    for i in range(5):
        a = i * 1.9; w = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-w[2], 0, w[0]]); h = .30 + .05 * i; b = len(v); v += [w * .06 - s * .06, w * .06 + s * .06, w * .10 - s * .05 + (0, h * .55, 0), w * .10 + s * .05 + (0, h * .55, 0), w * .23 + (0, h, 0)]; c += [.84, .84, .94, .94, 1.0]
        t += [(b, b + 1, b + 3), (b, b + 3, b + 2), (b + 2, b + 3, b + 4)]
    v = np.array(v, float); add(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), "felt", LEAF, lambda _: np.array(c))
def toadstool(m, h, w, cap, sides=12, at=(0, 0, 0), lean=(0, 0, 0), pics=None):
    """Height, cap width, as LevelKit.mushroom makes them. The cap with its dots comes from the shared picture."""
    put_ = lambda q: placed(q, at, lean); y = h * .60; add(m, put_(rev([(w * .22, 0), (w * .15, h * .22), (w * .13, y + h * .06)], 8, 70)), "felt", "FFF0D8", lambda v: .80 + .2 * step(at[1], at[1] + h * .4, v[:, 1]))
    prof = [(w * .49, y), (w * .52, y + h * .08), (w * .44, y + h * .23), (w * .25, y + h * .345), (0, y + h * .39)]
    add(m, put_(rev([(w * .12, y + h * .09), (w * .49, y)], sides, 60)), "felt", "F3C9A8"); me = rev(prof, sides, 85); one = (put_(me), cap_uv(cap, me, prof))
    if pics is None: pictured(m, [one], "felt")
    else: pics.append(one)
@piece("scene_forest_mushroom_red", 200)
def shroom_red(m): toadstool(m, .5, .42, "cap_red")
@piece("scene_forest_mushroom_gold", 200)
def shroom_gold(m): toadstool(m, .5, .42, "cap_gold")

# --- Things people made ------------------------------------------------------------------------------
@piece("scene_forest_stone_a", 100)
def stone_a(m): button(m, (0, -.03, 0), .44, "button_cream", 18, .22)
@piece("scene_forest_stone_b", 100)
def stone_b(m): button(m, (0, -.03, 0), .44, "button_salmon", 18, .22)
@piece("scene_forest_fence_post", 100)
def fence_post(m):
    pencil(m, 1.04, .13, GOLD, 6); add(m, rev([(.155, .52), (.155, .72)], 6, 70), "wood", RED)
@piece("scene_forest_fence_rail", 100)
def fence_rail(m):
    for y, c in ((.62, "FFE6BE"), (.30, "F6D3A0")): add(m, placed(popsicle(1.0, .17, .045, 4), (0, y, 0), (0, 90, 0)), "wood", c)
@piece("scene_forest_lamp", 350)
def lamp(m):
    spool(m, .30, .42, TEAL, 8); add(m, rev([(.075, .4), (.075, 1.78)], 6), "wood", STICK); add(m, rev([(.11, 1.0), (.11, 1.16)], 6), "wood", RED)
    add(m, rev([(.06, 1.72), (.26, 1.84), (.26, 1.93), (0, 1.93)], 8), "brass", GOLD); add(m, rev([(.13, 1.92), (.24, 2.06), (.23, 2.22), (.12, 2.38)], 8, 90), "glow", "FFE08A")
    w = scallop(8, .10, .05, 2); add(m, skin([loop(.20, 2.42, 8), loop(.42, 2.31, 16, w), loop(.40, 2.38, 16, w), loop(.20, 2.58, 8), loop(0, 2.68, 1)], 85), "felt", RED, grade(2.2, 2.6, .8)); add(m, rev([(.06, 2.62), (.09, 2.70), (0, 2.80)], 6, 90), "brass", GOLD)
@piece("scene_forest_pinwheel_stick", 60)
def pin_stick(m):
    rows = [(.05, y) for y in np.linspace(0, 1.5, 7)]
    for k in range(6): add(m, rev(rows[k:k + 2], 5, 60), "wood", RED if k % 2 else CREAM)
def pin_wheel(m, a, b):
    for k in range(4):
        r = (0, 0, 90 * k); c = (a, b)[k % 2]
        back = np.array([(0, 0, 0), (.60, 0, .0), (.60, .30, .02), (.34, .34, .05)], float); add(m, placed(both_sides(soften(back, np.array([(0, 1, 2), (0, 2, 3)]), 60)), turn=r), "paper", c, lambda v: np.full(len(v), .80))
        fold = np.array([(.60, .0, .0), (.62, .31, .03), (.40, .16, .17), (.05, .03, .09)], float); add(m, placed(both_sides(soften(fold, np.array([(0, 1, 2), (0, 2, 3)]), 60)), turn=r), "paper", c)
    add(m, placed(rev([(.11, 0), (.10, .03), (0, .045)], 10, 80), (0, 0, .09), (90, 0, 0)), "wood", GOLD)
@piece("scene_forest_pinwheel_a", 120)
def pin_a(m): pin_wheel(m, RED, CREAM)
@piece("scene_forest_pinwheel_b", 120)
def pin_b(m): pin_wheel(m, TEAL, GOLD)
@piece("scene_forest_pinwheel_c", 120)
def pin_c(m): pin_wheel(m, PINK, CREAM)
@piece("scene_forest_sign_post", 80)
def sign_post(m): pencil(m, 1.98, .10, TEAL, 6)
@piece("scene_forest_sign_board", 60)
def sign_board(m):
    add(m, brick((1.0, .86, .16), (0, 1.35, 0), 0), "wood", DWOOD); add(m, brick((1.0, .68, .22), (0, 1.35, 0), 0), "wood", CREAM)
@piece("scene_forest_sign_end", 120)
def sign_end(m):
    a = np.linspace(-np.pi / 2, np.pi / 2, 5); add(m, placed(plate(np.r_[[(0, -.43)], np.c_[.02 + .20 * np.cos(a), .43 * np.sin(a)][1:-1], [(0, .43)]], .08), (0, 1.35, 0)), "wood", DWOOD)
    add(m, placed(plate(np.r_[[(0, -.34)], np.c_[.01 + .13 * np.cos(a), .34 * np.sin(a)][1:-1], [(0, .34)]], .11), (0, 1.35, 0)), "wood", CREAM)
    for z in (1, -1): add(m, fan([(.055 + .035 * np.cos(t) * z, 1.35 + .035 * np.sin(t), .118 * z) for t in np.arange(6) * TAU / 6], (.055, 1.35, .125 * z)), "wood", RED)
@piece("scene_forest_bridge_plank_a", 60)
def plank_a(m): add(m, placed(popsicle(3.2, .52, .08, 5), turn=(-90, 0, 0)), "wood", "F2BE78")
@piece("scene_forest_bridge_plank_b", 60)
def plank_b(m): add(m, placed(popsicle(3.2, .52, .08, 5), turn=(-90, 0, 0)), "wood", "E3A15C")
@piece("scene_forest_bridge_plank_ruler", 100)
def plank_ruler(m):
    add(m, brick((3.2, .16, .50), cut=0), "wood", GOLD); out = [ribbon([(x, .086, .25), (x, .086, .25 - (.24 if k % 4 == 0 else .13))], (0, 1, 0), .045) for k, x in enumerate(np.linspace(-1.44, 1.44, 17))]; add(m, merged(out), "wood", "7A4A34")
@piece("scene_forest_bridge_post", 120)
def bridge_post(m):
    add(m, rev([(.13, -.5), (.13, .72)], 7), "wood", RED); add(m, rev([(.16, .38), (.16, .52)], 7), "wood", CREAM); add(m, rev([(.16, .78), (.16, .92)], 7), "wood", CREAM); add(m, rev([(.13, .72), (.13, 1.02)], 7), "wood", RED); add(m, rev([(.10, 1.0), (.21, 1.10), (.21, 1.20), (0, 1.34)], 7, 85), "wood", GOLD)
def sagging(m, long, sag, r, color, steps, sides=4):
    z = np.linspace(-.5, .5, steps + 1); t = z + .5; p = np.c_[0 * z, -sag * 4 * t * (1 - t), z * long]; add(m, tube(p, [r], sides, crease=100), "knit", color); return lambda t: np.array([0, -sag * 4 * t * (1 - t), (t - .5) * long])
@piece("scene_forest_bridge_rope", 60)
def bridge_rope(m): sagging(m, 2.4, .16, .055, CREAM, 4)
@piece("scene_forest_bunting", 200)
def bunting(m):
    at = sagging(m, 8.2, .7, .035, CREAM, 8, 3)
    for j in range(1, 9):
        c = [RED, GOLD, TEAL, PINK, CREAM][j % 5]; p = at(j / 9.0); q = np.array([(0, .02, -.27), (0, .02, .27), (0, -.38, .16), (0, -.60, 0), (0, -.38, -.16)], float); v = q + p
        add(m, both_sides((v, np.tile((1.0, 0, 0), (5, 1)), np.array([(0, 1, 2), (0, 2, 4), (4, 2, 3)]))), "felt", c); a = p + (0, -.06, 0); add(m, both_sides(ribbon([a + (.012, 0, .22), a + (.012, 0, -.22)], (1, 0, 0), .05)), "felt", "FFF6E3" if c != CREAM else RED)

# --- Far away: clouds at size 3.75, homes of the islets at 2.6 ------------------------------------------
def cloud(m, balls, h):
    f = join(*[ball(c, r) for c, r in balls], k=1.1); lo = np.min([np.array(c) - r for c, r in balls], 0); hi = np.max([np.array(c) + r for c, r in balls], 0); me = mesh(f, lo, hi, h)
    w = np.stack([np.exp(-2.5 * ball(c, r)(me[0])) for c, r in balls]); d = sum(q[:, None] * (me[0] - c) / np.square(r) for q, (c, r) in zip(w / w.sum(0), balls)); d /= _len(d)[:, None]
    add(m, round_off(me, d, .6), "plush", "FFF4EC", lambda v: .84 + .16 * step(lo[1], hi[1] * .6, v[:, 1]))
@piece("scene_forest_cloud_big", 200)
def cloud_big(m): cloud(m, [((-.3, .7, 0), (3.1, 2.6, 2.9)), ((-4.0, -.6, .2), (2.6, 2.0, 2.4)), ((3.7, -.3, -.2), (2.8, 2.3, 2.5))], 1.95)
@piece("scene_forest_cloud_small", 200)
def cloud_small(m): cloud(m, [((-.7, .4, 0), (2.7, 2.4, 2.6)), ((2.4, -.6, .2), (2.1, 1.8, 2.0))], 1.6)
def window(m, c, n, r, sides=8):
    n = np.array(n, float); g = lambda q: facing(placed(q, turn=(90, 0, 0)), c, n); add(m, g(rev([(r + .09, 0), (r + .09, .07), (r, .09), (r, .02)], sides, 40)), "wood", DWOOD); add(m, g(rev([(r, .03), (0, .03)], sides)), "glow", "FFC45C")
    add(m, facing(merged([ribbon([(-r, 0, .06), (r, 0, .06)], (0, 0, 1), r * .22), ribbon([(0, -r, .062), (0, r, .062)], (0, 0, 1), r * .22)]), c, n), "wood", DWOOD)
def arch(w, h, n=6): a = np.linspace(0, np.pi, n); return np.r_[[(-w / 2, 0), (w / 2, 0)], np.c_[np.cos(a) * w / 2, h - w / 2 + np.sin(a) * w / 2]]
def door(m, c, w, h, turn=0, deep=.3, color="C97B3F"):
    g = lambda q: placed(q, c, (0, turn, 0)); add(m, g(placed(plate(arch(w * 1.3, h * 1.12), deep), (0, 0, -deep))), "wood", DWOOD); add(m, g(placed(plate(arch(w, h), .03), (0, .0, .02))), "wood", color)
    add(m, g(merged([ribbon([(x, .04, .058), (x, h * .8, .058)], (0, 0, 1), w * .05) for x in (-w * .18, w * .18)])), "wood", "7A4526"); add(m, g(placed(rev([(w * .07, 0), (w * .07, .04), (0, .07)], 6, 80), (w * .33, h * .45, .05), (90, 0, 0))), "wood", GOLD)
@piece("scene_forest_home_a", 700)
def home_a(m):                                                 # a cup turned over, with a felt hat for a roof
    add(m, rev([(.98, 0), (1.0, .06), (.92, .14), (.86, .8), (.68, 1.38), (.60, 1.45)], 16, 60), "ceramic", CREAM, grade(0, .7, .86)); add(m, rev([(.905, .30), (.898, .44)], 16), "ceramic", TEAL)
    w = scallop(8, .10, .08, 2); add(m, skin([loop(.6, 1.42, 8), loop(1.02, 1.22, 16, w), loop(.98, 1.32, 16, w), loop(.52, 1.86, 8), loop(0, 2.30, 1)], 85), "felt", RED, grade(1.1, 1.9, .78)); add(m, rev([(.07, 2.2), (.13, 2.33), (0, 2.46)], 7, 90), "wood", GOLD)
    door(m, (0, 0, .94), .46, .82, deep=.12); window(m, (.60, .86, .62), (.72, .12, .69), .13); window(m, (-.60, .86, .62), (-.72, .12, .69), .13)
    add(m, tube([(-.80, 1.12, -.1), (-1.22, 1.10, -.1), (-1.30, .66, -.1), (-.86, .45, -.1)], [.09], 6, 7), "ceramic", TEAL)
@piece("scene_forest_home_b", 700)
def home_b(m):                                                 # a milk carton with a folded top
    add(m, brick((1.62, 1.9, 1.62), (0, .95, 0), .06), "paper", CREAM); add(m, brick((1.68, .30, 1.68), (0, .42, 0), 0), "paper", BLUE)
    P = np.array([(-.86, 1.86, .86), (.86, 1.86, .86), (.86, 1.86, -.86), (-.86, 1.86, -.86), (-.86, 2.80, 0), (.86, 2.80, 0)], float); add(m, soften(P, np.array([(0, 1, 5), (0, 5, 4), (2, 3, 4), (2, 4, 5), (1, 2, 5), (3, 0, 4)]), 30), "paper", RED); add(m, brick((1.72, .40, .10), (0, 2.95, 0), 0), "paper", "F3ECDD")
    s = np.array([0, .86, .94]); s /= np.linalg.norm(s)
    for z in (1, -1): add(m, merged([ribbon([np.array((x, 1.95, .80 * z)) + s * (1, 1, z) * .02, np.array((x, 2.72, .095 * z)) + s * (1, 1, z) * .02], s * (1, 1, z), .15) for x in (-.55, 0, .55)]), "paper", "FFF6E3")
    door(m, (-.2, 0, .82), .5, .95, deep=.10); window(m, (.46, 1.25, .81), (0, 0, 1), .16); window(m, (.81, 1.2, 0), (1, 0, 0), .18); add(m, placed(rev([(.14, 0), (.14, .75), (.18, .78), (.18, .86), (0, .86)], 7), (.45, 2.25, -.45)), "wood", TEAL)
from scene_forest_marks import *
from scene_forest_view import *
