"""Draws models without the game, for quick looks while sculpting.
   python3 tools/looks/preview.py out.png "head+hair_short+eyes_dots" "..." --yaw=20,110,200 --size=260"""
import sys
import numpy as np
from PIL import Image, ImageDraw
from shapes import euler

DYES = {"skin": "f6c39f", "hair": "6b4028", "trim": "ffc93d"}


def draw(pieces, size=300, yaw=20, pitch=-8, low=1.0, high=2.4, cx=0.0, dyes=None):
    """One picture of joined Model pieces; low..high is the height shown."""
    import model
    dyes = {**DYES, **(dyes or {})}
    ss = size * 2
    img = np.tile(np.array([0.62, 0.78, 0.72]), (ss * ss, 1)); deep = np.full(ss * ss, -1e9)
    r = euler((-pitch, 0, 0)) @ euler((0, yaw, 0))
    scale = ss / (high - low); mid = np.array([cx, (low + high) / 2, 0])
    light = np.array([-0.45, 0.65, 0.62]); light = light / np.linalg.norm(light)
    for hull in (True, False):
        for v, n, i, c, slot, shade, shine, line, sway, w in pieces:
            slot = np.broadcast_to(np.array(slot), (len(v),)); col = np.array(c, float).copy()
            for name, dye in dyes.items():
                pick = slot == model.SLOTS.index(name)
                col[pick] = model.rgb(dye) * np.asarray(shade)[pick][:, None]
            p, q = v, i
            if hull:
                if np.max(line) <= 0: continue
                p, q = v + n * 0.026 * np.asarray(line)[:, None], i[:, ::-1]
            p = (p - mid) @ r.T; nn = n @ r.T
            xy = np.stack([p[:, 0] * scale + ss / 2, ss / 2 - p[:, 1] * scale], 1)
            t = xy[q]
            area = (t[:, 1, 0] - t[:, 0, 0]) * (t[:, 2, 1] - t[:, 0, 1]) - (t[:, 1, 1] - t[:, 0, 1]) * (t[:, 2, 0] - t[:, 0, 0])
            seen = area < 0
            q, t, area = q[seen], t[seen], area[seen]
            if len(q) == 0: continue
            edge = np.maximum(np.linalg.norm(t[:, 1] - t[:, 0], axis=1), np.maximum(np.linalg.norm(t[:, 2] - t[:, 1], axis=1), np.linalg.norm(t[:, 0] - t[:, 2], axis=1)))
            steps = np.clip(np.ceil(edge * 1.3).astype(int), 1, 400)
            for s in np.unique(steps):
                a, b = np.meshgrid(np.arange(s + 1), np.arange(s + 1)); ok = a + b <= s
                bc = np.stack([a[ok], b[ok], s - a[ok] - b[ok]], 1) / s
                f = q[steps == s]
                pp = np.einsum("kc,fcd->fkd", bc, np.concatenate([xy[f], p[f][:, :, 2:]], 2)).reshape(-1, 3)
                at = np.floor(pp[:, :2]).astype(int)
                keep = ((at >= 0) & (at < ss)).all(1)
                if hull:
                    rgb = np.tile([0.17, 0.08, 0.20], (len(pp), 1))
                else:
                    m = np.einsum("kc,fcd->fkd", bc, nn[f]).reshape(-1, 3); m /= np.maximum(np.linalg.norm(m, axis=1), 1e-9)[:, None]
                    rgb = np.einsum("kc,fcd->fkd", bc, col[f]).reshape(-1, 3) ** 2.2
                    lit = np.clip((m @ light + 0.12) / 0.57, 0, 1); lit = lit * lit * (3 - 2 * lit)
                    rim = (1 - np.clip(m[:, 2], 0, 1)) ** 3 * 0.45
                    g = np.einsum("kc,fc->fk", bc, np.asarray(shine)[f]).ravel()
                    h = np.clip(m @ (light + [0, 0, 1]) / np.linalg.norm(light + [0, 0, 1]), 0, 1)
                    rgb = rgb * (np.array([0.42, 0.38, 0.55]) + lit[:, None] * np.array([0.85, 0.80, 0.68])) + (rim * lit)[:, None] * 0.6 + (np.clip((h - 0.93) / 0.035, 0, 1) * np.clip(g, 0, 1) * 0.7)[:, None]
                    rgb = rgb + np.clip(g - 1, 0, 1)[:, None] * rgb
                    rgb = np.clip(rgb, 0, 1) ** (1 / 2.2)
                spot = (at[:, 1] * ss + at[:, 0])[keep]; z, rgb = pp[keep, 2] - (0.0 if not hull else 1e-4), rgb[keep]
                order = np.argsort(z, kind="stable"); spot, z, rgb = spot[order], z[order], rgb[order]
                win = z >= deep[spot]
                spot, z, rgb = spot[win], z[win], rgb[win]
                img[spot] = rgb; deep[spot] = z          # last write is the nearest
    return Image.fromarray((img.reshape(ss, ss, 3) * 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)


def sheet(path, sets, yaws=(20,), **view):
    """sets: [(label, [model names])]"""
    import model
    size = view.get("size", 300); cols = max(1, min(len(sets), int(1800 // (size * len(yaws)))))
    rows = -(-len(sets) // cols)
    out = Image.new("RGB", (cols * size * len(yaws), rows * (size + 14)), "white"); pen = ImageDraw.Draw(out)
    for k, (label, names) in enumerate(sets):
        pieces = [p for n in names for p in model.MODELS[n].pieces]
        for y, yaw in enumerate(yaws):
            spot = ((k % cols * len(yaws) + y) * size, k // cols * (size + 14))
            out.paste(draw(pieces, yaw=yaw, **view), (spot[0], spot[1] + 14))
        pen.text(((k % cols) * len(yaws) * size + 4, k // cols * (size + 14) + 1), label, fill="black")
    out.save(path)
