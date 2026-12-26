"""Not shipped: every toy of the desert put together as its script does, for photographs."""
from foes_desert_kit import *
from shapes import _len
import foes_desert, foes_desert_bosses, scene_forest_view as V
def put(m, name, M=np.eye(4)):
    p = Piece(name, 0); PIECES[name][0](p); R = M[:3, :3]; N = np.linalg.inv(R).T
    for q in p.parts: n = q["n"] @ N.T; m.add((q["v"] @ R.T + M[:3, 3], n / _len(n)[:, None], q["i"]), q["mat"], "FFFFFF", tint=lambda v, c=q["c"]: c)
def T(by=(0, 0, 0), turn=(0, 0, 0), s=1.0): M = np.eye(4); M[:3, :3] = euler(turn) * np.array(s); M[:3, 3] = by; return M
def cast(m, x, z, yaw, k):
    B = T((x, 0, z), (0, yaw, 0), .5 if k != "camel" else .62)
    if k == "crab": [put(m, "toy_d_crab" + n, B @ T(p, t)) for n, p, t in (("", (0, 0, 0), (0, 0, 0)), ("_legs", (0, .3, 0), (0, 0, 0)), ("_pail", (0, .62, -.14), (-14, 0, 0)), ("_claw1", (.56, .42, .26), (0, 6, 0)), ("_claw-1", (-.56, .42, .26), (0, -6, 0)))]
    if k == "cactus": put(m, "toy_d_pot", B); [put(m, "toy_d_cactus" + n, B @ T((0, .62, 0)) @ T(p)) for n, p in (("", (0, 0, 0)), ("_arm1", (.42, .42, .02)), ("_arm-1", (-.42, .42, .02)))]
    if k == "camel": put(m, "toy_d_camel", B); put(m, "toy_d_camel_head", B @ T((0, .95, .52)))
    if k == "tower": put(m, "toy_d_tower", B)
    if k == "snake":
        P = [np.array([np.sin(-i * 1.05) * .14 * (.4 + i / 6 * 1.6), .24 + (1 - i / 6) ** 2.2 * 1.12, .24 - i / 6 * 1.75 + np.sin(i / 6 * np.pi) * .12]) for i in range(7)]; put(m, "toy_d_snake", B @ T(P[0] + (0, .12, 0), (6, 0, 0)))
        for i in range(6): w = P[i] - P[i + 1]; put(m, "toy_d_link%d" % i, B @ T(P[i + 1], (0, np.degrees(np.arctan2(w[0], w[2])), 0)) @ T(turn=(-np.degrees(np.arctan2(w[1], np.hypot(w[0], w[2]))), 0, 0)))
def boss(m, x, z, yaw, k):
    up, tilt = dict(d_knight=(0, 0), pharaoh=(.35, -16), genie=(.55, -16), digger=(0, -7))[k]; B = T((x, 0, z), (0, yaw, 0), .72); P = lambda n, M: put(m, f"toy_{k}_{n}", B @ M); U = T((0, up, 0)); P("keep", T()); C = U @ T((0, .92, 0)); P("chest", C); H = U @ T((0, 1.24 + .13, .02), (tilt, 0, 0), .92); P("helmet", H); P("eyes", H)
    for s in (1, -1): P("tower%d" % s, C @ T((s * .63, .13, -.04), (0, 0, -s * 11))); A = U @ T((s * .55, .98, 0), (0, 0, -s * 125)); P("arm", A); L = U @ T((s * .78, .82, .02), (62, 0, -s * 172)); P("fist", L); P(*(("spade", U @ T((-.88, .82, .42), (18, 0, 12))) if s < 0 else ("shield", U @ T((.95, .78, .46), (0, -70, 0)))))
@piece("zz_desert_foes", 999999)
def v_foes(m):
    for i, k in enumerate(("crab", "snake", "cactus", "camel", "tower")): cast(m, (-1.9, -1.0, 0, 1.05, 2.0)[i], .7, 14, k); cast(m, (-1.9, -1.0, 0, 1.05, 2.0)[i], -1.1, 205, k)
    V.doll(m, (-5.6, 0, 3.6), 10, .5)
@piece("zz_desert_bosses", 999999)
def v_bosses(m):
    for i, k in enumerate(("d_knight", "pharaoh", "genie", "digger")): boss(m, -2.55 + 1.75 * i, 0, 8, k)
