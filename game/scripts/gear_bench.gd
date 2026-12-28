class_name GearBench
extends HBoxContainer
## The fusing bench: two of the same kind and rarity become one that is better. Pairs wait on the left;
## the bench shows both, what comes out, and what it costs.

signal fused(item: Dictionary)
signal look_at(uid: String)

var _pairs := LobbyKit.column(8)
var _rows := {}                   # "id:rarity" -> button
var _shown := ""                  # what the rows were built from
var _picked := ""
var _two: Array = [{}, {}]        # the two on the bench
var _plates: Array[Plate] = []
var _out: Plate
var _anvil := Anvil.new()
var _name := LobbyKit.title("", 25)
var _what := LobbyKit.wrapped(UiKit.label("", UiKit.BODY))
var _why := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, LobbyKit.BAD))
var _go: Button
var _see: Button
var _busy := false
var _knocks: Tween                 # while the hammer is at it
var _done_at := -1000              # ms: when the last thing came out
var _rack: PanelContainer           # the pairs; away while there are none
var _made := {}

func _init() -> void:
	add_theme_constant_override("separation", 14)
	_rack = LobbyKit.paper(LobbyKit.PAPER, 10)
	_rack.custom_minimum_size.x = 292
	add_child(_rack)
	var window := ScrollContainer.new()
	window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.follow_focus = true
	_rack.add_child(window)
	var inset := MarginContainer.new()
	LobbyKit.grow(inset)
	for side in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 6)
	window.add_child(inset)
	inset.add_child(_pairs)
	var board := LobbyKit.board(Color("c98243"), 14, 20)
	LobbyKit.grow(board)
	board.gui_input.connect(func(event): if event is InputEventMouseButton and event.pressed: _hurry())
	add_child(board)
	var stack := LobbyKit.column(8)
	board.add_child(stack)
	_anvil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_anvil.custom_minimum_size.y = 124
	_anvil.mouse_filter = Control.MOUSE_FILTER_PASS
	stack.add_child(_anvil)
	for i in 2:
		var plate := Plate.new()
		plate.pressed.connect(_other_one.bind(i))
		_anvil.add_child(plate)
		_plates.append(plate)
	_out = Plate.new()
	_out.disabled = true
	_anvil.add_child(_out)
	_anvil.add_child(_anvil.hammer)          # over the plates
	_anvil.resized.connect(_lay_out)
	var note := LobbyKit.paper(LobbyKit.PAPER, 12)
	stack.add_child(note)
	var words := LobbyKit.column(4)
	note.add_child(words)
	for l: Label in [_name, _what, _why]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(l)
	LobbyKit.wrapped(_name)
	var line := LobbyKit.row(10)
	stack.add_child(line)
	_see = LobbyKit.button("Look at it", UiKit.SAND, UiKit.BUTTON)
	_see.pressed.connect(func(): look_at.emit(_made.uid))
	_go = LobbyKit.button("", UiKit.TEAL, UiKit.BUTTON, "")
	_go.pressed.connect(func():
		if _busy: _hurry()
		elif _picked != "": _fuse()
		elif Time.get_ticks_msec() - _done_at > 400 and not groups().is_empty(): pick(groups().keys()[0]))      # not by the last press of somebody in a hurry
	for b: Button in [_see, _go]:
		b.custom_minimum_size.y = LobbyKit.tap(60)
		LobbyKit.grow(b)
		line.add_child(b)

## Everything that has a partner: "id:rarity" -> things, the highest level first.
static func groups() -> Dictionary:
	var all := {}
	for item in LobbyItems.sorted(Profile.data.bag):
		if item.rarity < 3 and Profile._is_free(item):
			all.get_or_add("%s:%d" % [item.id, item.rarity], []).append(item)
	var out := {}
	for key in all:
		if all[key].size() > 1:
			out[key] = all[key]
	return out

func refresh() -> void:
	if not is_visible_in_tree() or _busy:
		return
	var all := groups()
	var now := str(all.keys().map(func(k): return [k, all[k].size()]))
	if now != _shown or _pairs.get_child_count() == 0:
		_shown = now
		_fill_pairs(all)
	if not all.has(_picked):
		_picked = all.keys()[0] if all and _made.is_empty() else ""
	for key in _rows:
		LobbyKit.recolor(_rows[key], UiKit.GOLD if key == _picked else UiKit.SAND)
	if _picked != "":
		var list: Array = all[_picked]
		var uids := list.map(func(i): return i.uid)
		if _two.any(func(i): return not i.get("uid", "") in uids):
			_two = [list[0], list[-1]]          # the best level counts, so the lowest one goes with it
	_show_bench()

