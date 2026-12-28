class_name HudBoss
extends Control
## The boss's spring: a long tin tube that unwinds as you hit it. White shows what the last
## hits took, and two notches show where it changes its tricks.

const LONG := 500.0
var long := LONG:           ## shorter where the screen has no room
	set(value):
		if value != long:
			long = value
			_tin.queue_redraw()
			_marks.queue_redraw()
const THICK := 24.0
var _name := ""
var _part := 1.0
var _trail := 1.0
var _hold := 0.0
var _shake := 0.0
var _turn := 0.0
var active := false
var _tin := Control.new()     ## the tube and the name, drawn once
var _marks := Control.new()   ## the notches, over the spring
var _spring := Control.new()
var _passed := -1             ## how many notches are behind it
var _wait := 0.0
var _notches: Array = [0.66, 0.33]     ## where its phases end

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position.y = -120
	visible = false
	for part in [[_tin, _draw_tin], [_spring, _draw_spring], [_marks, _draw_marks]]:
		part[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
		part[0].draw.connect(part[1])
		add_child(part[0])

func show_boss(boss: Enemy) -> void:
	var alive := boss != null and not boss.is_dead()
	if alive != active:
		active = alive
		if alive:
			visible = true
			_name = tr(boss.data.name)
			_tin.queue_redraw()
			_marks.queue_redraw()
			_part = 0.0
			_trail = 0.0
		var tw := create_tween()
		if not alive:
			_part = 0.0
			tw.tween_interval(1.2)
		tw.tween_property(self, "position:y", 0.0 if alive else -120.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT if alive else Tween.EASE_IN)
		if not alive:
			tw.tween_callback(hide)
	if alive:
		_notches = boss.get("marks") if boss.get("marks") else [0.66, 0.33]
		var part := clampf(boss.hp / maxf(boss.max_hp, 1.0), 0.0, 1.0)
		if part < _part - 0.001:
			_shake = 1.0
			_hold = 0.5
		_part = move_toward(_part, part, get_process_delta_time() * 0.9) if part > _part else part

func _process(delta: float) -> void:
	if not visible:
		return
	_hold -= delta
	if _trail < _part:
		_trail = _part
	elif _hold <= 0.0:
		_trail = move_toward(_trail, _part, delta * 0.35)
	_shake = move_toward(_shake, 0.0, delta * 4.0)
	_turn += delta * (1.0 + _shake * 8.0)
	var jolt := Vector2(sin(_shake * 30.0) * 5.0 * _shake, 0)
	for part: Control in [_tin, _marks, _spring]: part.position = jolt
	var passed := _notches.filter(func(n): return _part <= n).size()
	if passed != _passed:
		_passed = passed
		_marks.queue_redraw()
	# Thirty times a second is smooth enough for a slow spring.
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.03
		_spring.queue_redraw()

func _tube() -> Rect2: return Rect2(Vector2(-long / 2.0, 45), Vector2(long, THICK))

func _draw_tin() -> void:
	var ci := _tin.get_canvas_item()
	var tube := _tube()
	HudArt.begin(ci)
	HudArt.enamel(ci, HudArt.rounded(tube.grow(5), 14), Color("8fa3b8"), 4, 4)
	HudArt.fill(ci, HudArt.rounded(tube, 9), Color("4a2a4e"))
	HudArt.text(_tin, _name, Vector2(0, 21), 27, Color("ffe2a8"))
	HudArt.end()

func _draw_spring() -> void:
	var ci := _spring.get_canvas_item()
	var tube := _tube()
	HudArt.begin(ci)
	_draw_key(ci, Vector2(tube.end.x + 12, tube.get_center().y))
	_fill_to(ci, tube, _trail, Color("fff0c0"))
	_fill_to(ci, tube, _part, Color("f0415a"))
	if _part > 0.03:
		# Coils of the spring, winding toward the key. Each is a slanted band, cut off at both ends.
		var from := tube.position.x + 5.0
		var to := tube.position.x + tube.size.x * _part - 5.0
		var x := from - 26.0 + fposmod(_turn * 6.0, 26.0)
		while x < to:
			var band := PackedVector2Array([Vector2(clampf(x, from, to), tube.end.y), Vector2(clampf(x + 9.0, from, to), tube.end.y), Vector2(clampf(x + 21.0, from, to), tube.position.y), Vector2(clampf(x + 12.0, from, to), tube.position.y)])
			if band[1].x > band[0].x + 0.5 or band[2].x > band[3].x + 0.5: HudArt.fill(ci, band, Color("ff7a80"))
			x += 26.0
		HudArt.bar(ci, Vector2(from, tube.position.y + 6.0), Vector2(maxf(to, from + 1.0), tube.position.y + 6.0), 4.0, Color(1, 1, 1, 0.45))
	HudArt.end()

func _draw_marks() -> void:
	var ci := _marks.get_canvas_item()
	var tube := _tube()
	HudArt.begin(ci)
	for notch: float in _notches:
		var x: float = tube.position.x + long * notch
		HudArt.bar(ci, Vector2(x, tube.position.y - 5), Vector2(x, tube.end.y + 5), 5.0, UiKit.INK)
		var tip := HudArt.moved(PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(0, 10)]), Vector2(x, tube.position.y - 9))
		HudArt.fill(ci, HudArt.grown(tip, 3), UiKit.INK)
		HudArt.fill(ci, tip, UiKit.GOLD if _part > notch else Color("8a6a80"))
	HudArt.end()

## The key in its end turns all the time, faster when hit.
func _draw_key(ci: RID, at: Vector2) -> void:
	var squeeze := cos(_turn * 2.0)
	HudArt.fill(ci, HudArt.rounded(Rect2(at + Vector2(-6, -7), Vector2(24, 14)), 4), UiKit.INK)
	HudArt.fill(ci, HudArt.rounded(Rect2(at + Vector2(-6, -4), Vector2(22, 8)), 2), UiKit.GOLD)
	for side: float in [-1.0, 1.0]:
		var lobe := HudArt.ellipse(at + Vector2(26, side * 14.0 * squeeze), 10, 3.0 + 9.0 * absf(squeeze), 24)
		HudArt.fill(ci, HudArt.grown(lobe, 3.5), UiKit.INK)
		HudArt.fill(ci, lobe, UiKit.GOLD if side * squeeze > 0 else UiKit.GOLD.darkened(0.2))
		HudArt.fill(ci, HudArt.ellipse(at + Vector2(26, side * 14.0 * squeeze), 4, 1.0 + 3.5 * absf(squeeze), 16), UiKit.INK)

func _fill_to(ci: RID, tube: Rect2, part: float, color: Color) -> void:
	if part > 0.004:
		tube.size.x = maxf(tube.size.x * part, 4.0)
		HudArt.fill(ci, HudArt.rounded(tube, 9), color)
