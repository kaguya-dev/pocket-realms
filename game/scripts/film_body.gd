class_name FilmBody
extends RefCounted
## How big something really is while it moves: hat, weapon, wings, strings and the drum it stands on.
## Nothing is written down anywhere, so a new model needs no new numbers.
##   var body := FilmBody.new([boss])            everything that can be seen under these nodes
##   body.now()                                  its parts and where they are, for FilmFrame
## A node with the meta "no_film" doesn't count, nor do see-through bubbles and what is under the floor.

const AGAIN := 20             ## frames until it looks for new parts
const ENDLESS := 9.0          ## cords longer than this go up into the sky; nobody expects to see their end
const FLUNG := 0.9            ## of its height, as far as a part's middle may be from where it stands
const HIGHEST := 7.5          ## nobody stands taller; what looks so in the sky is strings
const SETTLES := 4.0          ## metres a second, see _settle()
const HEAD_SHARE := 0.4       ## of a thing without a head: this much from the top

static var _boxes := {}       ## id of a skinned mesh -> [[bone of the skin, box]]
static var _heights := {}     ## kind of enemy -> how tall it stands, so a new shot knows it from its first frame

var of: Variant               ## the nodes, or a function that names them when they are there
var head_only := false        ## a close-up: only the face and what sits on it
var arrives := false          ## it falls from the sky or comes out of the ground: measured where it will stand
var lid := INF                ## what flies higher is followed only this far up
var spread := 0.0             ## room for arms that go up and for falling over, as a share of its height: around it
var stretch := 0.0            ## and up to here
var shift := Callable()       ## from where it is to where it will be, if somebody knows
var _parts: Array = []        ## [node, box, on the head, skeleton or null, bone, bind, arrives with it, what grows]
var _looked := -AGAIN
var _nodes := []
var _has_head := false
var _tall := 0.0              ## as it was in the first moments
var _age := 0
var _stood := 0
var _low := 0.0
var _low_at := -9
var _stands := 0.0            ## where its lowest part seems to be
var _coming := false

func _init(who: Variant, only_the_head := false) -> void:
	of = who
	head_only = only_the_head

func nodes() -> Array: return of.call() if of is Callable else of

func is_there() -> bool: return nodes().any(func(node): return is_instance_valid(node) and node.is_visible_in_tree())

func _look() -> void:
	var frame := Engine.get_process_frames()
	var who := nodes()
	if _parts and who == _nodes and frame - _looked < AGAIN and _parts.all(func(part): return is_instance_valid(part[0])):
		return
	_looked = frame
	_nodes = who.duplicate()
	_parts.clear()
	_has_head = false
	for node: Variant in who:
		if is_instance_valid(node):
			for mesh: Node in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
				_add(mesh, node)

func _add(mesh: MeshInstance3D, root: Node) -> void:
	if mesh.mesh == null or _is_air(mesh):
		return
	var on_head := false
	var grows: Node3D = null
	var up: Node = mesh
	while up != root and up:
		if up.has_meta("no_film"):
			return
		on_head = on_head or up is BoneAttachment3D and up.bone_name == "head" or up.name == &"Head"
		if up.has_meta("film_size"): grows = up
		up = up.get_parent()
	var moves: bool = not root.get("visual") is Node3D or root.visual.is_ancestor_of(mesh)      # not what waits on the spot, like a heap of sand
	var bones: Skeleton3D = mesh.get_node_or_null(mesh.skeleton) as Skeleton3D if mesh.skin else null
	if bones == null:
		_parts.append([mesh, mesh.mesh.get_aabb(), on_head, null, -1, Transform3D(), moves, grows])
		_has_head = _has_head or on_head
		return
	for one: Array in _by_bone(mesh.mesh):
		if one[0] >= mesh.skin.get_bind_count():
			continue
		var called := mesh.skin.get_bind_name(one[0])
		var bone := bones.find_bone(called) if called != &"" else mesh.skin.get_bind_bone(one[0])
		if bone < 0:
			continue
		var is_head := bones.get_bone_name(bone) == "head"
		_parts.append([mesh, one[1], is_head, bones, bone, mesh.skin.get_bind_pose(one[0]), moves, grows])
		_has_head = _has_head or is_head

