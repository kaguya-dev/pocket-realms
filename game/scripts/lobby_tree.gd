class_name LobbyTree
extends HBoxContainer
## The skill tree, sewn on felt: three patches with threads that light up, and a card that explains the
## button you point at. Pressing a button that is already explained puts a point in.

var lobby: Node
var nodes := {}               ## perk id, or the class id for the first ultimate -> Node
var shown := ""               ## the one on the card
var _patches := {}            # branch -> Patch
var _class := ""              # the class the tree was made for
var _short := false
var _tree: Container
var _card: Card

func setup(the_lobby: Node, short: bool) -> void:
	lobby = the_lobby
	_short = short
	add_theme_constant_override("separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	LobbyKit.grow(self)
	for branch in Stats.BRANCHES:
		_patches[branch] = Patch.new(self, branch)
	_card = Card.new(self, short)
	if short:      # the patches move, the card stays
		var window := ScrollContainer.new()
		window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		window.follow_focus = true
		LobbyKit.grow(window)
		add_child(window)
		_tree = LobbyKit.column(8)
		LobbyKit.grow(_tree)
		window.add_child(_tree)
		for branch in _patches:
			_tree.add_child(_patches[branch])
		_card.custom_minimum_size.x = 268
		add_child(_card)
		return
	_patches["class"].custom_minimum_size.x = 292
	add_child(_patches["class"])
	var right := LobbyKit.column(6)
	LobbyKit.grow(right)
	add_child(right)
	var pair := LobbyKit.row(10)
	right.add_child(pair)
	for branch in ["body", "tricks"]:
		LobbyKit.grow(_patches[branch])
		pair.add_child(_patches[branch])
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_card)

func refresh() -> void:
	var cls: String = Profile.data["class"]
	if cls != _class:
		_class = cls
		nodes.clear()
		for branch in _patches:
			_patches[branch].sew(cls)
		shown = _first()
	for branch in _patches:
		_patches[branch].refresh()
	for id in nodes:
		nodes[id].refresh()
	_card.refresh()

func _first() -> String: return Stats.rows(_class, "class")[0][0] if _class != "" else ""

func first_focus() -> Control: return nodes.get(shown)

func explain(id: String) -> void:
	if id == shown or not nodes.has(id):
		return
	var before := shown
	shown = id
	if nodes.has(before):
		nodes[before].queue_redraw()
	nodes[id].queue_redraw()
	_card.refresh()

func is_ultimate(id: String) -> bool: return GameData.ult_class(id) != ""

## Whether this ultimate could be used right now.
static func knows(id: String) -> bool: return id == Profile.data["class"] or Profile.talent(id) > 0

func press(id: String, ready: bool) -> void:
	explain(id)
	if not ready:
		return
	if is_ultimate(id) and knows(id):
		use(id)
	else:
		add(id)

func use(id: String) -> void:
	Profile.choose_ult(id)
	Sound.play("ui_equip")

func add(id: String) -> void:
	if not nodes.has(id) or id == _class:
		return
	var why := Profile.why_not(id)
	if why == "branch":
		ask_open(Stats.place(_class, id)[0])
	elif why != "":
		LobbyKit.wiggle(nodes[id].disc)
		_card.wiggle_why()
		Sound.play("ui_error")
	else:
		Profile.change_talent(id, 1)
		if is_ultimate(id):
			Profile.choose_ult(id)      # you learned it to use it
		HudArt.bounce(nodes[id].disc, 1.25)
		Sound.play("perk")

func take_back(id: String) -> void:
	explain(id)
	var before := Profile.talent(id)
	Profile.change_talent(id, -1)
	if nodes.has(id) and Profile.talent(id) == before:
		LobbyKit.wiggle(nodes[id].disc)
		_card.say_held()
		Sound.play("ui_error")
	else:
		Sound.play("ui_back")

func ask_open(branch: String) -> void:
	var price := Profile.branch_price(branch)
	if Profile.data.gold < price:
		LobbyKit.wiggle(_patches[branch].buy)
		Sound.play("ui_error")
		_card.say(LobbyKit.t("You need %d more gold.") % (price - int(Profile.data.gold)))
		return
	var box := LobbyPopup.new(LobbyKit.t("Open the %s branch?") % LobbyKit.t(Stats.BRANCHES[branch].name))
	var row := LobbyKit.row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for list in Stats.rows(_class, branch):
		for id in list:
			row.add_child(IconView.new("perk", id, 64))
	box.body.add_child(row)
	var text := LobbyKit.wrapped(UiKit.label("Four more perks, for every build of this toy. You pay only once.", 20))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.body.add_child(text)
	box.body.add_child(LobbyKit.price(price, 30))
	box.buttons([["Not now", UiKit.SAND, "ui_back", null], ["Open it", UiKit.TEAL, "ui_buy", func():
		if Profile.open_branch(branch):
			UiKit._bounce.call_deferred(_patches[branch], Vector2.ONE)]])
	lobby.popup(box)

