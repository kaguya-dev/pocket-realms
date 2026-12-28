class_name LobbyPlay
extends LobbyPage
## Where to go, how hard, and the big start button. The globes stand on the map (WorldMap), which opens
## beside this page and closes again; the page is the card for both.

const WORDS := ["Gentle toys. Lovely for a first trip.", "A fair fight with a few surprises.", "Bring a build you trust.",
	"Stick together, or else.", "Every spring wound far too tight."]

var _heading: Label
var _map: Button               ## to the map and back
var _map_words: Label
var _map_sign: Control
var _globe: LobbyGlobeButton
var _name: Label
var _about: Label
var _gears: Button
var _gears_found: Label
var _waits: Button            ## who waits at the end, where the host has a choice: a beaten boss can be met again
var _level: Label
var _stars: Array[LobbyGlyph] = []
var _easier: Button
var _harder: Button
var _skull: Button            ## Hardcore: one life, double XP
var _skull_sign := LobbyGlyph.new("skull", 32)
var _ribbon_skull := LobbyGlyph.new("skull", 19, UiKit.GOLD)
var _hint: Label
var _rule: Button             ## the house rule
var _rule_name: Label
var _rule_sign := RulePopup.Token.new("", 34)
var _who: Label               ## who is ready, once friends are here
var _big: Button
var _warned := false
var folded := false            ## on the map: only the ribbon in the corner
var _frame: Control            ## the tray with its wood
var _glide: Tween
var _hide: Button              ## folds the card away
var _ride: Button
var _ribbon: PanelContainer
var _ribbon_name: Label
var _ribbon_stars: Array[LobbyGlyph] = []
var _go: Button

func build_page() -> void:
	var stack := LobbyKit.column(3 if is_short() else 7)
	tray.add_child(stack)
	_heading = heading("", 22)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_frame = tray.get_parent()
	stack.add_child(_heading)
	stack.add_child(_door())
	var words := LobbyKit.column(0)
	stack.add_child(words)
	_name = UiKit.sign_text("", 28, UiKit.GOLD)
	_about = LobbyKit.wrapped(UiKit.label("", 17, UiKit.CREAM))
	_about.custom_minimum_size.y = 0 if is_short() else 44
	for l: Label in [_name, _about]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(LobbyKit.trimmed(_name))
	var line := LobbyKit.row(8)      # beside the boss, where it takes no height of its own
	words.add_child(line)
	var said := LobbyKit.grow(LobbyKit.column(0))
	said.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(said)
	line.add_child(LobbyKit.centered(_gear_button()))
	said.add_child(_about)
	_waits = LobbyKit.button("", UiKit.SAND, 17)
	_waits.custom_minimum_size.y = LobbyKit.tap(40)
	_waits.clip_text = true
	_waits.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_waits.tooltip_text = "Choose who waits at the end"
	_waits.pressed.connect(_next_choice)
	said.add_child(_waits)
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
	_make_ribbon()

## How many of this world's seven gears are found; a press lists them.
func _gear_button() -> Button:
	_gears = LobbyKit.button("", UiKit.SAND)
	_gears.tooltip_text = "Gears"
	_gears.custom_minimum_size = Vector2(84, LobbyKit.tap(40))
	_gears.pressed.connect(func(): lobby.popup(GearsPopup.new(lobby.world_id)))
	var inside := LobbyKit.row(4)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_child(LobbyGlyph.new("cog", 22))
	_gears_found = LobbyKit.title("", 19)
	_gears_found.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inside.add_child(_gears_found)
	LobbyKit.fill(_gears, inside, Vector4(6, 2, 6, 7))
	return _gears

# --- Folded away on the map ---------------------------------------------------------------------------

## What stays of the card in the corner: where, how hard, and Start.
func _make_ribbon() -> void:
	_ribbon = LobbyKit.board(LobbyKit.OAK, 8, 18)
	add_child(_ribbon)
	var cloth := LobbyKit.felt(Color("3b7f6e"), 12)
	_ribbon.add_child(cloth)
	var line := LobbyKit.row(12)
	cloth.add_child(line)
	var back := LobbyKit.sign_button("left", UiKit.SAND, 52, "Show the menu")
	back.pressed.connect(func(): fold(false, true))
	line.add_child(LobbyKit.centered(back))
	var words := LobbyKit.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_ribbon_name = UiKit.sign_text("", 22, UiKit.GOLD)
	words.add_child(_ribbon_name)
	var stars := LobbyKit.row(3)
	for i in GameData.DIFFICULTIES.size():
		_ribbon_stars.append(LobbyGlyph.new("star", 17))
		stars.add_child(_ribbon_stars[i])
	stars.add_child(_ribbon_skull)
	words.add_child(stars)
	line.add_child(words)
	_go = LobbyKit.go_button("Start", 28)
	_go.custom_minimum_size.x = 150
	_go.pressed.connect(_pressed)
	line.add_child(_go)
	_ribbon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ribbon.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ribbon.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ribbon.visible = false