## Glass bubbles and glows are bigger than who is inside.
static func _is_air(mesh: MeshInstance3D) -> bool:
	var paint := mesh.material_override if mesh.material_override else mesh.get_active_material(0) if mesh.mesh.get_surface_count() else null
	if paint is ShaderMaterial and paint.shader == Toy.FLAT:
		var color: Variant = paint.get_shader_parameter("tint")
		return color is Color and color.a < 0.9
	return paint is BaseMaterial3D and paint.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and paint.albedo_color.a < 0.9

## A skinned mesh knows the box around what each bone carries.
static func _by_bone(mesh: Mesh) -> Array:
	if _boxes.has(mesh.get_instance_id()):
		return _boxes[mesh.get_instance_id()]
	var out := []
	for i in mesh.get_surface_count():
		var boxes: Array = RenderingServer.mesh_get_surface(mesh.get_rid(), i).get("bone_aabbs", [])
		for j in boxes.size():
			if boxes[j].size.x >= 0.0 and boxes[j].size.length() > 0.001:
				out.append([j, boxes[j]])
	_boxes[mesh.get_instance_id()] = out
	return out

## Every visible part right now: [where it is, its box, on the head, the box in the world].
func now() -> Array:
	_look()
	var out := []
	var low := INF
	for part in _parts:
		if not is_instance_valid(part[0]) or not part[0].is_visible_in_tree() and not (arrives and _is_folded(part[0], part[7])):
			continue
		var at: Transform3D = part[0].global_transform if part[3] == null else part[3].global_transform * part[3].get_bone_global_pose(part[4]) * part[5]
		if arrives and part[7]: at = _grown(at, part[7])
		var box: AABB = at * (part[1] as AABB)
		if box.size.y > ENDLESS or not arrives and box.end.y < 0.0:
			continue
		if not arrives and box.position.y < 0.0:      # half under the floor: only what looks out counts, see edges_of()
			box = AABB(Vector3(box.position.x, 0, box.position.z), Vector3(box.size.x, box.end.y, box.size.z))
		if box.end.y > lid:
			at.origin.y -= box.end.y - lid
			box.position.y -= box.end.y - lid
		if part[6]:
			low = minf(low, box.position.y)
		out.append([at, part[1], part[2], box, part[6], part[0].name])
	if shift.is_valid():
		var way: Vector3 = shift.call()
		for one in out:
			one[0].origin += way
			one[3].position += way
	if spread > 0.0 and out: _hold_near(out)
	if arrives and is_finite(low):
		out = _settle(out, low)
	if (spread > 0.0 or stretch > 0.0) and out:
		out.append(_around(out))
	if head_only and out:
		var faces := out.filter(func(one): return one[2]) if _has_head else _upper(out)
		return faces if faces else out
	return out

## Who pops up or unfolds is measured at its full size from the start: such a node says it in the meta
## "film_size". Hidden only because the whole toy still is: it counts, too.
static func _grown(at: Transform3D, up: Node3D) -> Transform3D:
	var now_ := up.global_transform
	if absf(now_.basis.determinant()) < 1e-6: return at
	var full := up.transform
	full.basis = full.basis.orthonormalized().scaled(up.get_meta("film_size"))
	return up.get_parent_node_3d().global_transform * full * now_.affine_inverse() * at

static func _is_folded(mesh: Node3D, toy: Node3D) -> bool:
	if toy == null or toy.visible: return false
	var up: Node = mesh
	while up != toy:
		if up is Node3D and not up.visible: return false
		up = up.get_parent()
	return true

## What is flung away is let go: nobody expects the camera to run after it.
func _hold_near(parts: Array) -> void:
	var foot: Vector3 = nodes()[0].global_position * Vector3(1, 0, 1)
	var far := FLUNG * maxf(_height(), 3.0)
	for one in parts:
		var way: Vector3 = one[3].get_center() * Vector3(1, 0, 1) - foot
		if way.length() > far:
			var back := way.limit_length(far) - way
			one[0].origin += back
			one[3].position += back

func _height() -> float: return _heights.get(_kind(), minf(_tall, HIGHEST))

func _kind() -> String:
	var who: Node = nodes()[0]
	return "%s %.2f" % [who.kind, float(who.look.get("size", 1.0))] if who is Enemy else ""

