class_name MapLife
extends Node3D
## Everything on the map that lives: lamps that light up when the ride comes by, the five lanterns of every
## place, somebody from each world who wandered out of the globe, whoever flies, and what changes once a boss is
## beaten. Few nodes and few draws: lights are one MultiMesh, all wings are another.

const REACH := 3.6             ## metres from which a lamp hears the ride
const LANTERN_SIZE := 0.2
const GLOW_OFF := Color(0.52, 0.49, 0.47)      ## clear glass

var roads: MapRoads
var stage: LobbyStage
var party: MapParty
var night_paint: ShaderMaterial
var things: Array = []         ## what can be pressed, as in MapRoom
var _posts: PackedVector3Array
var _post_light := PackedFloat32Array()
var _way_lit := PackedFloat32Array()     ## the way that was travelled keeps its lamps on
var _lights: MultiMeshInstance3D       ## first the lamps of the roads, then five lanterns for every world
var _pools: MultiMeshInstance3D        ## the light each of them throws on the ground
var _pool_paint: ShaderMaterial
var _colors: Array[Color] = []
var _burning := PackedFloat32Array()   ## what every lantern should do: 0 dark, 0.35 done before, 1 chosen
var _wings: MultiMeshInstance3D
var _flyers: Array = []        ## [middle, wide, speed, size, colour, kind]
var _scare := 0.0              ## birds that were startled
var _bars: Array = []          ## [node, side, where]
var _folk := {}                ## name -> Node3D
var _won := {}                 ## world -> Node3D: what stands there after the boss
var _time := 0.0
var _glow := -1.0

func _init(the_roads: MapRoads, the_party: MapParty, the_stage: LobbyStage) -> void:
	roads = the_roads
	party = the_party
	stage = the_stage

func parts() -> Array[Callable]: return [_lamps, _gates, _fliers, _people, _more_people, _trophies]

# --- Lights ------------------------------------------------------------------------------------------------

## Beside the round road, on the side where the ride parks: the further round, the harder.
static func lantern(index: int) -> Vector3:
	var a := MapRoads.park_angle(index)
	return Vector3(sin(a), 0, cos(a)) * (MapRoads.RING + MapWay.WIDE / 2.0 + 0.3)

## Two lamps for every road, one on each side, standing on the ground beside it.
static func posts(the_roads: MapRoads) -> PackedVector3Array:
	var out := PackedVector3Array()
	for road in the_roads.roads:
		var points: PackedVector3Array = road.points
		for k in 2:
			var i := roundi((points.size() - 1) * (0.34 if k == 0 else 0.72))
			var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
			var side := way.normalized().cross(Vector3.UP) * (1.0 if k else -1.0) * (MapWay.WIDE / 2.0 + (0.85 if road.kind == "ruler" else 0.6))
			out.append(points[i] + side)
	return out

