class_name UltProp
extends Node3D
## Something an ultimate puts on the stage: it builds itself, plays through its own clock and goes away.
## Only for the eye; the host's rules are in Ultimates. A friend's is quieter: smaller where size says
## nothing, less dust, a fainter seam on the ground, and it hardly moves your camera.

const AWAY := Vector3(-0.7071, 0, -0.7071)      ## away from the camera; big things stand there, behind the toy
const RIGHT := Vector3(0.7071, 0, -0.7071)      ## right on the screen
const CREAM := Color("fff4dc")
const WOOD := Color("b57f4a")
const TIN := Color("c3d3e2")
const NAVY := Color("3b3f6b")
const GOLD := Color("ffc53d")

var world: Node
var player: Player
var cls := ""
var tone := Color.WHITE      ## the colour of the class
var yours := true
var time := 0.0
var long := 3.0

static func put(prop: UltProp, the_world: Node, who: Player, the_class: String, pos: Vector3, seconds: float, yaw := 0.0) -> UltProp:
	prop.world = the_world
	prop.player = who
	prop.cls = the_class
	prop.tone = Color(GameData.classes()[the_class].color) if GameData.classes().has(the_class) else CREAM
	prop.yours = who.is_local
	prop.long = seconds
	prop.position = pos
	prop.rotation.y = yaw
	the_world.add_child(prop)
	return prop

func _ready() -> void:
	add_to_group("ult_props")      # see HiddenLine
	build()
	act(0.0)

func _process(delta: float) -> void:
	time += delta
	if time >= long or not is_instance_valid(player):
		queue_free()
	else:
		act(delta)

func build() -> void: pass
func act(_delta: float) -> void: pass

# --- Time --------------------------------------------------------------------------------

## True once, in the frame this moment goes by.
func past(moment: float, delta: float) -> bool: return time >= moment and time - delta < moment

## 0 to 1 between two moments.
func part(from: float, to: float) -> float: return clampf((time - from) / (to - from), 0.0, 1.0)

## The same with a small jump past the end, like something snapping into place.
func snap(from: float, to: float) -> float:
	var x := part(from, to) - 1.0
	return 1.0 + 2.7 * x * x * x + 1.7 * x * x

## Never quite zero, so a scale stays usable.
static func size_of(x: float) -> Vector3: return Vector3.ONE * maxf(x, 0.001)

# --- Loudness ----------------------------------------------------------------------------

func strength() -> float: return 1.0 if yours else FriendMark.FRIEND
## For things whose size tells nothing about where they work.
func big() -> float: return 1.0 if yours else 0.75
func shake(amount: float) -> void: world.camera.shake(amount if yours else amount * 0.3)
func kick(amount: float) -> void: if yours: world.camera.punch(amount)
func dust(pos: Vector3, color := CREAM, amount := 10, size := 0.34) -> void: Fx.dust(world, pos, color, ceili(amount * strength()), size)

# --- Building ----------------------------------------------------------------------------

## The sculpted piece `toy_ult_KEY`, or else a shape made with LevelKit. Built once and kept.
static func shape(key: Variant, sculpt: Callable) -> Mesh:
	return Fx._once(["ult", key], func():
		var made := CraftThings.toy("ult_" + "_".join((key if key is Array else [key]).map(str)).replace(" ", "_"))
		if made:
			made.surface_set_material(0, Toy.craft_inked())
			return made
		var kit := LevelKit.new()
		sculpt.call(kit)
		return CraftThings.dressed(kit.mesh()))

func add(key: Variant, sculpt: Callable, pos := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	return LevelKit.place(parent, shape(key, sculpt), pos)

func joint(pos := Vector3.ZERO, parent: Node3D = self) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node

## Many of the same thing for the price of one. Place them with set_instance_transform; `loose` = in the
## world instead of on this prop.
func crowd(mesh: Mesh, many: int, colors: Array = [], loose := false) -> MultiMesh:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = not colors.is_empty()
	all.mesh = mesh
	all.instance_count = many
	for i in many:
		all.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		if all.use_colors:
			all.set_instance_color(i, colors[i % colors.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = all
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0) if loose else AABB(Vector3.ONE * -16.0, Vector3.ONE * 32.0)
	node.top_level = loose
	add_child(node)
	return all

## A white toy shape that takes its colour from its instance in a crowd.
static func white(key: String, build_mesh: Callable) -> Mesh:
	return Fx._once(["ult white", key], func():
		var made: PrimitiveMesh = build_mesh.call()
		made.material = LevelKit.tinted()
		return made)
