"""Shapes of The Whispering Stacks: chubby leather books with brass bands, old paper (never white), walnut, brass, ink and warm lamps."""
from scene_forest_kit import *
from shapes import _len
PINE, WINE, NAVY, OCHRE, PLUM, MOSS = "2F7352", "8E3148", "35507E", "B87F35", "5E3F6E", "5F8A4C"
PAGE, EDGE, OLD, BRASS, WALNUT, DARK, INK, LAMP, GLASS = "DCC591", "AE8A55", "C9AE78", "E0A63C", "7C4C34", "432B2C", "1E2C5E", "FFC765", "2F8A62"
COVERS = [PINE, WINE, NAVY, OCHRE]
def apply(me, R, by=(0, 0, 0)): R = np.array(R, float); return me[0] @ R.T + np.array(by, float), me[1] @ R.T, me[2]
UP = np.array([[0, 1, 0], [0, 0, -1], [-1, 0, 0]], float)                      # a lying book -> on its feet, spine to +z
def quads(qs, crease=50):
    """qs: (a, b, c, d, out): four corners in a row round the edge and the side they must be seen from."""
    v, t = [], []
    for a, b, c, d, out in qs:
        a, b, c, d = (np.array(x, float) for x in (a, b, c, d)); k = len(v); n = np.cross(b - a, c - a) + np.cross(c - a, d - a); f = n @ np.array(out, float) > 0; v += [a, b, c, d]; t += [(k, k + 1, k + 2), (k, k + 2, k + 3)] if f else [(k, k + 2, k + 1), (k, k + 3, k + 2)]
    return soften(np.array(v), np.array(t), crease)
def cover(w, t, h, b, n=3):
    """Two boards and a round spine from one bent sheet; spine at -x, foot at y 0."""
    a = np.linspace(-np.pi / 2, -np.pi * 1.5, n + 2); r = t / 2; x0 = -w / 2 + r * .55; o = np.r_[[(w / 2, 0)], np.c_[x0 + np.cos(a) * r * .75, r + np.sin(a) * r], [(w / 2, t)]]; i = np.r_[[(w / 2, b)], np.c_[x0 + np.cos(a) * (r * .75 - b * .6), r + np.sin(a) * (r - b)], [(w / 2, t - b)]]; H = h / 2; q = []
    P = lambda p, z: (p[0], p[1], z); mid = np.array([x0, r])
    for k in range(len(o) - 1):
        m = (o[k] + o[k + 1]) / 2 - mid; m = np.array([0, m[1]]) if k in (0, len(o) - 2) else m; q.append((P(o[k], -H), P(o[k + 1], -H), P(o[k + 1], H), P(o[k], H), (*m, 0)))
        for z in (-H, H): q.append((P(o[k], z), P(o[k + 1], z), P(i[k + 1], z), P(i[k], z), (0, 0, z)))
    for k in (0, -1): q.append((P(o[k], -H), P(o[k], H), P(i[k], H), P(i[k], -H), (1, 0, 0)))
    return quads(q, 60), o
