class_name LobbyCat
extends Node3D
## A patchwork cat on the shelf of the workshop. Every now and then it pushes something over the edge,
## slowly, looking at you. Press it, and it purrs.

const PLACE := Vector3(-0.35, 4.8, -6.6)       ## near the left end of the shelf, see LobbyStage
const EDGE := -1.5
const EVERY := Vector2(16.0, 30.0)
const FUR := Color("f2a65a")
const CREAM := Color("fff0d2")
const PATCH := [Color("6fc3ff"), Color("ff7eb0"), Color("2bb8ae")]

var looks := Callable()        ## is somebody watching the shelf?
var _wait := 9.0
var _time := 0.0
var _busy := false
var _head: Node3D
var _tail: Node3D
var _paw: Node3D
var _thing: Node3D
var _eyes: Array[Node3D] = []
var _count := randi() % 3
var _purr := 0.0

func _ready() -> void:
	position = PLACE
	var body := Node3D.new()
	add_child(body)
	Inked.put(body, "cat_body", func(kit: LevelKit):
		kit.lathe([[0.0, 0.0, FUR], [0.42, 0.0, FUR], [0.46, 0.16, FUR], [0.36, 0.55, FUR], [0.24, 0.82, FUR], [0.0, 0.9, FUR]], 18, Vector3.ZERO, Vector3(1, 1, 0.9))
		kit.ball(0.24, Vector3(0, 0.36, 0.22), CREAM, 14, Vector3(0.9, 1.2, 0.7))
		kit.at(Vector3(0.3, 0.4, 0.14), Basis(Vector3.UP, 1.1)).box(Vector3(0.24, 0.24, 0.04), Vector3.ZERO, PATCH[0], 0.02).at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.13, Vector3(side * 0.18, 0.08, 0.38), CREAM, 10, Vector3(1, 0.7, 1.3)), Vector3.ZERO, 0.028)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.98, 0.08)
	add_child(_head)
	Inked.put(_head, "cat_head", func(kit: LevelKit):
		kit.ball(0.36, Vector3.ZERO, FUR, 18, Vector3(1.12, 0.92, 0.95))
		for side: float in [-1.0, 1.0]:
			for face: float in [1.0, -1.0]:
				kit.tri(Vector3(side * 0.10, 0.27, 0.02), Vector3(side * 0.37, 0.14, 0.02), Vector3(side * 0.31, 0.52, 0.02), FUR if side < 0 else PATCH[1], Vector3.BACK * face)
			kit.tri(Vector3(side * 0.10, 0.27, 0.02), Vector3(side * 0.31, 0.52, 0.02), Vector3(side * 0.2, 0.2, -0.12), FUR, Vector3(-side, 0.3, -1))
			kit.tri(Vector3(side * 0.37, 0.14, 0.02), Vector3(side * 0.31, 0.52, 0.02), Vector3(side * 0.2, 0.2, -0.12), FUR, Vector3(side, 0.3, -1))
		kit.ball(0.15, Vector3(0, -0.12, 0.28), CREAM, 12, Vector3(1.2, 0.75, 0.6)).ball(0.04, Vector3(0, -0.06, 0.37), PATCH[1], 8, Vector3(1.2, 0.8, 0.6))
		kit.at(Vector3(-0.22, 0.16, 0.26), Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.UP, -0.5)).box(Vector3(0.2, 0.17, 0.03), Vector3.ZERO, PATCH[2], 0.015).at(Vector3.ZERO), Vector3.ZERO, 0.026)
	Inked.put(_head, "cat_whiskers", func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:
			for i in 2:
				kit.at(Vector3(side * 0.34, -0.13 + i * 0.08, 0.27), Basis(Vector3.BACK, side * (i - 0.5) * 0.3)).box(Vector3(0.22, 0.022, 0.022), Vector3.ZERO, UiKit.INK, 0.004), Vector3.ZERO, 0.0)
	for side: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(side * 0.15, 0.03, 0.33)
		_head.add_child(eye)
		Inked.put(eye, "cat_eye", func(kit: LevelKit): kit.ball(0.05, Vector3.ZERO, UiKit.INK, 10, Vector3(0.9, 1.3, 0.4)).ball(0.018, Vector3(0.015, 0.03, 0.02), Color.WHITE, 6), Vector3.ZERO, 0.0)
		_eyes.append(eye)
	_tail = Node3D.new()
	_tail.position = Vector3(0.34, 0.1, -0.16)
	add_child(_tail)
	Inked.put(_tail, "cat_tail", func(kit: LevelKit):
		for i in 12:
			var t := i / 11.0
			kit.ball(0.095 - t * 0.02, Vector3(0.1 + sin(t * 2.6) * 0.32, t * 0.62, 0), FUR if i < 9 else CREAM, 9), Vector3.ZERO, 0.024)
	_paw = Node3D.new()
	_paw.position = Vector3(-0.24, 0.42, 0.26)
	add_child(_paw)
	Inked.put(_paw, "cat_paw", func(kit: LevelKit):
		kit.at(Vector3.ZERO, Basis(Vector3.RIGHT, PI)).post(0.1, 0.34, Vector3.ZERO, FUR, 10).at(Vector3.ZERO).ball(0.12, Vector3(0, -0.34, 0.03), CREAM, 10, Vector3(1, 0.85, 1.15)), Vector3.ZERO, 0.024)
	var key := Toy.wind_up_key(UiKit.GOLD)
	key.position = Vector3(0, 0.5, -0.45)
	add_child(key)
	_bring()

