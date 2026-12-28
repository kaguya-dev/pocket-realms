class_name Backdrop
extends Node3D
## What fills the space behind and below the islands, in three depths:
##   far   the room this globe stands in: a bench, a shelf, an attic floor and the big things on it. Moves along with the camera, nearly
##   mid   big light things that float and turn slowly. The same few dozen come back again and again, however long the mission is
##   near  small things in the gaps around each island, never close to a rim or a bridge
## Only decoration and only on this PC: nothing here touches the plan or its dice. What stands where is in BackdropThings; here it is
## joined into one mesh per depth on a worker thread, so all of it is a handful of draws. The material fades everything into the sky's
## own colours, whatever hour or weather they show; see follow_sky().
## Weak PCs and phones ("scenery" below a half) get only the things that are put down first, see more().

const FOLLOW := 0.95
const TILE := Vector2(104, 92)        ## metres to the right and ahead: more than the camera sees at the depth of "mid"
const AHEAD := 32.0
const ROOM := 4.5                     ## metres a thing of "near" stays away from rims and bridges, besides its own size
const LOOKS := 0.25                   ## seconds between two looks at the light

var realm: Realm
var _paints: Array[ShaderMaterial] = []
var _depths := {}                     # "far", "mid", "near0"... -> Pile
var _rich := true
var _all := true                      # are the things for strong PCs in, too?
var _job := -1
var _env: Environment
var _lamps: Array = []
var _seen: Array = []                 # what the light was when we last looked
var _tones: Array = []                # the world's sky: high, low, from, to

## Many things as one mesh in the making.
class Pile:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var middle := PackedVector2Array()
	var moves := PackedVector2Array()

	func add(shape: Array, to: Transform3D, move: float, phase: float) -> void:
		var many: int = shape[0].size()
		v.append_array(to * (shape[0] as PackedVector3Array))
		n.append_array(Transform3D(to.basis.orthonormalized(), Vector3.ZERO) * (shape[1] as PackedVector3Array))
		c.append_array(shape[2])
		for one in [[middle, Vector2(to.origin.x, to.origin.z)], [moves, Vector2(phase, move)]]:
			var same := PackedVector2Array()
			same.resize(many)
			same.fill(one[1])
			one[0].append_array(same)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV] = middle
		arrays[Mesh.ARRAY_TEX_UV2] = moves
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return out

func _init(the_realm: Realm) -> void:
	realm = the_realm
	name = "Backdrop"

func _ready() -> void:
	if DisplayServer.get_name() == "headless": return         # nobody looks
	_env = realm.sky.find_children("*", "WorldEnvironment", true, false)[0].environment
	_lamps = realm.sky.find_children("*", "DirectionalLight3D", true, false)
	_tones = realm.sky.tones()
	_rebuild()
	Settings.changed.connect(_rebuild)
	var clock := Timer.new()
	clock.wait_time = LOOKS
	clock.timeout.connect(follow_sky)
	add_child(clock)
	clock.start()

func _exit_tree() -> void:
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1

func _process(_delta: float) -> void:
	if _job < 0 or WorkerThreadPool.is_task_completed(_job):
		_show()
		set_process(false)

func _rebuild() -> void:
	var rich: bool = Settings.get_value("scenery") >= 0.5
	if _paints and rich == _rich: return
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job)
	_rich = rich
	_depths = {}
	_job = WorkerThreadPool.add_task(_make)
	set_process(true)

func _show() -> void:
	if _job < 0: return
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	for old in find_children("*", "MeshInstance3D", false, false): old.queue_free()
	_paints.clear()
	var paints := {}
	for depth: String in _depths:
		if _depths[depth].v.is_empty(): continue
		var kind := depth.rstrip("0123456789")
		if not paints.has(kind): paints[kind] = _paint(kind)
		var node := MeshInstance3D.new()
		node.mesh = _depths[depth].mesh()
		node.material_override = paints[kind]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind == "near": node.extra_cull_margin = 12.0       # the world bends it down
		else: node.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)       # it is always around the camera
		add_child(node)
	_depths = {}
	_paints.assign(paints.values())
	_seen = []
	follow_sky()

