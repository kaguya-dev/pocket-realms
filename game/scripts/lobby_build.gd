class_name LobbyBuild
extends LobbyPage
## Three saved builds: two gadgets, talents, and what it all adds up to.

const KEYS := ["Q", "E"]
const SHORT := {"power": "Damage", "max_hp": "Health", "armor": "Protection", "speed": "Move speed", "crit": "Critical hits",
	"haste": "Attack speed", "lifesteal": "Life on hit", "focus": "Gadget power", "cooldown": "Recharge", "gold_find": "Gold found"}

var _builds: Array = []       # {button, name, box, icons}
var _sockets: Array = []      # {button, icon, name}
var _gadgets := {}            # id -> {button, lock}
var _talents := {}            # id -> {pips, minus, plus}
var _totals := {}             # stat -> Label
var _slot := 0                # gadget slot being filled
var _about: Label
var _points: Label

func build_page() -> void:
	var stack := LobbyKit.column(10)
	tray.add_child(stack)
	var top := LobbyKit.row(10)
	stack.add_child(top)
	for i in Profile.BUILDS:
		top.add_child(_build_card(i))
	var halves := LobbyKit.row(16)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(halves)
	var left := LobbyKit.column(8)
	left.custom_minimum_size.x = 372
	halves.add_child(left)
	_gadget_side(left)
	var right := LobbyKit.column(8)
	LobbyKit.grow(right)
	halves.add_child(right)
	_talent_side(right)

func _build_card(i: int) -> Control:
	var b := LobbyKit.button("", UiKit.SAND, 22, "ui_equip")
	b.custom_minimum_size.y = 96
	LobbyKit.grow(b)
	b.pressed.connect(func(): Profile.use_build(i))
	var inside := LobbyKit.column(4)
	LobbyKit.fill(b, inside, Vector4(12, 7, 12, 13))
	var label := LobbyKit.trimmed(LobbyKit.title("", 21))
	inside.add_child(label)
	var box := LineEdit.new()             # the chosen build's name can be typed over
	box.max_length = 14
	box.tooltip_text = "Click to rename"
	box.add_theme_font_override("font", UiKit.title_font())
	box.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "focus"]:
		var style := UiKit.block(LobbyKit.PAPER if state == "normal" else Color.WHITE, 8, 2, 2)
		style.set_border_width_all(2)
		style.content_margin_left = 8
		box.add_theme_stylebox_override(state, style)
	box.text_submitted.connect(func(_t): box.release_focus())
	box.focus_exited.connect(_rename.bind(i, box))
	inside.add_child(box)
	var pencil := LobbyGlyph.new("pencil", 16, UiKit.MUTED)
	box.add_child(pencil)
	pencil.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 7)
	var icons := LobbyKit.row(5)
	inside.add_child(icons)
	_builds.append({"button": b, "name": label, "box": box, "icons": icons})
	return b

func _rename(i: int, box: LineEdit) -> void:
	var wanted := box.text.strip_edges()
	if wanted != "" and wanted != Profile.data.builds[i].name:
		Profile.data.builds[i].name = wanted
		Profile.save()
	else:
		box.text = Profile.data.builds[i].name

