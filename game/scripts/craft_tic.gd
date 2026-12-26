class_name CraftTic
extends ShopTic
## Tic, handmade: knitted wool, a felt face, a tape measure round her neck. She moves and reacts just as ShopTic says;
## this only sews her, and lets her beak move while she speaks. Pieces and pivots: tools/craft/sets/lobby_tic.py.

const JAW_AT := Vector3(0, 0, 0.52)
const SPEAKS := 1.5

var _jaw: Node3D
var _speech := 0.0

func _body() -> void:
	CraftThings.prop("tic_body", _all)
	for side: float in [1.0, -1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.62, 1.02, 0.02)
		_all.add_child(wing)
		CraftThings.prop("tic_wing_" + ("l" if side > 0.0 else "r"), wing)
		_wings.append(wing)

func _make_head() -> void:
	_head.position = HEAD_AT
	_all.add_child(_head)
	CraftThings.prop("tic_head", _head)
	_jaw = CraftThings.prop("tic_jaw", _head, JAW_AT)
	for side: float in [1.0, -1.0]:
		var brow := Node3D.new()
		brow.position = Vector3(side * 0.27, 0.47, 0.55)
		_head.add_child(brow)
		CraftThings.prop("tic_brow_" + ("l" if side > 0.0 else "r"), brow)
		_brows.append(brow)
		var lid := CraftThings.prop("tic_lid", _head, Vector3(side * 0.265, 0.41, 0.575))
		lid.rotation.y = side * 0.16
		_lids.append(lid)

## Clean ones: a cloudy glass would make her dark eyes pale.
func _make_glasses() -> void:
	var clear: StandardMaterial3D = _lens()
	clear.albedo_color.a = 0.03
	_head.add_child(_glasses)
	CraftThings.prop("tic_glasses", _glasses)
	for side: float in [1.0, -1.0]:
		var glass := ShopKit.put(_glasses, ShopKit.rod(0.205, 0.205, 0.004), clear, Vector3(side * 0.262, 0, 0), Vector3(PI / 2.0, 0, 0))
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Askew in her back, so it is seen past her shoulder.
func _make_key() -> void:
	_key.position = Vector3(0.76, 1.12, -0.57)
	_key.rotation.y = -0.925
	_all.add_child(_key)
	CraftThings.prop("tic_key", _key).name = "Spin"

func _make_stamp() -> void:
	_wings[1].add_child(_stamp)
	_stamp.position = Vector3(-0.1, -0.78, 0.12)
	CraftThings.prop("tic_stamp", _stamp)
	_stamp.visible = false

func act(what: String) -> void:
	super(what)
	_speech = 0.0 if what in ["hide", "peek", "look", "fix"] else SPEAKS

func fall_asleep() -> void:
	super()
	_speech = 0.0

func _process(delta: float) -> void:
	super(delta)
	_speech = maxf(_speech - delta, 0.0)
	_jaw.rotation.x = 0.55 * absf(sin(_time * 11.0)) * minf(_speech * 3.0, 1.0) + (0.12 + 0.1 * sin(_time * 0.9) if asleep else 0.0)
