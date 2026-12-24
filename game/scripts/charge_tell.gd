class_name ChargeTell
extends Node3D
## Shows how far a weapon is wound up: the toy's own key turns faster, and the weapon lights up when its
## big move is ready. You also get a dial of small dashes around your feet that light up one by one.
## On a bow's dial the golden dashes are the moment for a perfect shot.

const DASHES := 20
const DIAL := 1.12
const GOLD := Color("ffd23f")
const WAITING := Color(1, 1, 1, 0.34)

var _player: Player
var _time := 0.0
var _full := 1.0
var _color: Color
var _dial: MultiMeshInstance3D
var _lit := -1
var _ready_shown := false
var _bow := false
var _snap := false            ## right after a dodge: drawn at once, golden all around
var _golden := Vector2i(-1, -1)      ## first and last dash of the perfect moment

static var _bar: Mesh

func _init(player: Player) -> void:
	_player = player
	_bow = Charge.is_bow(player.weapon)
	_full = Charge.full(player.weapon, player.haste())
	_color = FriendMark.color(player.cls)

func _ready() -> void:
	if not _player.is_local:
		return
	if _bow:
		var from := Charge.drawn(_player.haste())
		_snap = _player.charge.snaps()
		_golden = Vector2i(0, DASHES - 1) if _snap else Vector2i(floori(from / _full * DASHES), ceili((from + GameData.combat().draw.window) / _full * DASHES) - 1)
	_dial = MultiMeshInstance3D.new()
	_dial.multimesh = MultiMesh.new()
	_dial.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_dial.multimesh.use_colors = true
	_dial.multimesh.mesh = dash()
	_dial.multimesh.instance_count = DASHES
	_dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dial.position.y = 0.09
	add_child(_dial)
	for i in DASHES:
		_paint(i, false)

## A short dash with an ink edge, lying on the floor.
static func dash() -> Mesh:
	if _bar == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for layer in [[0.125, 0.085, 0.0, Fx.INK], [0.095, 0.052, 0.012, Color.WHITE]]:
			var x: float = layer[0]
			var z: float = layer[1]
			st.set_color(layer[3])
			for corner in [Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, -z), Vector2(x, z), Vector2(-x, z)]:
				st.add_vertex(Vector3(corner.x, layer[2], corner.y))
		_bar = st.commit()
		_bar.surface_set_material(0, Toy.shared_flat(Color.WHITE))
	return _bar

func _paint(i: int, on: bool) -> void:
	# The dial starts behind the toy as the camera sees it, and runs clockwise.
	var turn := GameCamera.YAW + PI - TAU * (i + 0.5) / DASHES
	var gold := i >= _golden.x and i <= _golden.y
	var size := 1.0 if on else 0.62
	if gold:
		size = 1.35 if on else 1.05
	_dial.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), LevelPlan.toward(turn) * DIAL))
	_dial.multimesh.set_instance_color(i, GOLD if gold else _color.lightened(0.25) if on else WAITING)

func _process(delta: float) -> void:
	_time += delta
	var part := clampf(_time / _full, 0.0, 1.0)
	if _player.is_local:
		_time = maxf(_player.charge.time, 0.0)
	_player.visual.key_speed = 1.0 + 9.0 * part
	if _bow:
		_player.visual.draw_bow(1.0 if _snap else clampf(_time / Charge.drawn(_player.haste()), 0.0, 1.0))
	_player.visual.light_weapon(0.10 + 0.25 * part if part < 1.0 else 0.9 + 0.25 * sin(_time * 14.0))
	if part >= 1.0 and not _ready_shown:
		_ready_shown = true
		Fx.star(get_parent().get_parent(), _player.global_position + Vector3.UP * 2.2, 1.3, _color.lightened(0.4))
	if _dial:
		var lit := floori(part * DASHES)
		for i in range(maxi(_lit, 0), lit):
			_paint(i, true)
		_lit = lit

func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.visual.key_speed = 1.0
		_player.visual.light_weapon(0.10)
