#!/usr/bin/env python3
"""Turns the sculpted pieces of build/craft into the files the game reads. PACKING.md says what it expects of a piece.
   tools/craft/pack.py                    every piece, about a minute; writes game/assets/craft/
   tools/craft/pack.py --check NAMES      only says what would happen to these pieces (beginnings of names are fine)
   tools/craft/pack.py --add NAMES       only these things, the rest stays as packed
   tools/craft/pack.py --stuffs           also draws the shared cloth, wood and leather textures again
   Needs numpy, Pillow and the Godot in .tools. Turns and memory limits are taken care of."""
import ast, glob, hashlib, json, os, pickle, struct, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
CRAFT, WORK, OUT = ROOT + "/build/craft", ROOT + "/build/pack", ROOT + "/game/assets/craft"
SLOTS = ["fixed", "skin", "hair", "top", "legs", "boots", "hat", "cape", "extra", "trim", "gear", "face", "worn", "neck", "back"]     # as in tools/looks/model.py
KINDS = ["skin", "hair", "felt", "knit", "plush", "leather", "wood", "paper", "clay", "plastic", "ceramic", "glass", "tin", "brass", "glow"]     # as in game/shaders/craft_stuff.gdshaderinc
OWN = {"hat_": "hat", "cape_": "cape", "neck_": "neck", "back_": "back", "face_": "worn", "horns_": "extra", "top_": "top", "arm_": "top", "armor_": "gear", "weapon_": "gear"}
LEAST = {"hair_": ("hair", .9), "beard_": ("hair", .9), "cape_": ("cape", .55), "top_": ("top", .4), "neck_": ("neck", .4), "hat_": ("hat", .35), "back_": ("back", .35), "horns_": ("extra", .35), "face_": ("worn", .3), "key_": ("trim", .6)}
PICTURE = 256           # pixels of one own picture; 512 once a piece brings one that large
INKED = ("foe_", "boss_", "pet_", "ride_", "prop_", "toy_", "weapon_")      # things with an ink line around them
SOFT = ("felt", "knit", "plush", "leather", "paper", "hair")
## The approved doll stands in for pieces nobody has sculpted yet: name in the game -> its parts, with their dyes.
DOLL = {"head": [("head", "face")], "hair_bob": [("hair", "hair")], "hair_bob_crown": [("hair", "hair")],
        "top_knight": [("tunic", "top"), ("belt", "fixed"), ("button", "fixed")], "neck_scarf": [("scarf", "neck"), ("tail", "neck")], "key_classic": [("key", "trim")],
        **{f"arm_{long}_knight": [(p + t, d) for p, d in (("sleeve", "fixed"), ("cuff", "top"), ("hand", "skin"))] for long, t in (("left", "l"), ("right", "r"))},
        **{f"leg_{long}_knight": [(p + t, d) for p, d in (("leg", "legs"), ("bcuff", "legs"), ("boot", "boots"))] for long, t in (("left", "l"), ("right", "r"))}}
## What a set file did not say and the rules get wrong. A set's own DYES win.
GAPS = {"neck_leaves": {"E08A35": "neck", "EDB04A": "neck", "C8562E": "neck"}, "weapon_leek": {"clay": "gear"},
        "prop_chest": {"wood": "gear", "brass": "trim"}, "prop_chest_": {"wood": "gear", "brass": "trim"}, "prop_chest_lock": {"brass": "fixed"}}      # worlds colour their chests
## Worn pieces that never had an older one: whose sway, place and dyes they are measured by.
LIKE = {"hat_pioneer": "hat_top_hat", "cape_pioneer": "cape_mage"}
NEAR_BODY = {"head": ["tunic"], "hair": ["head"], "beard": ["head"], "hat": ["head"], "horns": ["head"], "face": ["head"], "neck": ["head", "tunic"], "cape": ["tunic", "head"], "back": ["tunic"], "top": ["head", "legl", "legr"],
             "armor": ["head", "legl", "legr"], "arm": ["tunic"], "leg": ["tunic", "bootl", "bootr"]}


def hexa(t): return np.array([int(t[k:k + 2], 16) / 255 for k in (0, 2, 4)])
def light(c): return c @ np.array([.30, .59, .11])
def unit(v): return v / np.maximum(np.linalg.norm(v, axis=1), 1e-9)[:, None]
def areas(v, i): return np.linalg.norm(np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]), axis=1) / 2


