class_name LevelChest
extends Node3D
## A treasure chest. It hops now and then until someone opens it.

var opened := false
var locked := false
var _lid := Node3D.new()
var _lock: MeshInstance3D
var _body := Node3D.new()
var _wait := 0.0

## colors: the "chest" part of data/worlds/<id>.json.
func _init(info: Dictionary, colors: Dictionary) -> void:
	position = info.pos
	rotation.y = info.yaw
	scale = Vector3.ONE * (1.45 if info.grand else 1.0)
	add_child(_body)
	if LookParts.crafted:
		_handmade("chest_grand" if info.grand else "chest", Color(colors.grand if info.grand else colors.plain), Color(colors.trim))
		return
	var wood := Color(colors.grand if info.grand else colors.plain)
	var gold := Color(colors.trim)
	var box := LevelKit.new().box(Vector3(1.36, 0.62, 0.92), Vector3(0, 0.33, 0), wood, 0.05).box(Vector3(1.46, 0.14, 1.0), Vector3(0, 0.6, 0), gold, 0.04)
	var top := LevelKit.new()
	for x: float in [-0.5, 0.5]:
		box.box(Vector3(0.2, 0.66, 0.98), Vector3(x, 0.33, 0), gold, 0.04)
	# The lid is half a barrel lying on its side, hinged at the back.
	for part in [[1.32, 0.46, wood, 0.0], [0.2, 0.51, gold, -0.5], [0.2, 0.51, gold, 0.5]]:
		for i in 6:
			var ends := []
			for a: float in [PI * i / 6.0, PI * (i + 1) / 6.0]:
				ends.append(Vector3(0, sin(a) * part[1] * 0.9, cos(a) * part[1] + 0.46))
			var half: Vector3 = Vector3.RIGHT * part[0] / 2.0
			var middle: Vector3 = Vector3.RIGHT * part[3]
			var color: Color = part[2].lightened(0.05 * (i % 2))
			var out: Vector3 = (ends[0] + ends[1]) / 2.0 - Vector3(0, 0, 0.46)
			top.quad(middle + ends[0] - half, middle + ends[0] + half, middle + ends[1] + half, middle + ends[1] - half, color, out)
			for side: float in [-1.0, 1.0]:
				top.tri(middle + half * side + Vector3(0, 0, 0.46), middle + half * side + ends[0], middle + half * side + ends[1], color.darkened(0.08), Vector3.RIGHT * side)
	box.node(_body)
	_lid.position = Vector3(0, 0.66, -0.46)
	_body.add_child(_lid)
	top.node(_lid)
	_lock = LevelKit.new().box(Vector3(0.34, 0.34, 0.16), Vector3.ZERO, Color("fff0d2"), 0.06).ball(0.07, Vector3(0, 0, 0.09), Color("3b2140"), 6).node(_body, Vector3(0, 0.62, 0.55))

static var _paints := {}          # one material for all chests of one colour

func _handmade(kind: String, wood: Color, trim: Color) -> void:
	var id := wood.to_html() + trim.to_html()
	if not _paints.has(id):
		var dyes := LookPlan.palette()
		dyes[10] = wood
		dyes[9] = trim
		_paints[id] = Toy.look(dyes)
	CraftThings.prop(kind, _body).material_override = _paints[id]
	_lid.position = Vector3(0, 0.66, -0.46)
	_body.add_child(_lid)
	CraftThings.prop(kind + "_lid", _lid).material_override = _paints[id]
	_lock = CraftThings.prop("chest_lock", _body, Vector3(0, 0.62, 0.55))

func _process(delta: float) -> void:
	_wait -= delta
	if opened or _wait > 0.0:
		return
	_wait = randf_range(2.0, 3.5)
	var tw := _body.create_tween()
	tw.tween_property(_body, "scale", Vector3(1.08, 0.88, 1.08), 0.1)
	tw.tween_property(_body, "position:y", 0.22, 0.12).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_body, "scale", Vector3(0.95, 1.08, 0.95), 0.12)
	tw.tween_property(_body, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_locked(on: bool, instant := false) -> void:
	if locked and not on and not opened and not instant:
		Fx.sparkle(get_parent(), global_position + Vector3.UP, Color("ffc53d"))
	locked = on
	_lock.scale = Vector3.ONE * (1.35 if on else 1.0)

func open(instant := false) -> void:
	if opened:
		return
	opened = true
	_lock.visible = false
	if instant:
		_lid.rotation.x = -1.9
		return
	Sound.play("chest_open", global_position)
	Fx.key_pop(get_parent(), global_position, Color("ffc53d"))
	Fx.star(get_parent(), global_position + Vector3.UP, 3.0, Color("ffc53d"))
	Fx.dust(get_parent(), global_position + Vector3.UP * 0.6, Color("ffc53d"), 16, 0.3)
	_lid.create_tween().tween_property(_lid, "rotation:x", -1.9, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
