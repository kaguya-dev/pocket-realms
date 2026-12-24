#!/usr/bin/env python3
"""Draws posed toys without a graphics card, from what res://dev/look_dump.tscn wrote.
   tools/queue -t 60 tools/looks/posed.py cases.json out.png --yaw=20,110,200 --size=300 --low=0 --high=2.9 [--cols=6]
   cases.json: see game/dev/look_dump.gd. Faces are not painted; for those use tools/peek."""
import json, os, subprocess, sys, tempfile
import numpy as np
from PIL import Image, ImageDraw
from preview import draw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
SHAPES = [("v", 3, "<f4"), ("n", 3, "<f4"), ("c", 4, "<f4"), ("s", 2, "<f4"), ("l", 2, "<f4"), ("r", 3, "<f4"), ("i", 3, "<i4")]


def dump(cases):
    """The toys of a cases file: [(name, pieces for preview.draw)]"""
    with tempfile.TemporaryDirectory() as place:
        out = os.path.join(place, "toys.bin")
        subprocess.run([ROOT + "/tools/run", "--headless", "res://dev/look_dump.tscn", "--", "--autopilot=none", "--port=43510", "--cases=" + os.path.abspath(cases), "--out=" + out], check=True, stdout=subprocess.DEVNULL)
        toys = []
        with open(out, "rb") as f:
            while line := f.readline():
                head, pieces = json.loads(line), []
                for points, corners in head["pieces"]:
                    a = {}
                    for key, wide, kind in SHAPES:
                        count = corners if key == "i" else points * wide
                        a[key] = np.frombuffer(f.read(count * 4), kind).reshape(-1, wide)
                    pieces.append((a["v"].astype(float), a["n"].astype(float), a["i"][:, ::-1].astype(int), a["c"][:, :3], np.zeros(points, int), a["s"][:, 0], a["s"][:, 1], a["l"][:, 0], 0, None))
                toys.append((head["name"], pieces))
        return toys


def main():
    args = dict(a[2:].split("=") for a in sys.argv[3:])
    size, yaws = int(args.get("size", 300)), [float(y) for y in args.get("yaw", "20").split(",")]
    toys = dump(sys.argv[1])
    cells = [(name, draw(pieces, size, yaw, float(args.get("pitch", -8)), float(args.get("low", 0)), float(args.get("high", 2.9)))) for name, pieces in toys for yaw in yaws]
    cols = min(int(args.get("cols", 6)), len(cells))
    sheet = Image.new("RGB", (cols * size, -(-len(cells) // cols) * (size + 14)), "white"); pen = ImageDraw.Draw(sheet)
    for k, (name, cell) in enumerate(cells):
        x, y = k % cols * size, k // cols * (size + 14)
        sheet.paste(cell, (x, y + 14)); pen.text((x + 3, y + 1), name, fill="black")
    sheet.save(sys.argv[2])


if __name__ == "__main__":
    main()