def book(m, size, pos=(0, 0, 0), turn=0, color=PINE, clasp=False, bands=2, lines=1, R=None, mat="leather", n=3, ribbon_=None):
    """A closed book lying on its back: width x, thickness y, height z. turn: degrees round y, or a matrix R."""
    w, t, h = size; b = min(t * .17, .10); R = np.array(R, float) if R is not None else euler((0, turn, 0)); go = lambda me: apply(me, R, pos); me, o = cover(w, t, h, b, n); lo, hi = pos[1] - .02, pos[1] + t
    add(m, go(me), mat, color, lambda v: .80 + .20 * step(lo, hi, v[:, 1])); l = w * .05; x0, x1, y0, y1, z = -w / 2 + t * .3, w / 2 - l, b, t - b, h / 2 - l
    add(m, go(quads([((x1, y0, -z), (x1, y1, -z), (x1, y1, z), (x1, y0, z), (1, 0, 0)), *[((x0, y0, s * z), (x0, y1, s * z), (x1, y1, s * z), (x1, y0, s * z), (0, 0, s)) for s in (-1, 1)]], 20)), "paper", PAGE)
    q = []
    for k in range(lines):
        y = y0 + (y1 - y0) * (k + 1) / (lines + 1); d = (y1 - y0) * .10; e = .006
        q += [((x1 + e, y - d, -z), (x1 + e, y + d, -z), (x1 + e, y + d, z), (x1 + e, y - d, z), (1, 0, 0)), *[((x0, y - d, s * (z + e)), (x0, y + d, s * (z + e)), (x1, y + d, s * (z + e)), (x1, y - d, s * (z + e)), (0, 0, s)) for s in (-1, 1)]]
    if q: add(m, go(quads(q, 20)), "paper", EDGE)
    q = []
    for s in np.linspace(-.31, .31, bands) if bands else ():
        c = np.array([o[1:-1].mean(0)[0] + t * .3, t / 2]); p = o[1:-1]; p = p + (p - c) / _len(p - c)[:, None] * .016 * max(1, h)
        for k in range(len(p) - 1): q.append(((*p[k], s * h - h * .03), (*p[k + 1], s * h - h * .03), (*p[k + 1], s * h + h * .03), (*p[k], s * h + h * .03), (*((p[k] + p[k + 1]) / 2 - c), 0)))
    if q: add(m, go(quads(q, 70)), "brass", BRASS)
    if clasp:
        s = w * .15; add(m, go(merged([brick((s, t * 1.05, s), (x, t / 2, z), 0) for x in (w / 2 - s * .45,) for z in (-h / 2 + s * .45, h / 2 - s * .45)])), "brass", BRASS)
        add(m, go(placed(fan(np.c_[outline("star", min(w, h) * .26, 5, .48), np.zeros(10)], (0, 0, .03)), (0, t + .004, 0), (-90, 0, 0))), "brass", BRASS)
    if ribbon_: add(m, go(both_sides(ribbon([(w * .1, t * .55, h * .47), (w * .1, t * .5, h * .56), (w * .12, t * .15, h * .58), (w * .10, -t * .3, h * .57)], (0, .3, 1), w * .11))), "felt", ribbon_)
def pile(m, pos, many, size, first=0, lean=0.0, wild=14, **kw):
    """Returns how high it is."""
    y = 0.0
    for i in range(many): t = size[1] * (.8 + .4 * abs(np.sin(i * 1.9 + first))); s = 1 - .05 * i; book(m, (size[0] * s, t, size[2] * s), (pos[0] + np.sin(i * .8) * lean * i, pos[1] + y, pos[2] + np.cos(i * 1.3) * lean * .4 * i), np.degrees(np.sin(i * 2.3 + first) * .45) * wild / 14, COVERS[(i + first) % 4], **kw); y += t
    return y
