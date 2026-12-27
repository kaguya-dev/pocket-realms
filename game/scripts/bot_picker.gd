class_name BotPicker
extends LobbyPopup
## Who comes along without a person: a ready-made companion or one of your own toys, and how clever it is.
## With the id of a bot it changes that one or sends it home. Self-contained: BotSeats opens it.

var _id := 0                   ## the bot this is about, or 0 for a new one
var _pick := {}
var _level := 1
var _cards := {}               ## key of a pick -> its button
var _shelf := HFlowContainer.new()
var _about := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
var _wise := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
static var _last := {"level": 1}

func _init(id := 0) -> void:
	_id = id
	super("Bring a bot along" if id == 0 else Bots.name_of(id), 700.0)
	if id != 0:
		LobbyKit.as_is(card.get_child(0).get_child(0))
	_level = int(Net.players[id].bot.level) if id != 0 else int(_last.level)
	if id == 0:
		_choose_who()
	var line := LobbyKit.row(12)
	line.add_child(LobbyKit.centered(LobbyKit.title("How clever", 22)))
	var names := []
	for i in Bots.data().levels.size():
		names.append([str(i), Bots.data().levels[i].name])
	var chips := LobbyKit.Chips.new(names, str(_level), UiKit.BODY, true)
	LobbyKit.grow(chips)
	chips.picked.connect(func(which):
		_level = int(which)
		_last.level = _level
		if _id != 0:
			Bots.set_level(_id, _level)
		_tell())
	line.add_child(chips)
	body.add_child(line)
	body.add_child(_wise)
	var help := LobbyKit.wrapped(UiKit.label("Bots help, but the adventure is yours. Ask them with emotes: Wave calls them, Angry sends them after what you look at, Sleep makes them wait, Cry asks for help.", UiKit.SMALL))
	body.add_child(help)
	if id == 0:
		buttons([["Cancel", UiKit.SAND, "ui_back", null], ["Bring it", UiKit.TEAL, "ui_buy", _bring]])
	else:
		buttons([["Send home", UiKit.SAND, "ui_back", func(): Bots.remove(_id)], ["Done", UiKit.TEAL, "ui_click", null]])
	_tell()

func _choose_who() -> void:
	_shelf.alignment = FlowContainer.ALIGNMENT_CENTER
	for gap in ["h_separation", "v_separation"]:
		_shelf.add_theme_constant_override(gap, 8)
	var here := Net.players.values().filter(func(p): return p.has("bot")).map(func(p): return str(p.bot.of) + p.loadout["class"])
	for cls: String in Bots.data().companions:
		if not "ready" + cls in here:
			_card({"class": cls}, Bots.data().companions[cls].name, Bots.companion(cls, Profile.data.level))
	for one in Bots.toys():
		if not str(one[0]) + one[1]["class"] in here:
			_card({"toy": one[0]}, one[1].name, Bots.borrowed(one[1], Profile.data.level))
	body.add_child(_shelf)
	body.add_child(_about)
	_choose(_cards.keys()[0])

func _card(pick: Dictionary, called: String, loadout: Dictionary) -> void:
	var kind: Dictionary = GameData.classes()[loadout["class"]]
	var b := LobbyKit.button("", UiKit.SAND, 18)
	b.custom_minimum_size = Vector2(106, 124)
	b.tooltip_text = kind.name
	var stack := LobbyKit.column(0)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(LobbyKit.centered(Portrait.new(loadout, Color(kind.color), 72.0)))
	var name := LobbyKit.trimmed(LobbyKit.as_is(LobbyKit.title(called, 18)))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(name)
	LobbyKit.hold(b, stack, Vector4(7, 5, 7, 11))
	var key := str(pick)
	b.set_meta("pick", pick)
	b.set_meta("cls", loadout["class"])
	b.pressed.connect(_choose.bind(key))
	_cards[key] = b
	_shelf.add_child(b)

func _choose(key: String) -> void:
	for other in _cards:
		LobbyKit.recolor(_cards[other], UiKit.GOLD if other == key else UiKit.SAND)
	_pick = _cards[key].get_meta("pick")
	_tell()

func _tell() -> void:
	_wise.text = Bots.data().levels[_level].text
	if _pick.is_empty():
		return
	var cls: String = _pick.get("class", "")
	if cls == "":
		_about.text = "Your own toy, borrowed at your level. It keeps its things and learns nothing."
	else:
		_about.text = "%s · %s" % [LobbyKit.t(GameData.classes()[cls].name), LobbyKit.t(Bots.data().moods[Bots.data().companions[cls].mood].name)]

func _bring() -> void: Bots.add(_pick.merged({"level": _level}))