func _paint(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/backdrop.gdshader")
	var veil: Array = BackdropThings.VEIL.get(realm.world_id, BackdropThings.VEIL.forest)[["far", "mid", "near"].find(kind)]
	m.set_shader_parameter("haze", veil[0])
	m.set_shader_parameter("haze_far", veil[1])
	m.set_shader_parameter("grey", veil[2])
	m.set_shader_parameter("sky_from", Vector2(_tones[2], _tones[3]))
	match kind:
		"far":
			var middle := _middle()
			m.set_shader_parameter("follow", FOLLOW)
			m.set_shader_parameter("home", Vector2(middle.x, middle.z))
			m.set_shader_parameter("distance_", Vector2(62, 140))
		"mid":
			m.set_shader_parameter("bend", 0.4)       # as the clouds
			m.set_shader_parameter("tile", TILE)
			m.set_shader_parameter("ahead", AHEAD)
			m.set_shader_parameter("distance_", Vector2(35, 85))
		"near":
			m.set_shader_parameter("bend", 1.0)
			m.set_shader_parameter("distance_", Vector2(22, 60))
	return m

func _middle() -> Vector3:
	var out := Vector3.ZERO
	for island in realm.islands: out += island.center / realm.islands.size()
	return out

# --- The light -----------------------------------------------------------------------

## Takes over the colours of sky, fog and lights if they have changed: the hour of a mission, or its weather.
func follow_sky() -> void:
	if _paints.is_empty(): return
	var now := [_env.background_energy_multiplier, _env.fog_enabled, _env.fog_light_color, _env.fog_sky_affect, _env.ambient_light_color, _env.ambient_light_energy]
	for lamp: DirectionalLight3D in _lamps: now += [lamp.light_color, lamp.light_energy, lamp.global_basis.z]
	if now == _seen: return
	_seen = now
	var share := _env.fog_sky_affect if _env.fog_enabled else 0.0
	var fog := _plain(_env.fog_light_color, _env.fog_light_energy)
	var values := {"sky_high": _plain(_tones[0], _env.background_energy_multiplier).lerp(fog, share), "sky_low": _plain(_tones[1], _env.background_energy_multiplier).lerp(fog, share),
		"air": _plain(_env.ambient_light_color, _env.ambient_light_energy),
		"sun": _plain(_lamps[0].light_color, _lamps[0].light_energy), "sun_dir": _lamps[0].global_basis.z,
		"back": _plain(_lamps[1].light_color, _lamps[1].light_energy), "back_dir": _lamps[1].global_basis.z}
	for m in _paints:
		for key in values: m.set_shader_parameter(key, values[key])

static func _plain(color: Color, strength: float) -> Vector3:
	var c := color.srgb_to_linear()
	return Vector3(c.r, c.g, c.b) * strength

# --- Putting things down (on a worker thread) ------------------------------------------

func _make() -> void:
	var things := BackdropThings.new(self, realm.plan.rng.seed if realm.plan else 1)
	things.fill(realm.world_id)

## Everything after this is only for strong PCs: `if not back.more(): return`.
func more() -> bool: return _rich

## On screen: `right` and `ahead` of where the player stands, metres; `down` below the islands' ground.
static func spot(right: float, ahead: float, down: float) -> Vector3:
	return LevelPlan.toward(LevelPlan.UP - PI / 2.0) * right + LevelPlan.toward(LevelPlan.UP) * ahead + Vector3.DOWN * down

## `turn` = 0 faces the camera. move > 0: bobs so many metres; < 0: turns so many radians per second.
func put(depth: String, shape: Array, at: Vector3, size: float, turn := 0.0, move := 0.0, lean := Vector3.ZERO) -> void:
	if shape.is_empty(): return
	if not _depths.has(depth): _depths[depth] = Pile.new()
	var basis := Basis(Vector3.UP, GameCamera.YAW + turn) * Basis.from_euler(lean)
	_depths[depth].add(shape, Transform3D(basis.scaled(Vector3.ONE * size), at + (_middle() * Vector3(1, 0, 1) if depth == "far" else Vector3.ZERO)), move, fposmod(at.x * 1.3 + at.z * 0.7, TAU))