## Folds the card into the ribbon, or opens it. `by_hand`: with its key or button, which is remembered.
func fold(on: bool, by_hand := false) -> void:
	on = on and lobby.map.is_open
	if by_hand:
		Settings.set_value("map_menu", not on)
	if on == folded:
		return
	folded = on
	if _glide:
		_glide.kill()
	_glide = create_tween().set_parallel()
	var away := width + 60.0
	_frame.visible = true
	_ribbon.visible = on
	_glide.tween_property(_frame, "position:x", away if on else 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if on else Tween.EASE_OUT)
	if on:
		_ribbon.pivot_offset = _ribbon.size
		_ribbon.scale = Vector2(0.4, 0.8)
		_glide.tween_property(_ribbon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_glide.chain().tween_callback(func(): _frame.visible = false)
	lobby.show_bar(not on)
	refresh()
	_keep_focus.call_deferred()

func _keep_focus() -> void:
	if lobby.can_steer() and lobby.page == "play":
		first_focus().grab_focus(true)

## Where the ribbon lies on the screen, or nothing.
func ribbon_rect() -> Rect2: return Rect2(_ribbon.global_position, _ribbon.size) if folded else Rect2()

func covers() -> float: return 0.0 if folded else width

func choose_ride() -> void: lobby.popup(RidePopup.new())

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
	_map_sign = LobbyKit.centered(LobbyGlyph.new("map", 30))
	line.add_child(_map_sign)
	_map_words = LobbyKit.title("", 23)
	_map_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_map_words)
	LobbyKit.fill(_map, line, Vector4(8, 3, 8, 8))
	LobbyKit.grow(_map)
	var both := LobbyKit.row(8)
	both.add_child(_map)
	_hide = LobbyKit.sign_button("right", UiKit.SAND, 52, "Hide the menu")
	_hide.size_flags_vertical = Control.SIZE_FILL
	_hide.pressed.connect(func(): fold(true, true))
	both.add_child(_hide)
	return both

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
	_skull = LobbyKit.button("", UiKit.SAND)
	_skull.custom_minimum_size = Vector2.ONE * LobbyKit.tap(60)
	_skull.tooltip_text = "Hardcore: one life each. Double XP, but only if you win."
	_skull.pressed.connect(func(): lobby.choose_hardcore(not lobby.hardcore))
	LobbyKit.fill(_skull, _skull_sign, Vector4(12, 9, 12, 14))
	for part in [_easier, note, _harder, _skull]:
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
	LobbyKit.grow(_rule)
	var both := LobbyKit.row(8)
	both.add_child(_rule)
	_ride = LobbyKit.button("", UiKit.SAND)
	_ride.tooltip_text = "Our ride"
	_ride.custom_minimum_size = Vector2(LobbyKit.tap(60), LobbyKit.tap(48))
	_ride.pressed.connect(choose_ride)
	var picture := Control.new()
	LobbyKit.fill(_ride, picture, Vector4.ZERO)
	picture.draw.connect(func(): _draw_cart(picture))
	both.add_child(_ride)
	return both

## A little cart, for the button.
static func _draw_cart(on: Control) -> void:
	var at := on.size / 2.0 - Vector2(0, 3)
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-16, -8), at + Vector2(16, -8), at + Vector2(13, 5), at + Vector2(-13, 5)]), UiKit.INK)
	on.draw_rect(Rect2(at + Vector2(7, -16), Vector2(5, 9)), UiKit.INK)
	for x: float in [-8.0, 8.0]:
		on.draw_circle(at + Vector2(x, 8), 5.5, UiKit.INK, true, -1, true)
		on.draw_circle(at + Vector2(x, 8), 2.2, UiKit.SAND, true, -1, true)

## What a locked globe still needs, one line for each.
func tell_locked(id: String) -> void: lobby.popup(GearsPopup.new(id, true))

func _step(by: int) -> void:
	lobby.choose_difficulty(clampi(lobby.difficulty + by, 0, GameData.DIFFICULTIES.size() - 1))

