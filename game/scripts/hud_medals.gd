class_name HudMedals
## Lines with good news: a feat that is done, a new snow globe that is open.

## A feat of the Golden Toys (see Mastery) that this mission finished.
static func _feat(text: String, golden: bool) -> Control:
	var line := LobbyKit.row(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyKit.centered(LobbyGlyph.new("crown", 30, Color("e0921a"))))
	var words := LobbyKit.t("Feat done: %s") % LobbyKit.t(text)
	if golden:
		words += "\n" + LobbyKit.t("That was the last one. Your toy turns gold!")
	var label := LobbyKit.as_is(LobbyKit.title(words, 20))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = minf(UiKit.title_font().get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 4.0, 380.0)
	line.add_child(label)
	LobbyKit.ignore_mouse(line)
	return line

## One life each, and won: what it paid, and a new skull if there is one.
static func hardcore(xp: int, boss: String) -> Control:
	var line := LobbyKit.row(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyKit.centered(LobbyGlyph.new("skull", 34, Hardcore.RED)))
	var words := LobbyKit.column(0)
	words.add_child(LobbyKit.as_is(LobbyKit.title(LobbyKit.t("Hardcore: +%d XP on top") % xp, 20)))
	if boss != "":
		words.add_child(UiKit.label("A new skull on your trophy shelf!", UiKit.SMALL, LobbyKit.GOOD))
	line.add_child(words)
	LobbyKit.ignore_mouse(line)
	return line

static func path_waits() -> Control:
	var line := LobbyKit.row(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyKit.centered(LobbyGlyph.new("up", 28, LobbyKit.GOOD)))
	var words := LobbyKit.column(0)
	words.add_child(LobbyKit.title("You can choose a class path!", 20))
	words.add_child(UiKit.label("It waits on the Build page.", UiKit.SMALL, UiKit.MUTED))
	line.add_child(words)
	LobbyKit.ignore_mouse(line)
	return line

## A globe you can visit from now on.
static func _opened(id: String) -> Control:
	var line := LobbyKit.row(14)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var globe := LobbyGlobeButton.new(id)
	globe.custom_minimum_size = Vector2(74, 78)
	globe.focus_mode = Control.FOCUS_NONE
	line.add_child(globe)
	var words := LobbyKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(UiKit.label("A new snow globe is open!", UiKit.BODY, LobbyKit.GOOD))
	words.add_child(LobbyKit.title(GameData.world(id).name, 26))
	line.add_child(words)
	LobbyKit.ignore_mouse(line)
	return line
