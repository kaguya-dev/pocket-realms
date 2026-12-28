class_name CircusStand
## The seats beside every ring, and the audience on them. The seats are one mesh; everybody on them is one more, drawn many times by
## one call and moved by its shader (crowd.gdshader), so nobody there costs a node. Weak PCs see fewer people.
## Who has a seat only depends on the plan; the twist asks from() where a present comes flying from.

const ROWS := 3
const SEATS := 12                       ## in a row; 36 to a stand, three stands around the great ring
const WIDE := 8.6
const RISE := 0.62
const DEEP := 0.95
const AWAY := 2.0                       ## metres from the rim to the first row
const COATS := ["dc4640", "f5b83c", "2ca59c", "f083ab", "5a78d8", "8fcf6a", "f6efe0", "b98cf0"]

static var _paint: ShaderMaterial
static var _seats: Mesh
static var _guest: Mesh

## Where stands float around this island, as angles; the first is the best place. The camera looks from below, so they are always
## on the far side, and they stay clear of bridges and of the other islands.
static func places(plan: LevelPlan, island: Dictionary) -> Array:
	var many := 3 if island.kind == "arena" else 1
	var out := []
	for off: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.75, -0.75, 1.0, -1.0, 1.25, -1.25, 1.5, -1.5, 1.75, -1.75]:
		var angle := LevelPlan.UP + off
		if out.size() < many and _is_free(plan, island, angle) and out.all(func(a): return absf(angle_difference(a, angle)) > 0.7):
			out.append(angle)
	return out

static func _is_free(plan: LevelPlan, island: Dictionary, angle: float) -> bool:
	if island.exits.any(func(e): return absf(angle_difference(e.angle, angle)) < 0.62):
		return false
	var at := _spot(island, angle)
	for other: Dictionary in plan.islands:
		if other.index != island.index and other.center.distance_to(at) < other.radius * 1.2 + WIDE * 0.5:
			return false
	return plan.bridges.all(func(b): return Geometry3D.get_closest_point_to_segment(at, b.from, b.to).distance_to(at) > WIDE * 0.5 + 1.8)

static func _spot(island: Dictionary, angle: float) -> Vector3:
	return island.center + LevelPlan.toward(angle) * (_edge(island, angle) + AWAY)

## The furthest the rim comes toward it, all along its width.
static func _edge(island: Dictionary, angle: float) -> float:
	var far := 0.0
	for i in range(-3, 4): far = maxf(far, LevelPlan.edge(island, angle + i * 0.09) * cos(i * 0.09))
	return far

## Somewhere among the seats of the best stand, or above the island if it has none.
static func from(plan: LevelPlan, island: Dictionary, luck: float) -> Vector3:
	var all := places(plan, island)
	if all.is_empty():
		return island.center + LevelPlan.toward(LevelPlan.UP) * island.radius + Vector3.UP * 4.0
	var angle: float = all[int(luck * 7.0) % all.size()]
	return _spot(island, angle) + LevelPlan.toward(angle + PI / 2.0) * (luck - 0.5) * WIDE * 0.7 + LevelPlan.toward(angle) * DEEP + Vector3.UP * 1.9

static func build(realm: Realm, island: Dictionary) -> void:
	var angles := places(realm.plan, island)
	if angles.is_empty():
		return
	var where: Array[Transform3D] = []
	for angle: float in angles:
		var node := LevelKit.place(realm, seats(), _spot(island, angle))
		node.rotation.y = angle
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for row in ROWS:
			for i in SEATS:
				where.append(node.transform * Transform3D(Basis(Vector3.UP, PI), Vector3((i - (SEATS - 1) / 2.0) * WIDE / SEATS + 0.18 * (row % 2) - 0.09, row * RISE + 0.36, row * DEEP + 0.1)))
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_custom_data = true
	crowd.mesh = guest()
	crowd.instance_count = where.size()
	for i in where.size():
		var one := (i * 29 + 7) % where.size()              # all mixed up, so that a smaller audience is spread evenly
		var luck := fposmod(sin(i * 12.9898 + island.index) * 43758.5453, 1.0)
		crowd.set_instance_transform(i, where[one].scaled_local(Vector3.ONE * lerpf(0.84, 1.14, luck)))
		var coat := Color(COATS[int(luck * 97.0) % COATS.size()])
		coat.a = fposmod(luck * 13.7, 1.0)
		crowd.set_instance_custom_data(i, coat)
	Settings.thin_out(crowd)
	var people := MultiMeshInstance3D.new()
	people.name = "Audience"
	people.multimesh = crowd
	people.material_override = paint()
	people.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	people.extra_cull_margin = 3.0
	realm.add_child(people)

