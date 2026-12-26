"""What a child finds in the kitchen drawer: tins, circuit boards, cardboard, batteries, fairy lights. For Neon Skyworks."""
from scene_forest_kit import *
from shapes import _len
CARD, CARDD, CARDL, PCB, PCBL, TRACE, TIN, NAVY, INKY = "D2A067", "A9743F", "E8C08A", "2B8268", "3E9F80", "E8BC55", "C6D0DC", "33438C", "25264A"
CORAL, SUN, SKY, ROSE, LILAC, LIME, COPPER, PAPER = "E2604F", "F0B233", "45A9D4", "E57BA6", "8A74D0", "8FD16A", "C5753C", "F7EBD2"
LIGHTS = ["7FE9F2", "FFD36B", "FF9CC4", "B4F08A"]                  # the only things that shine
def P(m, by=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    """A place: P(m, ...) gives add() for things that belong together."""
    return lambda me, mat, color, shade=None: add(m, placed(me, by, turn, scale), mat, color, shade)
def tin(a, r, h, n=12, y=0.0, label=None, span=(.18, .82), rib=.05, body=TIN, top=True, stripe=None):
    """A food can with its rolled rims and the paper still on. a: what P() gives."""
    e = min(rib, h * .12); prof = [(r * .97, y), (r + e * .5, y + e * .6), (r, y + e * 1.4), (r, y + h - e * 1.4), (r + e * .5, y + h - e * .6), (r * .95, y + h)] + ([(r * .90, y + h - e), (0, y + h - e)] if top else [])
    if r < .5: prof = [(r + e * .6, y), (r, y + e), (r, y + h - e), (r + e * .7, y + h)] + ([(r * .88, y + h), (0, y + h - e)] if top else [])
    a(rev(prof, n, 50), "tin", body, None if not y < .01 else (lambda v: np.ones(len(v))))
    if label: lo, hi = y + h * span[0], y + h * span[1]; a(rev([(r + .012, lo), (r + .012, hi)], n, 50), "paper", label)
    if stripe: lo, hi = y + h * (span[0] + .16), y + h * (span[1] - .16); a(rev([(r + .022, lo), (r + .022, hi)], n, 50), "paper", stripe)
def bulb(a, at, color, r=.09, cap=True, up=False, n=5):
    """A fairy light hanging down (or standing up) from the point at."""
    s = 1 if up else -1; q = [(r * .55, 0), (r, s * r * 1.1), (0, s * r * 2.4)]; q = q if up else q[::-1]
    a(placed(rev(q, n, 95), at), "glow", color)
    if cap: c = [(r * .62, -s * r * .7), (r * .66, s * r * .2)]; a(placed(rev(sorted(c, key=lambda p: p[1]) + ([] if up else [(0, r * .8)]), n, 60), at), "wood", INKY)
def card(size, c=(0, 0, 0), turn=(0, 0, 0), front=CARD, edge=CARDD, cut=0):
    """Cardboard: the cut edges are darker. Gives (mesh, colours) for a(mesh, "paper", colours)."""
    b = brick(size, cut=cut); thin = int(np.argmin(size)); me, col = dyed(b, lambda q: np.where((np.abs(q[:, thin]) > size[thin] * .49)[:, None], rgb(front), rgb(edge))); return placed(me, c, turn), col
def board(a, w, d, t=.12, by=(0, 0, 0), turn=(0, 0, 0), traces=(), chips=(), dots=(), color=PCB):
    """A circuit board lying flat: gold ways, black chips with legs, solder dots. All x, z in metres from its middle."""
    g = lambda q: placed(q, by, turn); a(g(brick((w, t, d), cut=0)), "wood", color); y = t / 2 + .008
    if traces: a(g(merged([ribbon([(x, y, z) for x, z in way], (0, 1, 0), .06) for way in traces])), "wood", TRACE)
    if dots: a(g(merged([fan([(x + np.sin(q) * .075, y + .004, z + np.cos(q) * .075) for q in np.arange(6) * TAU / 6], (x, y + .02, z), (0, 1, 0)) for x, z in dots])), "wood", "F3D88C")
    for x, z, cw, cd in chips:
        a(g(brick((cw, .14, cd), (x, y + .05, z), 0)), "wood", INKY)
        a(g(merged([ribbon([(x + k * cw / 4, y + .012, z - cd / 2 - .07), (x + k * cw / 4, y + .012, z + cd / 2 + .07)], (0, 1, 0), .05) for k in (-1, 0, 1)])), "wood", "DDE3EA")
def battery(a, r, h, n=10, body=NAVY, head=COPPER, by=(0, 0, 0), turn=(0, 0, 0)):
    g = lambda q: placed(q, by, turn); a(g(rev([(r * .94, 0), (r, r * .12), (r, h * .62)], n, 60)), "wood", body); a(g(rev([(r * 1.01, h * .62), (r * 1.01, h * .96), (r * .92, h), (0, h)], n, 60)), "brass", head); a(g(rev([(r * .36, h), (r * .36, h + r * .42), (0, h + r * .42)], n - 2, 50)), "tin", TIN)
def straw(m, path, r, a_="E2604F", b_=PAPER, sides=6, every=1):
    """A striped drinking straw along points."""
    p = np.asarray(path, float); me = tube(p, [r], sides, crease=95); v, n, i = me; k = len(p) - 1; seg = np.minimum(np.arange(len(i)) // (2 * sides), k - 1); two = np.where((seg // every % 2 == 0)[:, None], rgb(a_), rgb(b_))
    me, c = dyed(me, lambda q: two); add(m, me, "paper", c)
def stripes(me, count, c1, c2, axis="around"):
    """Colours in turn round the y axis (count of them), or up it (count per metre)."""
    f = (lambda q: np.floor((np.arctan2(q[:, 0], q[:, 2]) % TAU) / TAU * count + 1e-6)) if axis == "around" else (lambda q: np.floor(q[:, 1] * count))
    return dyed(me, lambda q: np.where((f(q).astype(int) % 2 == 0)[:, None], rgb(c1), rgb(c2)))
def tile_flat(c, w, h, z=0.0): x, y = c; return np.array([(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)], float), np.tile((0, 0, 1.0), (4, 1)), np.array([(0, 1, 2), (0, 2, 3)])
def eyes_flat(g, x, y, z, r, a): a(g(merged([fan([(s * x + np.cos(q) * r, y + np.sin(q) * r * 1.3, z) for q in np.arange(8) * TAU / 8], (s * x, y, z + .01), (0, 0, 1)) for s in (1, -1)])), "clay", "2B1830")
def arch(w, h, n=6): a = np.linspace(0, np.pi, n); return np.r_[[(-w / 2, 0), (w / 2, 0)], np.c_[np.cos(a) * w / 2, h - w / 2 + np.sin(a) * w / 2]]