def stand(m, size, pos, color, turn=0, **kw): """A book on its feet: thickness, height, depth; spine to +z."""; w, h, d = size; R = euler((0, turn, 0)); book(m, (d, w, h), tuple(np.array(pos, float) + R @ np.array([-w / 2, h / 2, 0])), 0, color, R=R @ UP, **kw)
def spines(rows, luck, deep, colors=(PINE, WINE, NAVY, OCHRE, PINE, PLUM, OLD), thick=(.15, .32)):
    """Backs of books in shelves: rows of (x0, x1, floor, room, z of the front). Returns [(mesh, colour)], [brass meshes]."""
    g = np.random.default_rng(luck); out, brass = {}, []
    for x0, x1, y, room, z in rows:
        x = x0
        while x < x1 - thick[0]:
            t = min(g.uniform(*thick), x1 - x); h = room * g.uniform(.66, .94); c = colors[g.integers(len(colors))]
            if g.random() < .09: x += t; continue
            lean = 0 if g.random() < .85 else -.06; a, b = x + .008, x + t - .008; f = z; r = min(.07, t * .3); q = [((a, y, f - r), (a + lean, y + h, f - r), ((a + b) / 2 - t * .2 + lean, y + h, f), ((a + b) / 2 - t * .2, y, f), (-.6, 0, 1)), (((a + b) / 2 - t * .2, y, f), ((a + b) / 2 - t * .2 + lean, y + h, f), ((a + b) / 2 + t * .2 + lean, y + h, f), ((a + b) / 2 + t * .2, y, f), (0, 0, 1)), (((a + b) / 2 + t * .2, y, f), ((a + b) / 2 + t * .2 + lean, y + h, f), (b + lean, y + h, f - r), (b, y, f - r), (.6, 0, 1)), ((a + lean, y + h, f - r), (b + lean, y + h, f - r), (b + lean, y + h, f - deep), (a + lean, y + h, f - deep), (0, 1, 0))]
            out.setdefault(c, []).append(quads(q, 70))
            if g.random() < .5: yy = y + h * g.choice((.2, .74)); l = lean * .7; brass.append(quads([((a + l, yy, f + .012), (a + l, yy + .05, f + .012), (b + l, yy + .05, f + .012), (b + l, yy, f + .012), (0, 0, 1))]))
            x += t
    return [(merged(v), c) for c, v in out.items()], brass
def case(m, wide, tall, deep, rows, pos=(0, 0, 0), luck=1, eyes_at=None):
    """Shelves that look toward +z, bowed a little under the weight."""
    p = np.array(pos, float); W = [brick((wide, tall, .10), p + (0, tall / 2, -deep / 2 + .05), 0)]; L = []; B = []
    for s in (-1, 1): L.append(brick((.22, tall, deep), p + (s * (wide / 2 - .11), tall / 2, 0), .04)); B.append(rev([(0, 0), (.12, .02), (.13, .14), (.06, .20), (0, .30)], 7, 70)); B[-1] = placed(B[-1], p + (s * (wide / 2 - .1), tall + .12, 0))
    st = (tall - .3) / rows; L += [brick((wide - .3, .11, deep - .05), p + (0, .14 + r * st, 0), 0) for r in range(rows + 1)]; L += [brick((wide + .26, .24, deep + .2), p + (0, tall, 0), .07), brick((wide + .16, .2, deep + .12), p + (0, .1, 0), .05)]
    add(m, merged(W), "wood", DARK); add(m, merged(L), "wood", WALNUT, grade(p[1] - .3, p[1] + tall, .78)); add(m, merged(B), "brass", BRASS)
    S, br = spines([(-wide / 2 + .24, wide / 2 - .24, .2 + r * st, st - .14, deep * .36) for r in range(rows)], luck, deep * .6)
    for me, c in S: add(m, placed(me, p), "leather", c)
    add(m, placed(merged(br), p), "brass", BRASS)
    if eyes_at:                                                          # somebody lives behind the books
        x, r = eyes_at; y = .2 + r * st + .30; add(m, placed(brick((.62, st - .16, .05), (0, 0, 0), 0), p + (x, .2 + r * st + (st - .16) / 2, deep * .40)), "wood", "1B1420"); add(m, merged([placed(fan(np.c_[np.cos(np.arange(8) * TAU / 8) * .055, np.sin(np.arange(8) * TAU / 8) * .085, np.zeros(8)], (0, 0, .01)), p + (x + s * .13, y, deep * .40 + .03)) for s in (-1, 1)]), "glow", "FFD45A")
