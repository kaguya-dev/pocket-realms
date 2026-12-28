class_name HudGlobe
extends Portrait
## You, in the corner: a small snow globe with your toy's head in it, on a stand that carries your level. A winding
## key runs around it while the next roll winds up (and while a friend winds you up). It lives along: a blow stirs
## the snow, the face shows how you are, a ready ultimate lets it shine, and Hardcore hangs a skull on the stand.
## Everything that moves is a finished drawing that is only turned; the photo is taken again only for a new face.

const R := 40.0                     ## of the glass
const MIDDLE := Vector2(62, 66)
const BOX := Vector2(118, 132)
const TRACK := R + 5.0              ## where the key runs
const HURT := 0.9                   ## seconds the hurt face stays

var wind := 1.0:                    ## how far the roll is wound up
	set(value):
		if absf(value - wind) > 0.012 or value != wind and (value >= 1.0 or value <= 0.0):
			wind = value
			_turn_key()
var level := 1:
	set(value):
		if value != level:
			level = value
			_stand.queue_redraw()
			if is_inside_tree(): HudArt.bounce(_stand, 1.25)
var _arc := _layer(_draw_arc)
var _front := _layer(_draw_front)
var _flakes := _layer(_draw_flakes)
var _stand := _layer(_draw_stand)
var _key := _layer(_draw_key)
var _shine := _layer(_draw_shine)
var _own_face: PackedFloat32Array
var _mood := ""
var _hurt_left := 0.0
var _hp := -1.0
var _ready_now := false

func _init(loadout: Dictionary, color: Color, at_level: int) -> void:
	super(loadout, color, R * 2.0)
	custom_minimum_size = BOX
	size = BOX
	_face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_face.position = MIDDLE - Vector2.ONE * R
	_face.size = Vector2.ONE * R * 2.0
	_camera.fov = 25.0
	_camera.position.y = 1.86
	_shine.show_behind_parent = true
	_shine.visible = false
	_flakes.modulate.a = 0.0
	for part: Control in [_shine, _arc, _flakes, _front, _stand, _key]:
		add_child(part)
	_stand.position = Vector2(MIDDLE.x - 46.0, MIDDLE.y + R - 9.0)
	_stand.size = Vector2(92, 36)
	level = at_level
	if Hardcore.on():
		var medal := _layer(_draw_medal)
		medal.position = Vector2(80, 14)
		_stand.add_child(medal)
	pivot_offset = MIDDLE + Vector2(0, R)
	_turn_key()

func _layer(drawing: Callable) -> Control:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = MIDDLE
	node.draw.connect(func():
		HudArt.begin(node.get_canvas_item())
		drawing.call(node, node.get_canvas_item())
		HudArt.end())
	return node

func show_player(me: Player, delta: float) -> void:
	down = me.is_down()
	wind = maxf(me.revive, 0.0) if down else clampf(1.0 - me.dodge_cooldown / Player.DODGE_COOLDOWN, 0.0, 1.0)
	level = Profile.data.level if not Prologue.on() else level
	var all := me.hp + me.own      # a trick's shield also fades by itself
	if _hp >= 0.0 and all < _hp - 1.0 and not down: _shake()
	_hp = all
	_hurt_left -= delta
	var charged := me.ult >= 1.0 and not down
	if charged != _ready_now:
		_ready_now = charged
		_shine.visible = charged
		if charged: HudArt.bounce(_shine, 0.6)
	if charged: _shine.rotation += delta * 0.4
	var spent := me.buffs & Player.SLACK != 0
	_look("asleep" if down else "hurt" if _hurt_left > 0.0 else "yawn" if spent else "worried" if me.hp <= me.max_hp * LifeBar.LOW else "joy" if charged else "")
	_face.self_modulate = Color("aeb4d8") if spent else Color.WHITE

