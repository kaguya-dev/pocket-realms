"""The seven landmarks of The Whispering Stacks, the reading corner, the unwritten book, the home island and the islets."""
from scene_library_kit import *
from shapes import _len
import scene_library_kit as Q
def oval_eyes(m, c, r=.06, gap=.13): add(m, merged([placed(fan(np.c_[np.cos(np.arange(8) * TAU / 8) * r, np.sin(np.arange(8) * TAU / 8) * r * 1.5, np.zeros(8)], (0, 0, .01)), np.array(c, float) + (s * gap, 0, 0)) for s in (-1, 1)]), "glow", "FFD45A")
def star_on(m, r, pos, turn=(0, 0, 0), color=BRASS, mat="brass"): add(m, placed(fan(np.c_[outline("star", r, 5, .5), np.zeros(10)], (0, 0, r * .2)), pos, turn), mat, color)
def pillar(m, prof, pos, color=WALNUT, sides=10, mat="wood"): add(m, placed(rev(prof, sides, 60), pos), mat, color)
@piece("scene_library_globe", 1500)
def globe(m):
    pillar(m, [(1.5, 0), (1.56, .16), (1.32, .30), (.62, .40), (.48, .52)], (0, 0, 0), WALNUT, 16); pillar(m, [(1.45, .155), (1.60, .16), (1.60, .22), (1.45, .24)], (0, 0, 0), BRASS, 16, "brass"); pillar(m, [(.30, .5), (.20, .66), (.30, .84), (.18, 1.02), (.14, 1.1)], (0, 0, 0), BRASS, 10, "brass")
    a = np.linspace(.41, .41 + np.pi, 18); add(m, tube(np.c_[-np.sin(a) * 1.74, 2.62 + np.cos(a) * 1.74, 0 * a], [.10], 6, crease=100), "brass", BRASS); add(m, merged([placed(rev([(0, -.16), (.13, 0), (0, .16)], 7, 100), (-np.sin(b) * 1.74, 2.62 + np.cos(b) * 1.74, 0)) for b in (.41, .41 + np.pi)]), "brass", BRASS)
    pile(m, (1.85, 0, .95), 3, (.85, .24, 1.05), 1); tent(m, .60, (-1.7, 0, 1.25), PINE, 20)
    shade(m, (2.35, 2.35, -.9), .62, .5, (0, 0, 8)); add(m, tube(curve([(2.0, 0, -1.2), (1.75, 1.6, -1.2), (2.0, 2.8, -1.05), (2.34, 2.92, -.92)], 9), [.06, .05], 6, crease=100), "brass", BRASS); pillar(m, [(.34, 0), (.32, .08), (.08, .16)], (2.0, 0, -1.2), BRASS, 10, "brass")
@piece("scene_library_globe_ball", 1100)
def globe_ball(m): Q_earth(m, 1.45, 22)
def Q_earth(m, r, s): from scene_library import earth; earth(m, r, s)
@piece("scene_library_ladder", 2600)
def ladder(m):
    case(m, 4.7, 4.3, 1.0, 4, (0, 0, -.9), 5, (.75, 1)); add(m, stick((-2.4, 3.72, .02), (2.4, 3.72, .02), .065, 6), "brass", BRASS); add(m, merged([brick((.1, .1, .5), (s * 2.2, 3.72, -.2), 0) for s in (-1, 1)]), "brass", BRASS); pile(m, (2.0, 0, 1.4), 4, (.85, .22, 1.05), 3); wax(m, (-1.75, 4.42, -.8), .75, .17); pile(m, (.9, 4.42, -.85), 2, (.75, .2, .7), 2)