## "" leaves it to the ladder, or to chance where all four are beaten.
func _choices() -> Array:
	var again: Array = Profile.progress.choices(lobby.world_id).filter(Profile.progress.has_beaten)
	return [""] + again

func _next_choice() -> void:
	var all := _choices()
	lobby.choose_boss(all[(all.find(lobby.boss) + 1) % all.size()])

func opened() -> void: _warned = false

func closed() -> void: fold(false)

func first_focus() -> Control: return _go if folded else _big

## On the map your toys are out there.
func uses_bench() -> bool: return not lobby.map.is_open

## The button to the map and back.
func map_button() -> Button: return _map

## The party reached the globe: the card nods.
func arrive() -> void:
	if _name.is_inside_tree():
		HudArt.bounce(_name, 1.12)

func prompts() -> Array:
	if not lobby.map.is_open and not Net.is_host():
		return []
	if not lobby.map.is_open:
		return [["keep", "How hard"], ["tidy", "House rule"]]
	_add_map_keys.call_deferred()
	return ([["walk", "Ride"]] if Net.is_host() else []) + ([["keep", "How hard"]] if Net.is_host() else [])

## The map's own keys stand first in the line at the bottom.
func _add_map_keys() -> void:
	if not lobby.map.is_open or lobby._footer.get_child_count() == 0:
		return
	var row: Control = lobby._footer.get_child(-1)
	if row.has_meta("map"):
		return
	row.set_meta("map", true)
	var at := 1 if Net.is_host() else 0
	for key in [["zoom", "Zoom"], ["menu", "Menu"]]:
		var pair := MapKey.pair(key[0], key[1])
		row.add_child(pair)
		row.move_child(pair, at)
		at += 1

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
		refresh.call_deferred()
	elif lobby.not_ready().is_empty() or _warned:
		lobby.start()
	else:
		_warned = true
		refresh()
		LobbyKit.wiggle(_go if folded else _big)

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
	_gears_found.text = "%d/%d" % [Profile.progress.gears(lobby.world_id), Progress.gears_of(lobby.world_id).size()]
	var next: String = Profile.progress.next_boss(lobby.world_id) if host else ""
	var waits: String = lobby.boss if lobby.boss and host else next
	var line: String = LobbyKit.t("Next boss: %s" if waits == next else "Boss again: %s") % LobbyKit.t(GameData.enemies()[waits].name) if waits else LobbyKit.t("Any boss may wait")
	_waits.visible = host and _choices().size() > 1
	_waits.text = line
	_about.visible = not _waits.visible
	_about.text = line if waits else world.text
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
	var one_life: bool = lobby.hardcore
	_skull.visible = host or one_life
	_skull.disabled = not host
	_skull.focus_mode = Control.FOCUS_ALL if host else Control.FOCUS_NONE
	LobbyKit.recolor(_skull, UiKit.CORAL if one_life else UiKit.SAND)
	_skull_sign.color = UiKit.CREAM if one_life else UiKit.INK
	_ribbon_skull.visible = one_life
	_easier.visible = host
	_harder.visible = host
	for arrow in [[_easier, chosen > 0], [_harder, chosen < GameData.DIFFICULTIES.size() - 1]]:
		LobbyKit.enable(arrow[0], arrow[1])
		arrow[0].modulate.a = 1.0 if arrow[1] else 0.4
	var foes: Vector2i = Profile.progress.level_span(lobby.world_id, chosen, Net.party_level(), lobby.boss)
	var mood: String = WORDS[chosen] if foes.x - Net.party_level() < 3.0 else "Far above your level. Good luck in there!"
	if one_life:
		mood = "Hardcore: one life, double XP if you win."
	_hint.text = ("" if is_short() and not one_life else LobbyKit.t(mood) + "\n") + LobbyKit.t("Enemies: level %d to %d") % [foes.x, foes.y]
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
	_hide.visible = lobby.map.is_open
	_map_sign.visible = not lobby.map.is_open      # the words need the room
	_ride.visible = lobby.map.is_open
	_ribbon_name.text = world.name
	for i in _ribbon_stars.size():
		_ribbon_stars[i].color = UiKit.GOLD if i <= chosen else Color(UiKit.INK, 0.45)
	_go.text = _big.text
	_go.set_meta("sfx", _big.get_meta("sfx"))
	_go.tooltip_text = LobbyKit.t(_who.text)
	LobbyKit.recolor(_go, UiKit.GOLD if not host and lobby.mine().get("ready", false) else UiKit.TEAL)
