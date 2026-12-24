class_name LobbyDay
extends Node3D
## The time of day in the workshop, by the clock of this PC: a pale morning, a bright day, the golden late
## afternoon, dusk, and a blue night with a warm desk lamp and fairy lights. Moves on by itself, slowly.

## hour -> [top of the sky, horizon, sun colour, sun strength, sun height, ambient, ambient strength, lamps, stars, the light near the camera]
const TIMES := [
	[0.0, "1d2456", "46549c", "a9bcff", 0.42, -52.0, "7277cf", 0.66, 1.0, 1.0, 0.46],
	[5.5, "2a3570", "7a78b8", "b9c0ff", 0.45, -40.0, "7f80d0", 0.68, 0.9, 0.7, 0.44],
	[7.0, "8ec5ee", "ffd3b0", "ffe0b0", 0.95, -24.0, "a5a4ec", 0.80, 0.1, 0.0, 0.32],
	[10.0, "79c3f0", "dff3f4", "fff1d6", 1.10, -46.0, "a6aeee", 0.85, 0.0, 0.0, 0.28],
	[15.0, "8cc4ea", "f4ecd8", "ffeccb", 1.10, -46.0, "a3a6ec", 0.83, 0.0, 0.0, 0.28],
	[17.0, "ff9fae", "ffe0b8", "ffd9a0", 1.05, -40.0, "9c93ea", 0.80, 0.0, 0.0, 0.30],
	[19.0, "8d6fb8", "f6bfa4", "ffb88a", 0.78, -22.0, "8f86dc", 0.74, 0.7, 0.15, 0.38],
	[21.0, "2b2f6e", "5a5aa6", "b3bcff", 0.44, -46.0, "777ad0", 0.67, 1.0, 0.9, 0.46],
	[24.0, "1d2456", "46549c", "a9bcff", 0.42, -52.0, "7277cf", 0.66, 1.0, 1.0, 0.46]]
const WINDOW := Vector3(-7.25, 4.8, -8.0)

static var fixed := -1.0          ## development: always this hour

var lamps_on := true              ## somebody may switch them off
var lamps_goal := 0.0          ## how bright they should be at this hour
var lamps := 0.0                  ## how bright they are now, 0..1
var _env: Environment
var _sun: DirectionalLight3D
var _near: DirectionalLight3D
var _bulbs: ShaderMaterial
var _stars: ShaderMaterial
var _hills: Array[ShaderMaterial] = []
var _disc: MeshInstance3D
var _moon: MeshInstance3D
var _dust: CPUParticles3D
var _glow: OmniLight3D
var _wait := 0.0

func _init(realm: Realm, near: DirectionalLight3D) -> void:
	_near = near
	for node in realm.sky.get_children():
		if node is WorldEnvironment:
			_env = node.environment
		elif node is DirectionalLight3D and node.light_energy > 0.5:
			_sun = node
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hour="):
			fixed = float(arg.get_slice("=", 1))

func _ready() -> void:
	_outside()
	_lights()
	apply(hour())
	lamps = lamps_goal
	_shine()

static func hour() -> float:
	if fixed >= 0.0:
		return fixed
	var now := Time.get_time_dict_from_system()
	return now.hour + now.minute / 60.0 + now.second / 3600.0

static func is_night(at := hour()) -> bool: return at < 6.0 or at >= 20.0

## The row of TIMES at an hour, mixed from the two around it.
static func mix(at: float) -> Array:
	for i in TIMES.size() - 1:
		var a: Array = TIMES[i]
		var b: Array = TIMES[i + 1]
		if at >= a[0] and at <= b[0]:
			var t: float = (at - a[0]) / (b[0] - a[0])
			var out := [at]
			for k in range(1, a.size()):
				out.append(Color(a[k]).lerp(Color(b[k]), t) if a[k] is String else lerpf(a[k], b[k], t))
			return out
	return mix(0.0)

func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 20.0
		apply(hour())
	var want := lamps_goal if lamps_on else 0.0
	if not is_equal_approx(lamps, want):
		lamps = move_toward(lamps, want, delta * 2.2)
		_shine()

## The middle of the fairy lights, to be pressed.
func switch() -> Node3D:
	var spot := Node3D.new()
	spot.position = WINDOW + Vector3(0, 1.65, 0.6)
	add_child(spot)
	return spot

func apply(at: float) -> void:
	var now := mix(at)
	if _env:
		var sky: ProceduralSkyMaterial = _env.sky.sky_material
		sky.sky_top_color = now[1]
		sky.sky_horizon_color = now[2]
		sky.ground_horizon_color = now[2]
		_env.ambient_light_color = now[6]
		_env.ambient_light_energy = now[7]
	if _sun:
		_sun.light_color = now[3]
		_sun.light_energy = now[4]
		_sun.rotation_degrees.x = now[5]
	_near.light_energy = now[10]
	lamps_goal = now[8]
	var night: float = now[9]
	_stars.set_shader_parameter("tint", Color(1.0, 0.97, 0.86, night))
	_hills[0].set_shader_parameter("tint", (now[2] as Color).lerp(Color("6fae8c"), 0.55 - 0.3 * night).darkened(0.1 + 0.35 * night))
	_hills[1].set_shader_parameter("tint", (now[2] as Color).lerp(Color("4d8f78"), 0.75 - 0.3 * night).darkened(0.2 + 0.4 * night))
	# The sun crosses the window from the left in the morning to the right in the evening; then the moon does.
	var day := clampf((at - 6.0) / 13.5, 0.0, 1.0)
	_disc.visible = at > 6.0 and at < 19.5
	_disc.position = WINDOW + Vector3(lerpf(-3.4, 3.4, day), -1.2 + sin(day * PI) * 3.4, -7.0)
	var late := clampf(fposmod(at - 19.5, 24.0) / 10.5, 0.0, 1.0)
	_moon.visible = not _disc.visible
	_moon.position = WINDOW + Vector3(lerpf(-2.6, 2.8, late), 0.6 + sin(late * PI) * 1.5, -7.0)
	_dust.emitting = at > 7.0 and at < 18.0

