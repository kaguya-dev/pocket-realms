class_name Weather
extends Node3D
## At most one big event per mission: a snowstorm, a power cut, a full moon. It is announced, lasts for
## two islands, and helps as much as it hinders. Which one belongs to which world, and what it does, is in
## data/weather.json. A rung of a world (see Rungs) may name one, how strong it is and how long it stays. The host picks; the mission's state carries it, so somebody who comes back is in it too.

const CHANCE := 0.45
const LASTS := 2               ## islands
const BLEND := 2.5             ## seconds to come and go
const CROWDED := ["dark", "turbo"]      ## house rules that already change the same things

var mission: Mission
var world: Node
var lasts := LASTS             ## host: islands
var starts := -1               ## host: after which island it comes, -1 = never
var _comes := {}               ## host: the event, see "weather" in Rungs
var id := ""                   ## what this PC shows
var _amount := 0.0             ## 0 = clear, 1 = in the middle of it
var _look := {}                ## the event that comes or fades
var _env: Environment
var _suns: Array = []          ## [light, its own energy, its own colour]
var _air := [Color.WHITE, 1.0, 1.0]
var _bits: CPUParticles3D
var _lamps := {}

static func all() -> Dictionary: return GameData._load("weather.json")

static func current() -> String:
	return Net.world.mission.state.get("weather", "") if Net.world and Net.world.get("mission") else ""

## One effect of the weather right now. What an event doesn't mention stays as it is.
static func value(what: String, normal := 1.0) -> float:
	var now := current()
	return lerpf(normal, float(all()[now].get(what, normal)), power()) if all().has(now) else normal

## How strong the event is, 1 = as in the data.
static func power() -> float: return float(Net.world.mission.state.get("gale", 1.0)) if Net.world and Net.world.get("mission") else 1.0

## How much faster or slower somebody walks this way. The wind blows down the path, against the party, or behind it.
static func push(way: Vector3) -> float:
	var wind := value("wind", 0.0)
	return 1.0 + wind * clampf(way.dot(blows()), -1.0, 1.0) if wind > 0.0 else 1.0

static func blows() -> Vector3: return LevelPlan.toward(float(int(Net.mission.get("seed", 0)) % 628) / 100.0)

static func of_world(world_id: String) -> String:
	for one: String in all():
		if all()[one].world == world_id:
			return one
	return ""

func host_pick() -> void:
	var wish: Variant = Mission.wanted.get("weather")
	if wish is bool or of_world(Net.mission.world) == "" or Modifiers.current() in CROWDED:
		return
	_comes = {"id": of_world(Net.mission.world)}
	var recipe := Rungs.now()
	if wish == null and recipe.has("weather"):
		if recipe.weather:
			_comes = recipe.weather
			lasts = int(_comes.get("lasts", LASTS))
			starts = mini(int(_comes.get("from", 1)), maxi(mission.plan.fights - 1, 1))
	elif wish != null or randf() < CHANCE:
		starts = int(wish) if wish != null else randi_range(1, maxi(mission.plan.fights - LASTS, 1))

func host_island_cleared(done: int) -> void:
	if done == starts:
		mission.state.gale = float(_comes.get("power", 1.0))
		mission.state.weather = _comes.id
	elif mission.state.weather != "" and done >= starts + lasts:
		mission.state.weather = ""

func host_stop() -> void:
	starts = -1
	mission.state.weather = ""

func _process(delta: float) -> void:
	var now: String = mission.state.get("weather", "")
	if now != id:
		if now != "":
			_look = _strong(all()[now], power())
			world.hud.toast("%s! %s" % [tr(_look.name), tr(_look.text)])
			Sound.play("room_wait")
			_set_up()
		id = now
	if _look.is_empty():
		return
	_amount = move_toward(_amount, 1.0 if id != "" else 0.0, delta / BLEND)
	_dress(smoothstep(0.0, 1.0, _amount))
	if _amount <= 0.0:
		_clear()

## What an event of this strength looks like.
static func _strong(info: Dictionary, much: float) -> Dictionary:
	return info.merged({"sun": lerpf(1.0, info.sun, much), "air": lerpf(1.0, info.air, much), "fog": info.fog * much, "many": info.many * much}, true)

