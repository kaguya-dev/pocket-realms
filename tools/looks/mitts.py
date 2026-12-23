"""Hands: round mittens with a thumb and finger creases, joined to the arm by a wrist."""
import numpy as np
from model import mix
from shapes import *


def _grooves(p):
    """Three creases where fingers meet, on the knuckle side."""
    tip = np.clip((p[:, 0] - 0.865) / 0.06, 0, 1)
    return -0.012 * tip * np.maximum.reduce([np.exp(-((p[:, 2] - z) / 0.013) ** 2) for z in (-0.056, 0.0, 0.056)])


_palm = join(ball((0.872, 1.104, 0), (0.112, 0.118, 0.122)), pill((0.755, 1.107, 0), (0.85, 1.106, 0), 0.066, 0.100), k=0.03)
_thumb = lock([(0.80, 1.075, 0.075), (0.842, 1.035, 0.132), (0.888, 1.008, 0.128)], [0.040, 0.044, 0.036])
_v, _n, _i = mesh(join(bumpy(_palm, _grooves), _thumb, k=0.018), (0.60, 0.92, -0.18), (1.02, 1.28, 0.22), 0.030, 0.75)
_wrist = mesh(can((0.68, 1.107, 0), 0.066, 0.10, 0.02, (1, 0, 0)), (0.56, 1.0, -0.1), (0.80, 1.2, 0.1), 0.040, 0.7)


def mitten(m, side, color, slot, shade=(0.92, 1.04), wrist=True):
    """side: "Left" or "Right". The wrist stretches from sleeve to hand, whatever the arm does."""
    end = side[0].lower()
    for piece, hold in (((_v, _n, _i), lambda v: np.ones(len(v))), (_wrist, lambda v: np.clip((np.abs(v[:, 0]) - 0.64) / 0.08, 0, 1))):
        if piece is _wrist and not wrist:
            continue
        piece = piece if side == "Left" else flipped(piece)
        m.add(piece, color, slot, lambda v: mix(v, **{f"lowerarm_{end}": 1 - hold(v), f"hand_{end}": hold(v)}), shade=shade)