func _fill_pairs(all: Dictionary) -> void:
	LobbyKit.clear(_pairs)
	_rows.clear()
	_rack.visible = not all.is_empty()
	for key: String in all:
		var item: Dictionary = all[key][0]
		var b := LobbyKit.button("", UiKit.SAND, 20, "ui_equip")
		b.custom_minimum_size.y = LobbyKit.tap(66)
		b.pressed.connect(pick.bind(key))
		var line := LobbyKit.row(8)
		line.add_child(LobbyItems.icon(item, 48))
		var name := LobbyKit.wrapped(LobbyKit.title(GameData.items()[item.id].name, 17))
		name.add_theme_constant_override("line_spacing", -4)
		name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(name)
		var many := LobbyKit.title("x%d" % all[key].size(), 20)
		many.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(many)
		LobbyKit.fill(b, line, Vector4(8, 3, 10, 9))
		_pairs.add_child(b)
		_rows[key] = b

func pick(key: String) -> void:
	if _busy:
		return
	_made = {}
	_picked = key
	_two = [{}, {}]
	refresh()

## Pressing one of the two brings another one of its kind.
func _other_one(index: int) -> void:
	var list: Array = groups().get(_picked, [])
	if _busy or list.size() < 3:
		return
	var uids := list.map(func(i): return i.uid)
	var at := uids.find(_two[index].uid)
	for step in range(1, list.size()):
		var next: Dictionary = list[(at + step) % list.size()]
		if next.uid != _two[1 - index].uid:
			_two[index] = next
			break
	Sound.play("ui_equip")
	_show_bench()

func _show_bench() -> void:
	var a: Dictionary = _two[0] if _picked != "" else {}
	var b: Dictionary = _two[1] if _picked != "" else {}
	_see.visible = not _made.is_empty()
	_go.visible = _picked != "" or not _made.is_empty() and not groups().is_empty()
	_why.text = ""
	if _picked == "" and _go.visible:
		_say_on_go("Next pair", "right")
	if _picked == "":
		var sample := {"id": Profile.equipped("weapon").get("id", "tin_sword"), "rarity": 1} if _made.is_empty() else {}      # how it would look
		_plates[0].show_item(sample, true)
		_plates[1].show_item(sample, true)
		_out.show_item(_made if _made else sample.merged({"rarity": 2}, true), _made.is_empty())
		_anvil.rays = Color(GameData.rarity(_made.rarity).color) if _made else Color.TRANSPARENT
		_name.text = LobbyItems.full_name(_made) if _made else LobbyKit.t("No pairs yet")
		_what.text = LobbyItems.grade(_made) if _made else LobbyKit.t("Two of the same kind and colour become one that is better.") + "\n" + LobbyKit.t("What you wear or keep stays off the bench.")
		_why.visible = false
		return
	_anvil.rays = Color.TRANSPARENT
	_plates[0].show_item(a)
	_plates[1].show_item(b)
	var level := maxi(a.level, b.level)
	_out.show_item({"id": a.id, "rarity": a.rarity + 1, "level": level}, true)
	_name.text = LobbyItems.full_name({"id": a.id, "rarity": a.rarity + 1})
	var extras := int(GameData.rarity(a.rarity + 1).affixes)
	_what.text = LobbyKit.t("Level %d, with one new surprise bonus" if extras == 1 else "Level %d, with %d new surprise bonuses") % ([level] if extras == 1 else [level, extras])
	var price := Prices.fuse(a, b)
	var no_spring: bool = Profile.needs_spring(a) and Profile.data.springs < 1
	var missing: int = price - int(Profile.data.gold)
	if no_spring:
		_why.text = "A masterwork needs a Mainspring. The last boss of a world may drop one."
	elif missing > 0:
		_why.text = LobbyKit.t("You need %d more gold.") % missing
	elif Profile.needs_spring(a):
		_why.text = LobbyKit.t("Uses one of your %d Mainsprings.") % Profile.data.springs if Profile.data.springs > 1 else LobbyKit.t("Uses your Mainspring.")
	elif a.get("traded", false) or b.get("traded", false):
		_why.text = "One came from a friend, so the new one can't be swapped either."
	_why.visible = _why.text != ""
	LobbyKit.clear(_go)
	LobbyKit.recolor(_go, UiKit.TEAL if missing <= 0 and not no_spring else UiKit.SAND)
	_go.disabled = missing > 0 or no_spring
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for part: Control in [LobbyGlyph.new("hammer", 26, Color.WHITE if missing <= 0 and not no_spring else UiKit.INK), _word("Fuse", missing <= 0 and not no_spring), IconView.new("gold", "", 30), _word(str(price), missing <= 0 and not no_spring)]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(part)
	line.modulate.a = 1.0 if missing <= 0 and not no_spring else 0.7
	LobbyKit.fill(_go, line, Vector4(6, 3, 6, 9))