def feather(m, tall, pos, turn=(0, 0, 0), color="FFFFFF", mat="felt", n=8, dip=INK, bend=.28):
    """A quill on its nib, bending to +x; two-sided, with a torn notch in its vane."""
    t = np.linspace(0, 1, n + 1); C = np.c_[t * t * tall * bend, t * tall, 0 * t]; wide = tall * .16 * np.sin(np.pi * np.clip((t - .20) / .84, 0, 1)) ** .7; q = []
    for k in range(1, n):
        for s in (-1, 1):
            nt = .5 if (k == 4 and s > 0) else 1.0; a, b = C[k], C[k + 1]; A, B = a + (s * wide[k], tall * .05, -.03 * tall), b + (s * wide[k + 1] * nt, tall * (.05 if k < n - 1 else .10), -.03 * tall)
            for f in (-1, 1): z = np.array([0, 0, f * .004]); q.append((a + z, b + z, B + z, A + z, (0, 0, f)))
    go = lambda me: placed(me, pos, turn); add(m, go(quads(q, 60)), mat, color, lambda v: .78 + .22 * step(pos[1], pos[1] + tall, v[:, 1])); add(m, go(tube(C, [tall * .020, tall * .017, tall * .008], 4, crease=100)), "paper", OLD)
    if dip: add(m, go(rev([(0, -tall * .02), (tall * .024, tall * .10), (0, tall * .16)], 5, 100)), "clay", dip)
def pot(m, r, pos, color=NAVY, sides=12, label=True, mat="ceramic"):
    p = np.array(pos, float); add(m, placed(rev([(r * .86, 0), (r, r * .12), (r * 1.04, r * .60), (r * .92, r * .98), (r * .56, r * 1.20)], sides, 60), p), mat, color, grade(p[1] - r * .4, p[1] + r, .72)); add(m, placed(rev([(r * .60, r * 1.16), (r * .66, r * 1.24), (r * .66, r * 1.40), (r * .58, r * 1.48), (r * .46, r * 1.44)], sides, 60), p), "brass", BRASS); add(m, placed(fan(np.c_[np.sin(np.arange(8) * TAU / 8) * r * .48, np.full(8, r * 1.43), np.cos(np.arange(8) * TAU / 8) * r * .48], (0, r * 1.43, 0), (0, 1, 0)), p), "ceramic", INK)
    if label:
        a = np.linspace(-.55, .55, 5); P = np.c_[np.sin(a) * r * 1.06, np.full(5, r * .54), np.cos(a) * r * 1.06]; add(m, placed(ribbon(P, np.c_[np.sin(a), 0 * a, np.cos(a)], r * .58), p), "paper", PAGE); add(m, placed(merged([facing(fan(np.c_[np.cos(np.arange(6) * TAU / 6) * r * .13, np.sin(np.arange(6) * TAU / 6) * r * .13 - r * .03, np.zeros(6)], (0, 0, .003)), (0, r * .52, r * 1.09), (0, 0, 1)), facing(fan(np.array([(-r * .09, 0, 0), (r * .09, 0, 0), (0, r * .22, 0)]), (0, r * .07, .003)), (0, r * .57, r * 1.09), (0, 0, 1))]), p), "clay", INK)
def wax(m, c, h, r, sides=8, dish=True, seed=0):
    """A fat candle that has been read by for a long time."""
    c = np.array(c, float); go = lambda q: placed(q, c)
    if dish: add(m, go(rev([(r * 1.6, 0), (r * 2.0, h * .05), (r * 2.05, h * .09), (r * 1.1, h * .05)], sides + 2, 60)), "brass", BRASS)
    add(m, go(rev([(r * 1.15, h * .04), (r * 1.02, h * .5), (r, h * .93), (r * .78, h), (0, h * .96)], sides, 80, lambda a: (1 + .05 * np.sin(a * 2 + seed), h * .02 * np.sin(a * 3)))), "clay", "E3C48C", grade(c[1] - .1, c[1] + h, .70))
    add(m, go(merged([tube([(np.sin(a) * r * .96, h * .95, np.cos(a) * r * .96), (np.sin(a) * r * 1.08, h * (.95 - l), np.cos(a) * r * 1.08)], [r * .20, r * .30], 4, crease=100) for a, l in ((.5, .32), (2.7, .45), (4.4, .22))])), "clay", "EFD6A4"); add(m, go(rev([(0, h * .98), (r * .46, h * .98 + r * .7), (r * .28, h * .98 + r * 1.5), (0, h * .98 + r * 2.5)], 6, 100)), "glow", LAMP)
