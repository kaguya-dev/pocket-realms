class_name HudPause
extends ColorRect
## The break menu. The game goes on behind it. Everything that ends a mission asks first.

signal closed
var _card := HudResults.Note.panel(Vector2(30, 16))
var _resume: Button
var _center := CenterContainer.new()
var _popup: LobbyPopup          ## settings, or a question

func _init() -> void:
	color = Color(UiKit.INK, 0.5)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _ready() -> void:
	theme = LobbyKit.theme()
	add_child(_center)
	Handheld.keep_safe(_center)
	_card.custom_minimum_size.x = 430
	_center.add_child(_card)

## Built when it opens: the party, the language and the size of things may have changed.
func _build() -> void:
	LobbyKit.clear(_card)
	var col := LobbyKit.column(12)
	_card.add_child(col)
	var words := LobbyKit.column(2)
	col.add_child(words)
	_line(words, UiKit.sign_text("Taking a break?", 36, UiKit.GOLD))
	_line(words, UiKit.label("The game keeps going for everyone else." if _friends() else "Careful, the enemies don't take breaks.", UiKit.BODY, UiKit.MUTED))
	_resume = LobbyKit.go_button("Keep playing", 26, "ui_back")
	_resume.pressed.connect(func(): closed.emit())
	col.add_child(_resume)
	var settings := LobbyKit.SignedButton.new("cog", "Settings")
	settings.pressed.connect(_open_settings)
	var noting: bool = Telemetry.alpha != null and Telemetry.is_on()
	var pair: Control = LobbyKit.row(10) if noting else col      # one more line would not fit on a phone
	if noting:
		col.add_child(pair)
	pair.add_child(settings)
	if PhotoMode.allowed(Net.world):
		var photo := LobbyKit.SignedButton.new("camera", "Photo mode")
		photo.pressed.connect(_take_photo)
		pair.add_child(photo)
	if noting:
		for b in pair.get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# F8 for fingers and gamepads, private test versions only
		var odd := LobbyKit.SignedButton.new("pencil", "Something odd here")
		odd.pressed.connect(_note_it)
		col.add_child(odd)
	if Net.is_host():
		var back := LobbyKit.SignedButton.new("back", "Back to the lobby")
		back.pressed.connect(_ask_lobby)
		col.add_child(back)
	var leave := LobbyKit.danger_button("Leave the game" if Net.is_host() else "Leave party")
	leave.glyph = "door"
	leave.pressed.connect(func(): _open(ask_leave()))
	col.add_child(leave)
	var ips: Array = Net.lan_addresses() if Net.is_host() else []
	if ips:
		_line(col, UiKit.label(LobbyKit.t("Friends can join at %s") % ips[0], UiKit.BODY, UiKit.MUTED))

func _line(col: VBoxContainer, words: Label) -> void:
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(words)

## "Bia, Rui and Max": everybody but you.
static func _friends() -> String:
	var names: Array = []
	for id in Net.players:
		if id != Net.my_id():
			names.append(str(Net.players[id].name))
	if names.size() < 2:
		return "".join(names)
	return LobbyKit.t("%s and %s") % [", ".join(names.slice(0, -1)), names[-1]]

func _ask_lobby() -> void:
	var friends := _friends()
	var why := LobbyKit.t("The mission ends for %s, too.") % friends if friends else LobbyKit.t("The mission ends here.")
	_open(_question("Back to the lobby?", why, "End the mission", func(): Net.return_to_lobby()))

## Also asked by the results.
static func ask_leave() -> LobbyPopup:
	var friends := _friends()
	var why := LobbyKit.t("The mission ends here.")
	if friends:
		why = LobbyKit.t("This is your party, so it closes for %s, too.") % friends if Net.is_host() else LobbyKit.t("The others play on without you.")
	return _question("Leave the game?" if Net.is_host() else "Leave the party?", why, "Leave", func(): Net.leave())

static func _question(heading: String, why: String, yes: String, action: Callable) -> LobbyPopup:
	var box := LobbyPopup.new(heading, 500)
	box.theme = LobbyKit.theme()
	for words in [why, LobbyKit.t("Everything you found is already saved.")]:
		var l := LobbyKit.wrapped(UiKit.label(words, 20))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.body.add_child(l)
	box.buttons([["Stay", UiKit.SAND, "ui_back", null], [yes, UiKit.CORAL, "ui_click", action]])
	return box

## Alone the game really stops for it.
func _take_photo() -> void:
	closed.emit()
	var hud: Hud = Net.world.hud
	var photo := PhotoMode.in_mission(Net.world)
	hud.visible = false
	photo.closed.connect(func(): hud.visible = true)
	Net.world.add_child(photo)

## The note and its picture are about the game, so the menu goes first.
func _note_it() -> void:
	closed.emit()
	await get_tree().create_timer(0.3, true, false, true).timeout
	Telemetry.note()

func _open_settings() -> void:
	var before := [TranslationServer.get_locale(), LobbyKit.large()]
	_open(SettingsPopup.new())
	_popup.closed.connect(func():
		if visible and before != [TranslationServer.get_locale(), LobbyKit.large()]:
			_build.call_deferred()
			(func(): _resume.grab_focus(InputMode.is_touch())).call_deferred())

func _open(box: LobbyPopup) -> void:
	_popup = box
	box.open(self, _center)

func _unhandled_input(event: InputEvent) -> void:
	if visible and is_instance_valid(_popup) and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_popup.close()

func open() -> void:
	visible = true
	_build()
	UiKit.pop_in(_card)
	_resume.grab_focus(InputMode.is_touch())      # fingers need no focus ring

func close() -> void:
	if visible:
		visible = false
		if is_instance_valid(_popup):
			_popup.close()