func _lamps() -> void:
	_posts = posts(roads)
	_post_light.resize(_posts.size())
	_way_lit.resize(_posts.size())
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = LevelKit.new().ball(1.0, Vector3.ZERO, Color.WHITE, 8, Vector3(1, 1.15, 1)).mesh(LevelKit.tinted(false, 0.0, 1.3))
	many.instance_count = _posts.size() + roads.stops.size() * 5
	_colors.resize(many.instance_count)
	_colors.fill(Color.BLACK)
	_burning.resize(roads.stops.size() * 5)
	for i in _posts.size():
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.17), _posts[i] + Vector3.UP * 1.3))
	var n := _posts.size()
	for id in roads.stops:
		for i in 5:
			many.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * LANTERN_SIZE), roads.stops[id].at + lantern(i) + Vector3.UP * 0.63))
			n += 1
	_lights = MultiMeshInstance3D.new()
	_lights.multimesh = many
	_lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lights)
	var disc := ArrayMesh.new()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	data[Mesh.ARRAY_COLOR] = PackedColorArray()
	for i in 14:
		for p in [[Vector3.ZERO, 0.55], [Vector3(sin(TAU * i / 14.0), 0, cos(TAU * i / 14.0)), 0.0], [Vector3(sin(TAU * (i + 1) / 14.0), 0, cos(TAU * (i + 1) / 14.0)), 0.0]]:
			data[Mesh.ARRAY_VERTEX].append(p[0])
			data[Mesh.ARRAY_COLOR].append(Color(1, 1, 1, p[1]))
	disc.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	_pool_paint = MapRoom._light_paint()
	_pool_paint.set_shader_parameter("tint", Color("ff9a3c"))
	disc.surface_set_material(0, _pool_paint)
	var pools := MultiMesh.new()
	pools.transform_format = MultiMesh.TRANSFORM_3D
	pools.use_colors = true
	pools.mesh = disc
	pools.instance_count = many.instance_count
	for i in many.instance_count:
		var road := i < _posts.size()
		var at := many.get_instance_transform(i).origin
		pools.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (2.1 if road else 0.85)), Vector3(at.x, _posts[i].y + 0.16 if road else at.y - 0.48, at.z)))
		pools.set_instance_color(i, Color(1, 1, 1, 0))
	_pools = MultiMeshInstance3D.new()
	_pools.multimesh = pools
	_pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pools)

## The lanterns where the party is burn up to the chosen difficulty; elsewhere they remember the hardest win.
func show_difficulty(world: String, chosen: int) -> void:
	var n := 0
	for id: String in roads.stops:
		var best := int(Profile.account.beaten.get(id, 0))
		for i in 5:
			_burning[n] = (1.0 if i <= chosen else 0.0) if id == world else (0.4 if i < best and roads.is_open(id) else 0.0)
			n += 1

func is_lit(world: String, index: int) -> bool: return _burning[roads.stops.keys().find(world) * 5 + index] >= 1.0

func _set_light(index: int, color: Color) -> void:
	if not _colors[index].is_equal_approx(color):
		_colors[index] = color
		_lights.multimesh.set_instance_color(index, color)
		var strong := clampf((color.r - color.b - 0.1) * 1.6, 0.0, 1.0)
		_pools.multimesh.set_instance_color(index, Color(1, 1, 1, strong))
		var wide := (2.1 if index < _posts.size() else 0.85) if strong > 0.02 else 0.0      # light that isn't there still costs its pixels
		_pools.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * maxf(wide, 0.0001)), _pools.multimesh.get_instance_transform(index).origin))

func _shine(delta: float, night: float) -> void:
	var at := party.middle()
	for i in _posts.size():
		var near := party.is_riding() and at.distance_squared_to(_posts[i]) < REACH * REACH
		_post_light[i] = move_toward(_post_light[i], 1.0 if near else 0.0, delta * (6.0 if near else 0.45))
		_set_light(i, GLOW_OFF.lerp(Color("ffcf70"), maxf(maxf(_post_light[i], _way_lit[i]), 0.9 * night)))
	for i in _burning.size():
		var now := _burning[i]
		var fire := now * (0.93 + 0.07 * sin(_time * 7.0 + i * 1.7)) if now >= 1.0 else now
		_set_light(_posts.size() + i, GLOW_OFF.lerp(Color("ffa636") if now >= 1.0 else Color("d9b86a"), snappedf(fire, 0.02)))

## Two striped bars at the ends of the ruler bridge: they go up when somebody comes.
func _gates() -> void:
	for road in roads.roads:
		if road.kind != "ruler":
			continue
		var points: PackedVector3Array = road.points
		for k in 2:
			var i := 1 if k == 0 else points.size() - 2
			var way := (points[i + 1] - points[i]) * Vector3(1, 0, 1)
			var kit := LevelKit.new()
			for s in 6:
				kit.box(Vector3(0.36, 0.09, 0.09), Vector3(0.2 + s * 0.36, 0, 0), Color("e2574c") if s % 2 else Color("fff2d8"), 0.0)
			kit.ball(0.14, Vector3.ZERO, Color("ffc53d"), 7)
			var holder := Node3D.new()
			holder.position = points[i] + Vector3.UP * 0.85
			holder.rotation.y = atan2(way.x, way.z)
			add_child(holder)
			var bar := kit.node(holder, Vector3(-1.12, 0, 0))
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			LevelKit.new().post(0.08, 0.9, Vector3(-1.12, -0.95, 0), Color("4a3140"), 6).node(holder)
			_bars.append([bar, points[i], 0.0])