func _gadget_side(left: VBoxContainer) -> void:
	var sockets := LobbyKit.row(8)
	left.add_child(sockets)
	for i in 2:
		var b := LobbyKit.button("", UiKit.SAND)
		b.custom_minimum_size.y = 74
		LobbyKit.grow(b)
		b.pressed.connect(func(): _slot = i; refresh())
		var line := LobbyKit.row(8)
		var icon := CenterContainer.new()
		line.add_child(icon)
		var words := LobbyKit.column(-3)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		LobbyKit.grow(words)
		line.add_child(words)
		words.add_child(UiKit.label("Gadget on " + KEYS[i], 15, UiKit.INK.lightened(0.15)))
		var label := LobbyKit.trimmed(LobbyKit.title("", 18))
		words.add_child(label)
		LobbyKit.fill(b, line, Vector4(9, 5, 6, 10))
		sockets.add_child(b)
		_sockets.append({"button": b, "icon": icon, "name": label})
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	for id in GameData.abilities():
		var kind: Dictionary = GameData.abilities()[id]
		var b := LobbyKit.button("", UiKit.SAND, 20, "ui_equip")
		b.custom_minimum_size.y = 104
		LobbyKit.grow(b)
		var inside := LobbyKit.column(2)
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.add_child(LobbyKit.centered(IconView.new("ability", id, 50)))
		var label := UiKit.label(kind.name, 15)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inside.add_child(label)
		LobbyKit.fill(b, inside, Vector4(3, 6, 3, 11))
		var lock := LobbyKit.row(4)
		lock.alignment = BoxContainer.ALIGNMENT_CENTER
		lock.add_child(LobbyGlyph.new("lock", 20, UiKit.CREAM))
		lock.add_child(LobbyKit.centered(UiKit.sign_text("Level %d" % kind.level, 18)))
		LobbyKit.fill(b, lock, Vector4(3, 6, 3, 32))
		b.pressed.connect(_choose.bind(id))
		b.mouse_entered.connect(_tell.bind(id))
		b.focus_entered.connect(_tell.bind(id))
		grid.add_child(b)
		_gadgets[id] = {"button": b, "lock": lock, "inside": inside}
	var note := LobbyKit.paper(LobbyKit.PAPER, 9)
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(note)
	_about = LobbyKit.wrapped(UiKit.label("", 17))
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_child(_about)

func _talent_side(right: VBoxContainer) -> void:
	var line := LobbyKit.row()
	line.add_child(heading("Talents", 24))
	line.add_child(LobbyKit.space())
	_points = heading("", 20)
	line.add_child(_points)
	right.add_child(line)
	for id in Stats.TALENTS:
		var sheet := LobbyKit.paper(LobbyKit.PAPER, 6)
		right.add_child(sheet)
		var row := LobbyKit.row(8)
		sheet.add_child(row)
		var minus := LobbyKit.sign_button("minus", UiKit.SAND, 42, "One point less", "ui_back")
		var plus := LobbyKit.sign_button("plus", UiKit.TEAL, 42, "One point more")
		minus.pressed.connect(func(): Profile.change_talent(id, -1))
		plus.pressed.connect(func(): Profile.change_talent(id, 1))
		var words := LobbyKit.column(0)
		LobbyKit.grow(words)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		var first := LobbyKit.row(8)
		var label := LobbyKit.title(Stats.TALENTS[id].name, 20)
		label.custom_minimum_size.x = 60
		first.add_child(label)
		var pips := Pips.new()
		first.add_child(LobbyKit.grow(pips))
		words.add_child(first)
		words.add_child(LobbyKit.trimmed(UiKit.label(_gives(id), 14, UiKit.INK.lightened(0.2))))
		sheet.tooltip_text = Stats.TALENTS[id].text
		for b in [minus, words, plus]:
			if b is Button:
				b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(b)
		_talents[id] = {"pips": pips, "minus": minus, "plus": plus}
	var tape := LobbyKit.paper(Color("ffe39a"), 10)
	tape.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(tape)
	var sums := LobbyKit.column(4)
	sums.alignment = BoxContainer.ALIGNMENT_CENTER
	tape.add_child(sums)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 3)
	sums.add_child(LobbyKit.title("Adds up to", 19))
	sums.add_child(grid)
	for stat in Stats.NAMES:
		var entry := LobbyItems.stat_line(SHORT[stat], 16)
		LobbyKit.grow(entry)
		var value := LobbyKit.title("", 17)
		entry.add_child(value)
		grid.add_child(entry)
		_totals[stat] = value

## "+2% attack speed, +1% move speed" from the talent's own numbers.
func _gives(id: String) -> String:
	var parts := []
	for stat in Stats.TALENTS[id].gives:
		var v: float = Stats.TALENTS[id].gives[stat]
		parts.append(("%+d%% " % roundi(v * 100) if GameData.item_rules().stats[stat].percent else "%+d " % roundi(v)) + (SHORT[stat].to_lower() if stat != "speed" else "speed"))
	return ", ".join(parts)

