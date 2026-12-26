class_name FutureToy
extends RefCounted
## Builds a toy of Neon Skyworks from glossy plastic pieces. The rig underneath only lends its
## movements, or nothing at all. Every piece is made once and then shared by all toys of a kind.

const CREAM := Color("fff4e0")
const DARK := Color("38406b")
const RUBBER := Color("4a4568")
const HOT := Color("ff4f9a")
const CYAN := Color("46e8f0")
const YELLOW := Color("ffd23f")

static var _made := {}

var visual: CharacterVisual
var root := Node3D.new()           ## everything that isn't on a bone
var screen: FutureScreen           ## the face, if it has one
var waddles := 0.0                 ## wheels don't waddle, feet do
var paint: ShaderMaterial
var neon: ShaderMaterial
var lines: Array[MeshInstance3D] = []
var _time := randf() * 9.0

func _init(on: CharacterVisual) -> void:
	visual = on
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = visual.key.is_ancestor_of(mesh)
	paint = LevelKit.tinted(false, 0.0, 0.0, 0.9).duplicate()
	neon = LevelKit.tinted(false, 0.0, 0.9).duplicate()
	visual._materials.append_array([paint, neon])
	if LookParts.crafted: visual._materials.append(CraftThings.twin(paint))
	visual._body.add_child(root)
	_build()

func _build() -> void: pass

## Is there a sculpted one to build instead? Its material is the twin of `paint`.
func handmade(piece_name: String) -> bool: return LookParts.crafted and CraftThings.has(piece_name)

## Called every frame while it works. `speed` is how fast it really moves.
func move(_delta: float, _speed: float) -> void: pass

## A move of its own, for example lifting the forks. Lasts `seconds`.
func pose(_what: String, _seconds: float) -> void: pass

func mood(state: int) -> void:
	if screen:
		screen.show_face({Enemy.State.WINDUP: "angry", Enemy.State.ATTACK: "grin", Enemy.State.STAGGER: "dizzy", Enemy.State.DEAD: "dead"}.get(state, "happy"))

## Tips over and stays down.
func fall() -> void:
	var tw := root.create_tween().set_parallel()
	tw.tween_property(root, "rotation:x", -1.35, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "position:y", 0.35, 0.5)

func pop_up() -> void:
	root.scale = Vector3.ONE * 0.1
	root.set_meta("film_size", Vector3.ONE)
	root.create_tween().tween_property(root, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## `build` gets two kits: one for plastic and one for things that glow.
func piece(key: String, parent: Node3D, pos: Vector3, build: Callable, outline := 0.035) -> MeshInstance3D:
	var made := CraftThings.toy("%s_%s" % [get_script().resource_path.get_file().trim_suffix("_look.gd").trim_suffix(".gd"), key])
	if made:
		return HauntedKit.put(parent, made, paint, pos)
	var id := "%s/%s" % [get_script().resource_path, key]
	if not _made.has(id):
		var plastic := LevelKit.new()
		var light := LevelKit.new()
		build.call(plastic, light)
		_made[id] = _join(plastic, light)
	var node := MeshInstance3D.new()
	node.mesh = _made[id][0]
	node.position = pos
	for i in node.mesh.get_surface_count():
		node.set_surface_override_material(i, neon if i == node.mesh.get_surface_count() - 1 and _made[id][2] else paint)
	parent.add_child(node)
	var line := MeshInstance3D.new()
	line.mesh = _made[id][1]
	line.material_override = _ink(outline)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(line)
	lines.append(line)
	return node

static func _ink(width: float) -> ShaderMaterial:
	if not _made.has(width):
		var mat := ShaderMaterial.new()
		mat.shader = Toy.OUTLINE
		mat.set_shader_parameter("width", width)
		_made[width] = mat
	return _made[width]

## One mesh to look at, and one with round normals, so its ink line has no gaps at the corners.
static func _join(plastic: LevelKit, light: LevelKit) -> Array:
	var mesh := ArrayMesh.new()
	var round_ := {}
	for kit: LevelKit in [plastic, light]:
		if kit._verts.is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(kit._verts, kit._normals, kit._colors))
		for i in kit._verts.size():
			var spot := kit._verts[i].snapped(Vector3.ONE * 0.002)
			round_[spot] = round_.get(spot, Vector3.ZERO) + kit._normals[i]
	var verts := plastic._verts + light._verts
	var normals := PackedVector3Array()
	for v in verts:
		normals.append((round_[v.snapped(Vector3.ONE * 0.002)] + Vector3(0, 0.0001, 0)).normalized())
	var line := ArrayMesh.new()
	line.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(verts, normals, plastic._colors + light._colors))
	return [mesh, line, not light._verts.is_empty()]

static func _arrays(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	return out

# --- Shapes ---

## A wheel that rolls toward +Z: rubber tyre, coloured cap on both sides.
static func wheel(plastic: LevelKit, light: LevelKit, radius: float, width: float, cap: Color, pos := Vector3.ZERO) -> void:
	var lying := Basis(Vector3.BACK, PI / 2)
	var w := width / 2.0
	plastic.at(pos, lying).lathe([[radius * 0.6, -w, RUBBER], [radius * 0.9, -w, RUBBER], [radius, -w * 0.6, RUBBER.lightened(0.08)],
		[radius, w * 0.6, RUBBER], [radius * 0.9, w, RUBBER], [radius * 0.6, w, RUBBER]], 18)
	plastic.lathe([[0.0, -w - 0.03, CREAM], [radius * 0.62, -w - 0.03, CREAM], [radius * 0.62, w + 0.03, CREAM], [0.0, w + 0.03, CREAM]], 14)
	light.at(pos, lying)
	for side: float in [-1.0, 1.0]:
		var y := side * (w + 0.05)
		light.lathe([[0.0, y - 0.03, cap], [radius * 0.36, y - 0.03, cap], [radius * 0.36, y + 0.03, cap], [0.0, y + 0.03, cap]], 12)
	# Spokes, so you can see it turn.
	for i in 3:
		plastic.at(pos, Basis(Vector3.RIGHT, i * PI / 3)).box(Vector3(width + 0.12, radius * 1.1, radius * 0.16), Vector3.ZERO, DARK, 0.02)
	plastic.at(Vector3.ZERO)
	light.at(Vector3.ZERO)

## A flat shape in the Z-Y plane (z, y per point, in order around it), as thick as from x0 to x1.
static func slab(kit: LevelKit, outline: Array, x0: float, x1: float, side: Color, edge: Color) -> void:
	var middle := Vector2.ZERO
	for p: Vector2 in outline:
		middle += p / outline.size()
	var points := PackedVector2Array(outline)
	var cut := Geometry2D.triangulate_polygon(points)
	for i in range(0, cut.size(), 3):
		for x: Array in [[x0, Vector3.LEFT], [x1, Vector3.RIGHT]]:
			kit.tri(Vector3(x[0], points[cut[i]].y, points[cut[i]].x), Vector3(x[0], points[cut[i + 1]].y, points[cut[i + 1]].x), Vector3(x[0], points[cut[i + 2]].y, points[cut[i + 2]].x), side, x[1])
	var turn := 1.0 if not Geometry2D.is_polygon_clockwise(points) else -1.0
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var out := Vector2(b.y - a.y, a.x - b.x) * turn
		kit.quad(Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x), edge, Vector3(0, out.y, out.x))
