class_name HudBoss
extends Control
## The boss's spring: a long tin tube that unwinds as you hit it. White shows what the last
## hits took, and two notches show where it changes its tricks.

const LONG := 500.0
var long := LONG            ## shorter where the screen has no room
const THICK := 24.0
var _name := ""
var _part := 1.0
var _trail := 1.0
var _hold := 0.0
var _shake := 0.0
var _turn := 0.0
var active := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position.y = -120
	visible = false

func show_boss(boss: Enemy) -> void:
	var alive := boss != null and not boss.is_dead()
	if alive != active:
		active = alive
		if alive:
			visible = true
			_name = tr(boss.data.name)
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
	queue_redraw()

func _draw() -> void:
	var ci := get_canvas_item()
	var jolt := Vector2(sin(_shake * 30.0) * 5.0 * _shake, 0)
	var tube := Rect2(Vector2(-long / 2.0, 45) + jolt, Vector2(long, THICK))
	_draw_key(ci, Vector2(tube.end.x + 12, tube.get_center().y))
	HudArt.enamel(ci, HudArt.rounded(tube.grow(5), 14), Color("8fa3b8"), 4, 4)
	HudArt.fill(ci, HudArt.rounded(tube, 9), Color("4a2a4e"))
	_fill_to(ci, tube, _trail, Color("fff0c0"))
	_fill_to(ci, tube, _part, Color("f0415a"))
	if _part > 0.03:
		# Coils of the spring, winding toward the key.
		var filled := tube
		filled.size.x *= _part
		var x := fposmod(_turn * 6.0, 26.0) - 26.0
		while x < filled.size.x:
			var coil := HudArt.moved(PackedVector2Array([Vector2(0, THICK), Vector2(9, THICK), Vector2(21, 0), Vector2(12, 0)]), filled.position + Vector2(x, 0))
			HudArt.fill_inside(ci, coil, HudArt.rounded(filled, 9), Color("ff7a80"))
			x += 26.0
		HudArt.fill(ci, HudArt.rounded(Rect2(filled.position + Vector2(6, 4), Vector2(maxf(filled.size.x - 12, 1), 4)), 2), Color(1, 1, 1, 0.45))
	for mark: float in [1.0 / 3.0, 2.0 / 3.0]:
		var x := tube.position.x + long * mark
		draw_line(Vector2(x, tube.position.y - 5), Vector2(x, tube.end.y + 5), UiKit.INK, 5.0)
		var tip := PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(0, 10)])
		HudArt.fill(ci, HudArt.grown(HudArt.moved(tip, Vector2(x, tube.position.y - 9)), 3), UiKit.INK)
		HudArt.fill(ci, HudArt.moved(tip, Vector2(x, tube.position.y - 9)), UiKit.GOLD if _part > mark else Color("8a6a80"))
	HudArt.text(self, _name, Vector2(0, 21) + jolt * 0.5, 29, Color("ffe2a8"))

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
