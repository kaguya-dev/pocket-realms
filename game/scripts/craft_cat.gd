class_name CraftCat
extends LobbyCat
## The workshop cat, sewn from plush. Its habits are LobbyCat's. Pieces: tools/craft/sets/lobby_things.py.

func _ready() -> void:
	position = PLACE
	CraftThings.prop("lobby_cat_body", self)
	_head = CraftThings.prop("lobby_cat_head", self, Vector3(0, 0.98, 0.08))
	for side: float in [-1.0, 1.0]:
		_eyes.append(CraftThings.prop("lobby_cat_eye", _head, Vector3(side * 0.145, 0.04, 0.338)))
	_tail = CraftThings.prop("lobby_cat_tail", self, Vector3(0.34, 0.1, -0.16))
	_paw = CraftThings.prop("lobby_cat_paw", self, Vector3(-0.24, 0.42, 0.26))
	var key := CraftThings.prop("tic_key", self, Vector3(0, 0.5, -0.62))
	key.scale = Vector3.ONE * 0.6
	_bring()

func _bring() -> void:
	_count += 1
	_thing = CraftThings.prop("lobby_cat_" + ["mug", "cube", "thimble"][_count % 3], self, Vector3(-0.72, 0, 0.2))
	_thing.scale = Vector3.ONE * 0.05
	_thing.create_tween().tween_property(_thing, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