# --- Wings ------------------------------------------------------------------------------------------------------

## Butterflies over the forest, bats round the candles, paper cranes over the library: all of the same two triangles.
func _fliers() -> void:
	var at := func(id: String, off: Vector3) -> Vector3: return roads.stops[id].at + off if roads.stops.has(id) else off
	for one in [["forest", Vector3(-4.4, 1.5, 2.6), 0.9, 0.9, 0.24, "ff9ecb"], ["forest", Vector3(4.6, 1.2, 2.4), 0.8, 1.1, 0.22, "ffd34d"], ["forest", Vector3(-2.0, 2.6, -4.6), 1.2, 0.8, 0.22, "8fd6ff"],
			["haunted", Vector3(-3.0, 3.0, -2.4), 1.3, 1.7, 0.34, "4a3b6b"], ["haunted", Vector3(3.0, 3.3, -2.2), 1.5, 1.5, 0.3, "3a2b4c"], ["haunted", Vector3(0.4, 4.6, -1.6), 2.4, 1.2, 0.3, "4a3b6b"],
			["library", Vector3(-1.4, 4.4, -1.0), 2.8, 0.8, 0.42, "fff2d8"], ["library", Vector3(0.8, 4.9, -0.6), 3.3, 0.7, 0.42, "9fd8ff"], ["library", Vector3(0.2, 5.3, -1.4), 2.3, 0.75, 0.38, "ffb7c5"]]:
		if roads.stops.has(one[0]):
			_flyers.append([at.call(one[0], one[1]), one[2], one[3], one[4], Color(one[5]), one[0]])
	var kit := LevelKit.new()
	kit.tri(Vector3(0, 0, 0.5), Vector3(1.25, 0, 0.55), Vector3(0.95, 0, -0.45), Color.WHITE, Vector3.UP)
	kit.tri(Vector3(0, 0, 0.5), Vector3(0.95, 0, -0.45), Vector3(0, 0, -0.6), Color(0.86, 0.86, 0.86), Vector3.UP)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = kit.mesh()
	many.instance_count = _flyers.size() * 2
	for i in _flyers.size():
		for k in 2:
			many.set_instance_color(i * 2 + k, _flyers[i][4])
	_wings = MultiMeshInstance3D.new()
	_wings.multimesh = many
	_wings.custom_aabb = AABB(Vector3(-40, -5, -30), Vector3(90, 30, 60))
	_wings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wings)

func _fly(night: float) -> void:
	for i in _flyers.size():
		var one: Array = _flyers[i]
		var bat: bool = one[5] == "haunted"
		var t: float = _time * one[2] + i * 2.1
		var wide: float = one[1] * (1.0 + 0.6 * _scare)
		var spot := func(s: float) -> Vector3: return one[0] + Vector3(sin(s) * wide, 0.3 * sin(s * 2.3) + 0.9 * _scare, cos(s * (1.0 if one[5] == "library" else 1.31)) * wide * 0.7)
		var at: Vector3 = spot.call(t)
		var way: Vector3 = spot.call(t + 0.05) - at
		var size: float = one[3]
		if one[5] == "forest" and night > 0.6 or bat and night < 0.15 and i % 3 != 0:      # butterflies sleep at night, most bats by day
			size = 0.001
		var beat := sin(_time * (17.0 if bat else 11.0 if one[5] == "forest" else 5.0) + i) * (0.9 if one[5] != "library" else 0.5) + 0.25
		var turn := Basis(Vector3.UP, atan2(way.x, way.z)) * size
		for k in 2:
			var wing := turn * Basis(Vector3.BACK, beat if k == 0 else -beat)
			if k == 1:
				wing = wing * Basis.from_scale(Vector3(-1, 1, 1))
			_wings.multimesh.set_instance_transform(i * 2 + k, Transform3D(wing, at))

