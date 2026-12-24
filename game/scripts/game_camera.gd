class_name GameCamera
extends Camera3D
## A lively diorama camera: fixed angle, miniature-style blur, and a bit of personality.

const YAW := PI / 4.0
const PITCH := deg_to_rad(-41.0)
const DISTANCE := 17.5
const FOV := 38.0
const STEPS := {"near": -3.0, "normal": 0.0, "far": 4.0}     ## metres the setting "cam_far" adds
const FOLLOWS := {"soft": 8.0, "tight": 24.0}                ## "cam_follow": how fast it catches up
const BAR := 0.15         ## the boss's health bar covers this share of the screen, from the top
const SLIDE := 3.6        ## never further than this, or your own toy would sit too low

var target: Player
var pull_back := 0.0      ## extra distance, for things too big for the normal view
var _pulled := 0.0
var _room := 0.0          ## see step_back()
var _boss: Node3D         ## while it stands far up the screen, the picture slides down to show its face
var _boss_tall := 0.0
var _slide := 0.0
var _guest: Node3D        ## the same for something big that only visits; see step_back()
var _guest_tall := 0.0
var _focus := Vector3.ZERO
var _last := Vector3.ZERO
var _lead := Vector3.ZERO
var _shake := 0.0
var _sways := true        ## these four come from the settings
var _ahead := 1.0
var _follows := 8.0
var _stands := 0.0        ## how much further away than usual
var _step := 0.0          ## on its way there
var _kick := 0.0          # zoom punch, springs back
var _kick_speed := 0.0
var _roll := 0.0
var _still := 0.0
var _intro := 1.0         # 1 = far outside the globe, 0 = in play
var _lens := CameraAttributesPractical.new()

func _ready() -> void:
	far = 300.0
	_lens.dof_blur_far_transition = 9.0
	_lens.dof_blur_near_transition = 5.0
	_lens.dof_blur_amount = 0.075
	attributes = _lens
	Settings.changed.connect(_read_settings)
	_read_settings()
	_step = _stands
	snap()

func _read_settings() -> void:
	_sways = Settings.get_value("cam_sway")
	_ahead = Settings.get_value("cam_lead")
	_follows = FOLLOWS[Settings.get_value("cam_follow")]
	_stands = STEPS[Settings.get_value("cam_far")]
	_lens.dof_blur_far_enabled = Settings.get_value("blur")
	_lens.dof_blur_near_enabled = Settings.get_value("blur")

func snap() -> void:
	if target:
		_focus = target.global_position
		_last = _focus
	_place()

## Waits high above, where the island looks like a toy in a globe.
func far_out() -> void:
	_intro = 1.0

## Falls out of the sky and lands with a small overshoot.
func swoop(seconds := 1.5) -> void:
	_intro = 1.0
	var tw := create_tween()
	tw.tween_property(self, "_intro", 0.16, seconds * 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_intro", 0.0, seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## A boss needs more room on screen, and its face must not hide behind its own health bar.
func watch_boss(boss: Node3D, tall: float, extra: float) -> void:
	_boss = boss
	_boss_tall = tall
	pull_back = extra

func forget_boss() -> void:
	_boss = null
	pull_back = 0.0

## Makes room for a moment for something big behind the party, and keeps its head in the picture.
func step_back(extra: float, seconds: float, guest: Node3D = null, tall := 0.0) -> void:
	_guest = guest
	_guest_tall = tall
	var tw := create_tween()
	tw.tween_property(self, "_room", extra, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(maxf(seconds - 0.6, 0.0))
	tw.tween_property(self, "_room", 0.0, 0.9).set_trans(Tween.TRANS_SINE)

func shake(amount: float) -> void:
	if Cinema.is_on():
		Cinema.running.shake(amount * Settings.get_value("shake"))
	_shake = maxf(_shake, amount * Settings.get_value("shake"))
	if amount >= 0.12:
		Rumble.buzz(amount * 1.8, 0.12 + amount * 0.4)

func punch(amount: float) -> void:
	if _sways:
		_kick_speed += amount

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if target:
		var pos := target.global_position
		var speed := (pos - _last) / maxf(delta, 0.001)
		speed.y = 0
		_last = pos
		if speed.length() > 25.0:
			speed = Vector3.ZERO
		_still = _still + delta if speed.length() < 0.3 else 0.0
		# Look a little ahead of where you run, and toward where you point.
		var want := (speed * 0.2 + target.aim_hint * 1.1) * _ahead
		_lead = _lead.lerp(want, 1.0 - exp(-3.0 * delta))
		pos.y = maxf(pos.y, -2.5)
		_focus = _focus.lerp(pos + _lead, 1.0 - exp(-_follows * delta))
		var sideways := speed.dot(Vector3.RIGHT.rotated(Vector3.UP, YAW))
		_roll = lerpf(_roll, -sideways * 0.0042 * float(_sways), 1.0 - exp(-4.0 * delta))
		RenderingServer.global_shader_parameter_set("hero_pos", target.global_position)
	_pulled = lerpf(_pulled, pull_back, 1.0 - exp(-2.0 * delta))
	_slide = lerpf(_slide, maxf(_slide_for(_boss, _boss_tall), _slide_for(_guest, _guest_tall)), 1.0 - exp(-3.0 * delta))
	_step = lerpf(_step, _stands, 1.0 - exp(-4.0 * delta))
	_kick_speed += (-_kick * 260.0 - _kick_speed * 20.0) * delta
	_kick += _kick_speed * delta
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	if not Cinema.is_on():      # a film bends the world around its own middle
		RenderingServer.global_shader_parameter_set("bend_center", _focus)
	_place()

## How far the camera moves up, in metres, so the top of something big stays under the bar.
func _slide_for(what: Variant, tall: float) -> float:
	if not is_instance_valid(what) or _intro > 0.05:
		return 0.0
	var top: Vector3 = what.global_position * Vector3(1, 0, 1) + Vector3.UP * tall
	top.y -= Toy.drop(top, _focus)
	var from_middle := (top - (_focus + Vector3.UP * 1.1)).dot(basis.y)
	var depth := maxf((position - top).dot(basis.z), 1.0)
	var half := depth * tan(deg_to_rad(FOV) / 2.0)
	return clampf(from_middle - half * (1.0 - 2.0 * BAR), 0.0, SLIDE)

func _place() -> void:
	var idle_zoom := smoothstep(4.0, 9.0, _still) * 4.0 * float(_sways)
	var distance := DISTANCE - _kick - idle_zoom + _intro * 48.0 + _step + _pulled + _room
	fov = FOV
	rotation = Vector3(PITCH - _intro * 0.35, YAW + _intro * 0.9, _roll)
	position = _focus + Vector3.UP * 1.1 + basis.z * distance + basis.y * maxf(_slide, _room * 0.22)
	_lens.dof_blur_far_distance = distance + 6.5
	_lens.dof_blur_near_distance = maxf(distance - 6.0, 0.5)
	if _shake > 0.0:
		position += (basis.x * randf_range(-1, 1) + basis.y * randf_range(-1, 1)) * _shake
