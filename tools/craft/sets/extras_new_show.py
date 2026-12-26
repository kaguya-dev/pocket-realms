"""Only for photographs and measuring: each thing on the back with its strap and the key where the game would have to put it, and copies moved out for a cape."""
import extras_new
from piece import *
OWN_ = {n: f for n, (f, _) in PIECES.items()}; PIECES.clear()
LOW = {"snail": .14, "music_box": .27, "hourglass": .24, "inkwell": .20}; STRAP = {"backpack": "backpack", "quiver": "quiver", "wings": "wings", "balloon": "", "snail": "backpack", "ghost": "", "jetpack": "backpack", "music_box": "backpack", "spade": "quiver", "ladybug": "backpack", "battery": "backpack", "surfboard": "quiver", "hourglass": "backpack", "inkwell": "backpack"}
def room(kind):
    """How far today's look_plan must push the key out (BACKS[kind][0]) so its plate clears this thing. The key has size .8 there."""
    m = Piece("x", 9999); OWN_["back_" + kind](m); v = np.concatenate([p["v"] for p in m.parts]); y = .93 - LOW.get(kind, 0); r = np.hypot(v[:, 0], v[:, 1] - y) < .235; return max(0, -v[r][:, 2].min() - .484) if r.any() else 0
def shifted(m, name, k, by):
    n = len(m.parts); OWN_[name](m)
    for p in m.parts[n:]: p["v"] = p["v"] * k + by
for b_ in STRAP:
    def show(m, b=b_):
        out, low = room(b), LOW.get(b, 0); print(f"ROOM {b}: key out {out:.2f}, low {low:.2f}"); OWN_["back_" + b](m)
        if STRAP[b]: OWN_["strap_" + STRAP[b]](m)
        shifted(m, "key_classic", .8, np.array([0, .93 * .2 - low, -.72 - out + .07 + .72 * .8]))
    piece("show_back_" + b_, 2900)(show)
    def caped(m, b=b_): shifted(m, "back_" + b, 1, np.array([0, 0, -.14]))
    piece("show_caped_" + b_, 1500)(caped)
