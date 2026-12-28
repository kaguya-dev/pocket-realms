class_name CircusToss
extends Node3D
## Something that flies in an arc from where it stands to a spot, and what is left of it there: a tomato, popcorn, a club, a ball, a
## pie, a present. Only a picture; the host decides who is hit. Everything thrown in the circus is one of these.

const STAYS := {"tomato": 1.6, "present": 0.0, "corn": 0.0, "club": 0.0, "ball": 0.0, "bomb": 0.0, "rose": 3.0}

var _what := ""
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := 1.0
var _size := 1.0
var _age := 0.0
var _body: MeshInstance3D
var _high := 4.0
var _landed := false

func _init(what: String, to: Vector3, seconds: float, size := 1.0) -> void:
	_what = what
	_to = to * Vector3(1, 0, 1)
	_time = maxf(seconds, 0.05)
	_size = size

static func shape(what: String) -> Mesh:
	match what:
		"tomato": return CircusKit.tomato()
		"corn": return HauntedKit.once("c_corn", func(): return CircusKit.toy(CircusKit.corn(LevelKit.new(), 0.3, Vector3.ZERO)))
		"club": return HauntedKit.once("c_club", func(): return CircusKit.toy(CircusKit.club(LevelKit.new(), 1.3, CircusKit.RED, Vector3(0, -0.75, 0))))
		"bomb": return HauntedKit.once("c_bomb", _bomb)
		"rose": return HauntedKit.once("c_rose", _rose)
		"present": return HauntedKit.once("c_present", _present)
	return CircusKit.ball_of([CircusKit.RED, CircusKit.TEAL, CircusKit.GOLD, CircusKit.PINK][what.unicode_at(what.length() - 1) % 4])

func _ready() -> void:
	_from = position
	_high = 2.4 + _from.distance_to(_to) * 0.22
	_body = HauntedKit.put(self, shape(_what), DesertKit.clay(0.05), Vector3.ZERO, false)
	_body.scale = Vector3.ONE * _size

func _process(delta: float) -> void:
	_age += delta
	if _landed:
		return
	var t := clampf(_age / _time, 0.0, 1.0)
	position = _from.lerp(_to, t) + Vector3.UP * (sin(t * PI) * _high + 0.3 * _size)
	_body.rotation = Vector3(_age * 7.0, _age * 2.0, 0.0) if _what != "present" else Vector3(0, _age * 2.5, 0)
	if t >= 1.0: _land()

func _land() -> void:
	_landed = true
	if not Net.world or STAYS.get(_what, 0.0) <= 0.0:
		if Net.world and _what == "corn": Fx.dust(Net.world, _to, Color("fff3cf"), 7, 0.34)
		queue_free()
		return
	position = _to + Vector3.UP * 0.06
	_body.rotation = Vector3(0, randf() * TAU, 0)
	if _what == "tomato":
		_body.mesh = CraftThings.dressed(CircusKit.splat()) if LookParts.crafted else CircusKit.splat()
		Fx.dust(Net.world, _to, Color("ff6a4a"), 9, 0.4)
		Sound.play("bubble", _to)
	else:
		_body.rotation.x = PI / 2.0
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3.ONE * _size, 0.2).from(Vector3.ONE * _size * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(STAYS[_what])
	tw.tween_property(_body, "scale", Vector3.ONE * 0.03, 0.35)
	tw.tween_callback(queue_free)

func clear() -> void:
	if not _landed: queue_free()

static func _bomb() -> Mesh:
	var kit := HauntedKit.new().ball(0.5, Color("4a3f63"), Vector3.ZERO).tube(0.16, 0.18, 0.14, CircusKit.GOLD, Vector3(0, 0.5, 0)).tube(0.035, 0.035, 0.3, CircusKit.CREAM, Vector3(0.04, 0.68, 0), Vector3(0, 0, -0.35))
	DesertKit.star(kit, 0.12, Color("ffb13d"), Vector3(0.12, 0.88, 0))
	return CircusLook.eyes(kit, 0.17, 0.08, Vector3(0, 0.08, 0.45)).ball(0.1, Color.WHITE, Vector3(0.24, 0.3, 0.3), Vector3(0.8, 1.2, 0.5)).mesh()

static func _rose() -> Mesh:
	var kit := HauntedKit.new().tube(0.025, 0.025, 0.8, Color("4f9a45"), Vector3(0, -0.1, 0)).ball(0.17, CircusKit.RED, Vector3(0, 0.34, 0), Vector3(1, 0.9, 1))
	for i in 4: kit.ball(0.12, CircusKit.RED.lightened(0.08 * i), Vector3(sin(i * 1.57) * 0.12, 0.36, cos(i * 1.57) * 0.12))
	return kit.ball(0.08, Color("4f9a45"), Vector3(0.1, 0.0, 0), Vector3(1.6, 0.4, 0.8)).mesh()

static func _present() -> Mesh:
	var kit := LevelKit.new().box(Vector3(0.84, 0.66, 0.84), Vector3(0, 0.0, 0), CircusKit.TEAL, 0.06).box(Vector3(0.94, 0.2, 0.94), Vector3(0, 0.38, 0), CircusKit.TEAL.lightened(0.16), 0.05)
	for turn in 2: kit.at(Vector3(0, 0.08, 0), Basis(Vector3.UP, turn * PI / 2.0)).box(Vector3(0.2, 0.84, 0.97), Vector3.ZERO, CircusKit.GOLD, 0.03)
	kit.at(Vector3.ZERO)
	for side: float in [-1.0, 1.0]: kit.ball(0.17, Vector3(side * 0.18, 0.6, 0), CircusKit.RED, 9, Vector3(1.25, 0.75, 0.6))
	return CircusKit.toy(kit.ball(0.09, Vector3(0, 0.56, 0.02), CircusKit.RED.darkened(0.1), 7))
