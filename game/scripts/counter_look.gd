class_name CounterLook
extends Node3D
## Whoever stopped the clock. A tall cloak without feet, two pale lights where a face should be, and along the hem
## the wind-up keys of all the toys he has counted. More of him is not to be seen before the end of act one.

const CLOAK := Color("3a2f66")
const LINING := Color("1d1638")
const EDGE := Color("6a5aa8")
const LIGHT := Color("e8f0ff")
const TALL := 4.6
const KEYS := ["ffc53d", "ff7eb0", "2bb8ae", "ffc53d", "e2574c", "9aa7c8", "8ed13f", "ffc53d", "ff9238", "8f7be8"]

var _sway := Node3D.new()        ## everything above the floor
var _head := Node3D.new()
var _arm := Node3D.new()
var _keys := Node3D.new()
var _time := 0.0
var _lift: Tween

## `paint`: a material of its own, so it can flash; without one it shares the clay of the story.
func _init(paint: ShaderMaterial = null) -> void:
	var mat := paint if paint else StoryProps.clay(0.035)
	add_child(_sway)
	HauntedKit.put(_sway, HauntedKit.once("counter_cloak", _cloak), mat)
	_sway.add_child(_head)
	_head.position.y = 3.75
	HauntedKit.put(_head, HauntedKit.once("counter_head", _face), mat)
	for side: float in [-1.0, 1.0]:
		var eye := ShopKit.put(_head, ShopKit.ball(0.085), ShopKit.hard(LIGHT, 0.0, 1.6), Vector3(side * 0.17, 0.04, 0.5), Vector3.ZERO, Vector3(1.0, 1.25, 0.5))
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arm.position = Vector3(0.62, 3.0, 0.1)
	_sway.add_child(_arm)
	HauntedKit.put(_arm, HauntedKit.once("counter_arm", _sleeve), mat)
	_sway.add_child(_keys)
	for i in KEYS.size():
		var angle := (i - (KEYS.size() - 1) / 2.0) * 0.42
		var key := Toy.wind_up_key(Color(KEYS[i]))
		key.position = Vector3(sin(angle) * 1.36, 0.82 + 0.16 * (i % 2), cos(angle) * 1.36)
		key.rotation = Vector3(PI / 2, angle, 0)
		key.scale = Vector3.ONE * 0.62
		_keys.add_child(key)
	lower()

func _process(delta: float) -> void:
	_time += delta
	_sway.position.y = 0.1 + sin(_time * 1.3) * 0.07
	_sway.rotation.z = sin(_time * 0.9) * 0.025
	_head.rotation.z = sin(_time * 0.7) * 0.06
	for i in _keys.get_child_count():
		_keys.get_child(i).rotation.z = sin(_time * 2.1 + i * 1.3) * 0.22

## The arm goes up and out, as if he were about to take something.
func reach(seconds := 1.2) -> void:
	_swing(Vector3(-1.45, 0.1, 0.0), 0.35)
	_lift.tween_interval(maxf(seconds - 0.7, 0.1))
	_lift.tween_callback(lower)

func lower() -> void: _swing(Vector3(-0.25, 0.0, 0.12), 0.45)

func _swing(to: Vector3, time: float) -> void:
	if _lift:
		_lift.kill()
	if not is_inside_tree():
		_arm.rotation = to
		return
	_lift = create_tween()
	_lift.tween_property(_arm, "rotation", to, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# --- Shapes ---------------------------------------------------------------------------------------------------

static func _cloak() -> Mesh:
	var kit := HauntedKit.new()
	# From the hem to the shoulders, with folds that grow toward the floor.
	var outline := [[0.0, 1.42], [0.12, 1.32], [0.35, 1.02], [0.62, 0.78], [0.82, 0.72], [0.93, 0.5], [1.0, 0.3]]
	var wide := func(h: float) -> float:
		for i in outline.size() - 1:
			if h <= outline[i + 1][0]:
				return lerpf(outline[i][1], outline[i + 1][1], smoothstep(outline[i][0], outline[i + 1][0], h))
		return outline[-1][1]
	kit.sheet(func(u: float, v: float) -> Vector3:
			var h := 1.0 - v
			var fold := 1.0 + 0.075 * sin(u * TAU * 9.0) * (1.0 - h) * (1.0 - h)
			var torn := 0.16 * absf(sin(u * TAU * 4.5)) * smoothstep(0.75, 1.0, v)
			var r: float = wide.call(h) * fold
			return Vector3(cos(-u * TAU) * r, h * 3.55 + torn, sin(-u * TAU) * r * 0.9),
		func(u: float, v: float) -> Color: return CLOAK.lerp(EDGE, 0.5 * smoothstep(0.9, 1.0, v) + 0.14 * maxf(sin(u * TAU * 9.0), 0.0) * v), 54, 14)
	kit.tube(1.2, 1.2, 0.05, LINING, Vector3(0, 0.12, 0))      # dark underneath, no feet
	kit.ring(0.52, 0.13, EDGE, Vector3(0, 3.3, 0.0), Vector3(0.12, 0, 0), Vector3(1.0, 1.0, 0.95))      # the collar
	kit.ball(0.09, StoryProps.BRASS, Vector3(0, 3.18, 0.56))
	return kit.mesh()

static func _face() -> Mesh:
	return HauntedKit.new().ball(0.62, CLOAK, Vector3(0, 0.05, -0.06), Vector3(0.95, 1.08, 0.95)).ball(0.47, LINING, Vector3(0, 0.0, 0.18), Vector3(0.95, 1.02, 0.72)).mesh()

static func _sleeve() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.4, 0.2, 1.35, CLOAK, Vector3(0, -0.62, 0))
	kit.ring(0.39, 0.06, EDGE, Vector3(0, -1.28, 0))
	kit.tube(0.1, 0.13, 0.6, LINING, Vector3(0, -1.45, 0))
	kit.ball(0.2, LIGHT.darkened(0.12), Vector3(0, -1.8, 0), Vector3(1.0, 1.1, 0.6))
	for i in 4:      # long fingers
		kit.tube(0.035, 0.06, 0.5, LIGHT.darkened(0.12), Vector3((i - 1.5) * 0.115, -2.14, 0.03 * absf(i - 1.5)), Vector3(0, 0, (i - 1.5) * 0.14))
	kit.tube(0.035, 0.06, 0.34, LIGHT.darkened(0.12), Vector3(0.25, -1.86, 0.05), Vector3(0, 0, 0.8))
	return kit.mesh()
