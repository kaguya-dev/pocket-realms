"""An example to copy: a felt top hat with a button."""
from piece import *
@piece("sample_hat", 1100)
def hat(m):
    place = dict(by=(.02, 2.02, -.03), turn=(-7, 0, -8))
    felt = bumpy(turned([(0, 0), (.62, 0), (.63, .03), (.40, .07), (.37, .30), (.41, .52), (.38, .56), (0, .57)], round=.02), lambda p: .012 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3 + 1) * step(.3, .6, np.hypot(p[:, 0], p[:, 2])))
    m.add(mesh(move(felt, **place), (-.8, 1.85, -.8), (.8, 2.75, .8), .06, .3), "felt", "5B3F86", "head")
    m.add(placed(lathe([(.402, .075), (.396, .17)], 18), **place), "knit", "D9483F", "head")
