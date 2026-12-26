class_name CraftLobby
## The workshop between missions, handmade. The old scripts ask here for their stage, their stall and their animals;
## every one of them is the old class with other shapes in it, so what can be pressed and where things stand stays as it was.
## Pieces: tools/craft/sets/lobby_*.py. --lobby=old shows the old room, for comparisons.

static var on := not "--lobby=old" in OS.get_cmdline_user_args()

static func ready(piece: String) -> bool: return on and LookParts.crafted and CraftThings.has(piece)

static func tic() -> ShopTic: return CraftTic.new() if ready("prop_tic_body") else ShopTic.new()
