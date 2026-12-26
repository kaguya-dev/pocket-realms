"""Not shipped: the four masters of The Whispering Stacks put together at rest, as DesertKnightLook does it."""
from foes_haunted_show import bring
from foes_library_kit import *
import foes_library_bosses
try: import foes_library_bosses2
except ImportError: pass
def master(key, lift, tilt):
    @piece("zz_lb_" + key, 99999)
    def f(m):
        C, H = np.array([0, .973 + lift, 0]), np.array([0, 1.241 + lift, 0]) + (0, .13, .02); T = np.degrees(tilt); bring(m, f"toy_{key}_keep"); bring(m, f"toy_{key}_chest", C); bring(m, f"toy_{key}_helmet", H, (T, 0, 0), .92); bring(m, f"toy_{key}_eyes", H, (T, 0, 0), .92)
        for s in (-1, 1):
            bring(m, f"toy_{key}_tower{s}", C + (s * .63, .13, -.04), (0, 0, -s * 11.5)); A = (0, 0, -s * 130); p = np.array([s * .30, 1.107 + lift, .05]); bring(m, f"toy_{key}_arm", p, A); q = p + euler(A) @ np.array([0, .242, 0]); B = (30, 0, -s * 140) if s > 0 else (55, 0, 125); bring(m, f"toy_{key}_fist", q, B); R = euler(B)
            if s > 0: bring(m, f"toy_{key}_shield", q + R @ np.array([.0, .3, 0]) + (.28, 0, .1), (0, -45, 0))
            else: bring(m, f"toy_{key}_spade", q + R @ np.array([0, .42, 0]), (14, 0, 6))
master("keeper", .95, -.5); master("blotch", .72, 0); master("fold", .85, -.16); master("late", .95, -.4)
@piece("zz_lb_heads", 99999)
def heads(m):
    for i, (k, t) in enumerate((("keeper", -29), ("blotch", 0), ("fold", -9), ("late", -23))): p = ((i % 2) * 2.0 - 1.0, 1.9 - (i // 2) * 2.3, 0); bring(m, f"toy_{k}_helmet", p, (t, 0, 0)); bring(m, f"toy_{k}_eyes", p, (t, 0, 0))
@piece("zz_lb_bits", 99999)
def bits(m): [bring(m, n, p, t) for n, p, t in (("toy_lb_worm", (-1.5, 1.5, 0), (0, 0, 0)), ("toy_lb_comma", (-.4, 1.7, 0), (0, 0, 0)), ("toy_lb_lost", (.7, 1.5, 0), (0, 0, 0)), ("toy_lb_ticket", (1.7, 2.1, 0), (0, 0, 0)), ("toy_lb_puddle", (-1.2, 0, 0), (25, 0, 0)), ("toy_lb_plane", (1.0, .3, 0), (0, 0, 0)))]
