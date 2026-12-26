class_name MapStop
extends Node3D
## A snow globe in the middle of its country on the map. A locked one waits under a dusty cloth in its own colours.

const SIZE := 0.74             ## of the globe on the workbench
const FOOT := 0.34             ## height of the cushion it stands on
const HIGH := FOOT + 2.36      ## the middle of the glass
const DUST := Color("a59a97")

static var _glass: SphereMesh

var world_id := ""
var globe := WorldGlobe.new(0.134 * SIZE)
var tint: Color
var _bases := {}
var _cloth: MeshInstance3D
var _ball := Node3D.new()
var _covered := true
var _nod: Tween

func _init(id: String, at: Vector3, felt := Color("8a5f9e")) -> void:
	world_id = id
	position = at
	tint = felt
	var k := Vector3.ONE * SIZE / 0.62
	for gold in [false, true]:
		_bases[gold] = _foot(gold, felt).node(self, Vector3.UP * FOOT)
		_bases[gold].scale = k
	_ball.position = Vector3.UP * HIGH
	add_child(_ball)
	_ball.add_child(globe)
	globe.set_process(false)
	var pane := MeshInstance3D.new()
	if _glass == null:
		_glass = SphereMesh.new()
		_glass.radius = radius()
		_glass.height = 2.0 * radius()
	pane.mesh = _glass
	pane.material_override = _pane()
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(pane)
	_cloth = _drape(felt).node(self, Vector3.UP * FOOT)
	show_state(true, false)

func _ready() -> void: globe.set_process(false)      # keep() decides

static var _pane_paint: ShaderMaterial
static func _pane() -> ShaderMaterial:
	if _pane_paint == null:
		_pane_paint = ShaderMaterial.new()
		_pane_paint.shader = preload("res://shaders/glass.gdshader")
	return _pane_paint

static func _foot(gold: bool, felt: Color) -> LevelKit:
	var main := Color("ffc53d") if gold else felt.lerp(Color("5a3140"), 0.42)
	var trim := Color("fff0b8") if gold else Color("e8a93a")
	return LevelKit.new().lathe([[0.0, 0.0, trim], [1.18, 0.0, trim], [1.2, 0.16, trim.lightened(0.1)], [1.04, 0.2, main.darkened(0.08)], [0.86, 0.72, main], [0.92, 0.76, trim], [0.92, 0.9, trim], [0.6, 0.92, main.darkened(0.2)], [0.0, 0.92, main.darkened(0.2)]], 28)

## A patched cloth over the glass, falling in folds, pale with dust on top, with a cord round its waist and a paper tag.
static func _drape(felt: Color) -> LevelKit:
	var kit := LevelKit.new()
	var rows := [[0.0, 4.0], [0.72, 3.84], [1.3, 3.34], [1.6, 2.5], [1.5, 1.6], [1.12, 1.0], [1.3, 0.62], [1.72, 0.05]]
	var sides := 44
	var spot := func(row: int, side: int) -> Vector3:
		var a := TAU * side / sides
		var fold := 0.12 * sin(a * 11.0) * smoothstep(2.0, 7.0, float(row))
		return Vector3(sin(a) * (rows[row][0] + fold), rows[row][1] - 0.2 * fold, cos(a) * (rows[row][0] + fold))
	for row in rows.size() - 1:
		for side in sides:
			var patch := (row / 2 + side / 11) % 2 == 1
			var shade := felt.lightened(0.14) if patch else felt.darkened(0.06)
			shade = shade.lerp(DUST, [0.62, 0.5, 0.32, 0.16, 0.06, 0.0, 0.0][row])
			if row == rows.size() - 2 and side % 2 == 0:
				shade = Color("ffd97a")
			kit.quad(spot.call(row, side), spot.call(row, side + 1), spot.call(row + 1, side + 1), spot.call(row + 1, side), shade, spot.call(row, side) * Vector3(1, 0, 1) + Vector3.UP * (0.8 if row < 3 else 0.2))
	kit.lathe([[1.1, 0.9, Color("ffc53d")], [1.24, 0.99, Color("ffd97a")], [1.1, 1.08, Color("ffc53d")]], 30)
	kit.ball(0.17, Vector3(0.1, 1.0, 1.24), Color("ffc53d"), 8)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.2, Vector3(0.1 + side * 0.28, 1.06, 1.22), Color("ffd97a"), 8, Vector3(1.4, 0.8, 0.5))
	kit.at(Vector3(0.12, 0.62, 1.44), Basis(Vector3.RIGHT, -0.3).rotated(Vector3.BACK, 0.14))
	kit.box(Vector3(0.5, 0.62, 0.04), Vector3.ZERO, Color("fff2d8"), 0.02)
	kit.ball(0.07, Vector3(0, 0.12, 0.03), felt.darkened(0.45), 7, Vector3(1, 1, 0.4))      # a keyhole
	kit.box(Vector3(0.07, 0.22, 0.02), Vector3(0, -0.03, 0.03), felt.darkened(0.45), 0.0)
	return kit.at(Vector3.ZERO)

## The middle of the glass, and how big it is around that.
func middle() -> Vector3: return _ball.global_position

static func radius() -> float: return 2.0 * SIZE

func show_state(covered: bool, done: bool) -> void:
	_covered = covered
	_cloth.visible = covered
	_cloth.scale = Vector3.ONE
	_cloth.position = Vector3.UP * FOOT
	_cloth.rotation = Vector3.ZERO
	_ball.visible = not covered
	_bases[true].visible = done
	_bases[false].visible = not done

func is_covered() -> bool: return _covered

## The little world is only there while somebody can see it.
func keep(on: bool, close: bool, delta: float, far := false) -> void:
	if on and not _covered and DisplayServer.get_name() != "headless":
		globe.rotation.y += delta * 0.1
		if globe.world_id != world_id:
			globe.show_now(world_id)
		globe._process(delta)
		Globes.shade(world_id, close)
		Globes.fine(world_id, not far)
	elif globe.world_id != "":
		let_go()

func let_go() -> void:
	Globes.shade(globe.world_id, true)
	Globes.fine(globe.world_id, true)
	Globes.put_away(globe.world_id)
	globe.world_id = ""

## The cloth is pulled away. Ends in show_state(false, ...).
func uncover(done: bool) -> Tween:
	_ball.visible = true
	_covered = false
	var tw := create_tween()
	tw.tween_property(_cloth, "scale", Vector3(1.08, 0.9, 1.08), 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cloth, "position", Vector3(1.4, 5.4, -1.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cloth, "rotation", Vector3(0.5, 1.4, -0.9), 0.5)
	tw.parallel().tween_property(_cloth, "scale", Vector3.ONE * 0.05, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(show_state.bind(false, done))
	return tw

## A little nod: this one can't be visited yet, or it was pressed for fun.
func shrug() -> void:
	if _nod and _nod.is_running():
		return
	var what: Node3D = _cloth if _covered else _ball
	_nod = create_tween()
	for by: float in [0.07, -0.06, 0.035, 0.0]:
		_nod.tween_property(what, "rotation:z", by, 0.08).set_trans(Tween.TRANS_SINE)