# --- Folk --------------------------------------------------------------------------------------------------------

func _add(id: String, world: String, kit: LevelKit, off: Vector3, high: float, radius: float, act: Callable, paint: Material = null) -> void:
	if not roads.stops.has(world):
		return
	var node := kit.node(self, roads.stops[world].at + off, paint)
	node.set_meta("home", node.position)
	_folk[id] = node
	things.append([node, high, radius, act])

func _people() -> void:
	# A sheet that would like to be a ghost.
	var ghost := LevelKit.new()
	ghost.lathe([[0.42, 0.0, Color("dcd6ee")], [0.36, 0.3, Color("e9e4f6")], [0.32, 0.7, Color("f2eefb")], [0.2, 0.92, Color("f2eefb")], [0.0, 1.0, Color("f2eefb")]], 11)
	for x: float in [-0.11, 0.11]:
		ghost.ball(0.055, Vector3(x, 0.7, 0.29), UiKit.INK, 6, Vector3(1, 1.5, 0.5))
	_add("ghost", "haunted", ghost, Vector3(-4.6, 0.1, 1.4), 0.5, 0.6, _twirl)
	# The little neon sign.
	var sign := LevelKit.new()
	var pen := MapThings.new()
	for line in [[-0.8, 0.0, 0.5, 0.0], [0.5, 0.0, 0.1, 0.4], [0.5, 0.0, 0.1, -0.4], [-1.0, 0.62, 1.0, 0.62], [1.0, 0.62, 1.0, -0.62], [1.0, -0.62, -1.0, -0.62], [-1.0, -0.62, -1.0, 0.62]]:
		pen._stick(sign, Vector3(line[0], line[1], 0), Vector3(line[2], line[3], 0), 0.06, Color("7dfff0") if absf(line[1]) > 0.6 or absf(line[0]) > 0.9 else Color("ff5fa8"))
	_add("neon", "future", sign, Vector3(4.2, 1.5, -2.2), 0.0, 0.9, _twirl, LevelKit.tinted(false, 0.0, 1.2))
	if _folk.has("neon"):
		_folk.neon.rotation.y = -0.35
		LevelKit.new().post(0.07, 1.0, Vector3(4.2, 0, -2.2), Color("4a3140"), 6).node(self, roads.stops.future.at)
	# A penguin on its pond.
	var bird := LevelKit.new()
	bird.ball(0.36, Vector3(0, 0.42, 0), Color("35406e"), 11, Vector3(0.9, 1.25, 0.85))
	bird.ball(0.29, Vector3(0, 0.38, 0.1), Color("f4f8fc"), 10, Vector3(0.9, 1.2, 0.85))
	pen._stick(bird, Vector3(0, 0.68, 0.26), Vector3(0, 0.65, 0.48), 0.07, Color("ff9f2e"))
	bird.lathe([[0.3, 0.52, Color("e2574c")], [0.35, 0.58, Color("e2574c")], [0.29, 0.64, Color("ff8f7a")]], 10)
	for x: float in [-0.12, 0.12]:
		bird.ball(0.04, Vector3(x, 0.74, 0.25), UiKit.INK, 5)
		bird.box(Vector3(0.05, 0.03, 0.42), Vector3(x, 0.02, 0.03), Color("c9d3e6"), 0.0)
	for side: float in [-1.0, 1.0]:
		bird.ball(0.1, Vector3(side * 0.36, 0.44, 0), Color("35406e"), 7, Vector3(0.6, 2.2, 1.2))
	_add("penguin", "frozen", bird, Vector3(-5.7, 0.1, 2.7), 0.45, 0.6, _twirl)

