"""Not shipped: the four masters put together at rest."""
from foes_haunted_show import *
from foes_haunted_kit import *
def master(key, more=()):
    @piece("zz_hb_" + key, 99999)
    def f(m):
        C, H = np.array([0, .973, 0]), np.array([0, 1.241, 0]); bring(m, f"toy_{key}_body", C); bring(m, f"toy_{key}_cape", C + (0, .26, 0)); bring(m, f"toy_{key}_head", H); bring(m, f"toy_{key}_eyes", H); limbs_of(m, key, (0, 0, 0), 1)
        for n, at, t in more: bring(m, f"toy_{key}_{n}", at, t)
master("count", (("bow", (0, 1.103, .42), (0, 0, 0)),)); master("moth", (("tiara", (0, 1.961, .02), (-9, 0, 0)),)); master("straw", (("hat", (0, 1.941, -.04), (-11, 0, 7)), ("fork", (-.62, .55, .25), (12, 0, 4)))); master("patch", (("goggles", (0, 2.021, 0), (0, 0, 0)),))
@piece("zz_hb_bits", 99999)
def bits(m): bring(m, "toy_count_bar", (0, 1.9, 0), size=.7); bring(m, "toy_count_knot", (-1.0, .9, 0)); bring(m, "toy_lash", (.9, .4, 0), size=(1, 1, 2))
