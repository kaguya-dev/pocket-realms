class_name BossToast
extends Node3D
## A slice of toast as big as a door. It lands on its edge, stands there for a moment, and then
## tips over, butter side down. Only a picture; the host decides who gets hurt.

const SIZE := 1.55
const WIDE := 3.6
const TALL := 3.3
const THICK := 1.2           ## of the spot it lands on
const FALL := 0.35

static var _made: Array = []

var number := 0
var _wait := 1.0
var _tip := INF              ## seconds from now until it lies flat
var _tips := false
var _age := 0.0
var _landed := false
var _body := MeshInstance3D.new()

func _init(which: int, seconds: float, yaw: float) -> void:
	number = which
	_wait = seconds
	rotation.y = yaw

func _ready() -> void:
	if LookParts.crafted and CraftThings.has("toy_boss_toast_slice"):
		_body.mesh = CraftThings.thrown(["toy_boss_toast_slice"], [Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO)])
	else:
		_plastic()
	_body.extra_cull_margin = 3.0
	_body.visible = false
	add_child(_body)

func _plastic() -> void:
	if _made.is_empty():
		var kit := LevelKit.new()
		Toy.kept("res://scripts/boss_toast_look.gd").slice_shape(kit, null, SIZE)
		# A square of butter, on the side that will be down.
		kit.box(Vector3(0.9, 0.9, 0.16), Vector3(0, 1.6, 0.36), Color("ffe96b"), 0.06)
		_made = FutureToy._join(kit, LevelKit.new())
	_body.mesh = _made[0]
	_body.material_override = LevelKit.tinted(false, 0.0, 0.1, 0.9)
	var line := MeshInstance3D.new()
	line.mesh = _made[1]
	line.material_override = FutureToy._ink(0.06)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(line)

func _process(delta: float) -> void:
	_age += delta
	var left := _wait - _age
	if not _landed:
		_body.visible = left < FALL
		_body.position.y = 17.0 * maxf(left, 0.0) / FALL
		if left <= 0.0:
			_landed = true
			_squash()
		return
	if _tips:
		_tip -= delta
		# It wobbles first, and then goes quickly.
		var fall := smoothstep(0.28, 0.0, _tip)
		_body.rotation.x = PI / 2 * fall * fall + (sin(_age * 22.0) * 0.05 * (1.0 - fall))
		_body.position.y = 0.25 * fall
		if _tip <= 0.0:
			_tips = false
			_lie()
	elif _age > _wait + 6.0:
		queue_free()             # nobody told it where to fall

func _squash() -> void:
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3(1.08, 0.82, 1.08), 0.06)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Turns to its victim and starts to fall.
func tip(yaw: float, seconds: float) -> void:
	_tips = true
	_tip = seconds
	create_tween().tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, yaw), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _lie() -> void:
	Fx.dust(Net.world, to_global(Vector3(0, 0.2, 1.6)), Color("ffe08a"), 10, 0.5)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_body, "scale", Vector3.ONE * 0.04, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func clear() -> void:
	queue_free()
