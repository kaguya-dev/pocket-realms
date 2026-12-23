extends FutureToy
## Big Lifty: a stout forklift with a screen for a face and forks that ride up and down a mast.

const BODY := Color("ff7a2f")
const LOW := 0.35

var _forks: Node3D
var _wheels: Array[Node3D] = []
var _lamp: Node3D
var _shake := 0.0

func _build() -> void:
	piece("body", root, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		plastic.box(Vector3(1.5, 0.75, 1.9), Vector3(0, 0.78, -0.2), BODY, 0.14)
		plastic.box(Vector3(1.4, 0.7, 0.6), Vector3(0, 1.2, -0.95), BODY.darkened(0.12), 0.16)
		for i in 4:      # warning stripes across its heavy back
			plastic.at(Vector3(-0.51 + i * 0.34, 1.2, -1.24), Basis(Vector3.BACK, 0.5)).box(Vector3(0.13, 0.5, 0.06), Vector3.ZERO, DARK if i % 2 else YELLOW, 0.02)
		plastic.at(Vector3.ZERO)
		for x: float in [-0.62, 0.62]:
			for z: float in [-0.72, 0.52]:
				plastic.box(Vector3(0.12, 1.25, 0.12), Vector3(x, 1.7, z), DARK, 0.03)
			# The mast.
			plastic.box(Vector3(0.14, 2.5, 0.18), Vector3(x * 0.68, 1.45, 0.92), DARK, 0.03)
		plastic.box(Vector3(1.0, 0.14, 0.18), Vector3(0, 2.68, 0.92), DARK, 0.03)
		plastic.box(Vector3(1.6, 0.2, 1.6), Vector3(0, 2.4, -0.1), CREAM, 0.08)
		plastic.box(Vector3(1.06, 0.86, 0.7), Vector3(0, 1.62, -0.08), CREAM, 0.14)
		plastic.box(Vector3(0.94, 0.72, 0.1), Vector3(0, 1.64, 0.27), DARK, 0.03)
		for x: float in [-0.52, 0.52]:
			light.ball(0.13, Vector3(x, 0.92, 0.76), YELLOW, 9))
	screen = FutureScreen.new(Vector2(0.84, 0.6), YELLOW, visual)
	screen.position = Vector3(0, 1.64, 0.335)
	root.add_child(screen)
	_lamp = piece("lamp", root, Vector3(0, 2.5, -0.4), func(plastic: LevelKit, light: LevelKit):
		plastic.lathe([[0.0, 0.0, DARK], [0.2, 0.0, DARK], [0.2, 0.08, DARK], [0.0, 0.08, DARK]], 10)
		light.lathe([[0.15, 0.08, HOT], [0.15, 0.24, HOT], [0.09, 0.33, HOT], [0.0, 0.35, HOT]], 10))
	_forks = piece("forks", root, Vector3(0, LOW, 1.08), func(plastic: LevelKit, _light: LevelKit):
		plastic.box(Vector3(1.3, 0.5, 0.12), Vector3(0, 0.12, 0), CREAM, 0.04)
		for x: float in [-0.4, 0.4]:
			plastic.box(Vector3(0.24, 0.13, 1.25), Vector3(x, -0.16, 0.6), CYAN.darkened(0.12), 0.04))
	for i in 4:
		_wheels.append(piece("wheel", root, Vector3(-0.72 if i % 2 else 0.72, 0.42, 0.55 if i < 2 else -0.85), func(plastic: LevelKit, light: LevelKit):
			wheel(plastic, light, 0.42, 0.34, CYAN)))
	visual.key.get_parent().remove_child(visual.key)
	root.add_child(visual.key)
	visual.key.position = Vector3(0, 1.75, -1.35)
	visual.key.scale = Vector3.ONE * 1.5

func move(delta: float, speed: float) -> void:
	_time += delta
	_shake = move_toward(_shake, 0.0, delta)
	for w in _wheels:
		w.rotate_x((speed / 0.42 + (16.0 if _shake > 0.0 else 0.0)) * delta)
	root.position.y = absf(sin(_time * 11.0)) * 0.03 * clampf(speed, 0.0, 1.0) + (sin(_time * 55.0) * 0.03 if _shake > 0.0 else 0.0)
	root.rotation.x = lerpf(root.rotation.x, -0.12 if _shake > 0.0 else clampf(speed - 5.0, 0.0, 5.0) * 0.02, 1.0 - exp(-10.0 * delta))
	_lamp.scale = Vector3.ONE * (1.0 + 0.12 * maxf(sin(_time * 5.0), 0.0))

func pose(what: String, seconds: float) -> void:
	var tw := root.create_tween()
	match what:
		"lift":
			tw.tween_property(_forks, "position:y", 2.35, seconds * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(seconds * 0.4 - 0.1)
			tw.tween_property(_forks, "position:y", 0.2, 0.1).set_ease(Tween.EASE_IN)
			tw.tween_callback(visual.squash.bind(1.1))
		"rev":
			_shake = seconds
			tw.tween_property(_forks, "position:y", 0.8, seconds * 0.7)
		"rest": tw.tween_property(_forks, "position:y", LOW, seconds)
