"""Only for photographs, never packed: the weapons as rows of four rarities, upright, and complete ones in the hand."""
import piece as P
import weapons_new as W
from weapons_new_kit import *
P.PIECES.clear()
ALL = {"tin": ("sword_1handed", []), "squire": ("squire_blade", []), "ruler": ("sword_2handed", ["ruler_greatsword"]), "hatchet": ("axe_1handed", []), "cleaver": ("axe_2handed", []), "opener": ("dagger", []), "wand": ("wand", []), "staff": ("staff", []),
       "crayon": ("staff", None), "rubber": ("rubber_bow", []), "hanger": ("hanger_bow", []), "leek": ("leek", [])}
def names(key, rank):
    base, more = ALL[key]; first = ["crayon_staff"] if more is None else [base] + more
    return first + [f"{base}_{k}" for k in range(1, rank + 1)]
class Laid(Held):
    """Bows are shown lying on their side, as they are drawn on icons."""
    def add(self, m, *a, **k):
        t = k.get("tint"); v0 = m[0]
        if t: k["tint"] = lambda v: t(v0)
        return super().add(placed(placed(m, turn=(0, 90, 0)), turn=(0, 0, 90), scale=.9), *a, **k)
def string(h, name):
    y, z = {"rubber_bow": (.300, .855), "hanger_bow": (.275, .735)}[name]; h.add(tube([(0, y, -z), (0, y, z)], [.024, .024], 5), "clay", "FFF0D8")
for key in ALL:
    def row(m, key=key):
        bow = ALL[key][0].endswith("bow")
        for r in range(4):
            h = (Laid if bow else Held)(m, -1, np.array([(r - 1.5) * 1.42, 1.1 if bow else .95, 0]))
            for n in names(key, r): W.RECIPES[n](h)
            if bow: string(h, ALL[key][0])
    P.piece("show_row_" + key, 9999)(row)
    for r in range(4):
        def hand(m, key=key, r=r):
            side = W.SIDE[ALL[key][0]]
            for s in ((-1, 1) if key == "opener" else (side,)):
                h = Held(m, s)
                for n in names(key, r): W.RECIPES[n](h)
                if side > 0: string(h, ALL[key][0])
        P.piece(f"show_hand_{key}_{r}", 900 if key != "opener" else 1998)(hand)

SHEETS = {"a": ["ruler", "tin", "opener"], "b": ["cleaver", "hatchet", "wand"], "c": ["crayon", "staff", "leek"], "d": ["rubber", "hanger"], "e": ["squire", "tin"]}
for letter, keys in SHEETS.items():
    def sheet(m, keys=keys):
        for row_, key in enumerate(keys):
            bow = ALL[key][0].endswith("bow")
            for r in range(4):
                h = (Laid if bow else Held)(m, -1, np.array([(r - 1.5) * 1.9, (len(keys) - 1 - row_) * 2.45 + (1.1 if bow else .95), 0]))
                for n in names(key, r): W.RECIPES[n](h)
                if bow: string(h, ALL[key][0])
    P.piece("show_sheet_" + letter, 99999)(sheet)

CHARM_AT = (.530, .66, .282)      # where the game should hang charms now
CARRY = {"rubber": (220, (0, 0, .08), "rubber_bow"), "hanger": (260, (.08, 0, .14), "hanger_bow")}
CH = "lucky_coin spare_spring ruby_gear tiny_top loaded_die marble_heart band_ball trusty_towel".split()
def charms(m):
    for k, c in enumerate(CH):
        for r in (0, 3):
            at = np.array([(k % 4 - 1.5) * .68, 1.95 - (k // 4) * 1.08 - (.52 if r else 0), 0]); s = 1.15
            for n in ["hook", c] + [str(q) for q in range(1, r + 1)]:
                W.RECIPES["charm_" + n](lambda me, mat, col, tint=None: m.add(placed(me, at, (0, -25, 0), s), mat, col, "", tint=(lambda v: tint(me[0])) if tint else None))
P.piece("show_charms", 99999)(charms)
for c in ("ruby_gear", "band_ball", "trusty_towel"):
    def worn(m, c=c):
        for n in ("hook", c, "1", "2", "3"): W.RECIPES["charm_" + n](lambda me, mat, col, tint=None: m.add(placed(me, CHARM_AT, (0, 62, 0), 1.0), mat, col, "hips", tint=(lambda v: tint(me[0])) if tint else None))
    P.piece("show_worn_" + c, 900)(worn)

class Carried(Held):
    """A bow turned in the hand: level at the toy's side, or slanted in front of it while drawn."""
    way = lambda self, m: m
    def add(self, m, *a, **k):
        t = k.get("tint"); v0 = m[0]
        if t: k["tint"] = lambda v: t(v0)
        return super().add(self.way(m), *a, **k)
for key, (spin, spot, name) in CARRY.items():
    for how, way in (("carry", lambda m, s=spin, at=spot: placed(placed(m, turn=(-90, 0, 0)), at, (0, s, 0))), ("aim", lambda m: placed(m, (0, -.04, -.08), (0, -60, 0)))):
        def turned_(m, key=key, how=how, way=way, name=name):
            h = Carried(m, 1); h.way = way
            for n in names(key, 3): W.RECIPES[n](h)
            if how == "carry": string(h, name)
        P.piece(f"show_{how}_{key}", 950)(turned_)
