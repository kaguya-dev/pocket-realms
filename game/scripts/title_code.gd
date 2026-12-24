class_name TitleCode
extends Node
## The secret of the title screen: wind it up with two full turns, right, down, left, up and again.
## With arrow keys, the D-pad or a stick; or draw two circles with the mouse or a finger.

const TURNS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const PATIENCE := 1.6          ## seconds between two steps
const STEP := 14.0             ## pixels before a line counts as going somewhere
const KEYS := {"ui_right": Vector2i.RIGHT, "ui_down": Vector2i.DOWN, "ui_left": Vector2i.LEFT, "ui_up": Vector2i.UP}

var _globe: Node3D
var _may: Callable
var _step := 0
var _left := 0.0
var _stick := Vector2i.ZERO
var _from := Vector2.INF       # the last corner of the line being drawn
var _way := Vector2.ZERO
var _around := 0.0             # how far it has gone round, clockwise

func _init(globe: Node3D, may: Callable) -> void:
	_globe = globe
	_may = may

func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_step = 0

func _input(event: InputEvent) -> void:
	if not _may.call():
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var at := Vector2(Input.get_joy_axis(event.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(event.device, JOY_AXIS_LEFT_Y))
		var now := Vector2i.ZERO if at.length() < 0.55 else Vector2i(signi(int(signf(at.x))), 0) if absf(at.x) > absf(at.y) else Vector2i(0, signi(int(signf(at.y))))
		if now != _stick:
			_stick = now
			if now != Vector2i.ZERO:
				turn(now)
	elif event is InputEventKey or event is InputEventJoypadButton:
		for action in KEYS:
			if event.is_action_pressed(action):
				turn(KEYS[action])
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventScreenTouch:
		_from = event.position if event.pressed else Vector2.INF
		_way = Vector2.ZERO
		_around = 0.0
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and _from.is_finite():
		draw_to(event.position)

func turn(way: Vector2i) -> void:
	_step = _step + 1 if way == TURNS[_step % 4] else 1 if way == TURNS[0] else 0
	_left = PATIENCE
	if _step == 8:
		_step = 0
		_wound()

func draw_to(at: Vector2) -> void:
	if at.distance_to(_from) < STEP:
		return
	var way := (at - _from).normalized()
	if _way != Vector2.ZERO:
		_around = maxf(_around + _way.angle_to(way), 0.0)      # the screen counts clockwise as plus
	_way = way
	_from = at
	if _around > TAU * 1.9:
		_around = 0.0
		_wound()

func _wound() -> void:
	Sound.play("item_rare")
	if _globe:
		var last := [0.0]
		_globe.create_tween().tween_method(func(a: float):
			_globe.rotate_y(a - last[0])
			last[0] = a, 0.0, TAU * 2.0, 3.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if Profile.has_character():
		Stickers.find("r_title")
