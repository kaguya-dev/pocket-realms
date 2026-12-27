class_name FriendMark
extends Node3D
## Marks on the ground that belong to friends: a thin seam of stitches in the colour of the class, sewn in
## one stitch after the other and pulled out again. FoeMark is the opposite on purpose: fat, red and filled.
## So: never fill one, never add arrows, and take the colour from color(), which knows no red, orange or pink.
##   FriendMark.ring(world, pos, radius, "guard", seconds)                 how far something reaches
##   FriendMark.line(world, from, to, "tinker", seconds)                   where something goes
##   FriendMark.lane(world, from, to, width, "guard", seconds)             the same with a width: two thin seams
## They return the mark: .follow(node) moves it along, .finish() ends it early. For a friend's move
## pass strength FriendMark.FRIEND, so your own stay clearer than theirs.

const FRIEND := 0.5
const STITCH := 0.5          ## metres
const GAP := 0.42
const WIDE := 0.12           ## half of it on each side
const EDGE := 0.075         ## dark, so pale thread reads on sand and autumn leaves too
const LIFT := 0.09
## Classes whose own colour would look like a warning on the ground.
const SAFE := {"brawler": Color("fff4dc"), "tinker": Color("fff27a"), "maker": Color("7ff0cf")}

static var _made := {}       ## [shape, sizes] -> mesh

var seconds := 1.0
var _mat := ShaderMaterial.new()
var _target: Node3D
var _age := 0.0
var _ending := false

static func ring(world: Node, pos: Vector3, radius: float, cls: String, time: float, strength := 1.0) -> FriendMark:
	radius = snappedf(radius, 0.25)
	var many := maxi(roundi(TAU * radius / (STITCH + GAP)), 6)
	var key := ["ring", radius]
	if not _made.has(key):
		_made[key] = _sew([range(many * 8 + 1).map(func(i): return LevelPlan.toward(TAU * i / (many * 8)) * radius)], many)
	return _put(world, _made[key], pos, 0.0, cls, time, strength)

static func line(world: Node, from: Vector3, to: Vector3, cls: String, time: float, strength := 1.0) -> FriendMark:
	return _straight(world, from, to, [0.0], cls, time, strength)

static func lane(world: Node, from: Vector3, to: Vector3, width: float, cls: String, time: float, strength := 1.0) -> FriendMark:
	return _straight(world, from, to, [-width / 2.0, width / 2.0], cls, time, strength)

static func _straight(world: Node, from: Vector3, to: Vector3, sides: Array, cls: String, time: float, strength: float) -> FriendMark:
	var way := (to - from) * Vector3(1, 0, 1)
	var long := maxf(snappedf(way.length(), 0.5), 0.5)
	var many := maxi(roundi(long / (STITCH + GAP)), 1)
	var key := ["line", long, sides]
	if not _made.has(key):
		_made[key] = _sew(sides.map(func(x): return range(many * 4 + 1).map(func(i): return Vector3(x, 0, long * i / (many * 4)))), many)
	return _put(world, _made[key], from, atan2(way.x, way.z), cls, time, strength)

## The colour of a class as it may appear on the ground.
static func color(cls: String) -> Color:
	if SAFE.has(cls):
		return SAFE[cls]
	var own := Color(GameData.classes()[cls].color) if GameData.classes().has(cls) else Color("9fe8e0")
	return Color("fff4dc") if is_warning(own) else own

## Would this be taken for a warning? Red, orange and pink are the enemies' colours.
static func is_warning(c: Color) -> bool:
	return c.s > 0.3 and (c.h < 0.14 or c.h > 0.86)

static func _put(world: Node, mesh: Mesh, pos: Vector3, yaw: float, cls: String, time: float, strength: float) -> FriendMark:
	var mark := FriendMark.new()
	mark.seconds = maxf(time, 0.5)
	mark._mat.shader = preload("res://shaders/friend_mark.gdshader")
	mark._mat.set_shader_parameter("thread", color(cls))
	mark._mat.set_shader_parameter("strength", strength)
	mark._mat.set_shader_parameter("sewn", 0.0)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mark._mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0
	mark.add_child(node)
	mark.position = pos + Vector3.UP * LIFT
	mark.rotation.y = yaw
	world.add_child(mark)
	return mark

func _ready() -> void:
	_sew_to("sewn", 0.35)

func _sew_to(what: String, time: float) -> void:
	create_tween().tween_method(func(part: float): _mat.set_shader_parameter(what, part), 0.0, 1.001, time).set_trans(Tween.TRANS_SINE)

func follow(node: Node3D) -> FriendMark:
	_target = node
	return self

## Pulls the thread out again.
## The same by its number: whoever calls this later may find it gone already.
static func finish_it(number: int) -> void:
	var mark := instance_from_id(number) as FriendMark
	if mark and mark.is_inside_tree():
		mark.finish()

func finish() -> void:
	if _ending:
		return
	_ending = true
	_sew_to("cut", 0.3)
	get_tree().create_timer(0.32).timeout.connect(queue_free)

func _process(delta: float) -> void:
	_age += delta
	if is_instance_valid(_target):
		position = _target.global_position + Vector3.UP * LIFT
	if _age > seconds - 0.3:
		finish()

## Turns curves into stitches: first all dark edges, then the threads over them. Each curve has
## `many` stitches, and `many` * (some number) + 1 points.
static func _sew(curves: Array, many: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		for curve: Array in curves:
			var each := (curve.size() - 1) / many
			for i in many:
				var a: Vector3 = curve[i * each]
				var b: Vector3 = curve[i * each + each]
				var mid: Vector3 = curve[i * each + each / 2]
				# Every other stitch leans a little, as if sewn by hand.
				var along := (b - a).normalized().rotated(Vector3.UP, 0.11 if i % 2 else -0.11)
				_stitch(st, mid, along, (i + 0.5) / many, layer == 1)
	return st.commit()

static func _stitch(st: SurfaceTool, mid: Vector3, along: Vector3, part: float, thread: bool) -> void:
	var grow := 0.0 if thread else EDGE
	var side := along.cross(Vector3.UP) * (WIDE * 0.5 + grow)
	var half := along * (STITCH * 0.5 - WIDE * 0.4)
	var tip := along * (STITCH * 0.5 + grow)
	var up := Vector3.UP * (0.012 if thread else 0.0)
	st.set_uv(Vector2(part, 1.0 if thread else 0.0))
	var hull := [mid - tip, mid - half - side, mid + half - side, mid + tip, mid + half + side, mid - half + side]
	for k in range(1, 5):
		for corner: Vector3 in [hull[0], hull[k], hull[k + 1]]:
			st.add_vertex(corner + up)

## The turn that moves a ring on by exactly one stitch.
static func step(radius: float) -> float: return TAU / maxi(roundi(TAU * radius / (STITCH + GAP)), 6)
