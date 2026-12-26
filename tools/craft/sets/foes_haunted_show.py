"""Not shipped: the toys put together at rest, to look at. Bones as in the skeleton's rest pose, but the arms hang."""
from foes_haunted_kit import *
from shapes import _len
SMALL = dict(felt="clay", plush="clay", knit="clay", paper="clay")
def bring(m, name, by=(0, 0, 0), turn=(0, 0, 0), size=1.0, mirror=False):
    p = Piece(name, 0); PIECES[name][0](p)
    for q in p.parts:
        me = placed((q["v"], q["n"], q["i"]), by, turn, size); c, u = q["c"], q["uv"]
        if u is not None: m.add(me, q["mat"], "FFFFFF", image=q["image"], uv=lambda v, u=u: u)
        else: m.add(me, q["mat"], "FFFFFF", tint=lambda v, c=c: c)
def limbs_of(m, key, at, s, arm="arm", hand="hand", thigh_="thigh", shoe_="shoe", swing=38):
    """Arms down and a little out, legs straight; y of a limb runs away from the body."""
    a = np.array(at, float)
    for x in (-1, 1):
        T = (0, 0, x * -(180 - swing)) if True else 0; d = euler(T) @ np.array([0, 1, 0]); p = np.array([x * .30, 1.107, 0]); bring(m, f"toy_{key}_{arm}", a + p * s, T, s); q = p + d * .242; T2 = (18, 0, x * -(180 - swing * .55)); bring(m, f"toy_{key}_{hand}", a + q * s, T2, s)
        if shoe_: bring(m, f"toy_{key}_{thigh_}", a + np.array([x * .171, .50, 0]) * s, (180, 0, 0), s); bring(m, f"toy_{key}_{shoe_}", a + np.array([x * .171, .292, 0]) * s, (180, 0, 0), s)
        else: bring(m, f"toy_{key}_{thigh_}", a + np.array([x * .19, .50, 0]) * s, (180, 0, 0), s)
KEYAT = {}
@piece("zz_hf_ghost", 99999)
def s_ghost(m): bring(m, "toy_ghost"); bring(m, "toy_ghost_face")
@piece("zz_hf_jack", 99999)
def s_jack(m): bring(m, "toy_jack_box"); bring(m, "toy_jack_spring", (0, .78, 0), size=(1, 1.04, 1)); bring(m, "toy_jack_lid", (0, .84, -.46), (np.degrees(-1.95), 0, 0)); bring(m, "toy_jack_head", (0, 1.72, 0)); bring(m, "toy_jack_face", (0, 1.72, 0))
@piece("zz_hf_witch", 99999)
def s_witch(m): bring(m, "toy_witch"); bring(m, "toy_witch_candy", (-.62, 1.12, .38), (14, 0, 17))
@piece("zz_hf_bear", 99999)
def s_bear(m): bring(m, "toy_bear_body", (0, .973, 0)); bring(m, "toy_bear_head", (0, 1.241, 0)); limbs_of(m, "bear", (0, 0, 0), 1, "arm", "paw", "leg", None)
