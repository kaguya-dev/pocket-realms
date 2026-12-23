extends FutureToy
## Zipwheel's body leans into its speed; the wheel really rolls.

const BODY := Color("ffb52e")

var _wheel: Node3D
var _lean: Node3D
var _rev := 0.0

func _build() -> void:
	_wheel = piece("wheel", root, Vector3(0, 0.46, 0), func(plastic: LevelKit, light: LevelKit):
		wheel(plastic, light, 0.46, 0.34, HOT))
	_lean = Node3D.new()
	_lean.position.y = 0.46
	root.add_child(_lean)
	piece("body", _lean, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		for side: float in [-1.0, 1.0]:
			plastic.box(Vector3(0.1, 0.8, 0.22), Vector3(side * 0.27, 0.28, 0), DARK, 0.03)
		# A mudguard, a round belly and a helmet with one long visor.
		plastic.box(Vector3(0.66, 0.16, 0.8), Vector3(0, 0.64, 0), BODY.darkened(0.08), 0.06)
		plastic.ball(0.4, Vector3(0, 0.88, 0), BODY, 14, Vector3(1, 0.85, 1))
		plastic.ball(0.46, Vector3(0, 1.38, 0), CREAM, 16, Vector3(1.05, 0.88, 1.05))
		plastic.box(Vector3(0.86, 0.3, 0.3), Vector3(0, 1.38, 0.3), DARK, 0.1)
		light.box(Vector3(0.7, 0.13, 0.1), Vector3(0, 1.38, 0.43), CYAN, 0.03)
		plastic.box(Vector3(0.14, 0.12, 0.7), Vector3(0, 1.78, -0.05), BODY, 0.05)
		# Handlebars with streamers' grips.
		plastic.at(Vector3(0, 0.98, 0.36), Basis(Vector3.BACK, PI / 2)).lathe([[0.0, -0.66, DARK], [0.05, -0.66, DARK], [0.05, 0.66, DARK], [0.0, 0.66, DARK]], 7)
		for side: float in [-1.0, 1.0]:
			plastic.at(Vector3(side * 0.64, 0.98, 0.36)).ball(0.13, Vector3.ZERO, HOT, 9)
		light.ball(0.1, Vector3(0, 0.98, 0.42), YELLOW, 8))
	visual.key.get_parent().remove_child(visual.key)
	_lean.add_child(visual.key)
	visual.key.position = Vector3(0, 0.92, -0.62)

func move(delta: float, speed: float) -> void:
	_time += delta
	_rev = move_toward(_rev, 0.0, delta)
	_wheel.rotate_x((speed / 0.46 + (26.0 if _rev > 0.0 else 0.0)) * delta)
	# Rears back while it revs up, then leans far into the dash.
	var lean := -0.3 if _rev > 0.0 else clampf(speed * 0.05, 0.0, 0.6)
	_lean.rotation.x = lerp_angle(_lean.rotation.x, lean + sin(_time * 3.1) * 0.05, 1.0 - exp(-14.0 * delta))
	_lean.rotation.z = sin(_time * 2.3) * 0.07 + (sin(_time * 60.0) * 0.04 if _rev > 0.0 else 0.0)

func pose(_what: String, seconds: float) -> void:
	_rev = seconds
