class_name TableDie
extends Node3D
## The giant die: falls onto its mark, bounces, and shows a number. While the pale ring around it
## shrinks anybody can kick it over to another one. Only a picture; the twist or the boss decides.

const SIZE := 1.7
const ROLL := 0.55

var number := 1
var _fall := 1.3                  ## seconds until it lands
var _ends := 4.7                  ## and until its number counts
var _age := 0.0
var _landed := false
var _body: MeshInstance3D
var _ring: MeshInstance3D
var _sign := Label3D.new()
var _words := true
var _turn: Tween

func _init(what: int, fall: float, ends: float, words := true) -> void:
	number = clampi(what, 1, 6)
	_fall = fall
	_ends = ends
	_words = words

func _ready() -> void:
	_body = HauntedKit.put(self, TableDie.cube(), DesertKit.clay(0.05), Vector3.UP * 24.0)
	_ring = HauntedKit.put(self, Fx._once(["t_ring"], _build_ring), Toy.shared_flat(Color("fff2d8", 0.85)), Vector3.UP * 0.1, false)
	_ring.visible = false
	_sign.font = UiKit.title_font()
	_sign.font_size = 96
	_sign.outline_size = 28
	_sign.outline_modulate = Fx.INK
	_sign.pixel_size = 0.0075
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.position.y = 2.7
	_sign.visible = false
	add_child(_sign)

## Shares its mesh with the die on the boss's stick.
static func cube() -> Mesh:
	return HauntedKit.once("t_giant_die", func(): return TableKit.pour(TableKit.die(LevelKit.new(), SIZE, Vector3.ZERO, Basis.IDENTITY, TableKit.IVORY, TableKit.INK, 10), HauntedKit.new()).mesh())

static func _build_ring() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		var a := LevelPlan.toward(TAU * i / 40.0)
		var b := LevelPlan.toward(TAU * (i + 1) / 40.0)
		if i % 4 < 3:         # dashed, so it never looks like a warning
			FoeMark.quad(st, a * 0.92, b * 0.92, a, b, Color.WHITE)
	return st.commit()

## How it lies with this number on top, a little askew.
func _pose(what: int) -> Basis: return Basis(Vector3.UP, GameCamera.YAW + 0.25) * TableKit.turn_up(what)

func _process(delta: float) -> void:
	_age += delta
	if not _landed:
		var left := _fall - _age
		_body.position.y = SIZE * 0.5 + maxf(left, 0.0) * 22.0
		_body.basis = _pose(number) * Basis(Vector3(1, 0.4, 0.7).normalized(), maxf(left, 0.0) * 7.0)
		if left <= 0.0:
			_land()
	elif _ring.visible:
		var share := clampf((_ends - _age) / maxf(_ends - _fall, 0.1), 0.0, 1.0)
		_ring.scale = Vector3.ONE * lerpf(SIZE * 0.75, 3.0, share)

func _land() -> void:
	_landed = true
	if Net.world:
		Fx.dust(Net.world, global_position, TableKit.IVORY, 14, 0.5)
	var tw := _new_turn()
	tw.tween_property(_body, "position:y", SIZE * 0.5 + 0.7, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body, "position:y", SIZE * 0.5, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_ring.visible = _words
	_tell()

func _tell() -> void:
	_sign.text = str(number)
	_sign.visible = true
	_sign.scale = Vector3.ONE * 0.3
	_sign.create_tween().tween_property(_sign, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _new_turn() -> Tween:
	if _turn:
		_turn.kill()
	_turn = create_tween()
	return _turn

## Somebody did not like the number.
func kick(to: Vector3, what: int, seconds: float) -> void:
	_landed = true
	number = clampi(what, 1, 6)
	_fall = _age
	_ends = _age + seconds
	_sign.visible = false
	var way := to - global_position
	var from := _body.quaternion
	var goal := _pose(number).get_rotation_quaternion()
	var axis := way.cross(Vector3.DOWN).normalized() if way.length() > 0.1 else Vector3.RIGHT
	var tw := _new_turn()
	tw.tween_property(self, "global_position", to, ROLL).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(t: float):
		_body.quaternion = Quaternion(axis, t * TAU) * from.slerp(goal, t)
		_body.position.y = SIZE * 0.5 + absf(sin(t * PI * 2.0)) * 0.7 * (1.0 - t * 0.6), 0.0, 1.0, ROLL)
	tw.tween_callback(_tell)

## Its number counts: a last hop, and it is gone.
func finish() -> void:
	set_process(false)
	_ring.visible = false
	_sign.visible = false
	var tw := _new_turn()
	tw.tween_property(_body, "scale", Vector3.ONE * 1.2, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body, "scale", Vector3.ONE * 0.03, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func clear() -> void:
	finish()
