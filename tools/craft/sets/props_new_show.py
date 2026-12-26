"""Only for photographs: the props side by side."""
import piece as P, props_new
ALL = dict(P.PIECES); ALL = {k: v for k, v in ALL.items() if k.startswith("prop_")}; P.PIECES.clear()
from weapons_new_kit import *
def laid(m, name, at, turn=(0, 0, 0), s=1.0):
    q = P.Piece("x", 9999); ALL["prop_" + name][0](q)
    for p in q.parts:
        v, n, i = placed((p["v"], p["n"], p["i"]), at, turn, s); m.parts.append({**p, "v": v, "n": n, "w": {"": np.ones(len(v))}})
def chest(m, name, at, open_, box=False):
    laid(m, name, at); a = np.radians(-109 if open_ else 0)
    laid(m, name + "_lid", np.array(at) + [0, .66, -.46], (np.degrees(a), 0, 0))
    if not open_: laid(m, "chest_lock", np.array(at) + [0, .62, .55])
    if box: laid(m, "coin_box", np.array(at) + [1.0, 0, .1])
@P.piece("show_props_a", 99999)
def a(m):
    for k, n in enumerate(("coin", "gem", "heart", "heart_green", "loot_0", "loot_1", "loot_2", "loot_3")): laid(m, n, ((k - 3.5) * .85, 0, 2.2), (0, -12, 0))
    for k, n in enumerate(("oil_can", "firecracker", "candy", "spare_key", "pocket", "bundle")): laid(m, n, ((k - 2.5) * 1.2, 0, 0), (0, -12, 0))
    for k, n in enumerate(("shield_round", "shield_spikes")): laid(m, n, (-1.8 + k * 1.3, .5, -2.4))
    for k, n in enumerate(("dart", "dart_gold")): laid(m, n, (1.0 + k * 1.3, .3, -2.4), (0, 60, 0))
@P.piece("show_props_b", 99999)
def b(m):
    chest(m, "chest", (-2.4, 0, 1.4), False); chest(m, "chest_grand", (0, 0, 1.4), False); chest(m, "chest_coins", (2.1, 0, 1.4), False, True)
    chest(m, "chest", (-2.4, 0, -1.2), True); laid(m, "crate", (-.6, 0, -1.2), (0, -20, 0)); laid(m, "barrel", (.8, 0, -1.2)); laid(m, "pot", (2.1, 0, -1.2))
    for k, n in enumerate(("shop_crate", "shop_crate_gold")): laid(m, n + "_side", (3.4, k * 1.2, -1.2)); laid(m, n + "_lid", (3.4, k * 1.2 + 1.0, -1.4))
@P.piece("show_props_c", 99999)
def c(m):
    for k, n in enumerate(("crate", "crate_desert", "crate_frozen", "crate_future", "crate_library", "crate_table")): laid(m, n, ((k % 3 - 1) * 1.6, 0, .9 - (k // 3) * 1.9), (0, 20, 0))
