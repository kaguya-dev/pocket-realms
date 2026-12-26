class_name LobbyPlay
extends LobbyPage
## Where to go, how hard, and the big start button. The globes stand on the map (WorldMap), which opens
## beside this page and closes again; the page is the card for both.

const WORDS := ["Gentle toys. Lovely for a first trip.", "A fair fight with a few surprises.", "Bring a build you trust.",
	"Stick together, or else.", "Every spring wound far too tight."]

const LOCKS := {"bosses": "Beat the boss of each of these worlds first.", "secrets": "Find the secret in each of these worlds first."}

var _heading: Label
var _map: Button               ## to the map and back
var _map_words: Label
var _globe: LobbyGlobeButton
var _name: Label
var _about: Label
var _level: Label
var _stars: Array[LobbyGlyph] = []
var _easier: Button
var _harder: Button
var _hint: Label
var _rule: Button             ## the house rule
var _rule_name: Label
var _rule_sign := RulePopup.Token.new("", 34)
var _who: Label               ## who is ready, once friends are here
var _big: Button
var _warned := false

func build_page() -> void:
	var stack := LobbyKit.column(3 if is_short() else 7)
	tray.add_child(stack)
	_heading = heading("", 22)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stack.add_child(_heading)
	stack.add_child(_door())
	var words := LobbyKit.column(0)
	stack.add_child(words)
	_name = UiKit.sign_text("", 28, UiKit.GOLD)
	_about = LobbyKit.wrapped(UiKit.label("", 17, UiKit.CREAM))
	_about.custom_minimum_size.y = 0 if is_short() else 44
	for l: Label in [_name, _about]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(l)
	stack.add_child(LobbyKit.space())
	stack.add_child(_difficulty())
	stack.add_child(_house_rule())
	_hint = LobbyKit.wrapped(UiKit.label("", 17, UiKit.CREAM))
	_hint.custom_minimum_size.y = 0 if is_short() else 44
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_hint)
	stack.add_child(LobbyKit.space())
	_who = LobbyKit.wrapped(UiKit.sign_text("", 18, UiKit.GOLD))
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_who)
	_big = LobbyKit.go_button("Start", 40)
	_big.custom_minimum_size.y = 68 if is_short() else 74
	_big.pressed.connect(_pressed)
	stack.add_child(_big)

## The picked globe and the way to all the others.
func _door() -> Control:
	_map = LobbyKit.button("", UiKit.SAND)
	_map.custom_minimum_size.y = 78 if is_short() else 124
	_map.pressed.connect(func(): lobby.close_map() if lobby.map.is_open else lobby.open_map())
	var line := LobbyKit.row(12)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_globe = LobbyGlobeButton.new(lobby.world_id)
	_globe.custom_minimum_size = Vector2(66, 60) if is_short() else Vector2(96, 104)
	line.add_child(LobbyKit.centered(_globe))
	line.add_child(LobbyKit.centered(LobbyGlyph.new("map", 30)))
	_map_words = LobbyKit.title("", 23)
	_map_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_map_words)
	LobbyKit.fill(_map, line, Vector4(8, 3, 8, 8))
	return _map

## One strip: easier, the name with its stars, harder.
func _difficulty() -> Control:
	var strip := LobbyKit.row(8)
	_easier = LobbyKit.sign_button("left", UiKit.SAND, 60, "Easier")
	_harder = LobbyKit.sign_button("right", UiKit.SAND, 60, "Harder")
	_easier.pressed.connect(_step.bind(-1))
	_harder.pressed.connect(_step.bind(1))
	var note := LobbyKit.grow(LobbyKit.paper(LobbyKit.PAPER, 6))
	var lines := LobbyKit.column(-1)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	note.add_child(lines)
	_level = LobbyKit.title("", 23)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(_level)
	var stars := LobbyKit.row(4)
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in GameData.DIFFICULTIES.size():
		_stars.append(LobbyGlyph.new("star", 18))
		stars.add_child(_stars[i])
	lines.add_child(stars)
	for part in [_easier, note, _harder]:
		strip.add_child(part)
	return strip

func _house_rule() -> Control:
	_rule = LobbyKit.button("", UiKit.SAND)
	_rule.custom_minimum_size.y = LobbyKit.tap(48)
	_rule.pressed.connect(func(): lobby.popup(RulePopup.new(lobby.modifier, lobby.choose_modifier)))
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyKit.centered(_rule_sign))
	_rule_name = LobbyKit.title("", 20)
	_rule_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_rule_name)
	LobbyKit.fill(_rule, line, Vector4(8, 3, 8, 8))
	return _rule

## What a locked globe still needs, one line for each.
func tell_locked(id: String) -> void:
	var box := LobbyPopup.new("Still locked")
	var by: String = GameData.world(id).unlock
	box.body.add_child(LobbyKit.centered(LobbyKit.title(GameData.world(id).name, 26)))
	var why := LobbyKit.wrapped(UiKit.label(LOCKS[by], 20))
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.body.add_child(why)
	var list := LobbyKit.column(6)
	box.body.add_child(LobbyKit.centered(list))
	for need: String in Profile.openers(id):
		var done: bool = need in Profile.account.secrets if by == "secrets" else int(Profile.account.beaten.get(need, 0)) > 0
		var line := LobbyKit.row(10)
		line.add_child(LobbyKit.centered(HudGoals.Box.new("check" if done else "", LobbyKit.GOOD, 26)))
		line.add_child(UiKit.label(GameData.world(need).name, 20))
		list.add_child(line)
	box.buttons([["OK", UiKit.TEAL, "ui_back", null]])
	lobby.popup(box)

