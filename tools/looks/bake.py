#!/usr/bin/env python3
"""Sculpts every piece a toy can wear and writes game/assets/looks/parts.res.
   tools/looks/bake.py               everything (a minute)
   tools/looks/bake.py hair_ hat_    only the names that start like this
   Needs numpy, Pillow and the Godot in .tools"""
import os, subprocess, sys
import model
import archer, charms, closet, clothes, extras, face, hair, hats, outfits, worlds  # noqa: F401  (they register their recipes)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
RAW = os.path.join(ROOT, "game/assets/looks/parts.raw")

only = [n for n in model.RECIPES if n.startswith(tuple(sys.argv[1:]))] if sys.argv[1:] else None
model.build(only)
os.makedirs(os.path.dirname(RAW), exist_ok=True)
model.save(RAW)
# A fresh checkout does not know the scripts yet; then pack.
subprocess.call([ROOT + "/tools/run", "--headless", "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
code = subprocess.call([ROOT + "/tools/run", "--headless", "res://dev/look_bake.tscn", "--", "--autopilot=none"] + (["--add"] if only else []))
os.remove(RAW)
sys.exit(code)
