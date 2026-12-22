"""The KayKit clothes, sorted into parts that can be dyed one by one."""
from kaykit import Hero
from model import recipe, KNIGHT

TOP = {"Knight": {"Body": [(3, 0), (7, 0)], "Arm": [(3, 0), (7, 0)]}, "Barbarian": {"Body": [(0, 1)], "Arm": [(1, 1)]},
       "Mage": {"Body": [(0, 1)], "Arm": [(0, 1)]}, "Rogue": {"Body": [(0, 1), (1, 1)], "Arm": [(0, 1), (1, 1)]}}
BOOTS = {"Knight": [(3, 0), (7, 0)], "Barbarian": [(3, 2)], "Mage": [(3, 2)], "Rogue": [(3, 2)]}
SKIN = {"Mage": [(7, 2)], "Rogue": [(0, 0)]}


HEROES = {name: KNIGHT if name == "Knight" else Hero(name) for name in TOP}


def pick(cells, slot):
    return {c: slot for c in cells}


def top(m, name):
    m.raw(HEROES[name].part(f"{name}_Body"), {**pick(TOP[name]["Body"], "top"), (7, 1): "legs"})


def arm(m, name, side):
    m.raw(HEROES[name].part(f"{name}_Arm{side}"), {**pick(TOP[name]["Arm"], "top"), **pick(SKIN.get(name, []), "skin")})


def leg(m, name, side):
    m.raw(HEROES[name].part(f"{name}_Leg{side}"), {**pick(BOOTS[name], "boots"), (7, 1): "legs", (0, 0): "skin"})


for name in TOP:
    recipe("top_" + name.lower(), name)(top)
    for side in ["Left", "Right"]:
        recipe(f"arm_{side.lower()}_{name.lower()}", name, side)(arm)
        recipe(f"leg_{side.lower()}_{name.lower()}", name, side)(leg)
