class_name MapStop
extends Node3D
## A snow globe on the map, behind the mat where the party stands. A locked one waits under a cloth.

const SIZE := 0.62             ## of the globe on the workbench
const BACK := 2.15             ## metres behind the mat
const HIGH := 2.0              ## the middle of the glass
const SEEN := 15.0             ## further from the middle of the picture the little world is left out
const COVER := Color("8a5f9e")

static var _glass: SphereMesh

var world_id := ""
var globe := WorldGlobe.new(0.115 * SIZE)
var _base: MeshInstance3D
var _bases := {}
var _cloth: MeshInstance3D
var _ball := Node3D.new()
var _covered := true

func _init(id: String, at: Vector3) -> void:
	world_id = id
	position = at
	var spot := Vector3(0, 0, -BACK)
	for gold in [false, true]:
		_bases[gold] = _foot(gold).node(self, spot)
	_ball.position = spot + Vector3.UP * HIGH
	add_child(_ball)
	_ball.add_child(globe)
	globe.set_process(false)
	var pane := MeshInstance3D.new()
	if _glass == null:
		_glass = SphereMesh.new()
		_glass.radius = 2.0 * SIZE
		_glass.height = 4.0 * SIZE
	pane.mesh = _glass
	pane.material_override = ShaderMaterial.new()
	pane.material_override.shader = preload("res://shaders/glass.gdshader")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(pane)
	_cloth = _drape().node(self, spot)
	show_state(true, false)

func _ready() -> void: globe.set_process(false)      # keep() decides

static func _foot(gold: bool) -> LevelKit:
	var main := Color("ffc53d") if gold else Color("e2574c")
	var trim := Color("fff0b8") if gold else Color("ffc53d")
	return LevelKit.new().lathe([[0.0, 0.0, trim], [1.18, 0.0, trim], [1.2, 0.16, trim.lightened(0.1)], [1.04, 0.2, main.darkened(0.08)], [0.86, 0.72, main], [0.92, 0.76, trim], [0.92, 0.9, trim], [0.6, 0.92, main.darkened(0.2)], [0.0, 0.92, main.darkened(0.2)]], 28)

## A patched cloth over the glass, falling in folds.
static func _drape() -> LevelKit:
	var kit := LevelKit.new()
	var rows := [[0.0, 3.36], [0.62, 3.2], [1.1, 2.76], [1.34, 2.05], [1.4, 1.35], [1.5, 0.75], [1.72, 0.22]]
	var sides := 36
	var spot := func(row: int, side: int) -> Vector3:
		var a := TAU * side / sides
		var fold := 0.14 * sin(a * 9.0) * smoothstep(1.0, 6.0, float(row))
		var r: float = rows[row][0] + fold
		return Vector3(sin(a) * r, rows[row][1] - 0.1 * fold, cos(a) * r)
	for row in rows.size() - 1:
		for side in sides:
			var tint := COVER.lightened(0.16) if (row / 2 + side / 4) % 2 else COVER
			if row == rows.size() - 2:
				tint = Color("ffc53d")
			kit.quad(spot.call(row, side), spot.call(row, side + 1), spot.call(row + 1, side + 1), spot.call(row + 1, side), tint, spot.call(row, side) * Vector3(1, 0, 1) + Vector3.UP * 0.6)
	return kit.ball(0.17, Vector3(0, 3.42, 0), Color("ffc53d"), 9)

## The middle of the glass, and how big it is around that.
func middle() -> Vector3: return _ball.global_position

static func radius() -> float: return 2.0 * SIZE

func show_state(covered: bool, done: bool) -> void:
	_covered = covered
	_cloth.visible = covered
	_cloth.scale = Vector3.ONE
	_cloth.position = Vector3(0, 0, -BACK)
	_cloth.rotation = Vector3.ZERO
	_ball.visible = not covered
	_bases[true].visible = done
	_bases[false].visible = not done

func is_covered() -> bool: return _covered

## The little world is only there while somebody can see it.
func keep(near: float, delta: float) -> void:
	var on := not _covered and DisplayServer.get_name() != "headless" and absf(global_position.x - near) < SEEN
	if on:
		globe.rotation.y += delta * 0.1
		if globe.world_id != world_id:
			globe.show_now(world_id)
		globe._process(delta)
	elif globe.world_id != "":
		let_go()

func let_go() -> void:
	Globes.put_away(globe.world_id)
	globe.world_id = ""

## The cloth is pulled away. Ends in show_state(false, ...).
func uncover(done: bool) -> Tween:
	_ball.visible = true
	_covered = false
	var tw := create_tween()
	tw.tween_property(_cloth, "scale", Vector3(1.08, 0.9, 1.08), 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cloth, "position", Vector3(1.4, 4.6, -BACK - 1.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cloth, "rotation", Vector3(0.5, 1.4, -0.9), 0.5)
	tw.parallel().tween_property(_cloth, "scale", Vector3.ONE * 0.05, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(show_state.bind(false, done))
	return tw

## A little nod: this one can't be visited yet.
func shrug() -> void:
	var tw := create_tween()
	for by: float in [0.07, -0.06, 0.035, 0.0]:
		tw.tween_property(_cloth, "rotation:z", by, 0.08).set_trans(Tween.TRANS_SINE)
