"""What every craft set imports: from piece import *

    @piece("hat_top_hat", 900)                      # name, most triangles allowed
    def top_hat(m):
        m.add(mesh(shape, low, high, h, keep), "felt", "3B2A4F", "head")
        m.add(slab(...), "button", "F2C230", "head", tint=lambda v: colours)      # tint: a colour (0..1, 3 wide) per point
        m.add(panel, "felt", "FFFFFF", "head", image=my_pil_image, uv=lambda v: uv_0_to_1)   # only for what needs its own picture

Space: metres, y up, z to the front, +x is the toy's left, the game's rest pose (arms straight out).
Bones: a name ("head", "chest", "hand.r", "handslot.r" ...) or v -> {bone: weight}: arm(+1 left / -1 right), leg(+-1), trunk.
Things that are no doll (scenery, bosses) use bone "" and stand on y = 0."""
from kit import *
from shapes import _len
import faces
PIECES = {}
MATS = {  # roughness, sheen, weave strength, weave size, metal, glow. Never invent one in a set; ask for it in your report.
    "skin": (.85, .5, .28, 95, 0, 0), "hair": (.80, .35, .70, 48, 0, 0), "felt": (.95, .6, .90, 62, 0, 0), "knit": (.95, .6, 1.0, 42, 0, 0), "plush": (1.0, .9, 1.2, 34, 0, 0),
    "leather": (.70, .3, .35, 60, 0, 0), "wood": (.65, .1, .25, 30, 0, 0), "paper": (.90, .1, .15, 80, 0, 0), "clay": (.75, .2, .20, 40, 0, 0), "plastic": (.35, 0, 0, 1, 0, 0),
    "ceramic": (.20, 0, 0, 1, 0, 0), "glass": (.08, 0, 0, 1, 0, 0), "tin": (.40, 0, .08, 30, .85, 0), "brass": (.35, 0, .05, 30, .80, 0), "glow": (.50, 0, 0, 1, 0, 3.0)}
HEAD = next(faces.heads())[1]                        # the head everything is worn on: a distance function
class Piece:
    def __init__(self, name, most): self.name, self.most, self.parts = name, most, []
    def add(self, m, mat, color, bone="", tint=None, image=None, uv=None):
        assert mat in MATS, f"unknown material {mat}"
        v, n, i = (np.asarray(x) for x in m)
        c = np.clip(tint(v), 0, 1) if tint else np.tile(rgb(color), (len(v), 1))
        w = bone(v) if callable(bone) else {bone: np.ones(len(v))}
        self.parts.append(dict(v=v, n=n, i=i, c=c, mat=mat, w=w, image=image, uv=uv(v) if uv else None)); return self
    def save(self, folder):
        os.makedirs(folder, exist_ok=True); D = {"count": len(self.parts), "most": self.most}
        for k, p in enumerate(self.parts):
            for a in "vnic": D[f"{k}_{a}"] = p[a]
            D[f"{k}_mat"] = p["mat"]
            for b, x in p["w"].items(): D[f"{k}_w_{b}"] = x
            if p["uv"] is not None: D[f"{k}_uv"] = p["uv"]; p["image"].convert("RGB").save(f"{folder}/{self.name}_{k}.png")
        np.savez(f"{folder}/{self.name}.npz", **D)
        t = sum(len(p["i"]) for p in self.parts); bad = [k for k, p in enumerate(self.parts) if not np.isfinite(p["v"]).all() or not np.isfinite(p["n"]).all()]
        print(f"{'ok  ' if t <= self.most and not bad else 'FAIL'} {self.name}: {t} of {self.most} triangles, {len({p['mat'] for p in self.parts})} materials{', broken points in ' + str(bad) if bad else ''}", flush=True); return t <= self.most and not bad
def piece(name, most):
    def keep(f): PIECES[name] = (f, most); return f
    return keep
