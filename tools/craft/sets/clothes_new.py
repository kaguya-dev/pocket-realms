"""Clothes: the four outfits, the five armours with their rarities, and the capes. Each kind has its own file."""
import clothes_new_outfits
import clothes_new_armor
import clothes_new_capes
# After a full run: which dye each part takes, for clothes_new_dyes.py (pack.py reads that table as plain text).
import atexit, json, os
from clothes_new_kit import SLOTS
@atexit.register
def table():
    if len(SLOTS) > 45 and os.path.isdir("build/craft"): json.dump(SLOTS, open("build/craft/clothes_new_slots.json", "w"))