func _shake() -> void:
	if _hurt_left < HURT * 0.6:
		var tw := create_tween()
		for turn: float in [0.13, -0.1, 0.06, 0.0]: tw.tween_property(self, "rotation", turn * float(Settings.get_value("shake")), 0.06)
		_flakes.modulate.a = 1.0
		_flakes.rotation = randf() * TAU
		var fall := create_tween().set_parallel()
		fall.tween_property(_flakes, "rotation", _flakes.rotation + 2.6, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall.tween_property(_flakes, "modulate:a", 0.0, 0.5).set_delay(0.8)
	_hurt_left = HURT

## A new face is one more photo, taken in one frame.
func _look(mood: String) -> void:
	if mood == _mood or not settled: return
	if _own_face.is_empty(): _own_face = _toy.life._base.duplicate()
	_mood = mood
	if mood: _toy.life.keep_face(mood)
	else:
		_toy.life._base = _own_face.duplicate()
		_toy.life._now = _own_face.duplicate()
	_toy.life._send(true)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _turn_key() -> void:
	var a := -PI / 2.0 + TAU * wind
	_key.position = MIDDLE + Vector2.from_angle(a) * TRACK
	_key.rotation = a + PI / 2.0
	_arc.queue_redraw()

# --- Drawings, all around the middle of the glass -------------------------------------------------------

func _draw() -> void:
	var ci := get_canvas_item()
	HudArt.begin(ci)
	HudArt.fill(ci, HudArt.ellipse(MIDDLE + Vector2(0, 3), TRACK + 7.0, TRACK + 7.0, 48), UiKit.INK)
	HudArt.fill(ci, HudArt.ellipse(MIDDLE, TRACK + 3.5, TRACK + 3.5, 48), Color("4a2a4e"))
	HudArt.fill(ci, HudArt.ellipse(MIDDLE, R + 2.5, R + 2.5, 48), UiKit.INK)
	var sky := Color("9a8fb0") if down else _color.lightened(0.45)
	HudArt.fill(ci, HudArt.ellipse(MIDDLE, R, R, 48), sky)
	HudArt.fill(ci, HudArt.ellipse(MIDDLE + Vector2(3, 5), R * 0.8, R * 0.8, 40), sky.lightened(0.3))
	HudArt.end()

func _draw_arc(_node: Control, ci: RID) -> void:
	if wind > 0.02:
		HudArt.fill(ci, HudArt.arc(Vector2.ZERO, TRACK, 5.0, -PI / 2.0, -PI / 2.0 + TAU * wind), UiKit.GOLD if down else _color)

## Snow at the bottom, a shine on the glass and its dark edge.
func _draw_front(_node: Control, ci: RID) -> void:
	var glass := HudArt.ellipse(Vector2.ZERO, R, R, 48)
	HudArt.fill_inside(ci, glass, HudArt.ellipse(Vector2(-13, R + 12), 34, 22, 28), Color("dcecff"))
	HudArt.fill_inside(ci, glass, HudArt.ellipse(Vector2(17, R + 13), 30, 21, 28), Color.WHITE)
	HudArt.fill(ci, HudArt.arc(Vector2.ZERO, R - 6.0, 5.0, PI * 1.06, PI * 1.36), Color(1, 1, 1, 0.85))
	HudArt.disc(ci, Vector2.from_angle(PI * 1.45) * (R - 6.0), 2.6, Color(1, 1, 1, 0.85))
	HudArt.fill(ci, HudArt.arc(Vector2.ZERO, R - 2.0, 3.0, PI * 0.02, PI * 0.42), Color(UiKit.INK, 0.18))

func _draw_flakes(_node: Control, ci: RID) -> void:
	for i in 13:
		var at := Vector2.from_angle(i * 2.4) * R * (0.28 + 0.6 * fposmod(i * 0.37, 1.0))
		HudArt.disc(ci, at, 2.2 + i % 3, Color.WHITE)

func _draw_stand(node: Control, ci: RID) -> void:
	var foot := PackedVector2Array([Vector2(16, 4), Vector2(76, 4), Vector2(84, 14), Vector2(88, 27), Vector2(4, 27), Vector2(8, 14)])
	HudArt.enamel(ci, HudArt.grown(foot, -1.0), _color.darkened(0.3), 4.5, 3.0)
	HudArt.stitches(ci, PackedVector2Array([Vector2(12, 21.5), Vector2(80, 21.5)]), 5.0, 4.0, 1.6, Color(UiKit.CREAM, 0.7))
	var plate := HudArt.rounded(Rect2(27, 2, 38, 24), 8)
	HudArt.fill(ci, HudArt.grown(plate, 3.0), UiKit.INK)
	HudArt.fill(ci, plate, UiKit.GOLD)
	HudArt.text(node, str(level), Vector2(46, 14), 19)

func _draw_key(_node: Control, ci: RID) -> void:
	for ink: bool in [true, false]:
		var more := 2.6 if ink else 0.0
		var tint := UiKit.INK if ink else UiKit.GOLD
		HudArt.fill(ci, HudArt.rounded(Rect2(-2.5, -8, 5, 11).grow(more), 2.0 + more), tint)
		for side: float in [-1.0, 1.0]:
			HudArt.disc(ci, Vector2(side * 5.6, -10.5), 5.0 + more, tint)
	for side: float in [-1.0, 1.0]:
		HudArt.disc(ci, Vector2(side * 5.8, -10.5), 1.9, UiKit.INK)

func _draw_shine(_node: Control, ci: RID) -> void:
	HudArt.fill(ci, HudArt.wavy(Vector2.ZERO, TRACK + 17.0, 14, 0.84, true), UiKit.INK)
	HudArt.fill(ci, HudArt.wavy(Vector2.ZERO, TRACK + 13.0, 14, 0.84, true), UiKit.GOLD)

func _draw_medal(_node: Control, ci: RID) -> void:
	HudArt.disc(ci, Vector2(0, 1.5), 14.0, UiKit.INK)
	HudArt.disc(ci, Vector2.ZERO, 11.0, HudArt.RED)
	HudArt.disc(ci, Vector2(0, -1.4), 7.0, UiKit.CREAM)
	HudArt.fill(ci, HudArt.rounded(Rect2(-4, 2, 8, 6), 1.5), UiKit.CREAM)
	for side: float in [-1.0, 1.0]:
		HudArt.disc(ci, Vector2(side * 2.9, -0.8), 2.2, UiKit.INK)
		HudArt.bar(ci, Vector2(side * 1.4, 4.6), Vector2(side * 1.4, 8), 1.2, UiKit.INK)
