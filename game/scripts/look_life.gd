class_name LookLife
extends SkeletonModifier3D
## What makes a toy seem awake: blinking, glances, changing faces and small idle habits.
## Only looks. It adds to the animation after it has played, on every PC by itself.

const HEAD := 1.55                    ## height of the eyes on a toy of regular size
const SEES := 9.0                     ## how far a toy notices others
const FAR := 34.0                     ## further from the camera nobody can tell
## A face is six groups of four, sent to the shader as they are:
## left brow, right brow (height inside, outside, arch, thickness), mouth (x, y, half width, curve),
## lips (open up, open down, slant, tongue), lids (left, right, lower, slant), blush, pupil size.
const FACES := {
	"calm": [1.775, 1.765, 0.022, 0.020, 1.775, 1.765, 0.022, 0.020, 0.0, 1.384, 0.085, 0.014, 0, 0, 0, 0, 0, 0, 0, 0, 0.30, 1.0, 0, 0],
	"happy": [1.795, 1.785, 0.045, 0.020, 1.795, 1.785, 0.045, 0.020, 0.0, 1.402, 0.108, 0.018, 0, 0.088, 0, 0, 0, 0, 0, 0, 0.55, 1.05, 0, 0],
	"grumpy": [1.715, 1.800, 0.012, 0.024, 1.715, 1.800, 0.012, 0.024, 0.0, 1.392, 0.085, -0.032, 0, 0, 0, 0, 0.16, 0.16, 0.05, 0.10, 0.20, 0.95, 0, 0],
	"surprised": [1.835, 1.825, 0.040, 0.020, 1.835, 1.825, 0.040, 0.020, 0.0, 1.376, 0.046, 0.0, 0.052, 0.058, 0, 0, 0, 0, 0, 0, 0.25, 0.92, 0, 0],
	"cheeky": [1.745, 1.775, 0.012, 0.021, 1.810, 1.815, 0.045, 0.021, 0.012, 1.380, 0.092, 0.016, 0, 0, 0.022, 1.0, 0.14, 0, 0.08, 0, 0.55, 1.0, 0, 0],
	# Passing feelings.
	"joy": [1.815, 1.795, 0.050, 0.020, 1.815, 1.795, 0.050, 0.020, 0.0, 1.408, 0.120, 0.024, 0, 0.108, 0, 0, 0.62, 0.62, 0.95, 0, 0.80, 1.1, 0, 0],
	"effort": [1.705, 1.795, 0.010, 0.025, 1.705, 1.795, 0.010, 0.025, 0.0, 1.388, 0.082, -0.006, 0.012, 0.040, 0, 0, 0.20, 0.20, 0.22, 0.12, 0.35, 0.85, 0, 0],
	"hurt": [1.790, 1.735, 0.016, 0.022, 1.790, 1.735, 0.016, 0.022, 0.0, 1.372, 0.080, -0.022, 0.020, 0.040, 0, 0, 0.94, 0.94, 0.30, 0, 0.55, 0.8, 0, 0],
	"worried": [1.822, 1.758, 0.010, 0.020, 1.822, 1.758, 0.010, 0.020, 0.0, 1.372, 0.066, -0.026, 0, 0.006, 0.006, 0, 0, 0, 0.12, 0, 0.12, 0.76, 0, 0],
	"sleepy": [1.768, 1.748, 0.024, 0.019, 1.768, 1.748, 0.024, 0.019, 0.0, 1.380, 0.052, 0.004, 0, 0.010, 0, 0, 0.55, 0.55, 0.04, 0, 0.35, 1.0, 0, 0],
	"yawn": [1.830, 1.795, 0.036, 0.019, 1.830, 1.795, 0.036, 0.019, 0.0, 1.372, 0.056, 0.0, 0.046, 0.080, 0, 0, 0.97, 0.97, 0.10, 0, 0.45, 1.0, 0, 0],
	"asleep": [1.765, 1.745, 0.020, 0.019, 1.765, 1.745, 0.020, 0.019, 0.0, 1.376, 0.046, -0.010, 0, 0.012, 0, 0, 1.0, 1.0, 0, 0, 0.30, 1.0, 0, 0],
	# Faces of emotes.
	"laugh": [1.835, 1.805, 0.055, 0.020, 1.835, 1.805, 0.055, 0.020, 0.0, 1.412, 0.132, 0.026, 0, 0.138, 0, 0.4, 0.62, 0.62, 0.95, 0, 0.95, 1.1, 0, 0],
	"cry": [1.850, 1.750, 0.008, 0.022, 1.850, 1.750, 0.008, 0.022, 0.0, 1.366, 0.092, -0.032, 0.006, 0.070, 0, 0, 0.96, 0.96, 0.25, 0, 0.80, 0.8, 0, 0],
	"angry": [1.690, 1.830, 0.0, 0.031, 1.690, 1.830, 0.0, 0.031, 0.0, 1.384, 0.098, -0.034, 0.008, 0.026, 0, 0, 0.20, 0.20, 0.14, 0.22, 0.95, 0.8, 0, 0],
	"proud": [1.725, 1.795, 0.014, 0.026, 1.840, 1.845, 0.050, 0.024, 0.014, 1.396, 0.120, 0.034, 0, 0, 0.020, 0, 0.36, 0.22, 0.22, 0, 0.65, 1.0, 0, 0],
	"curious": [1.835, 1.815, 0.034, 0.020, 1.785, 1.775, 0.030, 0.020, 0.0, 1.380, 0.050, 0.010, 0.004, 0.010, 0, 0, 0, 0, 0, 0, 0.30, 1.12, 0, 0]}
