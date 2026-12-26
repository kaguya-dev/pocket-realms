import sys, os, importlib
here = os.path.dirname(os.path.abspath(__file__)); area, names = sys.argv[1], sys.argv[2:]; sys.argv = sys.argv[:1]
sys.path[:0] = [here, os.path.join(here, "sets"), os.path.join(here, "..", "looks")]
from piece import PIECES, Piece
importlib.import_module(area); good = True
for n, (f, most) in PIECES.items():
    if names and not any(n.startswith(x) for x in names): continue
    m = Piece(n, most); f(m); good &= m.save("build/craft")
sys.exit(not good)