@piece("scene_library_ladder_steps", 560)
def ladder_steps(m):
    """Leans back; its last rungs reach for nothing. A sock hangs from one of them."""
    R = (np.degrees(-.24), 0, 0); g = lambda q: placed(q, turn=R); add(m, g(merged([brick((.13, 6.9, .17), (s * .42, 3.4, 0), .02) for s in (-1, 1)])), "wood", OCHRE); add(m, g(merged([brick((.8, .10, .2), (0, .45 + i * .6, 0), 0) for i in range(11)])), "wood", "CF9A50"); add(m, merged([placed(rev([(0, -.06), (.16, -.06), (.16, .06), (0, .06)], 9), (s * .42, .15, .02), (0, 0, 90)) for s in (-1, 1)]), "brass", BRASS); add(m, g(merged([placed(rev([(0, 0), (.11, .04), (0, .22)], 6, 100), (s * .42, 6.84, 0)) for s in (-1, 1)])), "brass", BRASS)
    add(m, g(tube(curve([(-.12, 5.28, .14), (-.12, 4.9, .2), (-.06, 4.75, .32)], 5), [.10, .10, .08], 6, crease=100)), "knit", WINE)
@piece("scene_library_drawers", 3300)
def drawers(m):
    add(m, brick((4.4, 3.5, 1.3), (0, 1.95, -.7), .08), "wood", WALNUT, grade(0, 3.6, .74)); add(m, merged([brick((4.75, .28, 1.62), (0, 3.80, -.7), .08), brick((4.65, .34, 1.55), (0, .17, -.7), .06)]), "wood", "9A6240"); F, H, P, B, S = [], [], [], [], []
    for x in range(5):
        for y in range(4):
            o = {(1, 2): .8, (3, 1): 2.3, (4, 3): .5, (0, 0): .6}.get((x, y), 0.0); a = np.array([(x - 2) * .84, .75 + y * .8, -.05 + o]); F.append(brick((.76, .70, .12), a, .035)); P.append(brick((.40, .20, .03), a + (0, .13, .065), 0)); B += [brick((.47, .27, .02), a + (0, .13, .062), 0), placed(rev([(0, -.02), (.075, .05), (0, .13)], 6, 100), a + (0, -.16, .06), (90, 0, 0))]
            if o:
                S += [brick((.68, .08, o), a + (0, -.3, -o / 2), 0)] + [brick((.05, .45, o), a + (s * .33, -.12, -o / 2), 0) for s in (-1, 1)]
                for i in range(int(o / .16)): H.append((brick((.56, .5, .035), a + (.02 * np.sin(i * 5), .04 + .05 * abs(np.sin(i * 1.7)), -.14 - i * .16), 0, (-7, 0, 0)), (PAGE, OLD, PAGE, "8FB09A")[i % 4]))
    add(m, merged(F), "wood", "9A6240"); add(m, merged(S), "wood", WALNUT); add(m, merged(P), "paper", PAGE); add(m, merged(B), "brass", BRASS)
    for c in (PAGE, OLD, "8FB09A"): add(m, merged([q for q, k in H if k == c]), "paper", c)
    pillar(m, [(.34, 0), (.34, .06), (.28, .10), (.22, .30), (0, .38)], (1.2, 3.94, -.5), BRASS, 10, "brass"); wax(m, (-1.4, 3.94, -.7), .85, .20); oval_eyes(m, (.84 * 1, 1.72, 2.02), .05, .11)
    for i in range(4): sheet(m, .55, .42, (1.6 - i * .9, .03, 1.6 + .35 * (i % 2)), i * 63, (PAGE, OLD)[i % 2], 2)