# --- Today's pieces, to compare with -----------------------------------------------------------
class Old:
    KEYS = {"v": ("<f4", 3), "n": ("<f4", 3), "c": ("<f4", 4), "s": ("<f4", 2), "l": ("<f4", 2), "b": ("<i4", 4), "w": ("<f4", 4), "i": ("<i4", 3)}
    def __init__(self):
        path = WORK + "/old.raw"
        if not os.path.exists(path):
            os.makedirs(WORK, exist_ok=True); godot("look_raw", "--into=" + path)
        raw = open(path, "rb").read(); size = struct.unpack("<I", raw[:4])[0]
        head = json.loads(raw[4:4 + size]); self.data, self.models, self.bones = raw[4 + size:], head["models"], head["bones"]
        for name, other in LIKE.items(): self.models.setdefault(name, self.models[other])
        self.rest = {b: np.array(m).reshape(3, 4) for b, m in head["rest"].items()}
    def get(self, name):
        return {k: np.frombuffer(self.data, self.KEYS[k][0], size // 4, at).reshape(-1, self.KEYS[k][1]) for k, (at, size) in self.models[name].items()}
    def share(self, name):
        m = self.get(name); a = areas(m["v"], m["i"]); share = np.bincount((m["c"][:, 3] * 255).astype(int)[m["i"][:, 0]], a, 15) / a.sum()
        return {SLOTS[k]: share[k] for k in np.argsort(-share) if share[k] > .01}
    def list(self):
        lines = ["name  triangles  lowest corner  highest corner  share of each dye  most sway"]
        for name in sorted(self.models):
            m = self.get(name)
            lines.append(f"{name}  {len(m['i'])}  {np.round(m['v'].min(0), 2)}  {np.round(m['v'].max(0), 2)}  " + " ".join(f"{d}:{x:.2f}" for d, x in self.share(name).items()) + f"  sway {m['l'][:, 1].max():.2f}")
        open(WORK + "/names.txt", "w").write("\n".join(lines) + "\n")


def godot(scene, *more):
    code = subprocess.call([ROOT + "/tools/run", "--headless", f"res://dev/{scene}.tscn", "--", "--autopilot=none", *more], cwd=ROOT, env={**os.environ, "LIMIT": "200"})
    if code: sys.exit(f"{scene} failed ({code})")


# --- Reading pieces and the sculptors' tables ----------------------------------------------------
def load(name):
    D = np.load(f"{CRAFT}/{name}.npz"); out = []
    for k in range(int(D["count"])):
        p = {"v": D[f"{k}_v"].astype(float), "n": unit(D[f"{k}_n"].astype(float)), "i": D[f"{k}_i"].astype(int), "c": D[f"{k}_c"].astype(float), "mat": str(D[f"{k}_mat"]), "at": k, "from": name}
        p["w"] = {f[len(f"{k}_w_"):]: D[f].astype(float) for f in D.files if f.startswith(f"{k}_w_")}
        if f"{k}_uv" in D.files: p["uv"], p["image"] = D[f"{k}_uv"].astype(float), f"{CRAFT}/{name}_{k}.png"
        out.append(p)
    return out

def tables():
    found = {"DYES": dict(GAPS), "SWAY": {}}
    for f in sorted(glob.glob(os.path.dirname(os.path.abspath(__file__)) + "/sets/*.py")):
        try: tree = ast.parse(open(f).read())
        except SyntaxError: continue        # somebody is writing it right now
        for line in tree.body:
            if isinstance(line, ast.Assign) and getattr(line.targets[0], "id", "") in found:
                try: found[line.targets[0].id].update(ast.literal_eval(line.value))
                except ValueError: print(f"!! {os.path.basename(f)}: {line.targets[0].id} may only hold plain constants")
    return found["DYES"], found["SWAY"]

def rule(table, name):
    fits = [k for k in table if k == name or k.endswith("_") and name.startswith(k)]
    return table[max(fits, key=len)] if fits else None

def pick(rules, p):
    """What a table says about one part: by its number, its material or its colour."""
    for key, value in rules.items():
        if key == p["at"] or key == p["mat"]: return value
    for key, value in rules.items():
        if isinstance(key, str) and len(key) == 6 and all(x in "0123456789abcdefABCDEF" for x in key) and np.abs(p["mean"] - hexa(key)).max() < .10: return value


# --- Dyes -----------------------------------------------------------------------------------------
def main_color(parts):
    """The colour that covers most, among parts that may take a dye."""
    free = [p for p in parts if p["mat"] not in ("skin", "glow", "glass")] or parts
    return max(((sum(q["area"] for q in free if near(q["mean"], p["mean"])), -k, p["mean"]) for k, p in enumerate(free)), key=lambda x: x[:2])[2]
def near(a, b): return np.linalg.norm(a - b) < .17

def dye(name, parts, special, base, before):
    first = name.split("_")[0] + "_"; rank = name[-2:] in ("_1", "_2", "_3"); most = base if base is not None and rank else main_color(parts)
    leather = any(p["mat"] == "leather" for p in parts)
    for p in parts:
        if "dye" in p: continue
        said = pick(special or {}, p); mat = p["mat"]
        if said is not None: p["dye"] = said; continue
        if name == "head": d = "face"
        elif mat == "skin": d = "skin"
        elif mat == "glow": d = "fixed"
        elif first in ("hair_", "beard_"): d = "hair" if mat == "hair" or near(p["mean"], most) else "extra"
        elif first == "key_": d = "trim"
        elif first == "charm_": d = "trim" if name in ("charm_1", "charm_2", "charm_hook") or name == "charm_3" and mat in ("brass", "tin") else "fixed"
        elif first == "leg_": d = "boots" if mat == "leather" or not leather else "legs"
        elif first in OWN and mat != "glass" and near(p["mean"], most) and (before is None or before.get(OWN[first], 0) > .1): d = OWN[first]      # never where today's piece hardly has it, like the leek
        elif first in ("armor_", "weapon_") and mat in ("brass", "tin"): d = "trim"
        elif first == "scene_" and mat in ("felt", "plush") and any(x in name for x in ("_tree", "_bush", "_flower", "_tuft")) and p["mean"].min() > .74 and np.ptp(p["mean"]) < .12: d = "extra"
        else: d = "fixed"
        p["dye"] = d
    return most


# --- Soft shadows ----------------------------------------------------------------------------------
def covered(v, n, others, reach=.34):
    """How much of the sky over each point is hidden by nearby surfaces, 0..1. Triangles count as small discs."""
    out = np.zeros(len(v), "f4")
    if not others: return out
    c = np.concatenate([q["v"][q["i"]].mean(1) for q in others]).astype("f4"); m = np.concatenate([np.cross(q["v"][q["i"][:, 1]] - q["v"][q["i"][:, 0]], q["v"][q["i"][:, 2]] - q["v"][q["i"][:, 0]]) for q in others]).astype("f4") / 2
    a = np.linalg.norm(m, axis=1); m = m / np.maximum(a, 1e-12)[:, None]; v, n = v.astype("f4"), n.astype("f4")
    for s in range(0, len(v), 700):
        d = c[None] - v[s:s + 700, None]; r2 = (d * d).sum(2) + 1e-8; r = np.sqrt(r2)
        up = np.clip(np.einsum("ijk,ik->ij", d, n[s:s + 700]) / r, 0, 1); to = np.clip(-np.einsum("ijk,jk->ij", d, m) / r, 0, 1)
        out[s:s + 700] = (a * up * to / (np.pi * r2 + a) * np.clip(1 - r / reach, 0, 1) ** .5).sum(1)
    return np.clip(out * 1.5, 0, 1)

def uneven(v):
    """Handmade things are never one flat colour."""
    p = v * 21.0
    return (np.sin(p[:, 0] + 1.3 * np.sin(p[:, 1] * .7)) * np.sin(p[:, 1] * 1.1 + 1.7 * np.sin(p[:, 2] * .6)) * np.sin(p[:, 2] * .9 + 1.1 * np.sin(p[:, 0] * .8 + 2)))


def blurred(h, r):
    """A soft blur of a picture that tiles."""
    f = np.fft.fftfreq(h.shape[0])[:, None] ** 2 + np.fft.fftfreq(h.shape[1])[None] ** 2
    return np.fft.ifft2(np.fft.fft2(h) * np.exp(-2 * (np.pi * r) ** 2 * f)).real

# --- Own pictures -----------------------------------------------------------------------------------
PICTURES = []           # (key, RGBA image)
def picture(p, worn):
    """Splits a picture into its cloth colour, which can be dyed, and what is drawn on it. A thing keeps the whole picture. Equal pictures are kept once. Returns the layer."""
    im = Image.open(p["image"]).convert("RGB"); seen_as = hashlib.md5(im.tobytes()).hexdigest() + ("" if worn else " whole")
    im = np.asarray(im.resize((PICTURE, PICTURE), Image.LANCZOS)).astype(float) / 255
    uv = p["uv"][p["i"]].mean(1) % 1; seen = im[((1 - uv[:, 1]) * (PICTURE - 1)).astype(int), (uv[:, 0] * (PICTURE - 1)).astype(int)]
    bins, count = np.unique((seen * 12).astype(int), axis=0, return_counts=True); m = bins[count.argmax()]
    cloth = np.median(seen[((seen * 12).astype(int) == m).all(1)], 0)
    key = seen_as if not worn else seen_as + str(np.round(cloth * 20).astype(int))
    for k, (name, _, was) in enumerate(PICTURES):
        if name == key: return k, was
    if not worn: PICTURES.append((key, np.dstack([im, np.ones(im.shape[:2])]), seen.mean(0))); return len(PICTURES) - 1, PICTURES[-1][2]
    a = np.clip((np.linalg.norm(im - cloth, axis=2) - .05) / .10, 0, 1)
    drawn = np.dstack([im, a]); full = Image.fromarray((drawn * 255).round().astype("u1"), "RGBA")
    # Colour bleeds outwards under the see-through part, so smaller mipmaps get no wrong rim.
    small = [im * a[..., None], a]
    for r in (2, 6, 18):
        blur = lambda x: blurred(x, r)
        soft = np.dstack([blur(small[0][..., k]) for k in range(3)]); wide = blur(a); hole = (small[1] < .02) & (wide > .002)
        small[0][hole] = (soft / np.maximum(wide, 1e-6)[..., None])[hole]; small[1] = np.where(hole, 1, small[1])
    rgb = np.where(small[1][..., None] > .5, np.where(a[..., None] > .02, im, small[0]), cloth)
    PICTURES.append((key, np.dstack([rgb, a]), cloth)); return len(PICTURES) - 1, cloth

def tunic_picture(p):
    """The doll's tunic wears its own painting, wrapped around it with the seam at the back."""
    if not os.path.exists(WORK + "/tunic.png"):
        subprocess.check_call([sys.executable, ROOT + "/tools/craft/plush.py", WORK], stdout=subprocess.DEVNULL)
    im = np.asarray(Image.open(WORK + "/tunic.png").convert("RGB")); Image.fromarray(np.roll(im, im.shape[1] // 2, 1)).save(WORK + "/tunic_wrapped.png")
    v = p["v"]; u = (np.degrees(np.arctan2(v[:, 0], v[:, 2])) / 360 + .5) % 1; i = p["i"].copy(); t = u[i]
    wrap = (np.ptp(t, axis=1) > .5)[:, None] & (t < .5); again = np.unique(i[wrap]); new = {a: len(v) + k for k, a in enumerate(again)}
    i[wrap] = [new[a] for a in i[wrap]]
    for k in ("v", "n", "c"): p[k] = np.concatenate([p[k], p[k][again]])
    p["w"] = {b: np.concatenate([x, x[again]]) for b, x in p["w"].items()}
    p["i"], p["image"] = i, WORK + "/tunic_wrapped.png"; u = np.concatenate([u, u[again] + 1])
    p["uv"] = np.c_[u, (p["v"][:, 1] - .3) / .9]


# --- One piece --------------------------------------------------------------------------------------
def place(name, parts, old):
    """Things the game hangs on a bone by itself must lie around 0,0,0. Returns where they were found."""
    v = np.concatenate([p["v"] for p in parts]); mid = (v.min(0) + v.max(0)) / 2; m = None
    if name.startswith("weapon_") and abs(mid[0]) > .5:
        bone = "handslot.r" if mid[0] < 0 else "handslot.l"; m, where = old.rest[bone], "in the hand of the doll, " + bone
    elif name.startswith("key_") and mid[1] > .5: m, where = np.c_[np.eye(3), [0, .93, -.72]], "on the doll's back"      # .93 = the middle of its shaft, around which it turns
    elif name == "spin_cap" and mid[1] > 1: m, where = np.c_[np.eye(3), [0, old.rest["head"][1, 3] + 1.26, -.125]], "on the doll's head"
    elif name.startswith("charm_") and mid[1] > .25: m, where = np.c_[np.eye(3), [.40, .56, .15]], "at the doll's belt"
    if m is None: return "around 0,0,0" if name.startswith(("weapon_", "key_", "charm_")) or name == "spin_cap" else ""
    r = m[:, :3]
    for p in parts: p["v"], p["n"] = (p["v"] - m[:, 3]) @ r, p["n"] @ r
    return where

def build(name, parts, old, dyes, sway, base, doll):
    for p in parts:
        p["area"] = areas(p["v"], p["i"]).sum(); each = np.zeros(len(p["v"])); a = areas(p["v"], p["i"])
        for k in range(3): np.add.at(each, p["i"][:, k], a)
        p["each"] = each
        if "image" in p and name != "head":
            layer, cloth = picture(p, name in old.models); p["layer"] = layer; p["c"] = np.tile(cloth, (len(p["v"]), 1))
        p["mean"] = (p["c"] * each[:, None]).sum(0) / max(each.sum(), 1e-12)
    known = name in old.models; kind = name.split("_")[0]
    most = dye(name, parts, rule(dyes, name), base, old.share(name) if known else None)
    where = place(name, parts, old)
    worn = known and kind in NEAR_BODY
    around = [doll[k] for k in NEAR_BODY.get(kind, []) if k in doll] if worn else []
    refs = {}
    for p in parts: refs.setdefault(p["dye"], []).append(p)
    refs = {d: light(sum(q["mean"] * q["area"] for q in ps) / sum(q["area"] for q in ps)) for d, ps in refs.items()}
    out = {k: [] for k in "vnocskpbwi"}; at = 0; pictures = any("layer" in p for p in parts)
    low, high = min(p["v"][:, 1].min() for p in parts), max(p["v"][:, 1].max() for p in parts)
    before = old.get(name) if known else None
    if before is not None and len(before["v"]) > 2500: pick_ = np.random.default_rng(1).choice(len(before["v"]), 2500, False); before = {"v": before["v"][pick_], "l": before["l"][pick_]}
    loose = rule(sway, name)
    for p in parts:
        v, n, count = p["v"], p["n"], len(p["v"]); slot = SLOTS.index(p["dye"]); stuff = KINDS.index(p["mat"])
        dark = covered(v, n, parts + around); soft = p["mat"] in SOFT
        f = (1 - .46 * dark) * (.95 + .08 * (v[:, 1] - low) / max(high - low, .05)) * (1 + (.012 if soft else .006) * uneven(v))
        if p["mat"] == "glow" or name.endswith("_tuft") or "_flower_" in name: f = np.ones(count)
        shade = f if "layer" in p else np.clip(light(p["c"]) / max(refs[p["dye"]], .02), .3, 1.7) * f
        c = np.clip(p["c"] * f[:, None], 0, 1)
        s = np.zeros(count)
        if loose is not None:
            say = pick(loose, p) if isinstance(loose, dict) else loose
            if say: s = np.clip((say[0] - v[:, 1]) / (say[0] - say[1]), 0, 1) ** 1.5 * say[2]
        elif before is not None and before["l"][:, 1].max() > .015:
            s = np.concatenate([lent(v[k:k + 1500], before) for k in range(0, count, 1500)])
        w = np.zeros((count, len(old.bones)))
        for b, x in p["w"].items():
            if b and (b in old.bones): w[:, old.bones.index(b)] = x
            elif b: print(f"!! {name}: no bone called {b}")
        if w.sum() == 0: w[:, 0] = 1
        top = np.argsort(-w, axis=1)[:, :4]; tw = np.take_along_axis(w, top, 1); tw /= np.maximum(tw.sum(1), 1e-9)[:, None]
        out["v"].append(v); out["n"].append(n); out["o"].append(np.c_[welded(v, n), np.ones(count)]); out["c"].append(np.c_[c, np.full(count, (slot + .4) / 255)]); out["s"].append(np.c_[shade, s])
        out["k"].append(np.c_[np.round(n * 127), np.full(count, stuff + 16 * fine(v))]); out["b"].append(top); out["w"].append(tw); out["i"].append(p["i"][:, ::-1] + at); at += count      # Godot winds the other way
        if pictures: out["p"].append(np.c_[p["uv"][:, 0] + 2 * p["layer"] + 2, 1 - p["uv"][:, 1]] if "layer" in p else np.zeros((count, 2)))
    r = lambda k, q: (np.round(np.concatenate(out[k]) * q) / q).astype("<f4")
    m = {"v": r("v", 4096), "n": r("n", 128), "c": np.round(np.concatenate(out["c"]) * 255 + np.array([0, 0, 0, 0])).astype("f4"), "s": r("s", 128), "k": np.concatenate(out["k"]).astype("i1"), "b": np.concatenate(out["b"]).astype("<i4"), "w": r("w", 256), "i": np.concatenate(out["i"]).astype("<i4")}
    alpha = np.concatenate(out["c"])[:, 3]; m["c"] = np.c_[m["c"][:, :3] / 255, alpha].astype("<f4")
    if pictures: m["p"] = r("p", 4096)
    if known or name.startswith(INKED): m["o"] = r("o", 64)
    share = {}
    for p in parts: share[p["dye"]] = share.get(p["dye"], 0) + p["area"]
    total = sum(share.values()); share = {d: x / total for d, x in share.items()}
    note = " ".join(f"{d}:{x:.2f}" for d, x in sorted(share.items(), key=lambda q: -q[1])) + (f"  sway {m['s'][:, 1].max():.2f}" if m["s"][:, 1].max() > .01 else "") + (f"  lies {where}" if where else "") + ("" if known else "  (not a wearable name: goes to the things)")
    for first, (d, least) in LEAST.items():
        if known and name.startswith(first) and name != "horns_earmuffs_band" and share.get(d, 0) < least: note += f"  << only {share.get(d, 0) * 100:.0f} % takes the {d} dye, {least * 100:.0f} % needed"
    if name.startswith("leg_") and known and (share.get("boots", 0) < .4 or share.get("legs", 0) < .2): note += "  << boots need 40 %, legs 20 %"
    return m, note, most

def welded(v, n):
    """One shared normal for all points on the same spot, so the ink line never tears at a hard edge."""
    _, spot = np.unique(np.round(v, 4), axis=0, return_inverse=True); spot = spot.ravel()
    total = np.zeros((spot.max() + 1, 3)); np.add.at(total, spot, n); size = np.linalg.norm(total, axis=1)[:, None]
    return np.where(size[spot] > .2, (total / np.maximum(size, 1e-9))[spot], n)

def fine(v):
    """Thickness of the ink line around a part of this size, 0..7: a button gets a thin one."""
    return int(np.clip(round(np.sort(np.ptp(v, axis=0))[1] / .22 * 8) - 1, 1, 7))

def rounder(p):
    """The bald head without its flat top. Only ever inwards, so that hats fit."""
    v = p["v"]; low, top = 1.72, v[:, 1].max(); wide = np.abs(v[np.abs(v[:, 1] - low) < .06]).max(0)
    far = np.clip(np.hypot(v[:, 0] / wide[0], v[:, 2] / wide[2]), 0, 1); roof = low + (top - low) * (1 - far ** 2.3) ** (1 / 2.3)
    v[:, 1] = np.where(v[:, 1] > low, np.minimum(v[:, 1], np.maximum(roof, low)), v[:, 1]); i = p["i"]
    each = np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]); n = np.zeros_like(v)
    for k in range(3): np.add.at(n, i[:, k], each)
    n = unit(n); p["n"] = np.where((v[:, 1] > low)[:, None], n * np.sign((n * p["n"]).sum(1))[:, None], p["n"])

def lent(v, before):
    """Sway of the nearest spots of today's piece."""
    d = ((v[:, None].astype("f4") - before["v"][None]) ** 2).sum(2); best = np.argpartition(d, 4, axis=1)[:, :4]; w = 1 / (np.take_along_axis(d, best, 1) + 1e-4)
    return (before["l"][best, 1] * w).sum(1) / w.sum(1)


# --- The shared textures: red and green = how the surface leans, blue = lighter or darker -----------
N = 256
def stuffs():
    rng = np.random.default_rng(7); y, x = np.mgrid[0:N, 0:N] / N; tau = 2 * np.pi
    fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)
    def noise(low, high, sx=1.0, sy=1.0):          # tiles by itself; low..high = waves per tile
        f = np.hypot(fx * sx, fy * sy); z = np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * np.exp(-((f - (low + high) / 2) / ((high - low) / 2 + .01)) ** 2)).real
        return z / z.std()
    def cells(count):                                 # distances to the nearest and second nearest of many random spots
        s = rng.random((count, 2)); s = np.concatenate([s + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)]); s = s[(np.abs(s - .5) < .75).all(1)]
        d = np.concatenate([np.sort(np.hypot(x[r:r + 32, :, None] - s[:, 0], y[r:r + 32, :, None] - s[:, 1]), axis=2)[..., :2] for r in range(0, N, 32)]); return d[..., 0], d[..., 1]
    soften = blurred
    def fibres(count, long, wide):
        big = Image.new("F", (3 * N, 3 * N)); d = ImageDraw.Draw(big)
        for _ in range(count):
            p, a, b = rng.random(2) * N, rng.random() * tau, rng.normal() * .9; pts = [p + np.array([np.cos(a + b * t), np.sin(a + b * t)]) * long * t for t in np.linspace(0, 1, 5)]; tone = float(rng.uniform(.3, 1))
            for i in range(3):
                for j in range(3): d.line([tuple(q + [i * N, j * N]) for q in pts], fill=tone, width=wide)
        return np.asarray(big)[N:2 * N, N:2 * N].copy()
    out = []
    def layer(h, tint):
        gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)), (np.roll(h, 1, 0) - np.roll(h, -1, 0)); k = np.quantile(np.hypot(gx, gy), .985)      # y counts upwards
        t = tint - tint.mean(); t = t / np.quantile(np.abs(t), .99)
        out.append(np.dstack([np.clip(gx / k, -1, 1), np.clip(gy / k, -1, 1), np.clip(t, -1, 1)]) * .5 + .5)
    h = soften(fibres(2300, 34, 2), .8) + .10 * noise(3, 9); layer(h, soften(h, .6) + .12 * noise(2, 6))                                        # 0 felt
    a, b = (x * 8) % 1, y * 10; lobe = lambda s: np.clip(1 - ((a - .5 - s * .23) / .235) ** 2, 0, 1) ** .5 * (.55 + .45 * np.sin(tau * (b - s * (a - .5) * 1.5 + .25)))
    h = np.maximum(lobe(1), lobe(-1)); h = soften(h, 1.1) + .035 * noise(20, 50); layer(h, h)                                                  # 1 knit
    d1, d2 = cells(130); h = soften(np.clip(1 - d1 / .075, 0, 1) ** .7, 1.5) + .16 * soften(fibres(1500, 20, 1), .6); layer(h, h + .1 * noise(2, 5))    # 2 plush
    d1, d2 = cells(420); h = soften(np.clip((d2 - d1) / .018, 0, 1) ** .6, 1.2) + .10 * noise(2, 7); layer(h, h)                                  # 3 leather
    warp = .35 * noise(1, 3, 1, 2.5) ; h = .5 * np.sin(tau * (x * 7 + warp * .55)) + .55 * noise(12, 60, 1, 9) + .25 * noise(50, 110, 1, 12); h = soften(h, .7); layer(h, h)     # 4 wood, grain along y
    t = 18; a, b = np.sin(np.pi * x * t) ** 2, np.sin(np.pi * y * t) ** 2; over = (np.floor(x * t) + np.floor(y * t)) % 2
    h = np.where(over > 0, a ** .5 * (.65 + .35 * b), b ** .5 * (.65 + .35 * a)) + .07 * noise(20, 60) + .06 * noise(3, 8); h = soften(h, .9); layer(h, h)     # 5 cotton
    s = 9; a = (x * s + .10 * np.sin(tau * y * 2 + np.floor(x * s) * 2.1)) % 1; h = np.clip(1 - ((a - .5) / .5) ** 2, 0, 1) ** .5 + .16 * np.sin(tau * (y * 14 + a * 1.2)) + .05 * noise(10, 40, 1, 3); h = soften(h, .8); layer(h, h)     # 6 yarn, along y
    h = noise(2, 6) + .10 * noise(20, 50) - .5 * soften(fibres(26, 60, 1), .6); layer(h, h)                                                    # 7 dents and scratches
    sheet = np.concatenate(out, 1); Image.fromarray((sheet * 255).round().astype("u1"), "RGB").save(OUT + "/stuffs.png"); return len(out)