func _more_people() -> void:
	var pen := MapThings.new()
	# The flag of the sandcastle, and a crab.
	var flag := LevelKit.new()
	for i in 4:
		flag.quad(Vector3(i * 0.2, 0.26 - 0.03 * i, 0), Vector3(i * 0.2, -0.26 + 0.03 * i, 0), Vector3((i + 1) * 0.2, -0.23 + 0.03 * i, 0), Vector3((i + 1) * 0.2, 0.23 - 0.03 * i, 0), Color("e2574c") if i % 2 else Color("fff2d8"), Vector3.BACK)
	_add("flag", "desert", flag, Vector3(-3.7, 1.95, 3.2), 0.0, 0.5, _twirl)
	var crab := LevelKit.new()
	crab.ball(0.3, Vector3(0, 0.2, 0), Color("f2694a"), 10, Vector3(1.3, 0.7, 1))
	for side: float in [-1.0, 1.0]:
		crab.ball(0.13, Vector3(side * 0.46, 0.3, 0.2), Color("ff8f6a"), 8)
		crab.ball(0.05, Vector3(side * 0.1, 0.46, 0.18), UiKit.INK, 5)
		for i in 3:
			pen._stick(crab, Vector3(side * 0.3, 0.14, -0.14 + i * 0.14), Vector3(side * 0.52, 0.0, -0.18 + i * 0.18), 0.03, Color("d9583a"))
	_add("crab", "desert", crab, Vector3(2.0, 0.02, 4.0), 0.2, 0.5, _jump)
	# Two pawns having a talk.
	for k in 2:
		var pawn := LevelKit.new()
		pen._pawn(pawn, [Color("e2574c"), Color("3f8fe0")][k])
		for x: float in [-0.1, 0.1]:
			pawn.ball(0.045, Vector3(x, 1.22, 0.26), UiKit.INK, 5)
		_add("pawn%d" % k, "table", pawn, Vector3(-0.9 + k * 1.25, 0.02, 4.0), 0.6, 0.55, _jump)
		if _folk.has("pawn%d" % k):
			_folk["pawn%d" % k].rotation.y = 1.0 - 2.0 * k
			_folk["pawn%d" % k].scale = Vector3.ONE * 0.6
	# A bookworm who reads what it eats.
	var worm := LevelKit.new()
	for i in 4:
		worm.ball(0.2 - 0.015 * i, Vector3(0, 0.62 - i * 0.2, -0.03 * i), Color("8fc653").lightened(0.06 * (i % 2)), 9)
	for x: float in [-0.09, 0.09]:
		worm.lathe([[0.09, 0.0, UiKit.INK], [0.06, 0.02, Color("e9f6ff")], [0.0, 0.02, Color("e9f6ff")]], 9, Vector3(x, 0.66, 0.16), Vector3(1, 1, 1))
		worm.ball(0.035, Vector3(x, 0.68, 0.19), UiKit.INK, 5)
	_add("worm", "library", worm, Vector3(3.9, 0.3, 2.6), 0.5, 0.45, _jump)
	# The cat sleeps on the shelf. Its tail doesn't.
	var tail := LevelKit.new()
	var last := Vector3.ZERO
	for i in 7:
		var to := Vector3(0.12 * sin(i * 0.9), -0.36 * (i + 1), 0.05 * i)
		pen._stick(tail, last, to, 0.17 - 0.006 * i, Color("f0933c") if i % 2 else Color("ffb05c"))
		last = to
	tail.ball(0.17, last, Color("fff2d8"), 8)
	var node := tail.node(self, MapRoom.CAT + Vector3(1.1, 0.25, 0.9))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_folk.tail = node
	things.append([node, -1.1, 1.1, _twitch])