@piece("scene_library_atlas", 2100)
def atlas(m):
    """A map so good that its mountains stand up."""
    L = (np.degrees(.5), 0, 0); R = euler(L); at = np.array([0, 1.75, 0]); on = lambda x, y, z: at + R @ np.array([x, y, z]); add(m, merged([brick((3.4, .3, 2.2), (0, .15, 0), .06), *[brick((.32, 1.7, 1.5), (s * 1.2, 1.0, -.1), .06) for s in (-1, 1)]]), "wood", WALNUT); add(m, placed(brick((5.0, .18, 3.6), (0, 0, 0), .05), on(0, -.28, 0), L), "wood", "9A6240"); add(m, placed(brick((5.0, .3, .16), (0, 0, 0), .04), on(0, -.14, 1.75), L), "brass", BRASS)
    opened(m, 4.8, at, L, "5C98A0", 0, WINE, 5); up = lambda q, x, z, y=.27: placed(q, on(x, y, z), L)
    for x, z, a, b in ((-1.35, -.45, .75, .5), (-1.0, .45, .5, .7), (-1.75, .55, .3, .35), (1.3, .3, .85, .6), (.95, -.7, .45, .35), (1.85, -.75, .3, .3)): w = lambda t: (1 + .10 * np.sin(t * 3 + x) + .06 * np.sin(t * 5), 0); add(m, up(rev([(1.06, -.08), (1.0, .015), (0, .02)], 12, 40, w, (a, b)), x, z), "paper", "D8B66C"); add(m, up(rev([(.90, .02), (.84, .05), (0, .055)], 12, 60, w, (a, b)), x, z), "felt", "6E9A54")
    for x, z, h in ((-1.4, -.45, .85), (-1.02, -.32, .55), (1.25, .2, 1.05), (1.68, .35, .66), (.88, .45, .52)):
        me = rev([(h * .46, .03), (h * .17, h * .66)], 5, 5); d = me[1][:, 0]; add(m, up(me, x, z), "paper", PINE, lambda v, d=d: .8 + .25 * step(-.3, .5, -d)); add(m, up(rev([(h * .20, h * .60), (0, h)], 5, 5), x, z), "paper", PAGE)
    add(m, merged([up(ribbon([(-.7 + i * .2, 0, .95 - .1 * np.sin(i)), (-.58 + i * .2, 0, .95 - .1 * np.sin(i + .6))], (0, 1, 0), .05), 0, 0, .29) for i in range(6)]), "clay", WINE)
    b = np.array([(-.40, .20, 0), (.40, .20, 0), (.20, -.08, .10), (-.20, -.08, .10), (.20, -.08, -.10), (-.20, -.08, -.10)]); add(m, up(both_sides(soften(b, np.array([(0, 3, 1), (3, 2, 1), (0, 1, 5), (5, 1, 4)]), 10)), .62, .85, .36), "paper", OCHRE); add(m, up(both_sides(soften(np.array([(-.24, .18, 0), (.24, .18, 0), (0, .74, 0), (0, .2, .12)]), np.array([(0, 3, 2), (3, 1, 2)]), 10)), .62, .85, .36), "paper", PAGE)
    star_on(m, .36, on(1.95, .30, 1.10), (-90 + L[0], 0, 0)); add(m, both_sides(ribbon([on(0, .1, 1.5), on(0, -.05, 1.95), on(.05, -.2, 2.0) + (0, -.6, 0), (.12, .3, 1.8)], (0, .5, 1), .34)), "felt", WINE)
@piece("scene_library_ink", 1300)
def ink(m):
    """One bottle, one elbow. The spill has made up its mind to look back."""
    a = lambda t, k: (1 + .10 * np.sin(t * 3 + k) + .06 * np.sin(t * 5 + 2 * k), 0)
    for k, (x, z, r) in enumerate(((0, .6, 1.95), (1.5, 1.2, .95), (-1.4, 1.3, 1.0), (.5, 2.0, .8), (2.2, .4, .4), (-2.1, 2.0, .28), (1.5, 2.2, .24))): add(m, placed(rev([(r, 0), (r * .95, .06), (r * .8, .085), (0, .09)], 16 if r > .5 else 9, 100, lambda t, k=k: a(t, k)), (x, .002 * k, z)), "ceramic", INK); r > .5 and add(m, placed(fan(np.c_[np.sin(np.arange(7) * TAU / 7) * r * .24, np.zeros(7), np.cos(np.arange(7) * TAU / 7) * r * .06], (0, .001, 0), (0, 1, 0)), (x - r * .35, .098 + .002 * k, z - r * .4), (0, 20, 0)), "ceramic", "5A78BE")
    pot(m, 1.35, (-.3, .02, -.7), PINE, 16); add(m, merged([tube([(-.3 + np.sin(b) * 1.0, 1.75, -.7 + np.cos(b) * 1.0), (-.3 + np.sin(b) * 1.36, 1.42, -.7 + np.cos(b) * 1.36), (-.3 + np.sin(b) * 1.45, 1.42 - l, -.7 + np.cos(b) * 1.45)], [.13, .16, .11], 5, 5, crease=100) for b, l in ((-.75, .5), (.62, .95), (1.0, .35))]), "ceramic", INK)
    feather(m, 3.4, (-.2, 1.7, -.75), (0, 0, 5), "4F9A86"); add(m, merged([placed(rev([(.11, 0), (0, .03)], 6, 100, None, (1.4, .8)), (1.5 + .2 * i, 0, 2.0 + (.12 if i % 2 else -.1) + .1 * i)) for i in range(6)]), "ceramic", INK); sheet(m, 1.5, 1.1, (1.75, .10, -.8), 23, PAGE, 4); oval_eyes_flat(m, (.15, .105, 1.5))