func _bring() -> void:
	_count += 1
	_thing = Node3D.new()
	add_child(_thing)
	_thing.position = Vector3(-0.72, 0, 0.2)
	match _count % 3:
		0: Inked.put(_thing, "cat_mug", func(kit: LevelKit): kit.lathe([[0.0, 0.0, PATCH[2]], [0.15, 0.0, PATCH[2]], [0.17, 0.34, PATCH[2]], [0.13, 0.34, UiKit.INK], [0.0, 0.3, UiKit.INK]], 14).box(Vector3(0.06, 0.2, 0.05), Vector3(0.21, 0.17, 0), PATCH[2], 0.02), Vector3.ZERO, 0.022)
		1: Inked.put(_thing, "cat_block", func(kit: LevelKit): kit.box(Vector3(0.32, 0.32, 0.32), Vector3(0, 0.16, 0), PATCH[1], 0.05).ball(0.08, Vector3(0, 0.16, 0.16), CREAM, 10, Vector3(1, 1, 0.3)), Vector3.ZERO, 0.022)
		2: Inked.put(_thing, "cat_thimble", func(kit: LevelKit): kit.lathe([[0.0, 0.0, Color("c9d6e2")], [0.17, 0.0, Color("c9d6e2")], [0.16, 0.05, Color("9fb2c6")], [0.12, 0.3, Color("c9d6e2")], [0.0, 0.36, Color("c9d6e2")]], 14), Vector3.ZERO, 0.022)
	_thing.scale = Vector3.ONE * 0.05
	_thing.create_tween().tween_property(_thing, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_time += delta
	_purr = maxf(_purr - delta, 0.0)
	_tail.rotation.z = sin(_time * 1.3) * 0.16
	var shut: bool = _purr > 0.0 or fmod(_time, 4.3) < 0.13
	for eye in _eyes:
		eye.scale.y = 0.14 if shut else 1.0
	if not _busy:
		_head.rotation = Vector3(0.0, sin(_time * 0.4) * 0.3, 0.12 * minf(_purr, 1.0) * sin(_time * 5.0))
		_wait -= delta
		if _wait <= 0.0 and looks.is_valid() and looks.call():
			push()

## First a long look, then a small push, and another one.
func push() -> void:
	_busy = true
	_wait = randf_range(EVERY.x, EVERY.y)
	var tw := create_tween()
	tw.tween_property(_head, "rotation", Vector3(0.1, -0.7, 0), 0.5)
	tw.tween_interval(0.5)
	tw.tween_property(_paw, "rotation:z", -0.95, 0.35)
	tw.tween_property(_thing, "position:x", -0.92, 0.3)
	tw.tween_property(_head, "rotation", Vector3(0, 0.15, 0), 0.4)      # yes, it knows that you are there
	tw.tween_interval(0.9)
	tw.tween_property(_paw, "rotation:z", -1.35, 0.25)
	tw.parallel().tween_property(_thing, "position:x", EDGE - PLACE.x - 0.12, 0.25)
	tw.tween_callback(_drop)
	tw.tween_property(_head, "rotation", Vector3(0.45, -0.8, 0), 0.3)
	tw.parallel().tween_property(_paw, "rotation:z", 0.0, 0.4)
	tw.tween_interval(0.8)
	tw.tween_callback(func(): _busy = false)
	tw.tween_interval(3.5)
	tw.tween_callback(_bring)

func _drop() -> void:
	var gone := _thing
	var tw := gone.create_tween().set_parallel()
	tw.tween_property(gone, "position:y", -8.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(gone, "position:x", gone.position.x - 0.6, 1.0)
	tw.tween_property(gone, "rotation:z", 5.0, 1.0)
	tw.chain().tween_callback(gone.queue_free)
	if looks.is_valid() and looks.call():
		Stickers.find("r_cat")

func pet() -> void:
	_purr = 2.6
	Fx.sparkle(get_parent(), global_position + Vector3.UP * 1.0, PATCH[1])
	Stickers.find("r_cat")

func on_screen(cam: Camera3D) -> Rect2:
	var foot := cam.unproject_position(global_position)
	var tall := foot.distance_to(cam.unproject_position(global_position + Vector3.UP * 1.5))
	return Rect2(foot - Vector2(tall * 0.45, tall), Vector2(tall * 0.9, tall))
