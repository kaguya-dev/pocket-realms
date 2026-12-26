"""The approved rag doll itself, in parts that clothes may replace."""
from piece import *
import numpy as np, os
D = np.load(os.path.join(os.path.dirname(__file__), "..", "..", "..", "build/look07/plush.npz"))
KIND = {"skin": ("skin", "EDB48F"), "felt": ("skin", "EDB48F"), "hair": ("hair", "A9512B"), "tunic": ("felt", "3C74B4"), "sleeve": ("felt", "F2E4C8"), "knit": ("knit", "D9483F"), "leather": ("leather", "7E4A2C"), "trousers": ("felt", "54506E"), "button": ("plastic", "F0BE3C"), "brass": ("brass", "E2A23A")}
for part in [k[:-2] for k in D.files if k.endswith("_v")]:
    def make(m, part=part):
        w = {k[len(part) + 3:]: D[k] for k in D.files if k.startswith(part + "_w_")}; mat, col = KIND[str(D[part + "_mat"])]; more = {}
        if part == "head":
            faces_uv = lambda v: np.where((v[:, 2] < .02)[:, None], .02, np.c_[(v[:, 0] + .6) / 1.2, (v[:, 1] - 1.1) / 1.2]); more = dict(image=faces.a.im.resize((1024, 1024)), uv=faces_uv)
        m.add((D[part + "_v"], D[part + "_n"], D[part + "_i"]), mat, col, lambda v: w, **more)
    piece("doll_" + part, 5000)(make)