## One branch: a felt patch with a title, a thread down the middle and a button for every perk.
class Patch extends LobbyKit.Felt:
	const COLORS := {"body": "3f7f58", "tricks": "3a6796"}
	const TITLE := 28.0
	var tree: LobbyTree
	var branch := ""
	var buy: Button
	var _board := Control.new()
	var _name: Label
	var _count: Label
	var _rows := []           # rows of ids
	var _time := 0.0
	var _drawn := 0.0

	func _init(the_tree: LobbyTree, the_branch: String) -> void:
		super(Color(COLORS.get(the_branch, "5a4a7c")), 9)
		tree = the_tree
		branch = the_branch
		_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.draw.connect(_draw_threads)
		_board.resized.connect(_place)
		add_child(_board)
		_name = UiKit.sign_text(Stats.BRANCHES[branch].name, 21)
		_board.add_child(_name)
		_count = UiKit.sign_text("", 17, UiKit.GOLD)
		_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_board.add_child(_count)
		if branch != "class":
			buy = LobbyKit.button("", UiKit.GOLD, 18)
			buy.custom_minimum_size = Vector2(112, LobbyKit.tap())
			var line := LobbyKit.row(4)
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			line.add_child(LobbyGlyph.new("lock", 20))
			line.add_child(LobbyKit.price(Profile.branch_price(branch), 18))
			LobbyKit.fill(buy, line, Vector4(6, 3, 8, 9))
			buy.pressed.connect(func(): tree.ask_open(branch))
			_board.add_child(buy)

	func _head() -> float: return LobbyKit.tap() + 2.0 if branch != "class" else TITLE

	func sew(cls: String) -> void:
		for row in _rows:
			for id in row:
				for child in _board.get_children():
					if child is Knob and child.id == id:
						_board.remove_child(child)
						child.queue_free()
		_rows = Stats.rows(cls, branch).duplicate(true)
		if branch == "class" and _rows:
			add_theme_stylebox_override("panel", UiKit.block(Color(GameData.classes()[cls].color).darkened(0.52), 16, 9, 4))
			_rows[-1].insert(1, cls)      # the ultimate you start with stands between the two others
		var tall := _head()
		for i in _rows.size():
			for id in _rows[i]:
				var knob := Knob.new(tree, id, i == _rows.size() - 1 and branch == "class")
				_board.add_child(knob)
				tree.nodes[id] = knob
			tall += _row_tall(i)
		_board.custom_minimum_size = Vector2(210, tall)
		_place()

	func _row_tall(i: int) -> float: return Knob.TALL + (20.0 if branch == "class" and i == _rows.size() - 1 else 0.0 if branch == "class" else -3.0)

	func _place() -> void:
		var wide := _board.size.x
		_name.position = Vector2(4, (_head() - 28.0) / 2.0 - 2.0)
		_count.size.x = 120
		_count.position = Vector2(wide - 124, (_head() - 24.0) / 2.0 - 1.0)
		if buy:
			buy.size = buy.custom_minimum_size
			buy.position = Vector2(wide - buy.size.x, 0)
		var spare := maxf(0.0, _board.size.y - _board.custom_minimum_size.y) / maxf(_rows.size(), 1.0)
		var y := _head() + spare * 0.5
		for i in _rows.size():
			var cell: float = wide / _rows[i].size()
			for k in _rows[i].size():
				var knob: Knob = tree.nodes[_rows[i][k]]
				knob.position = Vector2(cell * k, y)
				knob.size = Vector2(cell, _row_tall(i) - 2.0)
			y += _row_tall(i) + spare
		_board.queue_redraw()

	func is_open() -> bool: return branch == "class" or branch in Profile.data.branches

	func refresh() -> void:
		if buy:
			buy.visible = not is_open()
		var many := Profile.branch_points(branch)
		_count.visible = is_open()
		_count.text = LobbyKit.t("1 point") if many == 1 else LobbyKit.t("%d points") % many
		_board.queue_redraw()

	## A light runs along the threads that are lit, slowly enough to ignore.
	func _process(delta: float) -> void:
		_time += delta
		if is_open() and is_visible_in_tree() and _time - _drawn > 0.04:
			_drawn = _time
			_board.queue_redraw()

	func _draw_threads() -> void:
		if _rows.is_empty() or not tree.nodes.has(_rows[0][0]):
			return
		var have := Profile.branch_points(branch) if is_open() else -1
		var middle := _board.size.x / 2.0
		var from := Vector2(middle, _head() + 2.0)
		var beads := []           # on top of all the thread
		for i in _rows.size():
			var lit: bool = have >= Stats.ROW_NEEDS[i]
			var first: Knob = tree.nodes[_rows[i][0]]
			var gate := Vector2(middle, first.position.y + (Knob.DISC * 0.5 + 6.0 if _rows[i].size() == 2 else -7.0))
			_sew(PackedVector2Array([from, gate]), lit, i)
			for id in _rows[i]:
				var knob: Knob = tree.nodes[id]
				var end := knob.position + knob.center()
				if id != Profile.data["class"]:
					_sew(PackedVector2Array([gate, gate.lerp(end, 0.5) + Vector2(0, 5), end]), lit, i)
			beads.append([gate, i, lit])
			from = gate
		for bead in beads:
			_bead(bead[0], bead[1], bead[2], have)

	func _sew(path: PackedVector2Array, lit: bool, i: int) -> void:
		LobbySketch.thread(_board, Transform2D(0, Vector2(0, 2.5)) * path, Color(UiKit.INK, 0.5), 5.0)
		LobbySketch.thread(_board, path, UiKit.GOLD if lit else Color("9c8fb0"), 4.0)
		if lit:
			var part := fposmod(_time * 0.45 - i * 0.35, 2.4)
			if part < 1.0:
				_board.draw_circle(LobbySketch.along(path, part), 4.0, Color("fffbe0"), true, -1, true)

	## A bead on the thread. While its row is shut it says how many points the branch still needs.
	func _bead(at: Vector2, i: int, lit: bool, have: int) -> void:
		if i == 0 and have >= 0:
			return
		_board.draw_circle(at + Vector2(0, 2), 14.0, UiKit.INK, true, -1, true)
		_board.draw_circle(at, 11.0, UiKit.GOLD if lit else Color("cbbfd8"), true, -1, true)
		if lit:
			LobbyGlyph.paint(_board, "check", Rect2(at - Vector2.ONE * 7.5, Vector2.ONE * 15.0), UiKit.INK)
		elif have < 0:
			LobbyGlyph.paint(_board, "lock", Rect2(at - Vector2.ONE * 7.0, Vector2.ONE * 14.0), UiKit.INK)
		else:
			HudArt.text(_board, str(Stats.ROW_NEEDS[i] - have), at, UiKit.SMALL, UiKit.INK, false)