def crumple(m, r, pos, seed=0, color=PAGE, n=7):
    """Paper pressed into a ball: flat facets, darker in the folds."""
    g = np.random.default_rng(seed); me = rev([(0, -.92), (.62, -.70), (.98, -.10), (.78, .52), (0, .95)], n, 1); v, t = me[0], me[2]; k = np.unique(np.round(v, 4), axis=0, return_inverse=True)[1].ravel(); j = g.uniform(.72, 1.10, k.max() + 1)[k]; v = v * j[:, None]; me = soften(v * r + np.array(pos, float), t, 12); d = np.repeat(g.uniform(.76, 1.0, len(t)), 3); s = d[:len(me[0])] if len(me[0]) <= len(d) else np.ones(len(me[0])); add(m, me, "paper", color, lambda v: s)
def tent(m, s, pos, color, turn=0):
    """A book put down on its face."""
    go = lambda q: placed(q, pos, (0, turn, 0)); H = s * .82; d = s * .62; q, p = [], []
    for x in (-1, 1):
        a, b = np.array([x * s * .05, H, 0]), np.array([x * s * .60, 0, 0]); z = np.array([0, 0, d]); o = (x * .8, .6, 0); w = np.array([-x * .07 * s, -.03 * s, 0]); q += [(a - z, a + z, b + z, b - z, o), *[(a + k * z, b + k * z, b + w + k * z, a + w + k * z, (0, 0, k)) for k in (-1, 1)]]; i = np.array([-x * .20 * s, .02 * s, 0]); u = np.array([0, 0, d * .92]); p += [(a + w + k * u, b + w + k * u, b + w + i + k * u, a + w * 1.2 + k * u, (0, 0, k)) for k in (-1, 1)]
    q.append(((-s * .05, H, -d), (s * .05, H, -d), (s * .05, H, d), (-s * .05, H, d), (0, 1, 0))); add(m, go(quads(q, 50)), "leather", color, grade(pos[1] - .3 * s, pos[1] + H, .72)); add(m, go(quads(p, 20)), "paper", PAGE)
    add(m, go(merged([brick((s * .17, s * .05, s * .06), (0, H + .01 * s, k * d * .6), 0) for k in (-1, 1)])), "brass", BRASS)
def opened(m, wide, pos, turn=(0, 0, 0), paper=PAGE, lines=5, color=WINE, n=5, R=None):
    """An open book, wide across both pages, read from +z."""
    H, D = wide / 2, wide * .33; R = euler(turn) if R is None else R; go = lambda me: apply(me, R, pos); t = np.linspace(0, 1, n + 1); y = wide * .060 * np.sin(np.pi * np.minimum(t * 1.25, 1) * .8) + wide * .012; add(m, go(brick((wide * 1.07, wide * .035, D * 2.12), (0, -wide * .02, 0), wide * .012)), "leather", color); q, e, L = [], [], []
    for s in (-1, 1):
        for k in range(n):
            a, b = (s * H * t[k], y[k]), (s * H * t[k + 1], y[k + 1]); q.append(((*a, -D), (*b, -D), (*b, D), (*a, D), (0, 1, 0))); e += [((*a, z * D), (*b, z * D), (b[0], -.01 * wide, z * D), (a[0], -.01 * wide, z * D), (0, 0, z)) for z in (-1, 1)]
        e.append(((s * H, y[-1], -D), (s * H, y[-1], D), (s * H, -.01 * wide, D), (s * H, -.01 * wide, -D), (s, 0, 0)))
        for k in range(lines): z = D * (-.70 + 1.40 * k / max(lines - 1, 1)); x0, x1 = (.20, .86) if k < lines - 1 else (.20, .55); xs = np.linspace(x0, x1, 3) if s > 0 else -np.linspace(x0, x1, 3)[::-1] if k < lines - 1 else -np.linspace(.51, .86, 3)[::-1]; L.append(ribbon(np.c_[xs * H, np.interp(np.abs(xs), t, y) + wide * .006, np.full(3, z)], (0, 1, 0), D * .075))
    add(m, go(quads(q, 70)), "paper", paper, None if lines == 0 else None); add(m, go(quads(e, 20)), "paper", EDGE)
    if L: add(m, go(merged(L)), "clay", "6A5A6E")
