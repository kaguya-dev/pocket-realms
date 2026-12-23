extends FutureToy
## Beam Buzzer: one big eye between four whirring propellers. The eye swells before it fires.

const BODY := Color("8a5cf0")
const HEIGHT := 1.35

var _eye: Node3D
var _props: Array[Node3D] = []
var _height := HEIGHT
var _want := HEIGHT
var _whirl := 1.0

func _build() -> void:
	piece("body", root, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		plastic.ball(0.62, Vector3.ZERO, BODY, 18, Vector3(1, 0.72, 1))
		plastic.lathe([[0.6, -0.09, CREAM], [0.68, -0.05, CREAM], [0.68, 0.05, CREAM], [0.6, 0.09, CREAM]], 18)
		plastic.at(Vector3(0, 0, 0.42), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.0, 0.0, DARK], [0.4, 0.0, DARK], [0.4, 0.18, DARK], [0.34, 0.24, DARK], [0.0, 0.2, DARK]], 16)
		plastic.at(Vector3.ZERO)
		for i in 4:
			var turn := Basis(Vector3.UP, PI / 4 + i * PI / 2)
			plastic.at(Vector3.ZERO, turn).box(Vector3(0.13, 0.1, 0.6), Vector3(0, 0.08, 0.8), DARK, 0.03)
			plastic.lathe([[0.0, 0.0, CREAM], [0.13, 0.0, CREAM], [0.13, 0.26, CREAM], [0.0, 0.3, CREAM]], 8, Vector3(0, 0, 1.08))
			light.at(Vector3.ZERO, turn).ball(0.08, Vector3(0, -0.05, 1.08), CYAN, 7)
		# Little landing feet.
		for side: float in [-1.0, 1.0]:
			plastic.at(Vector3.ZERO).box(Vector3(0.1, 0.1, 0.8), Vector3(side * 0.34, -0.52, 0), CREAM, 0.03)
			plastic.box(Vector3(0.07, 0.24, 0.07), Vector3(side * 0.32, -0.4, 0), DARK, 0.02))
	_eye = piece("eye", root, Vector3(0, 0, 0.6), func(plastic: LevelKit, light: LevelKit):
		light.ball(0.24, Vector3.ZERO, HOT, 12, Vector3(1, 1, 0.6))
		plastic.ball(0.07, Vector3(-0.08, 0.1, 0.13), Color.WHITE, 7))
	for i in 4:
		var out := Vector3(0, 0.33, 1.08).rotated(Vector3.UP, PI / 4 + i * PI / 2)
		_props.append(piece("prop", root, out, func(plastic: LevelKit, _light: LevelKit):
			plastic.box(Vector3(0.95, 0.05, 0.15), Vector3.ZERO, YELLOW, 0.02)
			plastic.box(Vector3(0.15, 0.05, 0.95), Vector3.ZERO, YELLOW, 0.02), 0.025))
	visual.key.get_parent().remove_child(visual.key)
	root.add_child(visual.key)
	visual.key.position = Vector3(0, 0.0, -0.85)

func move(delta: float, speed: float) -> void:
	_time += delta
	_height = lerpf(_height, _want, 1.0 - exp(-6.0 * delta))
	root.position.y = _height + sin(_time * 2.6) * 0.1 * _whirl
	root.rotation.x = lerpf(root.rotation.x, clampf(speed * 0.05, 0.0, 0.25), 1.0 - exp(-6.0 * delta))
	root.rotation.z = sin(_time * 1.9) * 0.07
	for i in 4:
		_props[i].rotation.y += (24.0 if i % 2 else -24.0) * _whirl * delta

func pose(what: String, seconds: float) -> void:
	var tw := root.create_tween()
	if what == "aim":
		_want = 1.0
		tw.tween_property(_eye, "scale", Vector3.ONE * 1.75, seconds).set_ease(Tween.EASE_IN)
		tw.tween_property(_eye, "scale", Vector3.ONE * 0.7, 0.12)
	else:
		_want = 0.6
		tw.tween_property(self, "_whirl", 0.12, 0.3)
		tw.tween_interval(maxf(seconds - 0.6, 0.0))
		tw.tween_callback(func(): _want = HEIGHT)
		tw.tween_property(self, "_whirl", 1.0, 0.3)
		tw.parallel().tween_property(_eye, "scale", Vector3.ONE, 0.3)

## Hits spoil what it was doing, so it goes back to hovering.
func mood(state: int) -> void:
	if state in [Enemy.State.IDLE, Enemy.State.WALK]:
		_want = HEIGHT
		_whirl = 1.0
		_eye.scale = Vector3.ONE

func fall() -> void:
	var tw := root.create_tween().set_parallel()
	tw.tween_property(root, "position:y", 0.35, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "rotation", Vector3(0.35, 1.2, 0.5), 0.4)