static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://shaders/crowd.gdshader")
	return _paint

## -1 to 1, on this PC.
static func feel(mood: float) -> void: paint().set_shader_parameter("mood", mood)

## Three steps of benches on a floating block of cloth and wood. The front looks toward -Z.
static func seats() -> Mesh:
	if _seats == null:
		var kit := LevelKit.new()
		for row in ROWS:
			var z := row * DEEP + 0.1
			kit.box(Vector3(WIDE + 0.4, row * RISE + 0.3, DEEP), Vector3(0, (row * RISE + 0.3) / 2.0 - 0.1, z + 0.12), CircusKit.WINE if row % 2 == 0 else CircusKit.WINE.lightened(0.08), 0.04)
			kit.box(Vector3(WIDE + 0.4, 0.09, 0.62), Vector3(0, row * RISE + 0.28, z), CircusKit.WOOD.lightened(0.08), 0.03)
		for i in 12:      # the striped cloth in front
			var x := (i - 5.5) * (WIDE + 0.4) / 12.0
			kit.box(Vector3((WIDE + 0.4) / 12.0, 0.56, 0.08), Vector3(x, -0.02, -0.42), CircusKit.RED if i % 2 else CircusKit.CREAM, 0.02)
		kit.at(Vector3(0, -0.2, 1.0), Basis.from_scale(Vector3(1.0, 1.0, 0.42))).lathe([[0.2, -3.4, Color("3c2540")], [1.8, -2.2, Color("4e2f52")], [3.4, -0.9, Color("6d3a58")], [4.5, 0.0, CircusKit.WINE]], 12)
		kit.at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]: CircusKit.pennant(kit, 3.2, CircusKit.GOLD if side > 0.0 else CircusKit.TEAL, Vector3(side * (WIDE * 0.5 + 0.1), 0, ROWS * DEEP - 0.4), 1.2)
		_seats = kit.mesh()
	return _seats

## Somebody who has paid: a bean with a round head, two eyes and perhaps a hat.
static func guest() -> Mesh:
	if _guest == null:
		var coat := Color(1, 1, 1, 0.0)
		var skin := Color("f3cfa4")
		var hat := Color(1, 1, 1, 0.5)
		var kit := LevelKit.new().lathe([[0.2, 0.0, coat], [0.25, 0.2, coat], [0.15, 0.46, coat]], 7)
		kit.lathe([[0.08, 0.42, skin], [0.2, 0.52, skin], [0.235, 0.68, Color("6b4a3c")], [0.17, 0.83, Color("6b4a3c")], [0.0, 0.89, Color("6b4a3c")]], 7)
		for side: float in [-1.0, 1.0]:
			kit.quad(Vector3(side * 0.085 - 0.028, 0.63, 0.225), Vector3(side * 0.085 + 0.028, 0.63, 0.225), Vector3(side * 0.085 + 0.028, 0.72, 0.21), Vector3(side * 0.085 - 0.028, 0.72, 0.21), CircusKit.INK, Vector3.BACK)
		kit.lathe([[0.27, 0.78, hat], [0.14, 0.82, hat], [0.1, 1.04, hat], [0.0, 1.06, hat]], 7)
		_guest = kit.mesh(paint())
	return _guest
