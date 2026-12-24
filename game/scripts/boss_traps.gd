class_name BossTraps
extends Node3D
## Mousetraps on every other square of a chessboard. They lie on their marks and snap when those are
## full. Only a picture; the host decides who gets hurt.

var _size := 4.4
var _reach := 14.0
var _odd := 0
var _wait := 1.3
var _age := 0.0
var _bars: Array[MeshInstance3D] = []

func _init(size: float, reach: float, odd: int, wait: float) -> void:
	_size = size
	_reach = reach
	_odd = odd
	_wait = wait

## Whether a place (seen from the middle of the board) lies on a square with a trap. `more` widens it.
static func armed(at: Vector3, size: float, reach: float, odd: int, more := 0.0) -> bool:
	var i := roundi(at.x / size)
	var k := roundi(at.z / size)
	if posmod(i + k, 2) == odd and _inside(i, k, size, reach):
		return true
	if more <= 0.0:
		return false
	for step: Vector3 in [Vector3(more, 0, 0), Vector3(-more, 0, 0), Vector3(0, 0, more), Vector3(0, 0, -more)]:
		if armed(at + step, size, reach, odd):
			return true
	return false

static func _inside(i: int, k: int, size: float, reach: float) -> bool:
	return Vector2(i, k).length() * size < reach - size * 0.3

func _ready() -> void:
	var wood := BossBits.clay(0.04)
	for i in range(-3, 4):
		for k in range(-3, 4):
			if posmod(i + k, 2) != _odd or not _inside(i, k, _size, _reach):
				continue
			var mid := Vector3(i, 0, k) * _size
			var mark := FoeMark.new("lane", _size - 0.3, _size - 0.3, _wait)
			mark.position = mid - Vector3(0, 0, _size * 0.5 - 0.15)
			add_child(mark)
			var board := HauntedKit.put(self, HauntedKit.once("boss_trap", _board), wood, mid + Vector3.UP * 0.12, false)
			var bar := HauntedKit.put(board, HauntedKit.once("boss_trap_bar", _bar), wood, Vector3(0, 0.2, 0), false)
			bar.rotation.x = -0.12
			board.scale = Vector3.ONE * 0.1
			create_tween().tween_property(board, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_bars.append(bar)
	var tw := create_tween()
	tw.tween_interval(maxf(_wait - 0.06, 0.01))
	tw.tween_callback(_snap)
	tw.tween_interval(0.35)
	tw.tween_callback(queue_free)

func _process(delta: float) -> void: _age += delta

func _snap() -> void:
	for bar in _bars:
		var board: MeshInstance3D = bar.get_parent()
		var tw := board.create_tween()
		tw.tween_property(bar, "rotation:x", -PI + 0.1, 0.07)
		tw.parallel().tween_property(board, "position:y", 0.75, 0.09)
		tw.tween_property(board, "scale", Vector3.ONE * 0.05, 0.2).set_delay(0.06)
	Fx.dust(Net.world, global_position, FrozenKit.SNOW, 6, 0.4)

## A small plank with a wedge of cheese.
static func _board() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(1.5, 0.16, 2.1), Color("c98a4e")).box(Vector3(1.5, 0.17, 0.16), Color("a5506a"), Vector3(0, 0, -0.75)).box(Vector3(1.5, 0.17, 0.16), Color("a5506a"), Vector3(0, 0, 0.75))
	kit.tube(0.42, 0.42, 0.34, Color("ffd23f"), Vector3(0, 0.24, 0.42), Vector3.ZERO, Vector3(1.0, 1.0, 0.7))
	for at: Vector3 in [Vector3(-0.2, 0.4, 0.45), Vector3(0.17, 0.42, 0.32), Vector3(0.05, 0.24, 0.7)]:
		kit.ball(0.09, Color("e59a24"), at)
	return kit.mesh()

## The bar lies back over the plank and swings to the front, around its hinge.
static func _bar() -> Mesh:
	var steel := Color("dfe8f4")
	var kit := HauntedKit.new().tube(0.06, 0.06, 1.3, steel, Vector3(0, 0, -0.9), Vector3(0, 0, PI / 2))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.06, 0.06, 0.9, steel, Vector3(side * 0.62, 0, -0.45), Vector3(PI / 2, 0, 0))
	return kit.mesh()

func clear() -> void:
	queue_free()

func covers(pos: Vector3) -> bool:
	return armed(to_local(pos) * Vector3(1, 0, 1), _size, _reach, _odd, 0.5)
