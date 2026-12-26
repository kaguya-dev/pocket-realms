"""Not shipped: Dicey Heights' toys put together at rest, to look at."""
from foes_haunted_show import *
import foes_table, foes_table_bosses
def pawn_(m, x=0): bring(m, "toy_t_pawn", (x, 0, 0)); [bring(m, "toy_t_pawn_fist", (x + s * .5, .62, .12)) for s in (-1, 1)]
def card_(m, x=0, yaw=0): bring(m, "toy_t_card", (x, .98, 0), (0, yaw, 0)); bring(m, "toy_t_card_legs", (x, .24, 0), (0, yaw, 0))
def cup_(m, x=0): bring(m, "toy_t_cup", (x, 0, 0)); bring(m, "toy_t_cup_dice", (x, 1.12, 0))
def book_(m, x=0): bring(m, "toy_t_book_spine", (x, 0, 0)); bring(m, "toy_t_book_left", (x - .1, .24, -.38), (0, -14, 0)); bring(m, "toy_t_book_right", (x + .1, .24, -.38), (0, 14, 0))
def glass_(m, x=0): bring(m, "toy_t_glass", (x, .95, 0)); bring(m, "toy_t_glass_sand", (x, .96, 0), size=.6); bring(m, "toy_t_glass_heap", (x, .34, 0), size=(1, .4, 1)); bring(m, "toy_t_glass_feet", (x, 0, 0))
@piece("zz_tf_all", 99999)
def s_all(m):
    q = Piece("x", 0); pawn_(q, -3.6); card_(q, -1.9); cup_(q, 0); book_(q, 1.85); glass_(q, 3.6)
    for p in q.parts: c = p["c"]; m.add((p["v"] * .30, p["n"], p["i"]), p["mat"], "FFFFFF", tint=lambda v, c=c: c)
def boss_(m, k, x=0, lift=0.0, tilt=0.0):
    """Bones about as in the rest pose of the big skeleton; the arms hang."""
    n = "toy_" + k + "_"; b = lambda w, *a, **q: bring(m, n + w, *a, **q); L = lift; b("keep", (x, 0, 0)); b("chest", (x, .84 + L, 0)); H = (x, 1.241 + .13 + L, .02); b("helmet", H, (np.degrees(tilt) + 12, 0, 0), .92); b("eyes", H, (np.degrees(tilt) + 12, 0, 0), .92)
    for s in (1, -1): b("tower%d" % s, (x + s * .63, .97 + L, -.04), (0, 0, -s * 11.5))
    for s in (-1, 1):
        T = (0, 0, -s * 125); d = euler(T) @ [0, 1, 0]; p = np.array([x + s * .34, 1.10 + L, 0]); b("arm", p, T); q = p + d * .242; T2 = (50, 0, -s * 150); b("fist", q, T2); e = euler(T2) @ [0, 1, 0]
        if s < 0: b("spade", q + e * .40, (12, 0, 10))
        else: b("shield", q + e * .3 + (.22, 0, .06), (0, -60, 0))
@piece("zz_tf_bosses", 99999)
def s_bosses(m):
    q = Piece("x", 0); boss_(q, "baron", -4.5, .3, -.26); boss_(q, "domino", -1.5, .5, -.42); boss_(q, "shuffle", 1.5, .3, -.26); boss_(q, "dragon", 4.6, .25, -.26)
    for p in q.parts: c = p["c"]; m.add((p["v"] * .23, p["n"], p["i"]), p["mat"], "FFFFFF", tint=lambda v, c=c: c)
