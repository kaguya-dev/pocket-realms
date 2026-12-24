class_name LibraryPopup
extends Node3D
## The giant pop-up book: falls shut onto its mark. Bumped, it slams open away from whoever did it, and a
## paper castle stands up along its fold. Bumped again at its ribbon, it slams shut. Only a picture with a
## wall in it; the twist decides who gets caught. Here is the middle of the closed book; its fold lies at
## -DEEP / 2, and it opens toward -Z.

const WIDE := 3.7                ## along the fold
const DEEP := 2.9                ## one page
const THICK := 0.3
const TAB := DEEP * 0.5 + 0.75   ## how far the ribbon sticks out toward +Z
const RING := 2.5
const WALL := Vector3(3.5, 2.4, 0.6)

var _fall := 1.3
var _age := 0.0
var _landed := false
var _body := Node3D.new()        ## everything that lies there
var _lid := Node3D.new()         ## the half that turns around the fold
var _castle := Node3D.new()
var _ring: MeshInstance3D
var _star: MeshInstance3D
var _wall: StaticBody3D
var _turn: Tween

func _init(fall: float) -> void: _fall = fall

func _ready() -> void:
	var mat := DesertKit.clay(0.05)
	add_child(_body)
	_body.position.y = 24.0
	HauntedKit.put(_body, HauntedKit.once("l_pop_base", _half.bind(true)), mat)
	_lid.position = Vector3(0, THICK * 0.5, -DEEP * 0.5)
	_body.add_child(_lid)
	HauntedKit.put(_lid, HauntedKit.once("l_pop_lid", _half.bind(false)), mat, Vector3(0, -THICK * 0.5, DEEP * 0.5))
	_castle.position = Vector3(0, THICK * 0.5, -DEEP * 0.5)
	_castle.visible = false
	_body.add_child(_castle)
	HauntedKit.put(_castle, HauntedKit.once("l_pop_castle", _paper_castle), mat)
	_ring = HauntedKit.put(self, Fx._once(["t_ring"], TableDie._build_ring), Toy.shared_flat(Color("c8f4ff", 0.9)), Vector3.UP * 0.1, false)
	_ring.scale = Vector3.ONE * RING
	_star = HauntedKit.put(self, HauntedKit.once("l_pop_star", func(): return LibraryKit.pour(func(kit): LibraryKit.star(kit, 0.42, Vector3.ZERO, Basis.IDENTITY, LibraryKit.GLOW), HauntedKit.new()).mesh()), mat, Vector3.UP * 1.5, false)
	_ring.visible = false
	_star.visible = false

func _process(delta: float) -> void:
	_age += delta
	if not _landed:
		_body.position.y = maxf(_fall - _age, 0.0) * 22.0
		if _age >= _fall:
			_land()
	if _star.visible:
		_star.position.y = 1.45 + sin(_age * 4.0) * 0.16
		_star.rotation.y = _age * 2.2

func _land() -> void:
	_landed = true
	if Net.world:
		Fx.dust(Net.world, global_position, LibraryKit.PAPER, 16, 0.6)
	var tw := _new_turn()
	tw.tween_property(_body, "scale", Vector3(1.08, 0.7, 1.08), 0.07)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_invite(0.0, RING)