## Only while it stands there and has for a moment: in the sky its strings would count, too.
func _remember(who: Node3D, parts: Array) -> void:
	if not who is Enemy or _heights.has(_kind()):
		return
	var stands: bool = is_instance_valid(who.visual) and who.visual.visible and absf(who.visual.position.y) < 0.1 and not _coming and not who.is_dead()
	_stood = _stood + 1 if stands else 0
	if _stood >= 12:
		_heights[_kind()] = parts.filter(func(one): return one[4]).map(func(one): return one[3].end.y).max()

func _around(parts: Array) -> Array:
	var foot: Node3D = nodes()[0]
	_age += 1
	if _age < 8:
		_tall = maxf(_tall, parts.map(func(one): return one[3].end.y).max())
	_remember(foot, parts)
	_tall = _height()
	var wide := spread * _tall
	var box := AABB(foot.global_position * Vector3(1, 0, 1) - Vector3(wide, 0, wide), Vector3(wide * 2.0, 0.1, wide * 2.0))
	box = box.expand(foot.global_position * Vector3(1, 0, 1) + Vector3.UP * stretch * _tall) if stretch > 0.0 else box
	return [Transform3D(), box, false, box, false]

static func _upper(parts: Array) -> Array:
	var top: float = parts.map(func(one): return one[3].end.y).max()
	var low: float = parts.map(func(one): return one[3].position.y).min()
	return parts.filter(func(one): return one[3].get_center().y > lerpf(top, low, HEAD_SHARE))

## Still up in the air or under the floor: moves the parts to where they are going. Whoever hovers in the end
## gets there gently.
func _settle(parts: Array, low: float) -> Array:
	var frame := Engine.get_process_frames()
	if frame != _low_at:
		var step := maxf(Engine.get_main_loop().root.get_process_delta_time(), 0.001)
		var known := frame - _low_at < 5
		var speed := (low - _low) / (step * (frame - _low_at)) if known else 0.0
		_coming = low > 4.5 or low < -0.6 or low > 0.3 and speed < -2.5
		_stands = move_toward(_stands, 0.0 if _coming else low, SETTLES * step) if known else 0.0 if _coming else low
		_low = low
		_low_at = frame
	if _coming:      # strings are stretched all the way to him
		var near := parts.filter(func(one): return one[3].end.y - low < HIGHEST if one[4] else one[3].end.y < HIGHEST and one[3].size.y < 3.0)
		parts = near if near else parts
	for one in parts:
		if one[4]:
			one[0].origin.y += _stands - low
			one[3].position.y += _stands - low
	return parts

## Whether it was still on its way when it was last looked at.
func is_coming_in() -> bool: return _coming

## Seen along the axes of `eye`: x + slope * z and y + slope * z, the smallest for the slopes in `low` (left,
## bottom) and the largest for those in `high` (right, top). With these a camera can be placed exactly.
## `middle`: where the bent world is flat. [] if there is nothing to see.
static func edges_of(parts: Array, eye: Transform3D, low: Vector2, high: Vector2, middle: Vector3) -> Array:
	if parts.is_empty():
		return []
	var seen := eye.affine_inverse()
	var a := Transform3D(Vector3.RIGHT, Vector3.UP, Vector3(low.x, low.y, 1), Vector3.ZERO) * seen
	var b := Transform3D(Vector3.RIGHT, Vector3.UP, Vector3(high.x, high.y, 1), Vector3.ZERO) * seen
	var least := Vector2.INF
	var most := -Vector2.INF
	for one: Array in parts:
		# Both boxes hold all of it, the turned one and the straight one, which ends at the floor. So it is
		# no bigger than either, and nothing jumps while a part sinks in.
		var at: Transform3D = one[0]
		var straight := Transform3D()
		if Toy.world_bends:
			straight.origin.y = -Toy.drop(one[3].get_center(), middle)
			at.origin.y += straight.origin.y
		var box: AABB = (a * at) * (one[1] as AABB)
		var other: AABB = (a * straight) * (one[3] as AABB)
		least = least.min(Vector2(box.position.x, box.position.y).max(Vector2(other.position.x, other.position.y)))
		box = (b * at) * (one[1] as AABB)
		other = (b * straight) * (one[3] as AABB)
		most = most.max(Vector2(box.end.x, box.end.y).min(Vector2(other.end.x, other.end.y)))
	return [least, most]

## Its height above the floor.
func top() -> float:
	var high := 0.0
	for one in now():
		high = maxf(high, one[3].end.y)
	return high
