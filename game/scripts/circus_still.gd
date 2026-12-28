class_name CircusStill
extends Node3D
## "Not one step": a drum rolls while a ring of light closes in, then everything stands still in a pale light until it opens again.
## Only a picture; she watches herself. Bots ask is_on().

var _warn := 1.9
var _hold := 1.7
var _wide := 14.0
var _age := 0.0
var _ring: MeshInstance3D
var _sheet: MeshInstance3D
var _sign := Label3D.new()

func _init(warn: float, hold: float, wide: float) -> void:
	_warn = warn
	_hold = hold
	_wide = wide

func _ready() -> void:
	_ring = HauntedKit.put(self, Fx._once(["t_ring"], TableDie._build_ring), Toy.shared_flat(Color("bfe8ff", 0.95)), Vector3.UP * 0.12, false)
	_sheet = MeshInstance3D.new()
	_sheet.mesh = CircusGold.sheet(_wide)
	_sheet.material_override = Toy.flat(Color("9fd4ff", 0.0))
	_sheet.position.y = 0.07
	add_child(_sheet)
	_sign.font = UiKit.title_font()
	_sign.font_size = 120
	_sign.outline_size = 34
	_sign.outline_modulate = Fx.INK
	_sign.pixel_size = 0.0085
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.position = LevelPlan.toward(LevelPlan.UP) * 5.0 + Vector3.UP * 5.6
	add_child(_sign)

func is_on() -> bool: return _age > _warn - 0.25 and _age < _warn + _hold

func _process(delta: float) -> void:
	_age += delta
	if _age < _warn:
		var left := _warn - _age
		_ring.scale = Vector3.ONE * lerpf(1.5, _wide, left / _warn)
		_sign.text = str(ceili(left / _warn * 3.0))
		_sign.modulate = Color("fff0d4")
		_sign.scale = Vector3.ONE * (1.0 + 0.25 * fposmod(left / _warn * 3.0, 1.0))
		return
	if _age < _warn + _hold:
		_ring.scale = Vector3.ONE * lerpf(1.5, _wide, (_age - _warn) / _hold)
		_sheet.material_override = Toy.shared_flat(Color("9fd4ff", 0.28))
		_sign.text = tr("DON'T MOVE!")
		_sign.modulate = Color("9fe0ff")
		_sign.scale = Vector3.ONE
		return
	queue_free()

func clear() -> void: queue_free()
