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
## In a boss fight it also goes sideways and back, so that the boss's face can be seen; see _room_for_face().
const SPARE := 0.035      ## a little air, for a boss that sways
const LOW := 0.86         ## your own toy stays above this, away from the buttons
const SIDE := 0.05        ## to the left and right
const MOST := Vector2(6.0, 6.0)      ## never further than this sideways and up: the fight stays readable
const BACK := {"auto": 0.11, "near": 0.0, "wide": 0.36}      ## "cam_boss": and this much further away. 0.11 leaves your toy at 90 % of its size
const TALL := 0.07          ## a giant may push it back this much further, or its face would be behind its own bar
const TALL_FROM := 6.0      ## metres up to the top of the face, all of it a metre later

var target: Player
var pull_back := 0.0      ## extra distance, for things too big for the normal view
var _pulled := 0.0
var _room := 0.0          ## see step_back()
var _boss: Node3D         ## while it stands far up the screen, the picture slides down to show its face
var _boss_tall := 0.0
var _slide := 0.0
var _face: FilmBody       ## of a boss that fights, and where its face is above the spot it stands on
var _face_box := AABB()
var _shift := Vector3.ZERO      ## how far the camera has moved for it: right, up, back
var _count := 0
var _guest: Node3D        ## the same for something big that only visits; see step_back()
var _guest_tall := 0.0
var _focus := Vector3.ZERO
var _last := Vector3.ZERO
var _lead := Vector3.ZERO
var _shake := 0.0
var _sways := true        ## these five come from the settings
var _ahead := 1.0
var _follows := 8.0
var _back := 0.11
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
	_back = BACK[Settings.get_value("cam_boss")]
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
	_face = FilmBody.new([boss], true) if boss is Enemy else null
	_face_box = AABB(Vector3(-1, tall * 0.6, -1), Vector3(2, tall * 0.4, 2))

func forget_boss() -> void:
	_boss = null
	_face = null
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
	var frames_face := _back > 0.0 and _face != null
	_slide = lerpf(_slide, maxf(0.0 if frames_face else _slide_for(_boss, _boss_tall), _slide_for(_guest, _guest_tall)), 1.0 - exp(-3.0 * delta))
	_shift = _shift.lerp(_room_for_face() if frames_face else Vector3.ZERO, 1.0 - exp(-4.5 * delta))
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

## Where the face is above the spot the boss stands on. A jump or a dive doesn't count, and it changes slowly,
## so the camera doesn't nod along.
func _measure() -> void:
	var parts: Array = _face.now() if _boss.is_visible_in_tree() else []
	if parts.is_empty():
		return
	var box: AABB = parts[0][3]
	for part in parts:
		box = box.merge(part[3])
	box.position -= _boss.global_position * Vector3(1, 0, 1)
	var toy: Variant = _boss.get("visual")
	if toy is Node3D:
		box.position.y -= toy.position.y
	if box.end.y > 1.0:
		_face_box = AABB(_face_box.position.lerp(box.position, 0.15), _face_box.size.lerp(box.size, 0.15))

## Right, up and back: what it takes to show the boss's face under its health bar, with your own toy still in the picture.
func _room_for_face() -> Vector3:
	if _intro > 0.05 or not target or not is_instance_valid(_boss):
		return Vector3.ZERO
	_count += 1
	if _count % 8 == 0:
		_measure()
	var there := Transform3D(Basis(), _boss.global_position * Vector3(1, 0, 1))
	var me := Transform3D(Basis(), _focus)
	var toy := AABB(Vector3(-0.8, 0, -0.8), Vector3(1.6, 2.4, 1.6))
	var parts := [[there, _face_box, true, there * _face_box], [me, toy, true, me * toy]]
	var screen := get_viewport().get_visible_rect().size
	var free := Rect2(screen.x * SIDE, screen.y * BAR, screen.x * (1.0 - 2.0 * SIDE), screen.y * (LOW - BAR))
	var from := _focus + Vector3.UP * 1.1 + basis.z * _distance()
	var view := [from, _focus + Vector3.UP * 1.1, FOV]
	var most := Vector3(MOST.x, MOST.y, _distance() * (_back + clampf(_face_box.end.y - TALL_FROM, 0.0, 1.0) * TALL if _back > 0.0 else 0.0))
	var move := FilmFrame.fit(view, parts, free, screen, SPARE)
	if move == move.clamp(-most, most):
		return move
	# Too far apart for one picture: your own toy comes first.
	return FilmFrame.fit(view, parts.slice(-1), free, screen, 0.0, move.clamp(-most, most))

func _distance() -> float:
	var idle_zoom := smoothstep(4.0, 9.0, _still) * 4.0 * float(_sways)
	return DISTANCE - _kick - idle_zoom + _intro * 48.0 + _step + _pulled + _room

func _place() -> void:
	var distance := _distance() + _shift.z
	fov = FOV
	rotation = Vector3(PITCH - _intro * 0.35, YAW + _intro * 0.9, _roll)
	position = _focus + Vector3.UP * 1.1 + basis.z * distance + basis.x * _shift.x + basis.y * (maxf(maxf(_slide, _shift.y), _room * 0.22) + minf(_shift.y, 0.0))
	_lens.dof_blur_far_distance = distance + 6.5
	_lens.dof_blur_near_distance = maxf(distance - 6.0, 0.5)
	if _shake > 0.0:
		position += (basis.x * randf_range(-1, 1) + basis.y * randf_range(-1, 1)) * _shake