func _jump(node: Node3D) -> void: _once(node, "hop", 0.45)
func _twirl(node: Node3D) -> void: _once(node, "turn", 0.9)
func _twitch(node: Node3D) -> void: _once(node, "turn", 1.4)

## One movement at a time; live() adds it to what they do anyway.
func _once(node: Node3D, what: String, seconds: float) -> void:
	if _time > float(node.get_meta("until", -1.0)):
		node.set_meta("what", what)
		node.set_meta("since", _time)
		node.set_meta("until", _time + seconds)

func _extra(node: Node3D, what: String) -> float:
	if node.get_meta("what", "") != what or _time > float(node.get_meta("until", -1.0)):
		return 0.0
	return (_time - float(node.get_meta("since"))) / (float(node.get_meta("until")) - float(node.get_meta("since")))

func _hop(node: Node3D) -> float: return sin(_extra(node, "hop") * PI) * 0.7

func _move() -> void:
	var f := _folk
	if f.has("ghost"):
		f.ghost.position = f.ghost.get_meta("home") + Vector3(0.5 * sin(_time * 0.6), 0.35 + 0.16 * sin(_time * 1.4), 0.5 * cos(_time * 0.45))
		f.ghost.rotation = Vector3(0, 0.5 * sin(_time * 0.5) + TAU * _extra(f.ghost, "turn"), 0.1 * sin(_time * 1.1))
	if f.has("neon"):
		var beat := fposmod(_time, 3.2)
		f.neon.visible = not (beat > 2.6 and beat < 2.7 or beat > 2.8 and beat < 2.86) or not Settings.get_value("flashes")
		f.neon.scale = Vector3.ONE * (1.0 + 0.25 * sin(_extra(f.neon, "turn") * PI))
	if f.has("penguin"):      # a figure of eight
		var t := _time * 0.8
		var way := Vector3(cos(t), 0, 1.1 * cos(2.0 * t))
		f.penguin.position = f.penguin.get_meta("home") + Vector3(sin(t) * 0.95, 0, sin(2.0 * t) * 0.42)
		f.penguin.rotation = Vector3(0.1, atan2(way.x, way.z) + 2.0 * TAU * smoothstep(0.0, 1.0, _extra(f.penguin, "turn")), 0.2 * sin(2.0 * t))
	if f.has("flag"):
		f.flag.rotation.y = 0.35 * sin(_time * 2.1) + 0.12 * sin(_time * 5.3) - TAU * _extra(f.flag, "turn")
	if f.has("crab"):
		var x := pingpong(_time * 0.5, 3.0)
		var rest := 1.0 if fposmod(_time, 7.0) < 5.0 else 0.0
		f.crab.position = f.crab.get_meta("home") + Vector3(x - 1.5, _hop(f.crab) + 0.05 * rest * absf(sin(_time * 12.0)), 0)
	for k in 2:
		if f.has("pawn%d" % k):
			var pawn: Node3D = f["pawn%d" % k]
			var talks := 1.0 if int(_time / 1.7) % 2 == k else 0.0
			pawn.position.y = pawn.get_meta("home").y + 0.1 * talks * absf(sin(_time * 7.0)) + _hop(pawn)
			pawn.rotation.z = 0.12 * talks * sin(_time * 4.0)
	if f.has("worm"):
		var up := smoothstep(-0.2, 0.5, sin(_time * 0.7))
		f.worm.position = f.worm.get_meta("home") + Vector3(0, -0.75 * (1.0 - up) + _hop(f.worm), 0)
		f.worm.rotation.y = 0.6 * sin(_time * 0.9)
	if f.has("tail"):
		f.tail.rotation.z = 0.13 * sin(_time * 1.1) + 0.5 * sin(_extra(f.tail, "turn") * TAU * 2.0) * (1.0 - _extra(f.tail, "turn"))

# --- After the boss -------------------------------------------------------------------------------------------------

