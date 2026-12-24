class_name HitNumbers
extends Node3D
## The numbers that jump off a toy when it is hit. Quick hits on the same toy become one growing number,
## and on something big it stands beside the body, not on its face.

const JOIN := 0.4              ## seconds until the next hit starts a new number
const LONGEST := 2.0           ## a number doesn't grow longer than this, or it would never leave
const BIG := 1.0               ## body radius from which on numbers stand beside
const RESISTED := Color("9aa3b8")
const HURTS := Color("ff8a5c")
const HEAVY := Color("ffc53d")
const PLAIN := Color("fff6df")

var _shown := {}               ## [foe, is it mine] -> {label, sum, age, last, strong, side}
var _free: Array[Label3D] = []

## Whether this player wants to see what `attacker` did.
static func wanted(attacker: int) -> bool:
	match Settings.get_value("numbers"):
		"all": return true
		"mine": return attacker == Net.my_id()
	return false

func hit(foe: Enemy, at: Vector3, amount: int, attacker: int, strong: bool, crit: bool, suits: float) -> void:
	if not wanted(attacker):
		return
	var key := [foe.id, attacker == Net.my_id()]
	var one: Dictionary = _shown.get(key, {})
	if one.is_empty():
		one = {"label": _take_label(), "sum": 0, "age": 0.0, "last": 0.0, "strong": false, "crit": false, "foe": foe, "at": at, "slip": randf_range(-0.35, 0.35)}
		_shown[key] = one
	one.sum += amount
	one.last = 0.0
	one.at = at
	one.strong = one.strong or strong
	one.crit = one.crit or crit
	var label: Label3D = one.label
	label.text = str(one.sum) + ("!" if one.crit else "")
	label.modulate = RESISTED if suits < 0.0 else HURTS if suits > 0.0 else HEAVY if one.strong else PLAIN
	# Not only a colour: what hardly hurts is written small, what hurts more is written big.
	label.font_size = 92 if one.strong else 76 if suits > 0.0 else 60
	label.outline_size = int(label.font_size * 0.32)
	one.pop = 1.0
	_place(one, key[1])

func _process(delta: float) -> void:
	for key: Array in _shown.keys():
		var one: Dictionary = _shown[key]
		one.age += delta
		one.last += delta
		if one.last > JOIN + 0.3 or one.age > LONGEST and one.last > 0.12:
			_shown.erase(key)
			_send_off(one.label)
			continue
		one.pop = move_toward(one.pop, 0.0, delta * 6.0)
		_place(one, key[1])

func _place(one: Dictionary, mine: bool) -> void:
	var label: Label3D = one.label
	var rise := 1.0 - pow(1.0 - minf(one.age / 0.4, 1.0), 3.0)
	label.scale = Vector3.ONE * (minf(one.age / 0.1, 1.0) * 0.8 + 0.2) * (1.0 + 0.3 * one.pop)
	var foe: Enemy = one.foe if is_instance_valid(one.foe) else null
	if foe:
		one.at = Net.world.bent(foe.global_position) if Net.world else foe.global_position
	var cam := get_viewport().get_camera_3d()
	var right := cam.global_basis.x if cam else Vector3.RIGHT
	if foe and foe.body_radius > BIG:
		label.global_position = one.at + right * (foe.body_radius + 1.1) * (1.0 if mine else -1.0) + Vector3.UP * (1.3 + rise * 0.7)
	else:
		label.global_position = one.at + right * (one.slip + (0.0 if mine else -0.7)) + Vector3.UP * (2.0 + rise * 0.9)

func _take_label() -> Label3D:
	if _free:
		var old: Label3D = _free.pop_back()
		old.visible = true
		return old
	var label := Label3D.new()
	label.font = UiKit.title_font()
	label.outline_modulate = Fx.INK
	label.pixel_size = 0.0085
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	label.outline_render_priority = 4
	add_child(label)
	return label

func _send_off(label: Label3D) -> void:
	var tw := label.create_tween()
	tw.tween_property(label, "scale", Vector3.ONE * 0.01, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		label.visible = false
		_free.append(label))
