class_name DesertCactusLook
## A round cactus with two arms and a flower for a hat, in a terracotta pot with feet.

const GREEN := Color("6fb65c")
const PINK := Color("ff8fc0")

var toy := Node3D.new()
var _plant: MeshInstance3D
var _arms: Array[MeshInstance3D] = []
var _hop := 0.0
var _swell := 0.0                ## 0 = normal, 1 = puffed up
var _throw := 0.0                ## one arm: below 0 drawn back, 1 = thrown
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	HauntedKit.put(toy, HauntedKit.once("d_pot", _pot), mat)
	_plant = HauntedKit.put(toy, HauntedKit.once("d_cactus", _body), mat, Vector3(0, 0.62, 0))
	for side: float in [-1.0, 1.0]:
		_arms.append(HauntedKit.put(_plant, HauntedKit.once("d_cactus_arm%d" % side, _arm.bind(side)), mat, Vector3(side * 0.42, 0.42, 0.02)))
	HauntedKit.move_key(visual, toy, Vector3(0, 0.36, -0.62), Vector3.ZERO, 0.95)

func move(age: float, walks: bool, delta: float) -> void:
	_hop = fmod(_hop + delta * 2.6, 1.0) if walks or _hop > 0.05 else 0.0
	if not walks and _hop > 0.93:
		_hop = 0.0
	var up := sin(_hop * PI)
	toy.position.y = up * 0.34
	var shiver := sin(age * 46.0) * 0.04 * _swell
	_plant.scale = Vector3(1.0 + _swell * 0.28 + shiver, 1.0 + _swell * 0.08 - shiver - (0.12 * pow(1.0 - up, 5.0) if walks else 0.0), 1.0 + _swell * 0.28 + shiver)
	_plant.rotation = Vector3(sin(age * 2.1) * 0.05 + _throw * 0.25, 0, sin(age * 1.6) * 0.07)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation = Vector3(_throw * 1.7 if i == 0 else 0.0, 0, side * (sin(age * 2.4 + i) * 0.12 - _swell * 0.3))

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	return _tween

func puff(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_swell", 1.0, seconds).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_swell", -0.4, 0.08)
	tw.tween_property(self, "_swell", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func swing(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_throw", -1.0, seconds * 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_throw", 1.0, 0.1)
	tw.tween_property(self, "_throw", 0.0, 0.35)

func rest() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(self, "_swell", 0.0, 0.2)
	tw.tween_property(self, "_throw", 0.0, 0.2)

func fall() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation:z", 1.45, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position:y", 0.42, 0.4)
	tw.tween_property(_plant, "position", Vector3(0.1, 0.95, 0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _pot() -> Mesh:
	var clay := DesertKit.CLAY
	var kit := HauntedKit.new()
	kit.tube(0.36, 0.5, 0.52, clay, Vector3(0, 0.34, 0))
	kit.tube(0.57, 0.6, 0.19, clay.lightened(0.12), Vector3(0, 0.62, 0))
	kit.tube(0.5, 0.5, 0.03, DesertKit.SHADE, Vector3(0, 0.72, 0))
	# A painted zigzag, and two flat feet.
	for i in 14:
		var a := TAU * i / 14.0
		kit.box(Vector3(0.17, 0.05, 0.05), DesertKit.CREAM if i % 2 else DesertKit.TEAL, Vector3(sin(a) * 0.455, 0.36, cos(a) * 0.455), Vector3(0, a, 0.6 if i % 2 else -0.6))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.17, clay.darkened(0.15), Vector3(side * 0.24, 0.07, 0.16), Vector3(0.95, 0.6, 1.4))
	for i in 5:
		kit.ball(0.07, DesertKit.CREAM, Vector3(sin(i * 1.3) * 0.44, 0.75, cos(i * 1.3) * 0.44), Vector3(1, 0.6, 1))
	return kit.mesh()

## Ribs around a barrel, a face, and prickles that are only stitches of thread.
func _body() -> Mesh:
	var kit := HauntedKit.new()
	for i in 9:
		var a := TAU * i / 9.0
		kit.ball(0.27, GREEN if i % 2 else GREEN.lightened(0.09), Vector3(sin(a) * 0.23, 0.5, cos(a) * 0.23), Vector3(0.9, 2.15, 0.9))
		for k in 3:
			var out := 0.46 - absf(k - 1.0) * 0.05
			kit.box(Vector3(0.12, 0.022, 0.05), DesertKit.CREAM, Vector3(sin(a + 0.35) * out, 0.25 + k * 0.27, cos(a + 0.35) * out), Vector3(0, a + 0.35, 0.7 if k % 2 else -0.7))
	kit.ball(0.33, GREEN.lightened(0.05), Vector3(0, 0.55, 0.16), Vector3(1.05, 1.05, 0.95))
	DesertKit.eyes(kit, 0.155, 0.125, Vector3(0, 0.68, 0.42), GREEN.darkened(0.12))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.075, Color("ff9e8a"), Vector3(side * 0.27, 0.5, 0.4), Vector3(1, 0.65, 0.4), Vector3(0, side * 0.5, 0))
	kit.ball(0.08, DesertKit.INK, Vector3(0, 0.47, 0.475), Vector3(1.0, 0.75, 0.4))
	# The flower on top.
	for i in 7:
		var a := TAU * i / 7.0
		kit.ball(0.15, PINK if i % 2 else PINK.lightened(0.2), Vector3(sin(a) * 0.19, 1.13, cos(a) * 0.19), Vector3(0.75, 0.35, 1.25), Vector3(-0.45, a, 0))
	kit.ball(0.12, DesertKit.SUN, Vector3(0, 1.17, 0), Vector3(1, 0.8, 1))
	return kit.mesh()

func _arm(side: float) -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.15, GREEN, Vector3(side * 0.12, 0, 0), Vector3(1.5, 1.0, 1.0))
	kit.ball(0.16, GREEN, Vector3(side * 0.28, 0.04, 0))
	kit.ball(0.155, GREEN.lightened(0.07), Vector3(side * 0.3, 0.24, 0), Vector3(1, 1.75, 1))
	kit.ball(0.075, PINK, Vector3(side * 0.3, 0.52, 0), Vector3(1, 0.6, 1))
	return kit.mesh()

static func burr() -> Mesh:
	return HauntedKit.once("d_burr", func():
		var kit := HauntedKit.new().ball(0.2, Color("d9ec7a"))
		for way: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3(1, 1, 1).normalized(), Vector3(-1, -1, 1).normalized(), Vector3(1, -1, -1).normalized(), Vector3(-1, 1, -1).normalized()]:
			kit.tube(0.075, 0.0, 0.26, DesertKit.CREAM, way * 0.27, Basis(Quaternion(Vector3.UP, way) if way != Vector3.DOWN else Quaternion(Vector3.RIGHT, PI)).get_euler())
		return kit.mesh())

static func blossom(color: Color) -> Mesh:
	var sculpted := CraftThings.dyed("toy_d_blossom", color)
	if sculpted: return sculpted
	return HauntedKit.once("d_blossom" + color.to_html(), func():
		var kit := HauntedKit.new().ball(0.25, DesertKit.SUN)
		for i in 6:
			var a := TAU * i / 6.0
			kit.ball(0.24, color.lightened(0.15 * (i % 2)), Vector3(sin(a) * 0.32, 0, cos(a) * 0.32), Vector3(0.8, 0.45, 1.2), Vector3(0, a, 0))
		return kit.mesh())
