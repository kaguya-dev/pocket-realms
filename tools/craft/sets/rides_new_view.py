"""Only for photographs and measuring (never packed): the rides with a posed doll on the seat, and little trains."""
import json, struct
from rides_new import *
from PIL import Image
from shapes import _len
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..")) + "/"
def _turn(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def bones(anim="Sit_Floor_Idle", t=.3):
    b = open(ROOT + "game/assets/heroes/Knight.glb", "rb").read(); n = struct.unpack("<I", b[12:16])[0]; J, B = json.loads(b[20:20 + n]), b[28 + n:]
    def acc(k): a = J["accessors"][k]; w = J["bufferViews"][a["bufferView"]]; c = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]; return np.frombuffer(B, "<f4", a["count"] * c, w.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    N = J["nodes"]; T = [[np.array(x.get(k, d), float) for k, d in (("translation", (0, 0, 0)), ("rotation", (0, 0, 0, 1)), ("scale", (1, 1, 1)))] for x in N]; A = next(a for a in J["animations"] if a["name"] == anim)
    for ch in A["channels"]:
        s = A["samplers"][ch["sampler"]]; at, val = acc(s["input"])[:, 0], acc(s["output"]).astype(float); k = int(np.clip(np.searchsorted(at, t) - 1, 0, max(len(at) - 2, 0))); q = val[k]
        if len(at) > 1: e = val[k + 1]; e = -e if len(e) == 4 and q @ e < 0 else e; q = q + (e - q) * np.clip((t - at[k]) / (at[k + 1] - at[k]), 0, 1)
        p = ("translation", "rotation", "scale").index(ch["target"]["path"]); T[ch["target"]["node"]][p] = q / np.linalg.norm(q) if p == 1 else q
    up = {c: i for i, x in enumerate(N) for c in x.get("children", [])}
    def whole(i): t_, r, s = T[i]; m = np.eye(4); m[:3, :3] = _turn(r) * s; m[:3, 3] = t_; return whole(up[i]) @ m if i in up else m
    S = J["skins"][0]; inv = acc(S["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1); return {N[j]["name"]: whole(j) @ inv[k] for k, j in enumerate(S["joints"])}
POSE = bones()
DOLL = [f"doll_{x}" for x in "bcuffl bcuffr belt bootl bootr button cuffl cuffr handl handr head key legl legr scarf sleevel sleever tail tunic".split()]
CLOTHES = lambda k: [f"{a}_{k}" for a in ("top", "arm_left", "arm_right", "leg_left", "leg_right")] + ["doll_head", "doll_key"]
def go(v, by, yaw): return v @ euler((0, yaw, 0)).T + np.array(by, float)
def sit(m, names, seat, by=(0, 0, 0), yaw=0):
    for name in names:
        D = np.load(ROOT + f"build/craft/{name}.npz")
        for k in range(int(D["count"])):
            v, n = D[f"{k}_v"], D[f"{k}_n"]; o, on, W = np.zeros(v.shape), np.zeros(v.shape), np.zeros(len(v))
            for key in D.files:
                b = key[len(f"{k}_w_"):] if key.startswith(f"{k}_w_") else ""
                if b: w = D[key]; M = POSE[b]; o += (v @ M[:3, :3].T + M[:3, 3]) * w[:, None]; on += n @ M[:3, :3].T * w[:, None]; W += w
            o /= W[:, None]; on /= np.maximum(_len(on), 1e-9)[:, None]; c = D[f"{k}_c"]; uv = D[f"{k}_uv"] if f"{k}_uv" in D.files else None
            m.add((go(o + seat, by, yaw), go(on, (0, 0, 0), yaw), D[f"{k}_i"]), str(D[f"{k}_mat"]), "FFFFFF", "", tint=lambda v, c=c: c, image=Image.open(ROOT + f"build/craft/{name}_{k}.png") if uv is not None else None, uv=(lambda v, uv=uv: uv) if uv is not None else None)
def ride_(m, id, lift=True):
    R = RIDES[id]; up = V3(0, R["hover"] if lift else 0, 0)
    for p in [{"piece": f"ride_{id}_body", "at": (0, 0, 0)}] + R["parts"]:
        q = Piece("x", 0); PIECES[p["piece"]][0](q)
        for s in q.parts: s["v"] = s["v"] + np.array(p["at"]) + up; m.parts.append(s)
    return up
WHO = [DOLL + ["doll_hair"], CLOTHES("mage") + ["hair_long"], CLOTHES("barbarian") + ["hair_pigtails", "back_backpack"], CLOTHES("rogue") + ["hair_long", "neck_scarf"], CLOTHES("knight") + ["hair_curly"], DOLL + ["hair_ponytail", "hat_top_hat"]]
def crew(m, places, up=0):
    for who, at in zip(WHO, places): sit(m, who, np.array(at, float) + up)
for _id in RIDES:
    def one(m, id=_id): crew(m, RIDES[id]["seats"], ride_(m, id))
    def solo(m, id=_id): crew(m, [RIDES[id]["alone"]], ride_(m, id))
    def bare(m, id=_id): ride_(m, id)
    piece(f"zz_ride_{_id}", 10 ** 6)(one); piece(f"zz_solo_{_id}", 10 ** 6)(solo); piece(f"zz_bare_{_id}", 10 ** 6)(bare)
    for _r in range(3):                                                  # moved so that the doll of craft fit lands on the left seat of row r
        def fit(m, id=_id, r=_r): ride_(m, id, False); [p.update(v=p["v"] - np.array(RIDES[id]["seats"][2 * r])) for p in m.parts]
        piece(f"zz_fit{_r}_{_id}", 10 ** 6)(fit)
def behind(m): sit(m, [n for n in WHO[0] if n != "doll_hair"], V3(0, RISE, ROWS[1] - ROWS[0]))
piece("zz_behind", 10 ** 6)(behind)
def beside(m): sit(m, WHO[0], V3(-2 * SIDE, 0, 0))
piece("zz_beside", 10 ** 6)(beside)
