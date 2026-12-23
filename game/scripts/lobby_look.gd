class_name LobbyLook
extends LobbyPage
## Changes how your toy looks.

var _editor := LobbyEditor.new()

func build_page() -> void:
	var window := ScrollContainer.new()      # only moves when the screen is too short
	window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.follow_focus = true
	tray.add_child(window)
	LobbyKit.grow(_editor)
	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	window.add_child(_editor)
	_editor.picked.connect(Profile.set_look)
	_editor.shuffled.connect(func(changes: Dictionary):
		Profile.data.look.merge(changes, true)
		Profile.save())
	_editor.framed.connect(_frame)

func opened() -> void: (func(): _editor.open_group(_editor.group)).call_deferred()

func first_focus() -> Control: return _editor.first_focus()

func _frame(part: String, back: bool) -> void:
	if visible:
		if part != "":
			lobby.stage.frame(part)
		lobby.stage.look_back(back)
		_editor.turned(back)

func refresh() -> void:
	var vest := Profile.equipped("armor")
	var covered := ""
	if not vest.is_empty() and not Profile.data.look.hide.armor:
		covered = LobbyKit.t("Covered by your %s. Hide it in Gear.") % LobbyKit.t(GameData.items()[vest.id].name)
	_editor.show_look(Profile.data.look, covered)