const GROUPS: Array[StringName] = [&"brow_l", &"brow_r", &"mouth", &"lips", &"lids"]
const EYES := ["dots", "round", "sleepy", "sharp", "sparkle", "button"]
## Little habits of a toy that has nothing to do -> seconds they take.
const HABITS := {"look": 3.2, "stretch": 2.6, "key": 2.8, "tap": 2.4, "bounce": 1.2, "peer": 2.4}

var watch_pointer := false            ## follows the mouse, on the workbench
var interest: Node3D                  ## looks at this for `interest_left` seconds, whatever else there is
var interest_left := 0.0
var worried := false                  ## low on health
var resting := true                   ## standing still in the idle animation
var busy := false                     ## in the middle of a move
var lying := false
var key_boost := 0.0                  ## the habit of winding its own key

var _visual: CharacterVisual
var _paint: ShaderMaterial
var _tall := 1.0
var _base: PackedFloat32Array         # the face it was made with
var _now: PackedFloat32Array          # the face as painted
var _goal: PackedFloat32Array
var _lid := 0.0                       # sleepy eyes hang a little
var _slant := 0.0
var _feeling := ""
var _feeling_left := 0.0
var _blink := 0.0                     # seconds left of a blink
var _next_blink := 1.0
var _again := false
var _shut := 0.0
var _still := 0.0                     # seconds without anything to do
var _habit := ""
var _habit_time := 0.0
var _habit_weight := 0.0
var _next_habit := 5.0
var _scan := 0.0
var _awake := true                    # near enough to matter
var _target: CharacterVisual
var _glance := Vector2.ZERO           # yaw, pitch when nothing is worth a look
var _next_glance := 1.0
var _head := Vector2.ZERO
var _eyes := Vector2.ZERO
var _sent_eyes := Vector4(9, 0, 0, 0)
var _pointer := Vector2.ZERO
var _pointer_still := 99.0
var _breath := randf() * TAU
var _apart := 0.0                     # how much further out the arms of a wide handmade toy hang, clear of its belly
var _screen := VisibleOnScreenNotifier3D.new()
var _bones := {}

func _init(visual: CharacterVisual, paint: ShaderMaterial, look: Dictionary) -> void:
	_visual = visual
	_paint = paint
	_tall = LookBody.tall(look)
	if LookParts.crafted:
		_apart = maxf(LookBody.wide(look) - 1.0, 0.0) * 0.16
	_base = PackedFloat32Array(FACES[look.mood])
	_goal = _base
	_now = _base.duplicate()
	_lid = 0.44 if look.eyes == "sleepy" else 0.0
	_slant = 0.34 if look.eyes == "sharp" else 0.0
	if LookParts.crafted:         # there the shape of the eye says it already
		_lid = 0.0
		_slant = 0.0
	paint.set_shader_parameter("eye_kind", EYES.find(look.eyes))
	paint.set_shader_parameter("stubble", 1.0 if look.beard == "stubble" else 0.0)
	_next_blink = randf_range(0.6, 3.5)
	_next_habit = randf_range(5.0, 11.0)
	_scan = randf() * 0.4
	_screen.aabb = AABB(Vector3(-1.2, 0, -1.2), Vector3(2.4, 3.2, 2.4))
	add_child(_screen)