## A round button sewn on: the perk's picture, a ring with a piece for every point, and its name.
class Knob extends Button:
	const DISC := 56.0
	const TALL := 88.0
	var tree: LobbyTree
	var id := ""
	var ultimate := false
	var disc := Control.new()
	var _most := 1            # points it can take
	var _icon: IconView
	var _label: Label
	var _since := 0            # when it became the one on the card
	var _was_shown := false

	func _init(the_tree: LobbyTree, the_id: String, is_ultimate_row: bool) -> void:
		tree = the_tree
		id = the_id
		ultimate = is_ultimate_row
		_most = 1 if ultimate else int(Stats.perks(Profile.data["class"])[id].max)
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button_mask = MOUSE_BUTTON_MASK_LEFT
		set_meta("sfx", "ui_hover")
		disc.size = Vector2.ONE * DISC
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disc.draw.connect(_draw_disc)
		add_child(disc)
		_icon = IconView.new("ultimate" if ultimate else "perk", id, DISC - 14.0)
		_icon.position = Vector2(7, 6)
		_icon.size = Vector2.ONE * (DISC - 14.0)
		disc.add_child(_icon)
		var marks := Control.new()
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.draw.connect(_draw_marks.bind(marks))
		disc.add_child(marks)
		disc.draw.connect(marks.queue_redraw)
		_label = UiKit.sign_text(GameData.ultimate(id).name if ultimate else Stats.perks(Profile.data["class"])[id].name, UiKit.SMALL)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.add_theme_constant_override("line_spacing", -5)
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.max_lines_visible = 2
		_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(_label)
		resized.connect(_place)
		mouse_entered.connect(func():
			if not InputMode.is_touch():      # a finger first asks what it is
				_point())
		focus_entered.connect(_point)
		focus_exited.connect(disc.queue_redraw)
		button_down.connect(func(): _was_shown = tree.shown == id and Time.get_ticks_msec() - _since > 60)
		pressed.connect(func(): tree.press(id, _was_shown))

	func _point() -> void:
		if tree.shown != id:
			_since = Time.get_ticks_msec()
		tree.explain(id)
		disc.queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_point()
			tree.take_back(id)
			accept_event()

	func center() -> Vector2: return Vector2(size.x / 2.0, DISC / 2.0)

	func _place() -> void:
		disc.position = Vector2((size.x - DISC) / 2.0, 0)
		disc.pivot_offset = disc.size / 2.0
		_label.position = Vector2(1, DISC)
		_label.size = Vector2(size.x - 2.0, 40.0 if ultimate else 33.0)
		var px := UiKit.SMALL      # a long word gets smaller letters, or its last one would stand alone
		while px > 9 and Array(tr(_label.text).split(" ")).any(func(word): return _label.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 1.0 > _label.size.x):
			px -= 1
		_label.add_theme_font_size_override("font_size", px)

	func _draw() -> void: disc.queue_redraw()

	func is_shut() -> bool: return id != Profile.data["class"] and Profile.talent(id) == 0 and Profile.why_not(id) in ["branch", "row"]

	func refresh() -> void:
		_icon.modulate = Color("8d82a3") if is_shut() else Color.WHITE
		_label.add_theme_color_override("font_color", UiKit.GOLD if _used() else Color("cfc4dc") if is_shut() else UiKit.CREAM)
		disc.queue_redraw()

	func _used() -> bool: return ultimate and Profile.build().ult == id

	func _draw_disc() -> void:
		var c := disc.size / 2.0
		var r := DISC / 2.0
		if has_focus(true):
			disc.draw_circle(c, r + 8.0, UiKit.INK, true, -1, true)
			disc.draw_circle(c, r + 5.0, Color.WHITE, true, -1, true)
		elif tree.shown == id:
			disc.draw_circle(c, r + 4.0, UiKit.CREAM, true, -1, true)
		disc.draw_circle(c + Vector2(0, 3), r, UiKit.INK, true, -1, true)
		disc.draw_circle(c, r, UiKit.INK, true, -1, true)
		disc.draw_circle(c, r - 3.0, UiKit.GOLD if _used() else Color("4c3d63"), true, -1, true)
		var have: int = _most if id == Profile.data["class"] else Profile.talent(id)
		if not _used():
			var gap := 0.0 if _most == 1 else 0.13
			for i in _most:
				var start := -PI / 2.0 + TAU * i / _most + gap / 2.0
				disc.draw_arc(c, r - 5.0, start, start + TAU / _most - gap, 24, UiKit.GOLD if i < have else Color("7d6b99"), 4.5, true)
		disc.draw_circle(c, r - 8.5, UiKit.INK, true, -1, true)

	func _draw_marks(on: Control) -> void:
		if id == Profile.data["class"] or not ultimate:
			var have := Profile.talent(id)
			if have > 0:
				HudArt.text(on, "%d/%d" % [have, _most], Vector2(DISC / 2.0, DISC - 10.0), UiKit.SMALL, UiKit.CREAM)
		elif Profile.talent(id) == 0:
			on.draw_circle(Vector2(DISC - 7.0, 11.0), 11.0, UiKit.INK, true, -1, true)
			LobbyGlyph.paint(on, "lock", Rect2(DISC - 13.0, 4.5, 12.0, 12.0), UiKit.CREAM)
		if _used():
			on.draw_circle(Vector2(DISC - 7.0, 11.0), 12.0, UiKit.INK, true, -1, true)
			on.draw_circle(Vector2(DISC - 7.0, 11.0), 9.5, UiKit.TEAL, true, -1, true)
			LobbyGlyph.paint(on, "check", Rect2(DISC - 13.5, 4.5, 13.0, 13.0), Color.WHITE)

