class_name HudMedals
extends VBoxContainer
## The middle of the results: a title for every player, the mission's goals, and what it opened.

func _init(state: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	for id in Profile.run.opened:
		add_child(_opened(id))
	for feat in Profile.run.feats:
		add_child(_feat(feat[0], feat[1]))
	var awards: Dictionary = state.get("awards", {})
	var list := Net.players.keys().filter(func(id): return awards.has(int(Net.players[id].slot)))
	list.sort_custom(func(a, b): return Net.players[a].slot < Net.players[b].slot)
	var goals := _goals(state.get("goals", []), 420.0 if list.size() == 1 else 236.0)
	var beside := goals != null and list.size() in [1, 2, 3, 4]      # there is room next to the titles
	if beside:
		var line := LobbyKit.row(20)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var grid := GridContainer.new()
		grid.columns = 1 if list.size() == 1 else 2
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for gap in ["h_separation", "v_separation"]:
			grid.add_theme_constant_override(gap, 8)
		for id in list:
			grid.add_child(_medal(id, awards))
		line.add_child(grid)
		line.add_child(goals)
		add_child(line)
		return
	if list:
		var flow := HFlowContainer.new()
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flow.custom_minimum_size.x = 810.0      # three in a row
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 8)
		for id in list:
			flow.add_child(_medal(id, awards))
		add_child(flow)
	if goals:
		goals.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		add_child(goals)

func _medal(id: int, awards: Dictionary) -> Control:
	var info: Dictionary = Net.players[id]
	var words := Awards.title(awards[int(info.slot)])
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UiKit.block(GameData.SLOT_COLORS[int(info.slot)].lerp(UiKit.CREAM, 0.5), 14, 10, 4))
	var line := LobbyKit.row(10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(line)
	line.add_child(LobbyKit.centered(Portrait.new(info.loadout, GameData.SLOT_COLORS[int(info.slot)], 62)))
	var col := LobbyKit.column(-3)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.custom_minimum_size.x = 168
	line.add_child(col)
	col.add_child(LobbyKit.as_is(UiKit.label(info.name, UiKit.SMALL, UiKit.MUTED)))
	col.add_child(LobbyKit.wrapped(LobbyKit.title(words[0], 20)))
	col.add_child(LobbyKit.wrapped(UiKit.label(words[1], UiKit.SMALL)))
	return plate

func _goals(goals: Array, wide: float) -> Control:
	var rule := Modifiers.info(Modifiers.current())
	if goals.is_empty() and rule.is_empty():
		return null
	var col := LobbyKit.column(3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	if rule:
		var line := LobbyKit.row(8)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(LobbyKit.centered(RulePopup.Token.new(Modifiers.current(), 30)))
		line.add_child(LobbyKit.title(rule.name, 19))
		col.add_child(line)
	for goal in goals:
		col.add_child(HudGoals.goal_row(goal, UiKit.BODY, wide))
	return col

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
	label.custom_minimum_size.x = minf(UiKit.title_font().get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 4.0, 560.0)
	line.add_child(label)
	LobbyKit.ignore_mouse(line)
	return line

## A globe you can visit from now on.
static func _opened(id: String) -> Control:
	var line := LobbyKit.row(14)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var globe := LobbyGlobeButton.new(id)
	globe.custom_minimum_size = Vector2(92, 104)
	globe.focus_mode = Control.FOCUS_NONE
	line.add_child(globe)
	var words := LobbyKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(UiKit.label("A new snow globe is open!", UiKit.BODY, LobbyKit.GOOD))
	words.add_child(LobbyKit.title(GameData.world(id).name, 26))
	line.add_child(words)
	LobbyKit.ignore_mouse(line)
	return line