func _ready() -> void:
	var skeleton := get_skeleton()
	for bone in ["head", "chest", "upperarm.l", "upperarm.r", "lowerarm.r", "lowerarm.l", "foot.r", "hand.l", "hand.r", "upperleg.l", "upperleg.r", "lowerleg.l", "lowerleg.r", "spine", "wrist.l", "wrist.r"]:
		_bones[bone] = skeleton.find_bone(bone)
	_send(true)

## Shows a feeling for a while: joy, effort, hurt, worried, sleepy, yawn, curious, surprised...
func feel(feeling: String, seconds := 1.0) -> void:
	_feeling = feeling
	_feeling_left = seconds

## This face from now on, for a photograph.
func keep_face(face: String) -> void:
	_base = PackedFloat32Array(FACES[face])
	_now = _base.duplicate()
	_next_blink = 99.0

## Anything that happens ends a habit and wakes the toy up.
func stir() -> void:
	_still = 0.0
	_next_habit = randf_range(5.0, 11.0)

## Can a player tell whether this toy is alive right now?
func seen() -> bool: return _awake and _screen.is_on_screen()

func _process_modification_with_delta(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.45
		_look_around()
	if seen():
		live(minf(delta, 0.1))

func live(delta: float) -> void:
	if resting and not busy:
		_still += delta
	else:
		stir()
	_do_habit(delta)
	_aim(delta)
	if _visual.emote:
		_visual.emote.pose(self)
	_make_face(delta)
	_send(false)

# --- The face --------------------------------------------------------------------------

func _make_face(delta: float) -> void:
	_feeling_left -= delta
	if lying:
		_goal = _faces("asleep")
	elif _visual.emote and not _visual.emote.ending():
		_goal = _faces(_visual.emote.face)
	elif _feeling_left > 0.0:
		_goal = _faces(_feeling)
	elif worried:
		_goal = _faces("worried")
	elif _still > 38.0:
		_goal = _faces("sleepy")
	else:
		_goal = _base
	var fast := 1.0 - exp(-16.0 * delta)
	for i in _now.size():
		_now[i] = lerpf(_now[i], _goal[i], fast)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.17
		_again = not _again and randf() < 0.18          # now and then a double blink
		_next_blink = 0.26 if _again else randf_range(1.8, 5.6)
	_blink = maxf(_blink - delta, 0.0)
	_shut = sin(PI * clampf(_blink / 0.17, 0.0, 1.0))

static var _packed := {}
static func _faces(feeling: String) -> PackedFloat32Array:
	if not _packed.has(feeling):
		_packed[feeling] = PackedFloat32Array(FACES[feeling])
	return _packed[feeling]

var _sent: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _sent_blush := -1.0

## Tells the shader only what changed.
func _send(all: bool) -> void:
	for g in 5:
		var at := g * 4
		var value := Vector4(_now[at], _now[at + 1], _now[at + 2], _now[at + 3])
		if g == 4:
			value.x = maxf(maxf(value.x, _lid), _shut)
			value.y = maxf(maxf(value.y, _lid), _shut)
			value.z *= 1.0 - _shut * 0.6
			value.w += _slant
		if all or not value.is_equal_approx(_sent[g]) and (value - _sent[g]).length_squared() > 0.0000006:
			_sent[g] = value
			_paint.set_shader_parameter(GROUPS[g], value)
	var look := Vector4(_eyes.x, _eyes.y, _now[21], 0)
	if all or (look - _sent_eyes).length_squared() > 0.0002:
		_sent_eyes = look
		_paint.set_shader_parameter(&"gaze", look)
	if absf(_now[20] - _sent_blush) > 0.01:
		_sent_blush = _now[20]
		_paint.set_shader_parameter(&"blush", _sent_blush)

# --- Where it looks ----------------------------------------------------------------------

## A few times a second: is the camera near, and who is worth a look?
func _look_around() -> void:
	_target = null
	var camera := _visual.get_viewport().get_camera_3d() if _visual.is_inside_tree() else null
	_awake = camera != null and (camera.projection == Camera3D.PROJECTION_ORTHOGONAL or camera.global_position.distance_squared_to(_visual.global_position) < FAR * FAR)
	if not _awake or watch_pointer:
		return
	var best := SEES * SEES
	for other in CharacterVisual.around:
		if other == _visual or not other.is_visible_in_tree() or other.get_viewport() != _visual.get_viewport():
			continue
		var gap := other.global_position - _visual.global_position
		var far := gap.length_squared() * (2.2 if other.life else 1.0)       # foes matter more than friends
		if far < best and far > 0.2 and (_visual.global_basis.z).dot(gap.normalized()) > -0.15:
			best = far
			_target = other

func _aim(delta: float) -> void:
	var want := _glance
	_next_glance -= delta
	if _next_glance <= 0.0:
		_next_glance = randf_range(1.4, 4.2)
		_glance = Vector2(randf_range(-0.5, 0.5), randf_range(-0.12, 0.16)) if randf() < 0.55 else Vector2.ZERO
	interest_left -= delta
	if interest_left > 0.0 and is_instance_valid(interest) and interest.is_inside_tree():
		want = _toward(interest.global_position + Vector3.UP * (1.1 if interest is CharacterVisual else 0.3))
	elif watch_pointer:
		want = _to_pointer(delta)
	elif is_instance_valid(_target) and _target.is_inside_tree():
		want = _toward(_target.global_position + Vector3.UP * 1.1)
	if _habit == "look":
		want = Vector2(sin(_habit_time * 2.6) * 0.95, 0.05)
	elif _habit == "key":
		want = Vector2(-0.95, -0.1)
	var share := 0.0 if lying else (0.2 if busy else (1.0 if resting else 0.45))
	var turn := Vector2(clampf(want.x * 0.62, -0.62, 0.62), clampf(want.y * 0.6, -0.26, 0.30)) * share
	_head = _head.lerp(turn, 1.0 - exp(-6.5 * delta))
	var rest := want - _head
	_eyes = _eyes.lerp(Vector2(clampf(rest.x / 0.42, -1.0, 1.0), clampf(rest.y / 0.34, -1.0, 1.0)), 1.0 - exp(-22.0 * delta))
	_breath += delta * (1.9 if _still < 38.0 else 1.2)
	if _apart > 0.0 and _visual.emote == null:         # an emote puts the hands where it wants them
		nudge("upperarm.l", Vector3(_apart, 0, 0))
		nudge("upperarm.r", Vector3(-_apart, 0, 0))
	var nod := 0.10 if _goal == _faces("sleepy") else 0.0
	_turn("chest", Vector3.RIGHT, sin(_breath) * 0.016)
	_turn("head", Vector3.UP, _head.x)
	_turn("head", Vector3.RIGHT.rotated(Vector3.UP, _head.x), -_head.y - sin(_breath - 0.6) * 0.014 + nod * (0.6 + 0.4 * sin(_breath * 0.5)))
	_turn("head", Vector3.BACK, -_head.x * 0.10)

## The angles to a spot, or straight ahead when it is behind the toy.
func _toward(spot: Vector3) -> Vector2:
	var way := _visual.global_basis.orthonormalized().inverse() * (spot - _visual.global_position - Vector3.UP * HEAD * _tall * _visual.scale.y)
	var yaw := atan2(way.x, way.z)
	return Vector2(yaw, atan2(way.y, Vector2(way.x, way.z).length())) if absf(yaw) < 2.0 else Vector2.ZERO

## Follows the mouse; when it rests, looks out at you and around.
func _to_pointer(delta: float) -> Vector2:
	var view := _visual.get_viewport()
	var camera := view.get_camera_3d()
	if camera == null:
		return Vector2.ZERO
	var at := view.get_mouse_position()
	_pointer_still = 0.0 if at.distance_squared_to(_pointer) > 9.0 else _pointer_still + delta
	_pointer = at
	var eye := _visual.global_position + Vector3.UP * HEAD * _tall
	if _pointer_still > 3.5:
		return _toward(camera.global_position) * 0.8 + _glance
	return _toward(camera.project_position(at, camera.global_position.distance_to(eye) * 0.62))

# --- Habits ------------------------------------------------------------------------------

func _do_habit(delta: float) -> void:
	key_boost = 0.0
	if _habit == "":
		if _still > _next_habit and not worried:
			start(HABITS.keys().pick_random())
		return
	_habit_time += delta
	var length: float = HABITS[_habit]
	var over := _still <= 0.0 or _habit_time > length - 0.45
	_habit_weight = move_toward(_habit_weight, 0.0 if over else 1.0, delta * (7.0 if _still <= 0.0 else 2.6))
	if over and _habit_weight <= 0.0:
		_habit = ""
		_next_habit = _still + randf_range(4.5, 11.0)
		return
	var w := smoothstep(0.0, 1.0, _habit_weight)
	match _habit:
		"stretch":
			_turn("upperarm.l", Vector3.BACK, 2.0 * w)
			_turn("upperarm.r", Vector3.BACK, -0.9 * w)
			_turn("chest", Vector3.RIGHT, -0.13 * w)
			_turn("head", Vector3.RIGHT, -0.16 * w)
		"key":
			_turn("chest", Vector3.UP, -0.30 * w)
			_turn("upperarm.r", Vector3.RIGHT, 1.15 * w)
			_turn("lowerarm.r", Vector3.RIGHT, (0.35 + 0.12 * sin(_habit_time * 9.0)) * w)
			key_boost = 9.0 * w
		"tap":
			_turn("foot.r", Vector3.RIGHT, -0.42 * maxf(sin(_habit_time * 10.0), 0.0) * w)
			_turn("head", Vector3.BACK, 0.09 * w)
		"bounce":
			_turn("head", Vector3.BACK, 0.13 * sin(_habit_time * 8.0) * w)
		"peer":
			_turn("chest", Vector3.RIGHT, 0.17 * w)
			_turn("head", Vector3.RIGHT, -0.10 * w)

func start(habit: String) -> void:
	_habit = habit
	_habit_time = 0.0
	match habit:
		"stretch": feel("yawn", 1.9)
		"bounce":
			feel("joy", 1.2)
			_visual.squash(-0.5)
		"peer": feel("curious", 2.0)

## For emotes: turns a bone.
func bend(bone: String, axis: Vector3, angle: float) -> void: _turn(bone, axis, angle)

## Where a joint is right now, inside the toy.
func joint(bone: String) -> Vector3: return get_skeleton().get_bone_global_pose(_bones[bone]).origin

## How far a bone went from its place at rest, for things that move along with it.
func moved(bone: String) -> Transform3D:
	return get_skeleton().get_bone_global_pose(_bones[bone]) * get_skeleton().get_bone_global_rest(_bones[bone]).affine_inverse()

## The middle of a mitt.
func palm(side: String) -> Vector3:
	var at := (LookSpace.PALM_NEW if LookParts.crafted else LookSpace.PALM) * Vector3(1.0 if side == "l" else -1.0, 1, 1)
	return moved("hand." + side) * (get_skeleton().get_bone_global_rest(_bones["hand." + side]).origin + at)

## Shifts a joint; shoulders do that when they shrug.
func nudge(bone: String, by: Vector3) -> void:
	var skeleton := get_skeleton()
	var id: int = _bones[bone]
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(id)).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_position(id, skeleton.get_bone_pose_position(id) + parent.inverse() * by)