## The paper that explains one button, with everything you can do with it.
class Card extends PanelContainer:
	var tree: LobbyTree
	var minus: Button
	var plus: Button
	var choose: Button
	var _picture := CenterContainer.new()
	var _name: Label
	var _count: Label
	var _text: Label
	var _why: Label
	var _short := false

	func _init(the_tree: LobbyTree, short: bool) -> void:
		tree = the_tree
		_short = short
		add_theme_stylebox_override("panel", UiKit.block(LobbyKit.PAPER, 12, 12 if short else 7, 7))
		material = LobbyKit.surface("paper")
		var stack := LobbyKit.column(4 if short else 2)
		add_child(stack)
		var top := LobbyKit.row(10)
		stack.add_child(top)
		top.add_child(_picture)
		var words := LobbyKit.column(-2)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		LobbyKit.grow(words)
		top.add_child(words)
		_name = LobbyKit.wrapped(LobbyKit.title("", 20 if short else 23))
		words.add_child(_name)
		_count = UiKit.label("", UiKit.SMALL, UiKit.MUTED)
		words.add_child(_count)
		_text = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL if short else UiKit.BODY))
		_text.add_theme_constant_override("line_spacing", -3)
		(stack if short else words).add_child(_text)
		stack.add_child(LobbyKit.space())
		_why = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, LobbyKit.BAD))
		_why.add_theme_constant_override("line_spacing", -3)
		_why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		minus = LobbyKit.sign_button("minus", UiKit.SAND, 46, "One point less", "ui_hover")
		plus = LobbyKit.sign_button("plus", UiKit.GOLD, 46, "One point more", "ui_hover")
		plus.custom_minimum_size.x = 84
		minus.pressed.connect(func(): tree.take_back(tree.shown))
		plus.pressed.connect(func(): tree.add(tree.shown))
		choose = LobbyKit.button("Use it", UiKit.TEAL, 20, "ui_hover")
		choose.custom_minimum_size = Vector2(110, LobbyKit.tap(46))
		choose.pressed.connect(func(): tree.use(tree.shown))
		var bar := LobbyKit.row(10)
		if short:
			stack.add_child(_why)
			bar.alignment = BoxContainer.ALIGNMENT_END
		else:
			bar.add_child(_why)
		for b in [minus, plus, choose]:
			bar.add_child(b)
		stack.add_child(bar)

	func refresh() -> void:
		var id := tree.shown
		var cls: String = Profile.data["class"]
		if id == "" or cls == "":
			return
		LobbyKit.clear(_picture)
		var ult := tree.is_ultimate(id)
		_picture.add_child(IconView.new("ultimate" if ult else "perk", id, 48 if _short else 72))
		var info: Dictionary = GameData.ultimate(id) if ult else Stats.perks(cls)[id]
		_name.text = info.name
		_text.text = info.text
		_text.add_theme_font_size_override("font_size", UiKit.SMALL if _short or LobbyKit.large() or LobbyKit.t(info.text).length() > 60 else UiKit.BODY)
		var have := Profile.talent(id)
		var why := "full" if id == cls else Profile.why_not(id)
		var used: bool = ult and Profile.build().ult == id
		if used:
			_count.text = "The ultimate of this build"
		elif ult:
			_count.text = "An ultimate you know" if LobbyTree.knows(id) else "An ultimate to learn"
		else:
			_count.text = LobbyKit.t("%d of %d points") % [have, int(info.max)]
		say("" if have > 0 and ult or id == cls else _reason(id, why))
		minus.visible = id != cls
		plus.visible = id != cls and not (ult and have > 0)
		_allow(minus, have > 0)
		_allow(plus, why == "" or why == "branch")
		choose.visible = ult and not used and LobbyTree.knows(id)

	func _reason(id: String, why: String) -> String:
		var at := Stats.place(Profile.data["class"], id)
		match why:
			"branch": return LobbyKit.t("Open the %s branch first, for %d gold.") % [LobbyKit.t(Stats.BRANCHES[at[0]].name), Profile.branch_price(at[0])]
			"row":
				var more: int = Stats.ROW_NEEDS[at[1]] - Profile.branch_points(at[0])
				return LobbyKit.t("Put 1 more point into this branch first.") if more == 1 else LobbyKit.t("Put %d more points into this branch first.") % more
			"points": return LobbyKit.t("No points left. The next one comes at level %d.") % (Profile.data.level + 1) if Profile.data.level < Stats.MAX_LEVEL else LobbyKit.t("No points left. Take one back somewhere else.")
			"full": return LobbyKit.t("As good as it gets.")
		return ""

	func _allow(b: Button, on: bool) -> void:
		b.disabled = not on
		b.get_child(0).modulate.a = 1.0 if on else 0.35

	func say(text: String) -> void:
		_why.text = text
		_why.add_theme_color_override("font_color", LobbyKit.GOOD if text == LobbyKit.t("As good as it gets.") else LobbyKit.BAD)

	func say_held() -> void:
		if Profile.talent(tree.shown) > 0:
			say(LobbyKit.t("This point has been on a mission. Only a reset brings it back." if Profile.is_firm(tree.shown) else "Buttons further down still need this point."))

	func wiggle_why() -> void: LobbyKit.wiggle(_why)
