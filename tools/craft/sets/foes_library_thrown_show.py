"""Not shipped: what flies and falls in The Whispering Stacks, laid out to look at."""
from foes_haunted_show import bring
from foes_library_kit import *
import foes_library_thrown
@piece("zz_lt_big", 99999)
def big(m): [bring(m, "toy_" + n, p, t, s) for n, p, t, s in (("lb_stamp", (-2.6, 2.3, 0), (0, 0, 0), .45), ("lb_cart", (-.3, 2.3, 0), (0, 50, 0), .55), ("lb_screen", (2.2, 2.4, 0), (0, 0, 0), .55), ("lb_shut", (-2.4, .6, 0), (20, 30, 0), .5), ("lb_open", (.2, .5, 0), (25, 0, 0), .42), ("lb_burst", (2.3, .3, 0), (0, 0, 0), .45), ("lb_scenery0", (-2.4, -1.2, 0), (0, 0, 0), .7), ("lb_scenery1", (-.6, -1.2, 0), (0, 0, 0), .7), ("lb_scenery2", (1.2, -1.2, 0), (0, 0, 0), .7), ("lb_heap", (2.7, -1.0, 0), (25, 0, 0), .6))]
@piece("zz_lt_pop", 99999)
def pop(m):
    from scene_library import globe_small
    T = (25, 0, 0); bring(m, "toy_l_pop_base", (-1.6, 1.6, 0), T, .7); bring(m, "toy_l_pop_castle", np.array([-1.6, 1.6, 0]) + euler(T) @ np.array([0, .10, -1.0]), T, .7); bring(m, "toy_l_pop_lid", (1.6, 2.2, 0), (35, 0, 0), .6); bring(m, "toy_l_clock", (-2.3, -.9, 0), (0, 0, 0), 1.3); bring(m, "toy_lb_blob", (-.4, -.4, 0)); globe_small(At(m, (.8, -.4, 0), (0, 40, 20), 1.6))
    for i, x in enumerate((1.8, 2.7)): [bring(m, f"toy_l_fly{i}_{s}", (x, .5, 0), (35, 20, s * 22), 1.3) for s in (-1, 1)]; bring(m, f"toy_l_star{i}", (x, -.7, 0), (0, 0, 0), (.8, .8, .8))