## The pale dashed ring and the star say: bump me here.
func _invite(z: float, size: float) -> void:
	_ring.position.z = z
	_star.position.z = z
	_ring.visible = true
	_star.visible = true
	_ring.scale = Vector3.ONE * 0.1
	_ring.create_tween().tween_property(_ring, "scale", Vector3.ONE * size, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _hide_ring() -> void:
	_ring.visible = false
	_star.visible = false

func _new_turn() -> Tween:
	if _turn:
		_turn.kill()
	_turn = create_tween()
	return _turn

## Turns its fold away from the one who bumped it, rattles, and slams open when the time is up.
func open(yaw: float, seconds: float) -> void:
	_landed = true
	_body.position.y = 0.0
	_body.scale = Vector3.ONE
	_hide_ring()
	var tw := _new_turn()
	tw.tween_property(self, "rotation:y", rotation.y + wrapf(yaw - rotation.y, -PI, PI), minf(seconds * 0.4, 0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_lid, "rotation:x", 1.35, maxf(seconds * 0.6 - 0.1, 0.02)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_lid, "rotation:x", PI, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_stand_up)

func _stand_up() -> void:
	_castle.visible = true
	_castle.scale = Vector3(1, 0.05, 1)
	_castle.create_tween().tween_property(_castle, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_wall = StaticBody3D.new()
	LevelDressing._block(_wall, WALL, Vector3(0, WALL.y * 0.5, -DEEP * 0.5))
	add_child(_wall)
	_invite(TAB, 1.15)
	if Net.world:
		Fx.dust(Net.world, to_global(Vector3(0, 0, -DEEP)), LibraryKit.PAPER, 14, 0.6)

## The castle folds down and the page comes back over it.
func shut(seconds: float) -> void:
	_hide_ring()
	if _wall:
		_wall.queue_free()
		_wall = null
	_castle.create_tween().tween_property(_castle, "scale", Vector3(1, 0.05, 1), seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_castle.visible = true
	var tw := _new_turn()
	tw.tween_property(_lid, "rotation:x", 1.75, maxf(seconds - 0.1, 0.02)).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_castle.hide)
	tw.tween_property(_lid, "rotation:x", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_body, "scale", Vector3(1.1, 0.6, 1.1), 0.05)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## The end of the story.
func finish() -> void:
	set_process(false)
	_hide_ring()
	if _wall:
		_wall.queue_free()
		_wall = null
	var tw := _new_turn()
	tw.tween_property(_body, "scale", Vector3.ONE * 1.1, 0.1)
	tw.tween_property(_body, "scale", Vector3.ONE * 0.03, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

## Half of the book as it lies shut: the lower one with the ribbon, or the upper one with its title. The
## inner sides are the two halves of one picture.
static func _half(lower: bool) -> Mesh:
	var up := -1.0 if lower else 1.0
	var kit := LevelKit.new()
	var board := 0.08
	var middle := THICK * 0.5 + up * THICK * 0.25
	kit.box(Vector3(WIDE, board, DEEP), Vector3(0, THICK * 0.5 + up * (THICK * 0.5 - board * 0.5), 0), LibraryKit.TEAL, 0.03)
	kit.box(Vector3(WIDE - 0.24, THICK * 0.5 - board, DEEP - 0.14), Vector3(0, middle - up * board * 0.5, -0.05), LibraryKit.PAPER, 0.01)
	# The picture: a meadow, a path and a night sky, only seen while it is open.
	var inner := THICK * 0.5 - up * 0.004
	kit.box(Vector3(WIDE - 0.5, 0.012, DEEP - 0.42), Vector3(0, inner + up * 0.004, -0.05), Color("8fc49a") if lower else Color("4a6cae"), 0.002)
	if lower:
		for i in 4:
			kit.box(Vector3(0.5, 0.014, 0.42), Vector3(sin(i * 1.4) * 0.35, inner + up * 0.002, -1.0 + i * 0.62), LibraryKit.PAPER, 0.002)
		LibraryKit.ribbon(kit, [Vector3(0, 0.07, 0.9), Vector3(0, 0.07, DEEP * 0.5 + 0.2), Vector3(0, 0.05, TAB - 0.2), Vector3(0, 0.05, TAB + 0.55)], 0.7, LibraryKit.BRASS)
	else:
		for i in 7:
			LibraryKit.star(kit, 0.13 + 0.05 * (i % 3), Vector3(sin(i * 2.4) * 1.3, inner - 0.02, cos(i * 2.4 + 0.5) * 0.95), Basis(Vector3.RIGHT, PI / 2.0), LibraryKit.GLOW)
		LibraryKit.star(kit, 0.78, Vector3(0, THICK, 0), LibraryDressing.FLAT, LibraryKit.BRASS)
		kit.box(Vector3(WIDE * 0.84, 0.02, 0.07), Vector3(0, THICK + 0.005, -DEEP * 0.4), LibraryKit.BRASS, 0.004).box(Vector3(WIDE * 0.84, 0.02, 0.07), Vector3(0, THICK + 0.005, DEEP * 0.4), LibraryKit.BRASS, 0.004)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				kit.box(Vector3(0.44, 0.1, 0.44), Vector3(x * (WIDE * 0.5 - 0.2), THICK - 0.03, z * (DEEP * 0.5 - 0.2)), LibraryKit.BRASS, 0.02)
	return TableKit.pour(kit, HauntedKit.new()).mesh()

## A wall of card with two towers, good to hide behind.
static func _paper_castle() -> Mesh:
	var kit := LevelKit.new()
	var brick := LibraryKit.PAPER.lightened(0.2)
	kit.box(Vector3(2.9, 1.6, 0.14), Vector3(0, 0.8, 0), brick, 0.02)
	for i in 6:
		kit.box(Vector3(0.3, 0.3, 0.14), Vector3((i - 2.5) * 0.48, 1.72, 0), brick, 0.02)
	for i in 9:
		kit.box(Vector3(0.36, 0.1, 0.16), Vector3([-0.95, 0.2, 1.0, -0.5, 0.85, -1.05, 0.1, 0.95, -0.4][i], 0.3 + (i / 3) * 0.42, 0), LibraryKit.EDGE, 0.01)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.62, 2.1, 0.5), Vector3(side * 1.45, 1.05, 0), brick.darkened(0.04), 0.03).box(Vector3(0.74, 0.18, 0.62), Vector3(side * 1.45, 2.12, 0), LibraryKit.EDGE, 0.03)
		kit.box(Vector3(0.18, 0.44, 0.52), Vector3(side * 1.45, 1.4, 0), LibraryKit.NAVY, 0.02)
		kit.lathe([[0.45, 2.2, LibraryKit.TEAL], [0.0, 2.95, LibraryKit.TEAL.lightened(0.2)]], 4, Vector3(side * 1.45, 0, 0))
	kit.box(Vector3(0.6, 0.85, 0.17), Vector3(0, 0.42, 0), LibraryKit.OAK, 0.02)
	return TableKit.pour(kit, HauntedKit.new()).mesh()
