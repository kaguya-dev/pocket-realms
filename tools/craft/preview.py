"""A quick look at a model without Godot: python preview.py folder name out.png [yaw]"""
import sys, json, numpy as np
from PIL import Image
d, name, out = sys.argv[1:4]; yaw = np.radians(float(sys.argv[4]) if len(sys.argv) > 4 else 24); S = 700
head = json.load(open(f"{d}/{name}.json")); blob = open(f"{d}/{name}.bin", "rb").read()
V, N, C, T, b = [], [], [], [], 0
for s in head["surfaces"]:
    g = lambda k, t: np.frombuffer(blob, t, s["spans"][k][1] // 4, s["spans"][k][0])
    v = g(0, "<f4").reshape(-1, 3); V.append(v); N.append(g(1, "<f4").reshape(-1, 3)); C.append(g(2, "<f4").reshape(-1, 4)); T.append(g(3, "<i4").reshape(-1, 3) + b); b += len(v)
V, N, C, T = map(np.concatenate, (V, N, C, T)); V = V.astype(float)
c, s = np.cos(yaw), np.sin(yaw); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); p = np.radians(14); R = np.array([[1, 0, 0], [0, np.cos(p), -np.sin(p)], [0, np.sin(p), np.cos(p)]]) @ R
P, M = V @ R.T, N @ R.T
lo, hi = P[:, :2].min(0), P[:, :2].max(0); k = S * .94 / (hi - lo).max(); m = (lo + hi) / 2
col = C[:, :3] * (.30 + .75 * np.clip(M @ np.array([-.45, .6, .66]), 0, 1))[:, None] * (.45 + .55 * C[:, 3:4])
# splat many points per triangle, nearest wins
A = P[T]; area = np.linalg.norm(np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]), axis=1) / 2 * k * k
n = np.clip(np.ceil(area * 5), 2, 400).astype(int); t = np.repeat(np.arange(len(T)), n); rng = np.random.default_rng(0)
u = rng.random((len(t), 2)); f = u.sum(1) > 1; u[f] = 1 - u[f]; w = np.c_[1 - u.sum(1), u]
q = (A[t] * w[:, :, None]).sum(1); cc = (col[T[t]] * w[:, :, None]).sum(1)
x = ((q[:, 0] - m[0]) * k + S / 2).astype(int).clip(0, S - 1); y = (S / 2 - (q[:, 1] - m[1]) * k).astype(int).clip(0, S - 1)
o = np.argsort(q[:, 2]); im = np.full((S, S, 3), .82); im[y[o], x[o]] = cc[o]
Image.fromarray((im.clip(0, 1) * 255).astype("uint8")).save(out)
