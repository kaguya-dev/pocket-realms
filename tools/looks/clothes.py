"""The KayKit clothes, sorted into parts that can be dyed one by one."""
import numpy as np
from kaykit import Hero
from mitts import mitten
from model import recipe, KNIGHT

TOP = {"Knight": {"Body": [(3, 0), (7, 0)], "Arm": [(3, 0), (7, 0)]}, "Barbarian": {"Body": [(0, 1), (7, 0)], "Arm": [(1, 1)]},
       "Mage": {"Body": [(0, 1)], "Arm": [(0, 1)]}, "Rogue": {"Body": [(0, 1), (1, 1)], "Arm": [(0, 1), (1, 1)]}}
BOOTS = {"Knight": [(3, 0), (7, 0)], "Barbarian": [(3, 2)], "Mage": [(3, 2)], "Rogue": [(3, 2)]}
SKIN = {"Mage": [(7, 2)], "Rogue": [(0, 0)]}


HEROES = {name: KNIGHT if name == "Knight" else Hero(name) for name in TOP}


def pick(cells, slot):
    return {c: slot for c in cells}


def top(m, name):
    m.raw(HEROES[name].part(f"{name}_Body"), {**pick(TOP[name]["Body"], "top"), (7, 1): "legs"})


def arm(m, name, side):
    part = HEROES[name].part(f"{name}_Arm{side}")
    slots = {**pick(TOP[name]["Arm"], "top"), **pick(SKIN.get(name, []), "skin")}
    out = np.abs(part["v"][:, 0])
    tip = np.argmax(out)
    m.raw(part, slots, tris=np.where((out[part["i"]] < 0.768).any(1))[0])     # without the plain ball of a hand
    cell = tuple(np.floor(part["uv"][tip] * [8, 4]).astype(int))
    mitten(m, side, part["c"][tip], slots.get(cell, "fixed"), wrist=False)


def tucked(part, name):
    """Trousers that end inside the boot: narrower at the hem, which follows the shin, so a bent knee never lifts them over it."""
    cell = [tuple(c) for c in np.floor(part["uv"] * [8, 4]).astype(int)]
    cloth = np.array([c in ((7, 1), (0, 0)) for c in cell])
    top = part["v"][np.array([c in BOOTS[name] for c in cell]), 1].max()
    low = np.clip((top + 0.14 - part["v"][:, 1]) / 0.12, 0, 1) * cloth
    middle = np.array([np.sign(part["v"][:, 0].mean()) * 0.171, 0, 0])
    part["v"] = part["v"] + (middle - part["v"]) * [1, 0, 1] * (0.22 * cloth + 0.10 * low)[:, None]
    shin = KNIGHT.joints.index("lowerleg.l" if middle[0] > 0 else "lowerleg.r")
    part["b"] = np.column_stack([part["b"], np.full(len(low), shin)])
    part["w"] = np.column_stack([part["w"] * (1 - low)[:, None], low])
    return part


def leg(m, name, side):
    m.raw(tucked(HEROES[name].part(f"{name}_Leg{side}"), name), {**pick(BOOTS[name], "boots"), (7, 1): "legs", (0, 0): "skin"})


for name in TOP:
    recipe("top_" + name.lower(), name)(top)
    for side in ["Left", "Right"]:
        recipe(f"arm_{side.lower()}_{name.lower()}", name, side)(arm)
        recipe(f"leg_{side.lower()}_{name.lower()}", name, side)(leg)