def oval_eyes_flat(m, c): add(m, merged([placed(fan(np.c_[np.sin(np.arange(9) * TAU / 9) * .10, np.zeros(9), np.cos(np.arange(9) * TAU / 9) * .15], (0, .02, 0), (0, 1, 0)), np.array(c, float) + (s * .26, 0, 0)) for s in (-1, 1)]), "glow", "FFD45A")
def castle_on(m):
    """Card walls that fold away when the story is over."""
    opened(m, 5.2, (0, .22, .2), (0, 0, 0), "6E9A60", 0, WINE, 5); B = .40; card = {}
    def wall(w, t, at, c, teeth, mat="paper"):
        o = [(-w / 2, 0), (w / 2, 0)]; e = np.linspace(w / 2, -w / 2, teeth * 2); [o.extend([(e[2 * k], t + .24), (e[2 * k + 1], t + .24)] + ([(e[2 * k + 1], t), (e[2 * k + 2], t)] if k < teeth - 1 else [])) for k in range(teeth)]; P = np.array(o); n = len(P); q = [((-w / 2, 0, z), (w / 2, 0, z), (w / 2, t, z), (-w / 2, t, z), (0, 0, z)) for z in (-.05, .05)]
        for k in range(teeth): q += [((e[2 * k], t, z), (e[2 * k + 1], t, z), (e[2 * k + 1], t + .24, z), (e[2 * k], t + .24, z), (0, 0, z)) for z in (-.05, .05)]
        for k in range(1, n): a, b = P[k], P[(k + 1) % n]; q.append(((*a, -.05), (*b, -.05), (*b, .05), (*a, .05), (b[1] - a[1], a[0] - b[0], 0)))
        add(m, placed(quads(q, 20), at), mat, c, grade(at[1] - .3, at[1] + t, .74))
    def spire(h, t, at, c): add(m, placed(plate(np.array([(-h, .18), (h, .18), (h * .35, t * .55), (0, t + .2), (-h * .35, t * .55)]), .05), at), "paper", c); add(m, placed(rev([(0, -.09), (.09, 0), (0, .09)], 6, 100), np.array(at) + (0, t + .26, 0)), "brass", BRASS)
    for x, z, r, c in ((-1.7, -1.1, 1.0, PINE), (1.6, -1.2, 1.25, "3E7A5C"), (0, -1.4, .9, PINE)): t = np.linspace(0, np.pi, 9); add(m, placed(plate(np.c_[np.cos(t) * r * 1.3, np.sin(t) * r], .05), (x, B, z)), "paper", c)
    wall(2.9, 2.0, (0, B, -.75), "B79A68", 6)
    for s in (-1, 1): wall(.98, 2.7, (s * 1.4, B, -.35), OLD, 3); add(m, brick((.26, .52, .06), (s * 1.4, B + 1.9, -.29), 0), "glow", LAMP); spire(.68, 1.15, (s * 1.4, B + 2.7, -.42), WINE)
    wall(1.2, 3.5, (0, B, -1.0), OLD, 4); spire(.80, 1.3, (0, B + 3.5, -1.06), NAVY); add(m, brick((.32, .62, .06), (0, B + 2.7, -.94), 0), "glow", LAMP); wall(2.2, 1.15, (0, B, .15), PAGE, 5); t = np.linspace(0, np.pi, 7); add(m, placed(fan(np.r_[np.c_[np.cos(t) * .34, .55 + np.sin(t) * .34, 0 * t], [(-.34, 0, 0), (.34, 0, 0)]], (0, .4, 0), (0, 0, 1)), (0, B, .206)), "wood", DARK); oval_eyes(m, (0, B + .50, .215), .045, .10)
    for x, z, h in ((-1.9, .5, .95), (-1.35, .95, .7), (1.85, .45, .9), (1.4, 1.05, .65)): add(m, placed(plate(np.array([(-h * .42, .1), (h * .42, .1), (h * .18, h * .62), (h * .28, h * .62), (0, h * 1.35), (-h * .28, h * .62), (-h * .18, h * .62)]), .03), (x, B, z)), "paper", PINE)
    add(m, brick((.7, .05, .7), (0, B - .03, 1.72), 0), "felt", OCHRE)
