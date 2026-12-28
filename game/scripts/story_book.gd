class_name StoryBook
extends LobbyPopup
## The story so far: which pieces of the Great Key you have, and every scene you have seen, to watch again.

var _lobby: Node

func _init(lobby: Node) -> void:
	super("The Story So Far", 660)
	_lobby = lobby
	body.add_theme_constant_override("separation", 7)
	body.add_child(KeyPicture.new())
	var whole: bool = Story.pieces() == Story.key_worlds().size()
	var words := LobbyKit.wrapped(UiKit.label("The key is whole. Tic would rather it weren't." if whole else "The rest of the key is out there, in the snow globes.", 19))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(words)
	body.add_child(_line("Prologue", "", [["opening", "Watch"], ["prologue", "Play"]]))
	for entry in Story.worlds():
		var piece: String = entry.piece if Story.has_piece(entry.world) else "???"
		body.add_child(_line(GameData.world(entry.world).name, piece, [["before_" + entry.world, "Before"], ["after_" + entry.world, "After"]]))
	body.add_child(_line("The Duel", "", [["duel", "Before"], ["duel_after", "After"]]))
	body.add_child(_line("Finale", "", [["cliffhanger", ""]]))
	buttons([["Close", UiKit.SAND, "ui_back", null]])

func _line(title: String, under: String, pages: Array) -> Control:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.block(Color("f3dcae"), 10, 8, 5))
	var line := LobbyKit.row(10)
	sheet.add_child(line)
	var stack := LobbyKit.column(-2)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(stack)
	line.add_child(stack)
	stack.add_child(LobbyKit.trimmed(LobbyKit.title(title, 20)))
	if under != "":
		stack.add_child(LobbyKit.trimmed(UiKit.label(under, 17, UiKit.MUTED)))
	for one in pages:
		line.add_child(_button(one[0], one[1]))
	return sheet

func _button(id: String, word: String) -> Button:
	var plays := id == "prologue"      # for everybody, also for those who never saw it
	var known := Story.seen(id) or plays and Net.is_host()
	var b := LobbyKit.button("", UiKit.TEAL if known else UiKit.SAND, 18)
	b.custom_minimum_size = Vector2(maxf(LobbyKit.tap(), 132.0), LobbyKit.tap(48.0))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var inside := LobbyKit.row(6)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_child(LobbyGlyph.new("play" if known else "lock", 18, UiKit.CREAM if known else Color(UiKit.INK, 0.5)))
	if word != "":
		inside.add_child(LobbyKit.title(word, 18, UiKit.CREAM if known else UiKit.INK))
	LobbyKit.fill(b, inside)
	b.tooltip_text = Story.page(id).title if known else "Only the host can start it." if plays else "Not seen yet"
	LobbyKit.enable(b, known)
	b.pressed.connect(func():
		close()
		if plays:
			Net.start_prologue()
		else:
			_lobby.watch(id))
	return b

## The Great Key lying down: brass where you have the piece, a hole in the paper where you don't.
class KeyPicture extends Control:
	const GOLD := Color("ffc53d")

	func _init() -> void:
		custom_minimum_size = Vector2(420, 118)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var middle := size / 2.0
		var worlds := Story.key_worlds()
		for shape in _shapes():
			var points := HudArt.moved(shape[1], middle)
			var at: int = StoryProps.PIECES.find(shape[0])
			if at < worlds.size() and Story.has_piece(worlds[at]):
				HudArt.enamel(get_canvas_item(), points, Color("ff5a6e") if shape[0] == "heart" else GOLD if shape[0] != "collar" else Color("e59a35"), 3.5, 3.0)
			else:
				HudArt.fill(get_canvas_item(), HudArt.grown(points, 2.0), Color(UiKit.INK, 0.3))
				HudArt.fill(get_canvas_item(), points, Color("e6cf9f"))
		if Story.has_piece("forest"):      # the holes of the two rings
			for y: float in [-27.0, 27.0]:
				HudArt.disc(get_canvas_item(), middle + Vector2(-112, y), 14.0, UiKit.INK)
				HudArt.disc(get_canvas_item(), middle + Vector2(-112, y + 1.5), 11.0, LobbyKit.PAPER)

	## In the order they are drawn, seen from the middle of the picture.
	func _shapes() -> Array:
		var handle := PackedVector2Array()
		for side: float in [-1.0, 1.0]:
			for i in 21:
				var a := (-0.42 + i / 20.0 * 0.84) * TAU + (0.0 if side < 0.0 else PI) + PI / 2.0
				handle.append(Vector2(-112, side * 27.0) + Vector2(cos(a), sin(a)) * 27.0)
		return [["stem", HudArt.rounded(Rect2(-58, -9, 172, 18), 6.0)], ["teeth", _teeth()], ["handle", Geometry2D.convex_hull(handle)],
			["collar", HudArt.rounded(Rect2(-76, -21, 24, 42), 7.0)], ["heart", HudArt.moved(HudArt.heart(), Vector2(-112, 0), 11.0)]]

	func _teeth() -> PackedVector2Array:
		return PackedVector2Array([Vector2(98, -9), Vector2(150, -9), Vector2(150, 44), Vector2(138, 44), Vector2(138, 24), Vector2(130, 24), Vector2(130, 38), Vector2(118, 38), Vector2(118, 24), Vector2(110, 24), Vector2(110, 44), Vector2(98, 44)])