# --- Writing ------------------------------------------------------------------------------------------
IMPORT = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://assets/craft/%s"

[params]

compress/mode=2
compress/high_quality=true
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/channel_pack=1
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=%d
slices/vertical=1
"""
def imported(file, count):
    """Tells Godot to read this strip as a stack of pictures. Keeps what Godot itself added, unless the count changed."""
    path = f"{OUT}/{file}.import"
    if not os.path.exists(path) or f"slices/horizontal={count}\n" not in open(path).read(): open(path, "w").write(IMPORT % (file, count))

def save(models, old, file):
    head, chunks, at = {"bones": old.bones, "models": {}}, [], 0
    for name in sorted(models):
        entry = {}
        for key, a in models[name].items(): raw = a.tobytes(); entry[key] = [at, len(raw)]; chunks.append(raw); at += len(raw)
        head["models"][name] = entry
    text = json.dumps(head).encode(); open(f"{WORK}/{file}.raw", "wb").write(struct.pack("<I", len(text)) + text + b"".join(chunks))

def main():
    check = "--check" in sys.argv; only = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not os.environ.get("POCKET_PACK"):         # a turn and a memory limit, like every other tool; Godot asks for its own turn later
        os.environ["POCKET_PACK"] = "1"
        sys.exit(subprocess.call(["systemd-run", "--user", "--scope", "--quiet", "--slice=prtests.slice", "-p", "MemoryMax=2G", "-p", "MemorySwapMax=0", "-p", "CPUQuota=200%", "env", "OPENBLAS_NUM_THREADS=2", "nice", "-n", "19", sys.executable, os.path.abspath(__file__), *sys.argv[1:]]))
    old = Old(); old.list(); dyes, sway = tables(); os.makedirs(OUT, exist_ok=True)
    doll = {n[5:]: load(n)[0] for n in (os.path.basename(f)[:-4] for f in glob.glob(CRAFT + "/doll_*.npz"))}
    names = sorted((os.path.basename(f)[:-4] for f in glob.glob(CRAFT + "/*.npz")), key=lambda n: (n[:-2] if n[-2:] in ("_1", "_2", "_3") else n, n))
    names = [n for n in names if not n.startswith(("doll_", "sample_", "show_", "zz_", "try_"))]
    todo = [(n, None) for n in names] + [(n, DOLL[n]) for n in DOLL if n not in names]
    worn, things, bases, problems = {}, {}, {}, 0
    global PICTURE
    for name in names:
        for f in glob.glob(f"{CRAFT}/{name}_[0-9]*.png"):
            if name != "head" and max(Image.open(f).size) > 256: PICTURE = 512
    for name, made_of in todo:
        if only and not name.startswith(tuple(only)): continue
        try:
            if made_of:
                parts = []
                for k, (part, d) in enumerate(made_of):
                    p = dict(doll[part]); p.pop("image", 0); p.pop("uv", 0); p["at"], p["dye"] = k, d; parts.append(p)
                    if part == "tunic": tunic_picture(p)
                    if part == "head": p["v"] = p["v"].copy(); rounder(p)
            else: parts = load(name)
            # Only what changed since last time is worked out again. Pieces with a picture always are, for the pictures are packed together.
            files = [f"{CRAFT}/{name}.npz"] if not made_of else [f"{CRAFT}/doll_{part}.npz" for part, _ in made_of]
            key = hashlib.md5(repr([os.path.getmtime(f) for f in files] + [os.path.getmtime(__file__), rule(dyes, name), rule(sway, name), bases.get(name[:-2])]).encode()).hexdigest(); kept = f"{WORK}/kept/{name}"
            pictured = any("image" in p for p in parts) and name != "head"
            if not pictured and os.path.exists(kept) and (was := pickle.load(open(kept, "rb")))[0] == key: m, note, most = was[1]
            else:
                m, note, most = build(name, parts, old, dyes, sway, bases.get(name[:-2]), doll); os.makedirs(WORK + "/kept", exist_ok=True); pickle.dump((key, (m, note, most)), open(kept, "wb"))
        except (OSError, ValueError, KeyError, EOFError) as e:      # half written, or broken
            print(f"!! {name} left out: {type(e).__name__} {e}"); problems += 1; continue
        bases[name] = most; (worn if name in old.models else things)[name] = m; problems += "<<" in note
        print(f"  {name}{' (the doll)' if made_of else ''}: {len(m['i'])} triangles, {len(m['v'])} points  {note}", flush=True)
    print(f"{len(worn)} of {len(old.models)} wearable pieces, {len(things)} things, {len(PICTURES)} own pictures, {problems} to look at")
    if check: return
    if "--add" in sys.argv:      # only these, into what is packed already: for pieces without a picture, in a copy that has not all pieces
        if not things and not worn or PICTURES or any(n in worn for n in DOLL): sys.exit("--add NAMES is for pieces that have no picture of their own.")
        save(things, old, "things"); save(worn, old, "worn"); return godot("look_craft", "--add", "--from=" + WORK)
    if only: sys.exit("Packing always takes every piece. Leave the names out, or use --check.")
    if "--stuffs" in sys.argv or not os.path.exists(OUT + "/stuffs.png"): imported("stuffs.png", stuffs())
    if not PICTURES: PICTURES.append(("", np.zeros((16, 16, 4)), None))       # the shader wants something to hold
    Image.fromarray((np.concatenate([p[1] for p in PICTURES], 1) * 255).round().astype("u1"), "RGBA").save(OUT + "/pictures.png"); imported("pictures.png", len(PICTURES))
    save(worn, old, "worn"); save(things, old, "things")
    subprocess.call([ROOT + "/tools/run", "--headless", "--import"], cwd=ROOT, env={**os.environ, "LIMIT": "200"}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    godot("look_craft", "--from=" + WORK)

if __name__ == "__main__": main()