func first_focus() -> Control: return _builds[Profile.data.build].button

func opened() -> void: _tell(Profile.build().abilities[_slot])

func _tell(id: String) -> void:
	var kind: Dictionary = GameData.abilities()[id]
	_about.text = "%s: %s Ready again after %d seconds." % [kind.name, kind.text, kind.cooldown]
	if kind.level > Profile.data.level:
		_about.text += " Unlocks at level %d." % kind.level

func _choose(id: String) -> void:
	_tell(id)
	if GameData.abilities()[id].level > Profile.data.level:
		LobbyKit.wiggle(_gadgets[id].button)
	else:
		Profile.set_ability(_slot, id)

func refresh() -> void:
	for i in _builds.size():
		_refresh_card(i)
	var chosen: Array = Profile.build().abilities
	for i in 2:
		var kind: Dictionary = GameData.abilities()[chosen[i]]
		LobbyKit.clear(_sockets[i].icon)
		_sockets[i].icon.add_child(IconView.new("ability", chosen[i], 50))
		_sockets[i].name.text = kind.name
		LobbyKit.recolor(_sockets[i].button, UiKit.GOLD if i == _slot else UiKit.SAND)
	for id in _gadgets:
		var locked: bool = GameData.abilities()[id].level > Profile.data.level
		var g: Dictionary = _gadgets[id]
		g.lock.visible = locked
		g.inside.modulate.a = 0.4 if locked else 1.0
		g.button.set_meta("sfx", "ui_error" if locked else "ui_equip")
		LobbyKit.recolor(g.button, Color("b39a86") if locked else UiKit.GOLD if chosen[_slot] == id else Color("ffe9b8") if id in chosen else UiKit.SAND)
	var free := Profile.talent_points_free()
	_points.text = "%d point%s to spend" % [free, "" if free == 1 else "s"] if free > 0 else "All points used" if Profile.data.level > 1 else "Level up for points"
	_points.add_theme_color_override("font_color", UiKit.GOLD if free > 0 else UiKit.CREAM)
	for id in _talents:
		var now := int(Profile.build().talents[id])
		_talents[id].pips.count = now
		_talents[id].minus.disabled = now == 0
		_talents[id].plus.disabled = free <= 0 or now >= Stats.TALENT_MAX
	var total := Stats.compute(Profile.loadout())
	for stat in _totals:
		var percent: bool = GameData.item_rules().stats[stat].percent
		_totals[stat].text = "%+d%%" % roundi(total[stat] * 100) if percent else str(roundi(total[stat]))
		_totals[stat].modulate.a = 1.0 if absf(total[stat]) > 0.004 else 0.4

func _refresh_card(i: int) -> void:
	var card: Dictionary = _builds[i]
	var build: Dictionary = Profile.data.builds[i]
	var on: bool = i == Profile.data.build
	LobbyKit.recolor(card.button, UiKit.GOLD if on else UiKit.SAND)
	card.name.text = build.name
	card.name.visible = not on
	card.box.visible = on
	if not card.box.has_focus():
		card.box.text = build.name
	LobbyKit.clear(card.icons)
	for slot in Profile.SLOTS:
		card.icons.add_child(LobbyItems.icon(Profile.find(build.equip.get(slot, "")), 38))
	for id in build.abilities:
		card.icons.add_child(LobbyKit.centered(IconView.new("ability", id, 38)))
	LobbyKit.ignore_mouse(card.icons)

## Ten little pegs, filled as you spend points.
class Pips extends Control:
	var count := 0:
		set(value): count = value; queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(120, 20)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var gap := size.x / Stats.TALENT_MAX
		for i in Stats.TALENT_MAX:
			var c := Vector2(gap * (i + 0.5), size.y / 2 + 1)
			var r := minf(gap * 0.42, 9.0)
			draw_circle(c, r, UiKit.INK, true, -1, true)
			draw_circle(c, r - 2.5, UiKit.CORAL if i < count else UiKit.SAND.darkened(0.1), true, -1, true)
