"""Shared by Haunted Hollow's toys. Every part lies where the old shape of haunted_*_look.gd lay: round the origin of its own node,
which is a bone (arms and legs: y runs along the limb) or the toy itself."""
from foes_forest_paint import *
from shapes import _len
import scene_forest_kit as K
TAU = 2 * np.pi
NIGHT, GOLD, OAK, THREAD, GLOW, GUM = "2B1D3C", "EDB137", "BE8650", "F6E4C4", "FFC23C", "C24F78"
BOX = ((-1.7, -1.7, -1.7), (1.7, 1.7, 1.7))

def put(m, me, mat, c, bone_="", **kw):
    """Any mesh in two clear tones. c: a hex or colours per point."""
    if isinstance(c, str): return m.add(me, mat, "FFFFFF", bone_, tint=tone(me, c, **kw))
    return m.add(me, mat, "FFFFFF", bone_, tint=lambda v: c)
def soft(m, f, n, c, mat="felt", h=.035, box=BOX, **kw): me = cut(f, n, h, *box, scan=.06); put(m, me, mat, c, **kw); return me
def mark(m, f, flat, lift, c, mat="clay", n=64, h=.02, box=((-.8, -.8, .0), (.8, 1.9, 1.3)), side=1, tint=None):
    """A patch cut from the shape's own surface, in front (side -1: behind). flat: how far a point is from the drawing, seen from the front."""
    g = lambda p: np.maximum(np.maximum(np.maximum(f(p) - lift, flat(p)), -side * p[:, 2]), -(f(p) + .035)); lo, hi = np.array(box, float)
    if side < 0: lo, hi = np.array([lo[0], lo[1], -hi[2]]), np.array([hi[0], hi[1], -lo[2]])
    m.add(cut(g, n, h, lo, hi, scan=.03), mat, c, "", tint)
def layer(m, f, flat, lift, n, c, mat="felt", h=.04, z=.12):
    """A larger patch: a solid slice of the shape, a little fatter, so it cannot tear as a thin skin does."""
    soft(m, lambda p: np.maximum(np.maximum(f(p) - lift, flat(p)), z - p[:, 2]), n, c, mat, h)
def eyes(m, f, x, y, r, tall=1.3, c=NIGHT, mat="clay", glint=True, lift=.012, n=60, top=None, tilt=0.0):
    """Small and far apart, as in eyes.py."""
    for s in (-1, 1):
        mark(m, f, oval(x * s, y, r, r * tall, top=None if top is None else top - tilt * x * 0, tilt=tilt * s), lift, c, mat, n, r * .28)
        if glint: mark(m, f, oval(x * s + r * .30, y + r * tall * .38, r * .30, r * .32), lift + .009, "FFF6E6", mat, 22, r * .16)
def onto(f, P, D, steps=40):
    """Points walk along D until they touch f."""
    P, D = np.array(P, float), np.broadcast_to(np.array(D, float), np.shape(P))
    for _ in range(steps): P = P + D * np.clip(f(P), -.1, .5)[:, None] * .75
    return P, slope(f, P)
def wrap(f, y, wide, tilt=(0, 0), c=(0, 0, 0), n=20, lift=.022, a0=0.0, a1=TAU, wob=.012, seed=0, far=1.3):
    """A band of paper or cloth wound tightly round f. tilt: degrees round x and z."""
    closed = a1 - a0 > TAU - .01; a = a0 + (a1 - a0) * np.arange(n + (0 if closed else 1)) / n; R = euler((tilt[0], 0, tilt[1])); rows = []; u = wob * np.sin(a * 3 + seed)
    for h, l in ((-.5, .0), (-.46, lift), (.0, lift * 1.5), (.46, lift), (.5, .0)):
        d = np.c_[np.sin(a), 0 * a, np.cos(a)]; o = np.array(c, float) + np.c_[0 * a, y + h * wide + u, 0 * a] @ R.T; D = d @ R.T; p, nn = onto(f, o + D * far, -D); rows.append(p + nn * l)
    v = np.concatenate(rows); q = len(a); k = np.arange(q if closed else q - 1); j = (k + 1) % q; t = np.concatenate([np.r_[np.c_[k + r * q, j + r * q, j + r * q + q], np.c_[k + r * q, j + r * q + q, k + r * q + q]] for r in range(4)]); return soften(v, t, 75), q
def paper(m, f, y, wide, marks=(.5, 2.1, -1.2), c="E6DABF", line="A8926C", mat="paper", tilt=(0, 0), at=(0, 0, 0), **kw):
    """Toilet paper: a wrap with its perforation drawn across at some angles."""
    me, q = wrap(f, y, wide, tilt, at, **kw); put(m, me, mat, c, deep=.60, high=.12, wear=.10); R = euler((tilt[0], 0, tilt[1])); out = []; u = lambda a: kw.get("wob", .012) * np.sin(a * 3 + kw.get("seed", 0))
    for a in marks:
        d = np.array([np.sin(a), 0, np.cos(a)]) @ R.T
        for h0, h1 in ((-.40, -.22), (-.09, .09), (.22, .40)): p, n = onto(f, [np.array(at, float) + np.array([0, y + h * wide + u(a), 0]) @ R.T + d * 1.3 for h in (h0, h1)], -d); out.append(K.ribbon(p + n * (kw.get("lift", .022) * 1.5 + .006), n, .014))
    m.add(merged(out), mat, line)