func _step(by: int) -> void:
	lobby.choose_difficulty(clampi(lobby.difficulty + by, 0, GameData.DIFFICULTIES.size() - 1))

func opened() -> void: _warned = false

func first_focus() -> Control: return _big

## On the map your toys are out there.
func uses_bench() -> bool: return not lobby.map.is_open

## The button to the map and back.
func map_button() -> Button: return _map

## The party reached the globe: the card nods.
func arrive() -> void:
	if _name.is_inside_tree():
		HudArt.bounce(_name, 1.12)

func prompts() -> Array:
	if not Net.is_host():
		return []
	return ([["walk", "Walk"]] if lobby.map.is_open else []) + [["keep", "How hard"], ["tidy", "House rule"]]

func shortcut(what: String) -> bool:
	if not Net.is_host():
		return false
	if what == "keep":
		lobby.choose_difficulty((lobby.difficulty + 1) % GameData.DIFFICULTIES.size())
		Sound.play("ui_click", null, 0.4)
	else:
		_rule.pressed.emit()
	return true

func _pressed() -> void:
	if not Net.is_host():
		Net.set_ready(not lobby.mine().get("ready", false))
	elif lobby.not_ready().is_empty() or _warned:
		lobby.start()
	else:
		_warned = true
		refresh()
		LobbyKit.wiggle(_big)

func refresh() -> void:
	var host := Net.is_host()
	var chosen: int = lobby.difficulty
	var world := GameData.world(lobby.world_id)
	_heading.text = LobbyKit.t("Where to?") if host else LobbyKit.t("%s picks the trip") % lobby.host_name()
	_heading.visible = not (host and is_short())      # the globes speak for themselves
	_globe.world_id = lobby.world_id
	_globe.queue_redraw()
	_map_words.text = "Back to the bench" if lobby.map.is_open else "Open the map" if host else "Look at the map"
	_name.text = world.name
	_about.text = world.text
	_level.text = GameData.DIFFICULTIES[chosen]
	for i in _stars.size():
		_stars[i].color = UiKit.INK if i <= chosen else Color(UiKit.INK, 0.18)
	var rule := Modifiers.info(lobby.modifier)
	_rule_sign.id = lobby.modifier
	_rule_name.text = LobbyKit.t("House rule: %s") % LobbyKit.t(rule.name) if rule else LobbyKit.t("House rule: none")
	_rule.tooltip_text = "%s\n%s" % [LobbyKit.t(rule.text), LobbyKit.t(rule.reward)] if rule else ""
	_rule.disabled = not host
	_rule.focus_mode = Control.FOCUS_ALL if host else Control.FOCUS_NONE
	_rule.visible = host or not rule.is_empty()
	_easier.visible = host
	_harder.visible = host
	for arrow in [[_easier, chosen > 0], [_harder, chosen < GameData.DIFFICULTIES.size() - 1]]:
		LobbyKit.enable(arrow[0], arrow[1])
		arrow[0].modulate.a = 1.0 if arrow[1] else 0.4
	var foes := GameData.enemy_level(lobby.world_id, chosen, Net.party_level())
	var mood: String = WORDS[chosen] if foes - Net.party_level() < 5.0 else "Far above your level. Good luck in there!"
	_hint.text = ("" if is_short() else LobbyKit.t(mood) + "\n") + LobbyKit.t("Enemies: level %d") % foes
	if Bots.ids():
		_hint.text += " · " + LobbyKit.t("With %d bot" if Bots.ids().size() == 1 else "With %d bots") % Bots.ids().size()
	if Bots.people().size() > 1:
		_hint.text += " · " + LobbyKit.t("For %d players") % Bots.people().size()
	elif chosen == lobby.fitting_difficulty():
		_hint.text += " · " + LobbyKit.t("Fits you")
	elif host and chosen < lobby.fitting_difficulty():
		_hint.text += " · " + LobbyKit.t("Easy for you")
	var waiting: Array = lobby.not_ready()
	if waiting.is_empty():
		_warned = false
	if host:
		_big.text = "Start anyway" if _warned else "Start"
		_big.add_theme_font_size_override("font_size", 28 if _warned else 40)      # long in Portuguese
		_big.set_meta("sfx", "ui_start" if waiting.is_empty() or _warned else "ui_error")
		if Bots.people().size() < 2:
			_who.text = ""
		elif waiting.is_empty():
			_who.text = "Everyone is ready!"
		else:
			_who.text = LobbyKit.t("%s isn't ready yet.") % waiting[0] if waiting.size() == 1 else LobbyKit.t("%d friends aren't ready yet.") % waiting.size()
	else:
		var ready: bool = lobby.mine().get("ready", false)
		_big.text = "Ready!" if ready else "I'm ready"
		LobbyKit.recolor(_big, UiKit.GOLD if ready else UiKit.TEAL)
		_big.set_meta("sfx", "ui_back" if ready else "ui_ready")
		_who.text = LobbyKit.t("Waiting for %s to start.") % lobby.host_name() if ready else LobbyKit.t("Press when you're set to go.")
	_who.visible = _who.text != ""
