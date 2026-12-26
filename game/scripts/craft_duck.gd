class_name CraftDuck
extends LobbyDuck
## The rubber duck with a bow tie, for serious conversations. Piece: tools/craft/sets/lobby_things.py.

func _ready() -> void:
	position = PLACE
	CraftThings.prop("lobby_duck", self)
	rotation.y = 0.3