## Remembers how the world looks on its own. Headless there is nothing to see.
func _set_up() -> void:
	if DisplayServer.get_name() == "headless" or _env:
		return
	for node: WorldEnvironment in world.realm.find_children("*", "WorldEnvironment", true, false):
		_env = node.environment
	for light: DirectionalLight3D in world.realm.find_children("*", "DirectionalLight3D", true, false):
		_suns.append([light, light.light_energy / light.get_meta("dim", 1.0), light.light_color])
	if _env == null:
		return
	_air = [_env.ambient_light_color, _env.ambient_light_energy, _env.background_energy_multiplier, _env.fog_light_color, _env.fog_sky_affect, _env.fog_density, _env.fog_enabled]
	_bits = _flying()
	add_child(_bits)
	if _look.get("lamps", false):
		_light_lamps()

## How strong a light is without the weather.
func own_shine(light: DirectionalLight3D) -> float:
	for one in _suns:
		if one[0] == light:
			return one[1]
	return light.light_energy

func _dress(k: float) -> void:
	if _env == null:
		return
	var tint := Color(_look.tint)
	for one in _suns:
		if is_instance_valid(one[0]):
			one[0].light_energy = one[1] * lerpf(1.0, _look.sun, k) * one[0].get_meta("dim", 1.0)
			one[0].light_color = one[2].lerp(tint, 0.5 * k)
	_env.ambient_light_color = _air[0].lerp(tint, 0.35 * k)
	_env.ambient_light_energy = _air[1] * lerpf(1.0, _look.air, k)
	_env.background_energy_multiplier = _air[2] * lerpf(1.0, minf(_look.sun + 0.15, 1.1), k)
	if _look.fog > 0.0:
		var hazy: bool = _air[6]      # the hour of the day may have some of its own
		_env.fog_enabled = hazy or k > 0.0
		_env.fog_light_color = _air[3].lerp(tint, k if not hazy else 0.45 * k)
		_env.fog_sky_affect = lerpf(_air[4] if hazy else 0.0, 0.75, k)
		_env.fog_density = lerpf(_air[5] if hazy else 0.0, _look.fog, k)
	_bits.emitting = id != ""
	for who in _lamps:
		if is_instance_valid(who):
			_lamps[who].light_energy = 1.8 * k
			_lamps[who].global_position = who.global_position + Vector3.UP * 3.0
	if world.camera:
		_bits.global_position = world.camera._focus + Vector3.UP * 3.5 - blows() * minf(_look.blow, 8.0)

func _light_lamps() -> void:
	for who: Node3D in world.players.values():
		var lamp := OmniLight3D.new()
		lamp.light_color = LightsOut.LAMP
		lamp.omni_range = 9.0
		lamp.light_energy = 0.0
		lamp.shadow_enabled = false
		add_child(lamp)
		_lamps[who] = lamp

func _flying() -> CPUParticles3D:
	var out := CPUParticles3D.new()
	var blow: float = _look.blow
	out.amount = maxi(roundi(_look.many * Settings.get_value("effects")), 8)
	out.lifetime = 2.2 if blow > 4.0 else 7.0
	out.local_coords = false
	out.emitting = false
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	out.emission_box_extents = Vector3(15, 4, 15)
	out.direction = blows()
	out.spread = 12.0 if blow > 4.0 else 180.0
	out.initial_velocity_min = blow * 0.7
	out.initial_velocity_max = blow * 1.2
	out.gravity = Vector3(0, -2.2 if blow > 4.0 else 0.05, 0)
	out.angle_max = 360.0
	out.scale_amount_min = 0.6
	out.scale_amount_max = 1.5
	var paint := Toy.shared_flat(Color(_look.bit_color))
	if _look.bits == "leaf":
		var leaf := PrismMesh.new()
		leaf.size = Vector3(0.16, 0.3, 0.02)
		leaf.material = paint
		out.mesh = leaf
		out.angular_velocity_max = 300.0
	else:
		out.mesh = Fx.ball(0.06 if _look.bits == "flake" else 0.045, paint)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## Everything back as it was.
func _clear() -> void:
	_dress(0.0)
	_look = {}
	for who in _lamps:
		_lamps[who].queue_free()
	_lamps.clear()
	if _bits:
		_bits.queue_free()
	_bits = null
	_env = null
	_suns.clear()
