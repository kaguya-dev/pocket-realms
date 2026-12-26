"""Three light heads that start from the game's own head. Writes meshes and face paintings for faces_blend.py."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "looks"))
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from shapes import *
from shapes import _len
from face import skull, reach
from hair import scalp, strand, combed
out = sys.argv[1] if len(sys.argv) > 1 else '.'
def st(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def squash(f, sx, sy, sz, mid=1.62):
    s = np.array([sx, sy, sz]); m = np.array([0, mid, 0])
    return lambda p: f((p - m) / s + m) * s.min()
ears = lambda y, r=1.0: twin(ball((.462, y, -.01), (.062 * r, .092 * r, .075 * r)))
def body(cloth):
    """Soft shoulders, only so the head does not float."""
    b = turned([(0, .62), (.30, .62), (.335, .80), (.31, .98), (.235, 1.10), (.12, 1.17), (0, 1.18)], round=.03)
    arm = twin(lock([(.22, 1.03, 0), (.36, .92, .02), (.43, .74, .06)], [.115, .12, .105], steps=8))
    b = join(b, arm, k=.05)
    return both(b, lambda p: .66 - p[:, 1], k=.03)
collar = join(ring((0, 1.115, .01), .205, .070), ball((0, 1.08, .20), (.08, .06, .05)), k=.03)
def heads():
    # 1: a stuffed rag doll. Slightly wide, embroidered face, thick yarn-like hair
    h = join(squash(skull, 1.05, .955, 1.03), k=0) if False else squash(skull, 1.05, .955, 1.03)
    big = [((-34, 78, .05), (-32, 46, .080), (-24, 30, .060)), ((8, 78, .05), (4, 48, .085), (2, 32, .062)), ((44, 76, .05), (37, 46, .080), (29, 30, .058))]
    top = squash(bumpy(scalp(.085, 1.95, 1.42, 1.24, 1.42, .05), combed(14, .016)), 1.05, .955, 1.03)
    fringe = squash(join(*[strand(*s, fat=[.10, .12, .055]) for s in big], k=.045), 1.05, .955, 1.03)
    sides = twin(lock([(.40, 1.80, .06), (.50, 1.55, .08), (.49, 1.30, .10), (.44, 1.19, .12)], [.12, .125, .115, .05], steps=12))
    back = lock([(0, 1.9, -.36), (0, 1.55, -.47), (0, 1.28, -.42)], [.22, .24, .12], steps=10)
    yield "a", h, [(join(top, fringe, sides, back, k=.05), "A9512B")], "felt"
    # 2: today's head, softer, with big shining eyes and a swept fringe
    h = join(skull, ears(1.52), ball((0, 1.475, .462), (.034, .026, .030)), k=.03)
    top = bumpy(scalp(.075, 1.97, 1.60, 1.32, 1.50, .05), combed(12, .007, .3))
    sweep = [strand((-52, 74, .05), (-28, 46, .10), (4, 27, .10), (30, 21, .055), fat=[.09, .125, .11, .03]), strand((-20, 84, .04), (12, 50, .10), (38, 30, .085), (58, 14, .035), fat=[.09, .12, .10, .03]),
             strand((-70, 60, .05), (-52, 34, .075), (-48, 12, .03), fat=[.10, .10, .03])]
    tuft = lock([(-.02, 2.16, -.06), (.03, 2.32, -.08), (.13, 2.40, -.05), (.22, 2.39, .0)], [.13, .10, .068, .028], steps=14)
    nape = join(*[strand((a, 10, .04), (a, -14, .05), (a * 1.0, -32, .03), fat=[.08, .085, .035]) for a in (112, 135, 158, 180, 202, 225, 248)], k=.06)
    yield "b", h, [(join(top, *sweep, tuft, nape, k=.035), "6B3A22")], "vinyl"
    # 3: round and squat, far-apart button eyes, two soft buns
    h = join(squash(skull, 1.09, .90, 1.06, 1.60), move(ears(1.50, .95), (.0, 0, 0)), k=.03)
    h = join(h, twin(ball((.498, 1.49, -.01), (.055, .080, .068))), k=.03)
    top = squash(bumpy(scalp(.070, 1.93, 1.58, 1.36, 1.56, .05), lambda p: -.030 * np.exp(-(p[:, 0] / .022) ** 2) * st(.1, .3, p[:, 1] - 1.6)), 1.09, .90, 1.06, 1.60)
    parts = [squash(strand((s * 6, 74, .05), (s * 22, 44, .085), (s * 46, 22, .07), (s * 66, 4, .03), fat=[.075, .125, .115, .035]), 1.09, .90, 1.06, 1.60) for s in (1, -1)]
    buns = twin(ball((.43, 2.13, -.10), (.215, .205, .21)))
    ties = twin(ring((.345, 2.005, -.09), .172, .040, (.58, .80, -.03)))
    yield "c", h, [(join(join(top, *parts, k=.05), buns, k=.015), "3B2A3F"), (ties, "F0B93A")], "vinyl"

# --- The painted faces: x -.6 to .6, y 1.1 to 2.3 ---------------------------------------------
N = 2048
def rgb(t): return tuple(int(t[k:k + 2], 16) for k in (0, 2, 4))
class Face:
    def __init__(self, skin): self.im = Image.new("RGB", (N, N), rgb(skin))
    def at(self, x, y): return ((x + .6) / 1.2 * N, (2.3 - y) / 1.2 * N)
    def poly(self, pts, color, blur=0, alpha=1.0):
        m = Image.new("L", (N, N)); ImageDraw.Draw(m).polygon([self.at(*p) for p in pts], fill=int(255 * alpha))
        self.im.paste(Image.new("RGB", (N, N), rgb(color)), mask=m.filter(ImageFilter.GaussianBlur(blur if blur else 1.2)))
    def egg(self, x, y, rx, ry, color, blur=0, alpha=1.0, tilt=0, power=2.0):
        t = np.linspace(0, 2 * np.pi, 80); c, s = np.cos(tilt), np.sin(tilt); p = lambda q: np.sign(q) * np.abs(q) ** (2 / power)
        a, b = p(np.cos(t)) * rx, p(np.sin(t)) * ry; self.poly(np.c_[x + a * c - b * s, y + a * s + b * c], color, blur, alpha)
    def line(self, pts, w, color, taper=.5):
        p = curve(pts, 40); d = np.gradient(p, axis=0); n = np.c_[-d[:, 1], d[:, 0]] / _len(d)[:, None]
        r = w * (taper + (1 - taper) * np.sin(np.linspace(0, np.pi, 40)))[:, None]; self.poly(np.r_[p + n * r, (p - n * r)[::-1]], color)
        for q in (0, -1): self.egg(*p[q], r[q][0], r[q][0], color)
    def stitch(self, pts, w, color, n):
        p = curve(pts, n * 6)
        for k in range(n): self.line([p[k * 6], p[k * 6 + 2], p[k * 6 + 4]], w, color, .8)
INK = "2A1A26"
a = Face("EDB48F")
for s in (1, -1):
    a.egg(.285 * s, 1.415, .070, .045, "E98B72", 40, .55)
    a.egg(.190 * s, 1.545, .058, .082, INK); a.egg(.190 * s + .018, 1.578, .019, .023, "FFFFFF"); a.egg(.190 * s - .020, 1.508, .009, .011, "C9A7B0")
    a.line([(.135 * s, 1.700), (.195 * s, 1.722), (.25 * s, 1.705)], .0105, "8A4326")
a.egg(0, 1.468, .026, .018, "D98A6C"); a.stitch([(-.060, 1.392), (-.030, 1.374), (0, 1.369), (.030, 1.374), (.060, 1.392)], .0065, "7A3A34", 5)
b = Face("F0BC98")
for s in (1, -1):
    x = .198 * s
    b.egg(.305 * s, 1.420, .070, .042, "F08F7C", 42, .45)
    b.egg(x, 1.552, .078, .104, INK); b.egg(x, 1.530, .061, .076, "5A3A2A"); b.egg(x, 1.500, .046, .040, "C98A4C", 16, .9); b.egg(x, 1.560, .034, .048, INK)
    b.egg(x + .028, 1.603, .027, .031, "FFFFFF"); b.egg(x - .030, 1.505, .012, .014, "FFFFFF")
    b.line([(x - .078 * s, 1.622), (x, 1.668), (x + .080 * s, 1.618)], .011, INK, .5)
    b.line([(.125 * s, 1.742), (.20 * s, 1.768), (.27 * s, 1.748)], .012, "5A2F1D")
b.line([(-.055, 1.385), (-.020, 1.366), (.020, 1.366), (.055, 1.385)], .0068, "8C4038")
c = Face("9B6242")
for s in (1, -1):
    x = .235 * s
    c.egg(.335 * s, 1.415, .070, .040, "D06A55", 42, .50)
    c.egg(x, 1.530, .066, .078, "1F141C"); c.egg(x + .021, 1.561, .022, .025, "FFFFFF"); c.egg(x - .022, 1.498, .009, .010, "D8B8A8")
    c.line([(.170 * s, 1.668), (.235 * s, 1.690), (.295 * s, 1.672)], .0115, "2E1D26")
c.egg(0, 1.462, .020, .012, "7E4A31")
t = np.linspace(0, np.pi, 30); c.poly(np.c_[np.cos(t) * .046, 1.402 - np.sin(t) * .044], "5C2230"); c.egg(0, 1.369, .024, .012, "E2787A")
if __name__ == '__main__':
  for n, f in (("a", a), ("b", b), ("c", c)): f.im.resize((1024, 1024), Image.LANCZOS).save(f"{out}/face_{n}.png")
  data = {}
  def put(key, m): data[key + "_v"], data[key + "_n"], data[key + "_i"] = m
  for n, h, hair, skin in heads():
      parts = [mesh(h, (-.7, 1.0, -.65), (.7, 2.35, .65), .055)]
      put(n + "_head", parts[0])
      for k, (f, col) in enumerate(hair):
          put(f"{n}_hair{k}", mesh(f, (-.8, .95, -.95), (.8, 2.6, .8), .030 if k == 0 else .026, .42 if k == 0 else .6)); data[f"{n}_hair{k}_c"] = np.array(rgb(col)) / 255
      put(n + "_body", mesh(body(0), (-.65, .55, -.45), (.65, 1.25, .45), .05)); put(n + "_collar", mesh(collar, (-.35, .95, -.35), (.35, 1.25, .35), .034))
      print(n, {k[2:-2]: len(data[k]) for k in data if k.startswith(n) and k.endswith("_i")}, "total", sum(len(data[k]) for k in data if k.startswith(n) and k.endswith("_i")))
  np.savez(f"{out}/faces.npz", **data)

