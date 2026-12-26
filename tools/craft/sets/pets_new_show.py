"""Only for photographs: every whole pet as one piece (show_pet_KIND), and asleep with its lids shut (show_pet_KIND_shut)."""
import pets_new
from piece import *
OWN_ = {n: f for n, (f, _) in PIECES.items()}; PIECES.clear()
for k_ in pets_new.KEYS:
    for shut_ in (False, True):
        def whole(m, k=k_, shut=shut_):
            for n, f in OWN_.items():
                if n.startswith(f"pet_{k}_") and (shut or not n.endswith("_lids")): f(m)
        piece(f"show_pet_{k_}" + ("_shut" if shut_ else ""), 2500)(whole)