## Flags round the back of the place, flowers that opened, and a mended piece of the key on its cushion.
func _trophies() -> void:
	for id: String in roads.stops:
		var kit := LevelKit.new()
		var felt: Color = roads.stops[id].felt
		var paints := [Color("ff6b52"), Color("ffc53d"), felt.lightened(0.4), Color("6fc3ff")]
		var last := Vector3.INF
		for i in 5:
			var a := PI + (i - 2) * 0.55
			var at := Vector3(sin(a), 0, cos(a)) * 3.75
			kit.post(0.05, 1.7, at, Color("fff2d8"), 5)
			kit.ball(0.1, at + Vector3.UP * 1.72, Color("ffc53d"), 6)
			if last != Vector3.INF:
				for k in 5:
					var p := func(t: float) -> Vector3: return last.lerp(at, t) + Vector3.UP * (1.62 - 0.9 * t * (1.0 - t))
					var u: Vector3 = p.call(k / 5.0 + 0.02)
					var v: Vector3 = p.call(k / 5.0 + 0.18)
					kit.tri(u, v, (u + v) / 2.0 + Vector3.DOWN * 0.34, paints[(i + k) % 4], at)
			last = at
		for i in 6:
			var a := -0.75 - i * 0.24
			var at := Vector3(sin(a), 0, cos(a)) * (3.72 + 0.12 * (i % 2))
			var tint: Color = paints[i % 4]
			kit.post(0.025, 0.24, at, Color("4f9a45"), 4)
			for k in 5:
				kit.ball(0.075, at + Vector3(sin(k * TAU / 5.0) * 0.1, 0.27, cos(k * TAU / 5.0) * 0.1), tint, 5, Vector3(1, 0.5, 1))
			kit.ball(0.055, at + Vector3(0, 0.3, 0), Color("fff2d8"), 5)
		var spot := Vector3(sin(-0.35), 0, cos(-0.35)) * 3.8
		kit.ball(0.34, spot + Vector3.UP * 0.1, felt.darkened(0.25), 9, Vector3(1.1, 0.5, 0.9))
		kit.lathe([[0.1, 0.0, Color("ffc53d")], [0.2, 0.0, Color("e2a02e")], [0.2, 0.09, Color("ffd97a")], [0.1, 0.09, Color("ffc53d")]], 11, spot + Vector3(-0.08, 0.24, 0))
		kit.box(Vector3(0.36, 0.09, 0.09), spot + Vector3(0.24, 0.28, 0), Color("ffc53d"), 0.02)
		_won[id] = kit.node(self, roads.stops[id].at)
		_won[id].visible = false

func refresh() -> void:
	for id: String in _won:
		_won[id].visible = roads.is_open(id) and Profile.progress.is_done(id)
	for i in _posts.size():      # two lamps for every road
		_way_lit[i] = 0.5 if _won[roads.roads[i / 2].from].visible and roads.is_road_open(roads.roads[i / 2]) else 0.0

# --- Every frame ------------------------------------------------------------------------------------------------------

func live(delta: float) -> void:
	_time += delta
	var night: float = stage.day.lamps
	if not is_equal_approx(_glow, night):
		_glow = night
		night_paint.set_shader_parameter("glow", 0.12 + 1.25 * night)
		_pool_paint.set_shader_parameter("strong", 0.35 + 1.4 * night)
	_shine(delta, night)
	var ride := party.middle()
	for one in _bars:
		var near := party.is_riding() and ride.distance_to(one[1]) < 4.2
		one[2] = move_toward(one[2], 1.0 if near else 0.0, delta * (5.0 if near else 1.2))
		one[0].rotation.z = 1.35 * smoothstep(0.0, 1.0, one[2])
	var flutter: bool = party.is_riding() and roads.stops.has("library") and ride.distance_to(roads.stops.library.at) < 5.0
	_scare = move_toward(_scare, 1.0 if flutter else 0.0, delta * (2.5 if flutter else 0.4))
	_fly(night)
	_move()