## Its other two jobs: hurrying the hammer, and bringing the next pair.
func _say_on_go(words: String, glyph: String) -> void:
	LobbyKit.clear(_go)
	LobbyKit.recolor(_go, UiKit.SAND)
	_go.disabled = false
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for part: Control in [LobbyGlyph.new(glyph, 26), _word(words, false)]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(part)
	LobbyKit.fill(_go, line, Vector4(6, 3, 6, 9))

func _hurry() -> void:
	if _busy and _knocks:
		_knocks.set_speed_scale(6.0)

func _word(text: String, bright: bool) -> Label: return UiKit.sign_text(text, 23, Color.WHITE) if bright else LobbyKit.title(text, 23)

func _lay_out() -> void:
	if _busy:
		return
	var s := _anvil.size
	var side := clampf(minf(s.y - 62.0, s.x * 0.235), 64.0, 150.0)
	var y := (s.y - side) / 2.0 - 10.0
	for i in 2:
		_plates[i].size = Vector2.ONE * side
		_plates[i].position = Vector2(s.x * (0.14 + 0.32 * i) - side / 2.0, y)
	_out.size = Vector2.ONE * side * 1.15
	_out.position = Vector2(s.x * 0.835 - side * 0.575, y - side * 0.075)
	_anvil.queue_redraw()

## The two slide together under the hammer, three knocks, and out comes the new one.
func _fuse() -> void:
	if _busy or _picked == "":
		return
	var made := Profile.fuse(_two[0].uid, _two[1].uid)
	if made.is_empty():
		LobbyKit.wiggle(_go)
		return
	_busy = true
	_say_on_go("Faster!", "hammer")
	_out.show_item({})
	_why.visible = false
	_name.text = "Knock, knock, knock..."
	for plate in _plates:
		plate._level.text = ""
	_what.text = ""
	_anvil.hammer.visible = true
	_anvil.knock = 0.0
	var middle := (_plates[0].position + _plates[1].position) / 2.0
	var tw := create_tween()
	_knocks = tw
	tw.tween_property(_plates[0], "position", middle, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_plates[1], "position", middle, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	for i in 3:
		tw.tween_property(_anvil, "knock", 1.0, 0.11).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_plates[1], "scale", Vector2(1.14, 0.84), 0.09)
		tw.tween_property(_anvil, "knock", 0.0, 0.16)
		tw.parallel().tween_property(_plates[1], "scale", Vector2.ONE, 0.16)
	tw.tween_callback(func(): _anvil.hammer.visible = false)
	tw.tween_property(_anvil, "flash", 1.0, 0.12)
	await tw.finished
	_busy = false
	_done_at = Time.get_ticks_msec()
	_picked = ""
	_made = made
	_two = [{}, {}]
	_shown = ""
	_lay_out()
	refresh()
	Sound.play("item_rare" if made.rarity >= 2 else "item")
	UiKit.pop_in(_out)
	create_tween().tween_property(_anvil, "flash", 0.0, 0.5)
	fused.emit(made)
	if is_visible_in_tree():
		_see.grab_focus(true)

func first_focus() -> Control: return _rows.values()[0] if _rows else _see if _see.visible else null