def sheet(m, w, h, pos, turn=0, color=PAGE, lines=3, tilt=(0, 0)):
    """A loose page with one dog-ear and curled corners."""
    x, z, f = w / 2, h / 2, min(w, h) * .25; v = np.array([(-x, .05 * w, -z), (x - f, 0, -z), (x, 0, -z + f), (x, .07 * w, z), (-x, 0, z), (0, .015, 0)]); t = np.array([(5, k, (k + 1) % 5) for k in range(5)]); me = soften(v, t[:, ::-1], 40); go = lambda q: placed(q, pos, (tilt[0], turn, tilt[1])); add(m, go(both_sides(me)), "paper", color); add(m, go(fan(np.array([(x - f, .012, -z), (x, .012, -z + f), (x - f, .03, -z + f)]), (x - f * .7, .02, -z + f * .7), (0, 1, 0))), "paper", EDGE)
    if lines: add(m, go(merged([ribbon([(-x * .72, .035, zz), (x * (.7 if k < lines - 1 else .1), .035, zz)], (0, 1, 0), h * .05) for k, zz in enumerate(np.linspace(-z * .45, z * .65, lines))])), "clay", "6A5A6E")
def cup(m, pos, s, color=PINE):
    go = lambda q: placed(q, pos); add(m, go(rev([(s * .9, 0), (s * 1.7, s * .18), (s * 1.62, s * .26), (0, s * .12)], 12, 60)), "ceramic", OLD); add(m, go(rev([(s * .5, s * .14), (s * .95, s * .55), (s * 1.02, s * 1.2), (s * .90, s * 1.24), (s * .86, s * 1.02)], 12, 60)), "ceramic", color, grade(pos[1] - s, pos[1] + s, .8)); add(m, go(fan(np.c_[np.sin(np.arange(12) * TAU / 12) * s * .88, np.full(12, s * 1.06), np.cos(np.arange(12) * TAU / 12) * s * .88], (0, s * 1.06, 0), (0, 1, 0))), "ceramic", "A9662F"); a = np.linspace(0, np.pi, 6); add(m, go(tube(np.c_[s * .9 + np.sin(a) * s * .55, s * .7 + np.cos(a) * s * .34, 0 * a], [s * .13], 5, crease=100)), "ceramic", color)
def shade(m, pos, R, h, tilt=(0, 0, 0), color=GLASS, sides=12, bulb=True):
    """The green glass shade of a reading lamp, open below, warm inside."""
    go = lambda q: placed(q, pos, tilt); add(m, go(rev([(R, 0), (R * .97, h * .18), (R * .72, h * .66), (R * .30, h * .94), (R * .16, h)], sides, 60)), "ceramic", color, lambda v: .86 + .14 * step(pos[1], pos[1] + h, v[:, 1])); add(m, go(rev([(R * .94, -h * .03), (R * 1.04, -h * .02), (R * 1.04, h * .06), (R * .97, h * .08)], sides, 60)), "brass", BRASS); add(m, go(rev([(R * .20, h * .95), (R * .18, h * 1.10), (0, h * 1.2)], 6, 60)), "brass", BRASS)
    if bulb: i = rev([(0, h * .55), (R * .92, 0)], sides, 60); add(m, go((i[0], -i[1], i[2][:, ::-1]) if i[1][:, 1].mean() > 0 else i), "glow", LAMP); add(m, go(rev([(0, -h * .24), (R * .30, -h * .05), (R * .24, h * .2)], 7, 100)), "glow", LAMP)