## Lines the mitt up with the arm, as if it held nothing.
func straighten(side: String, weight: float) -> void:
	var skeleton := get_skeleton()
	for bone in ["wrist.", "hand."]:
		var id: int = _bones[bone + side]
		skeleton.set_bone_pose_rotation(id, skeleton.get_bone_pose_rotation(id).slerp(skeleton.get_bone_rest(id).basis.get_rotation_quaternion(), weight))

## Bends an arm so that its elbow and the middle of its mitt are at these places.
func reach(side: String, elbow: Vector3, hand: Vector3) -> void:
	_swing("upperarm." + side, joint("lowerarm." + side), elbow)
	_swing("lowerarm." + side, palm(side), hand)

## Turns a bone so that something it carries comes to lie towards another place.
func _swing(bone: String, from: Vector3, to: Vector3) -> void:
	var here := joint(bone)
	var a := (from - here).normalized()
	var b := (to - here).normalized()
	if a.dot(b) < 0.999999:
		var axis := a.cross(b)
		if axis.length_squared() < 0.0000001:
			axis = Vector3.UP
		_turn(bone, axis.normalized(), a.angle_to(b))

## A place near a bone, in the world.
func near(bone: String, off: Vector3) -> Vector3:
	return get_skeleton().global_transform * (get_skeleton().get_bone_global_pose(_bones[bone]).origin + off)

## Turns a bone around an axis of the whole toy, on top of its animation.
func _turn(bone: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005:
		return
	var skeleton := get_skeleton()
	var id: int = _bones[bone]
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(id)).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(id, parent.inverse() * Quaternion(axis, angle) * parent * skeleton.get_bone_pose_rotation(id))