## A tin plate that holds one thing; `dream` shows it only half there.
class Plate extends Button:
	var _icon: IconView
	var _level := UiKit.sign_text("", 20)

	func _init() -> void:
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(60))
		_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_level)
		_level.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_level.offset_top = 5.0           # under the plate
		_level.offset_bottom = 32.0
		_level.set_meta("over", true)
		resized.connect(func(): pivot_offset = size / 2.0)

	func show_item(item: Dictionary, dream := false) -> void:
		if _icon:
			_icon.queue_free()
			_icon = null
		_level.text = LobbyKit.t("Level %d") % item.level if item.has("level") else ""
		if item.is_empty():
			return
		_icon = IconView.new("item", item.id, 60, int(item.rarity))
		add_child(_icon)
		move_child(_icon, 0)
		_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		_icon.modulate = Color(1, 1, 1, 0.55) if dream else Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_circle(c + Vector2(0, 5), r, UiKit.INK, true, -1, true)
		draw_circle(c, r, UiKit.INK, true, -1, true)
		draw_circle(c, r - 4.0, Color("b9c3cf"), true, -1, true)
		draw_circle(c, r - 11.0, Color("8d99a8"), true, -1, true)
		draw_arc(c, r - 8.0, PI * 1.1, PI * 1.6, 20, Color(1, 1, 1, 0.6), 4.0, true)

## What is behind the plates: a plus, an arrow, rays for the new thing, and the hammer.
class Anvil extends Control:
	var hammer := Mallet.new()
	var knock := 0.0:
		set(value):
			knock = value
			hammer.swing(value, Vector2(size.x * 0.30, size.y / 2.0 - 10.0))
			queue_redraw()
	var flash := 0.0:
		set(value): flash = value; queue_redraw()
	var rays := Color.TRANSPARENT
	var _time := 0.0

	## A star of light with sparks around it.
	func _burst(at: Vector2, r: float, power: float) -> void:
		for ring in [[1.0, Color("ff9d3c")], [0.72, Color("ffd45e")], [0.42, Color("fff6d0")]]:
			var star := PackedVector2Array()
			for i in 24:
				star.append(at + Vector2.from_angle(TAU * i / 24.0) * r * ring[0] * (1.0 if i % 2 == 0 else 0.68))
			HudArt.fill(get_canvas_item(), star, Color(ring[1], power))
		for i in 9:
			var way := Vector2.from_angle(TAU * i / 9.0 + 0.35)
			draw_line(at + way * r * 1.12, at + way * r * (1.2 + 0.18 * (i % 3)), Color("fff1b0", power), 5.0, true)

	func _process(delta: float) -> void:
		_time += delta
		if rays.a > 0.0:
			queue_redraw()

	func _draw() -> void:
		var s := size
		var ink := UiKit.INK
		if rays.a > 0.0:
			var c := Vector2(s.x * 0.835, s.y / 2.0 - 10.0)
			for i in 12:
				var a := TAU * i / 12.0 + _time * 0.35
				draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.14) * s.y * 0.72, c + Vector2.from_angle(a + 0.14) * s.y * 0.72]), PackedColorArray([rays, Color(rays, 0), Color(rays, 0)]))
		for sign in [["plus", 0.30, 22.0], ["right", 0.635, 28.0]]:
			var box := Rect2(Vector2(s.x * sign[1], s.y / 2.0 - 10.0) - Vector2.ONE * sign[2] / 2.0, Vector2.ONE * sign[2])
			LobbyGlyph.paint(self, sign[0], box.grow(5), ink)
			LobbyGlyph.paint(self, sign[0], box, UiKit.CREAM)
		if knock > 0.0 or flash > 0.0:
			var at := Vector2(s.x * 0.30, s.y / 2.0 - 10.0)
			_burst(at, minf(s.y, s.x * 0.5) * (0.36 + 0.2 * maxf(flash, knock)), maxf(flash, knock))

## A wooden toy mallet that swings from the right.
class Mallet extends Control:
	func _init() -> void:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## 0 is lifted, 1 is down on what lies at `target`.
	func swing(down: float, target: Vector2) -> void:
		position = target + Vector2(118, 16)
		rotation = lerpf(0.75, -0.12, down)

	func _draw() -> void:
		var ci := get_canvas_item()
		for part in [[Rect2(-88, -8, 118, 16), 7.0, Color("e9b872"), Color("fbd9a0")], [Rect2(-112, -44, 46, 88), 12.0, Color("e2584a"), Color("ff8b73")]]:
			HudArt.fill(ci, HudArt.rounded(part[0].grow(4.0), part[1] + 4.0), UiKit.INK)
			HudArt.fill(ci, HudArt.rounded(part[0], part[1]), part[2])
			HudArt.fill(ci, HudArt.rounded(Rect2(part[0].position + Vector2(5, 4), Vector2(part[0].size.x - 10, 6)), 3.0), part[3])
		for y in [-30, 20]:              # cream bands round the head
			HudArt.fill(ci, HudArt.rounded(Rect2(-112, y, 46, 10), 2.0), UiKit.CREAM)