@piece("scene_library_castle", 1500)
def castle(m): castle_on(m)
@piece("scene_library_flag", 60)
def flag(m): add(m, stick((0, 0, 0), (0, .9, 0), .035, 4), "brass", BRASS); add(m, both_sides(ribbon([(0, .7, 0), (.3, .74, .03), (.62, .68, 0)], (0, 0, 1), np.array([.36, .30, .05]))), "felt", WINE)
@piece("scene_library_overdue", 1700)
def overdue(m):
    y = 0.0
    for i in range(9): t = .42 + .16 * abs(np.sin(i * 2.1)); s = 1 - .045 * i; book(m, (1.9 * s, t, 2.5 * s), (np.sin(i * .55) * .42, y, np.cos(i * .9) * .12 - .3), 90 + np.degrees(np.sin(i * 2.6) * .3), COVERS[(i + i // 4) % 4], i % 4 == 1, ribbon_=WINE if i == 4 else None); y += t
    cup(m, (np.sin(4.4) * .42, y, -.3), .30); pile(m, (-1.75, 0, 1.0), 3, (.78, .22, .98), 1); T = (np.degrees(-.2), 0, 0); add(m, placed(brick((1.9, 1.15, .08), (0, 0, 0), .02), (1.35, .75, 1.45), T), "paper", PAGE); add(m, placed(brick((1.9, .2, .09), (0, .48, 0), 0), (1.35, .75, 1.45), T), "leather", WINE); add(m, merged([brick((.14, .8, .12), (1.35, .4, 1.28), 0), brick((1.0, .1, .6), (1.35, .05, 1.35), .03)]), "wood", WALNUT)
def chair(m, pos, turn, s):
    """A wing chair of buttoned leather, sat in for a hundred years."""
    g = lambda q: placed(q, pos, (0, turn, 0), s); soft_ = lambda size, c, cut, col=WINE: add(m, g(brick(size, c, cut)), "leather", col, grade(pos[1] - .2, pos[1] + 1.6 * s, .72)); soft_((1.5, .5, 1.3), (0, .45, 0), .14); soft_((1.5, 1.7, .40), (0, 1.25, -.62), .19); soft_((1.05, .26, 1.15), (0, .76, .1), .11, "A8485C")
    for x in (-1, 1): soft_((.36, .62, 1.35), (x * .74, .72, .02), .16); soft_((.26, .8, .55), (x * .74, 1.45, -.42), .12); add(m, g(merged([placed(rev([(.07, 0), (.11, .24)], 6), (x * .6, 0, z)) for z in (-.5, .5)])), "wood", WALNUT)
    add(m, g(merged([placed(rev([(0, 0), (.055, .02), (0, .06)], 5, 100), ((i % 3 - 1) * .40, 1.22 + .42 * (i // 3), -.42), (90, 0, 0)) for i in range(6)])), "brass", BRASS)
@piece("scene_library_corner", 1700)
def corner(m):
    """At size 2.1: rug, chair, tea, a book left on the seat."""
    add(m, rev([(2.1, 0), (2.08, .045), (0, .05)], 24, 60), "knit", NAVY)
    for r, w, c in ((1.86, .12, BRASS), (1.45, .22, WINE)): a = np.linspace(0, TAU, 25); add(m, ribbon(np.c_[np.sin(a) * r, np.full(25, .056), np.cos(a) * r], (0, 1, 0), w), "knit", c)
    chair(m, (-.35, .04, -.3), 14, 1.0); y = pile(m, (1.15, .04, .35), 3, (.66, .22, .82), 2); cup(m, (1.15, .04 + y, .35), .22); tent(m, .42, (-.3, .93, .05), PINE, 30)
@piece("scene_library_blank", 1100)
def blank(m):
    """A lectern with a book nobody has written yet, and pale spines, waiting."""
    pillar(m, [(.95, 0), (.97, .12), (.80, .18), (.30, .30), (.22, .6), (.28, .9), (.5, 1.02), (0, 1.04)], (0, 0, 0), WALNUT, 12); pillar(m, [(.96, .115), (1.0, .12), (1.0, .165), (.90, .18)], (0, 0, 0), BRASS, 12, "brass"); opened(m, 1.5, (0, 1.14, .05), (24, 0, 0), PAGE, 0, WINE)
    for i in range(5): stand(m, (.2, .8 - .06 * (i % 3), .5), (-1.15 + .22 * i if i < 2 else .62 + .22 * (i - 2), 0, -.75), OLD, 0, bands=1)
@piece("scene_library_quill", 120)
def quill(m): feather(m, 1.25, (0, 0, 0), (0, 0, -14), BRASS, n=6)
# --- Home and far away ------------------------------------------------------------------------------------------------------------------
@piece("scene_library_home", 3000)
def home(m):
    """Everything but the castle, which stands behind it on its own."""
    y = 0
    for i in range(6): t = .66 * (.8 + .4 * abs(np.sin(i * 1.9))); s = 1 - .05 * i; book(m, (2.4 * s, t, 3.1 * s), (6.4 + np.sin(i * .8) * .03 * i, y, .6), np.degrees(np.sin(i * 2.3) * .45), COVERS[i % 4], i == 0, ribbon_=WINE if i == 3 else None); y += t
    cup(m, (6.4, y, .6), .42); pot(m, 1.15, (-6.4, 0, 1.6), PINE, 14); feather(m, 5.0, (-6.4, 1.3, 1.6), (0, 0, -7), "4F9A86"); opened(m, 4.4, (-1.4, .2, 5.4), (0, 11, 0), PAGE, 6, WINE)
def islet_books(m, first):
    """Size 1; the top is the ground at y 0."""
    for i in range(3): book(m, (1.7 - .25 * i, .36, 2.1 - .3 * i), (.1 * i, -.37 * (i + 1), 0), 17 * i, (WINE, PINE, NAVY, OCHRE)[(first + i) % 4], i == 0)
@piece("scene_library_islet_a", 420)
def islet_a(m): islet_books(m, 1); opened(m, 1.15, (0, .06, .25), (0, 0, 0), PAGE, 3, OCHRE, 3)
@piece("scene_library_islet_b", 520)
def islet_b(m): islet_books(m, 0); cup(m, (.15, 0, .25), .30)
@piece("scene_library_islet_c", 420)
def islet_c(m): islet_books(m, 1); tent(m, .62, (.1, 0, .25), OCHRE, 15)
@piece("scene_library_islet_d", 600)
def islet_d(m): islet_books(m, 3); pot(m, .34, (.15, 0, .1), PINE, 9); feather(m, 1.3, (.15, .4, .1), (0, 0, -6), "4F9A86")
