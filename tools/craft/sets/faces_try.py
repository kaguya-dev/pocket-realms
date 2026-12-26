"""Not shipped: the six eyes on the doll, with six hair styles."""
from piece import *
import eyes
A = {k: np.load(f"build/craft/{n}.npz") for k, n in dict(head="doll_head", bob="hair_bob", long="hair_long", short="hair_short", curly="hair_curly", spiky="hair_spiky", swept="hair_swept", ponytail="hair_ponytail").items()}
for kind, hair, col, skin, mood, tilt in (("dots", "bob", "A9512B", "EDB48F", "smile", 0), ("round", "long", "E3B04B", "F2BE99", "grin", -.2), ("sleepy", "short", "5A3A28", "D99A6C", "smile", 0), ("sharp", "spiky", "3BA7A0", "EDB48F", "smile", .7), ("sparkle", "ponytail", "E27BA6", "F6C8A8", "smile", -.2), ("button", "curly", "3B2A3F", "8E5A3C", "grin", 0)):
    def make(m, kind=kind, hair=hair, col=col, skin=skin, mood=mood, tilt=tilt):
        D = A["head"]; dark = "".join(f"{int(v * 215):02X}" for v in rgb(col))
        m.add((D["0_v"], D["0_n"], D["0_i"]), "skin", skin, "head", image=eyes.face(kind, skin, dark, mood, tilt), uv=lambda v: D["0_uv"])
        H = A[hair]
        for k in range(int(H["count"])): m.add((H[f"{k}_v"], H[f"{k}_n"], H[f"{k}_i"]), str(H[f"{k}_mat"]), col if k == 0 else "E8788F", "head")
    piece("zz_face_" + kind, 9000)(make)