def sheet(point, nu, nv, closed=False):
    """A surface point(u, v) -> place, u and v arrays 0..1; its outside is where u runs to the left (as in HauntedKit) and v down."""
    u, w = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1), indexing="ij"); p = point(u.ravel(), w.ravel()); k = np.array([i * (nv + 1) + j for i in range(nu) for j in range(nv)]); d = nv + 1; t = np.r_[np.c_[k, k + 1, k + d], np.c_[k + d, k + 1, k + d + 1]]
    v, n, i = soften(p, t, 120); return (v, n, i), None
def coil(r, thick, turns, h, n=40, sides=5): a = np.linspace(0, turns * TAU, n); return tube(np.c_[np.sin(a) * r, np.linspace(0, h, n), np.cos(a) * r], [thick], sides, crease=120)
def pouch(prof, by, sides=20, crease=100): return fluted(prof, sides, by, crease)
def ribs(n, deep): return lambda a, y, r: -deep * r * (1 - np.abs(np.cos(a * n / 2)))
def feather(points, w0, w1, n=6): return K.both_sides(K.ribbon(curve(points, n), (0, 0, 1), np.linspace(w0, w1, n)))
def glove(m, c, s=1.0, cuff="F3E6D0", sleeve="4C3B8E", joint=OAK, n=330, button=GOLD):
    """The lower arm: elbow ball, sleeve, cuff and a big hand with three fingers and a thumb. y runs to the finger tips."""
    put(m, knob((0, 0, 0), .112 * s, 8, 5), "wood", joint); put(m, along([(.105 * s, 0), (.15 * s, .55), (.175 * s, 1)], (0, .03, 0), (0, .25, 0), 10), "felt", sleeve); put(m, placed(lathe([(.15 * s, 0), (.20 * s, .02), (.205 * s, .075), (.12 * s, .09)], 11, 60), (0, .22, 0)), "felt", cuff)
    f = join(ball((0, .385, 0), (.155 * s, .135, .135 * s)), *[pill((x * s, .42, z), (x * 1.25 * s, .56 - abs(x) * .3, z), .062 * s, .056 * s) for x, z in ((-.095, 0), (0, .01), (.095, 0))], pill((0, .33, .10 * s), (0, .43, .19 * s), .055 * s, .05 * s), k=.03); soft(m, f, n, c, "felt", .036, low=(.28, .40))
    if button: put(m, disc((0, .27, .20 * s), (0, 0, 1), .045 * s, .015, 8), "brass", button)
def shoe(m, c, s=1.0, joint=OAK, leg="3C2F70", trim=GOLD, n=260, point=0.0):
    """The lower leg: y runs down to the sole, the toe points to -z."""
    put(m, knob((0, 0, 0), .115 * s, 8, 5), "wood", joint); put(m, along([(.105 * s, 0), (.125 * s, 1)], (0, .02, 0), (0, .17, 0), 9), "felt", leg)
    f = join(ball((0, .20, -.02), (.135 * s, .105, .16 * s)), ball((0, .215, -.17 * s), (.135 * s, .085, .16 * s)), pill((0, .23, -.25 * s), (0, .22 - point * .6, -.34 * s - point), .06 * s, .035), k=.05); f = both(f, lambda p: p[:, 1] - .292, k=.015); soft(m, f, n, c, "leather", .036); put(m, placed(lathe([(.125 * s, 0), (.155 * s, .015), (.155 * s, .06), (.12 * s, .075)], 10, 60), (0, .10, 0)), "felt", trim)
def sleeve(m, c, s=1.0, joint=OAK, top=None):
    """The upper arm."""
    put(m, knob((0, -.01, 0), .135 * s, 9, 5), "wood", joint); put(m, along([(.09 * s, 0), (.155 * s, .16), (.145 * s, .8), (.10 * s, 1)], (0, .02, 0), (0, .25, 0), 10), "felt", c)
    if top: put(m, hoop(.150 * s, .022, 10, 4, (0, .20, 0)), "felt", top)
def thigh(m, c, s=1.0): put(m, along([(.10 * s, 0), (.155 * s, .2), (.135 * s, .85), (.08 * s, 1)], (0, -.03, 0), (0, .23, 0), 10), "felt", c)
def web(at, rays, rings, wide=.02, lift=.012, sag=.12):
    """A spider's web on a surface at(u, v) -> (points, normals): threads along v, curves that hang between them."""
    out = []
    for u in rays: w = np.linspace(.03, .92, 7); p, n = at(np.full(7, u), w); out.append(K.ribbon(p + n * lift, n, wide))
    for r in rings:
        for a, b in zip(rays[:-1], rays[1:]): t = np.linspace(0, 1, 4); p, n = at(a + (b - a) * t, r - sag * r * 4 * t * (1 - t) * .6); out.append(K.ribbon(p + n * lift, n, wide * .85))
    return merged(out)
