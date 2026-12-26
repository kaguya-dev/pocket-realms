#!/usr/bin/env python3
"""Packs only the big rides (ride_*), for the world map: writes FOLDER/rides.raw, which the game's dev/map_pack.tscn
   turns into game/assets/craft/rides/ID.res, one small file for each ride.   tools/craft/pack_rides.py FOLDER
   Same colours, soft shadows and ink as everything else, see pack.py. After a change to a ride run both again."""
import glob, os, sys
import pack

def main():
    if len(sys.argv) != 2: sys.exit(__doc__)
    pack.WORK, into = pack.WORK, os.path.abspath(sys.argv[1]); os.makedirs(into, exist_ok=True)
    old = pack.Old(); dyes, sway = pack.tables(); out = {}
    for path in sorted(glob.glob(pack.CRAFT + "/ride_*.npz")):
        name = os.path.basename(path)[:-4]
        out[name], note, _ = pack.build(name, pack.load(name), old, dyes, sway, None, {})
        print(f"  {name}: {len(out[name]['i'])} triangles  {note}", flush=True)
    if pack.PICTURES: sys.exit("A ride has a picture of its own: those only work through pack.py")
    pack.WORK = into; pack.save(out, old, "rides")

if __name__ == "__main__": main()