func _shine() -> void:
	_bulbs.set_shader_parameter("glow", 0.08 + 1.1 * lamps)
	_glow.light_energy = 1.5 * lamps
	_glow.visible = lamps > 0.02

# --- What can be seen through the window ----------------------------------------------------------

func _outside() -> void:
	_stars = Toy.flat(Color.WHITE)
	var kit := LevelKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 34:
		var s := rng.randf_range(0.035, 0.085)
		var at := WINDOW + Vector3(rng.randf_range(-6.0, 6.0), rng.randf_range(-1.6, 5.0), -9.0)
		kit.quad(at + Vector3(0, s, 0), at + Vector3(s, 0, 0), at + Vector3(0, -s, 0), at + Vector3(-s, 0, 0), Color.WHITE, Vector3.BACK)
	_plain(kit.mesh(), _stars)
	for i in 2:
		var hill := LevelKit.new()
		var last := Vector2.ZERO
		for k in 25:
			var x := -9.0 + k * 0.75
			var y := 0.55 * sin(x * (0.55 + 0.2 * i) + i * 2.0) + 0.25 * sin(x * 1.7 + i) - 0.9 * i
			if k > 0:
				hill.quad(Vector3(last.x, last.y, 0), Vector3(x, y, 0), Vector3(x, -6, 0), Vector3(last.x, -6, 0), Color.WHITE, Vector3.BACK)
			last = Vector2(x, y)
		_hills.append(Toy.flat(Color.WHITE))
		_plain(hill.mesh(), _hills[i]).position = WINDOW + Vector3(0, -2.0, -6.4 + i * 0.8)
	_disc = _plain(_round(0.85), Toy.flat(Color("fff3c4")))
	_moon = _plain(_round(0.62), Toy.flat(Color("fff6dc")))
	for spot in [Vector3(-0.2, 0.15, 0.13), Vector3(0.2, -0.18, 0.18), Vector3(0.12, 0.26, 0.08)]:
		var dent := _plain(_round(spot.z), Toy.flat(Color("e6d9c0")))
		dent.reparent(_moon, false)
		dent.position = Vector3(spot.x, spot.y, 0.02)
	_dust = CPUParticles3D.new()          # specks of dust in the light that falls in
	_dust.amount = 16
	_dust.lifetime = 9.0
	_dust.preprocess = 9.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(3.4, 2.4, 2.0)
	_dust.position = WINDOW + Vector3(1.8, -0.6, 4.0)
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 0.04
	_dust.initial_velocity_max = 0.14
	_dust.spread = 180.0
	_dust.mesh = Fx.ball(0.022, Toy.shared_flat(Color("fff0cc")))
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)

static func _round(radius: float) -> Mesh:
	var kit := LevelKit.new()
	for i in 32:
		kit.tri(Vector3.ZERO, Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0) * radius, Vector3(cos(TAU * (i + 1) / 32.0), sin(TAU * (i + 1) / 32.0), 0) * radius, Color.WHITE, Vector3.BACK)
	return kit.mesh()

func _plain(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node := LevelKit.place(self, mesh)
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# --- Lamps ----------------------------------------------------------------------------------------

## Fairy lights along the top of the window, and the warmth they give.
func _lights() -> void:
	_bulbs = LevelKit.tinted(false, 0.0, 0.1).duplicate()
	var wire := LevelKit.new()
	var bulbs := LevelKit.new()
	var last := Vector3.INF
	for i in 25:
		var t := i / 24.0
		var at := WINDOW + Vector3(lerpf(-3.9, 3.9, t), 1.95 - 0.42 * absf(sin(t * PI * 3.0)), 0.62)
		if last != Vector3.INF:
			var way := at - last
			wire.at((at + last) / 2.0, Basis(Vector3.BACK, atan2(way.y, way.x))).box(Vector3(way.length() + 0.02, 0.035, 0.035), Vector3.ZERO, Color("3b5a52"), 0.005).at(Vector3.ZERO)
		if i % 2 == 0:
			bulbs.ball(0.105, at + Vector3(0, -0.12, 0), [Color("ffd98a"), Color("ff9e8a"), Color("9fe0d0"), Color("ffc7e0")][(i / 2) % 4], 9, Vector3(1, 1.25, 1))
		last = at
	wire.node(self)
	bulbs.node(self).material_override = _bulbs
	_glow = OmniLight3D.new()
	_glow.position = WINDOW + Vector3(3.4, 1.0, 3.6)
	_glow.light_color = Color("ffcf8a")
	_glow.omni_range = 15.0
	_glow.omni_attenuation = 0.9
	_glow.shadow_enabled = false
	add_child(_glow)
