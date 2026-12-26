"""Not shipped: the common toys of The Whispering Stacks put together at rest."""
from foes_library import *
from shapes import _len
from foes_haunted_show import bring
@piece("zz_lf_worm", 99999)
def s_worm(m):
    for i in range(5): t = i / 5; bring(m, f"toy_t_l_ring{i % 2}", (0, .22 + t * t * .86, -.62 + 1.05 * np.sin(t * 1.9)), size=.78 + .22 * t)
    bring(m, "toy_t_l_worm_head", (0, 1.2, .36))
@piece("zz_lf_plane", 99999)
def s_plane(m): bring(m, "toy_t_l_leader", (0, 1.15, .1)); [bring(m, f"toy_t_l_wing{i}", p) for i, p in enumerate(((-.72, .95, -.42), (.72, .95, -.42), (0, 1.75, -.62)))]
@piece("zz_lf_ink", 99999)
def s_ink(m): bring(m, "toy_t_l_ink"); bring(m, "toy_t_l_ink_wave", (0, 1.24, 0)); bring(m, "toy_t_l_ink_quill", (.62, .72, .16), (6, 0, -20))
@piece("zz_lf_tome", 99999)
def s_tome(m):
    bring(m, "toy_t_l_tome_spine"); bring(m, "toy_t_l_knight", (0, .42, .12)); bring(m, "toy_t_l_lance", (.62, 1.02, .42), (-31, 0, 0))
    for s in (-1, 1): bring(m, f"toy_t_l_tome_cover{s}", (s * .1, .3, -.42), (0, s * 60, 0)); bring(m, "toy_t_l_tome_foot", (s * .3, .12, 0))
@piece("zz_lf_ribbon", 99999)
def s_ribbon(m):
    for i in range(7): bring(m, f"toy_t_l_satin{min(i, 1)}", (np.sin(-i * .8) * .07, .2 + i * .251, 0))
    bring(m, "toy_t_l_satin_head", (0, .2 + 7 * .251, 0))
@piece("zz_lf_bits", 99999)
def s_bits(m): [bring(m, n, p) for n, p in (("toy_l_crate0", (-1.3, 0, 0)), ("toy_l_crate1", (0, 0, -.5)), ("toy_l_crate2", (1.3, 0, 0)), ("toy_t_l_bow", (-.7, .7, 1.0)), ("toy_l_drop", (.2, .5, 1.0)), ("toy_l_spike", (1.0, 0, 1.0)), ("toy_t_l_crumbs", (-.4, 1.4, -.5)))]
