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
	_editor.sells = true
	_editor.wanted.connect(func(part: String, id: String): lobby.stage.try_look({part: id} if part != "" else {}))
	_editor.shop.connect(_go_shopping)

func opened() -> void: (func(): _editor.open_group(_editor.group)).call_deferred()

func closed() -> void: lobby.stage.try_look({})

## To the mirror in the shop, where this look can be bought.
func _go_shopping(part: String, id: String) -> void:
	lobby.open_page("shop")
	var stall: LobbyPage = lobby._pages.shop
	if stall.has_method("show_look"):
		stall.call("show_look", part, id)

func first_focus() -> Control: return _editor.first_focus()

func _frame(part: String, back: bool) -> void:
	if visible:
		if part != "":
			lobby.stage.frame(part)
		lobby.stage.look_back(back)
		_editor.turned(back)

func refresh() -> void:
	var covered := {}
	for slot in ["hat", "armor"]:
		var worn := Profile.equipped(slot)
		if not worn.is_empty() and not Profile.data.look.hide[slot]:
			covered[slot] = LobbyKit.t("Covered by your %s. Hide it in Gear.") % LobbyKit.t(GameData.items()[worn.id].name)
	_editor.show_look(Profile.data.look, covered)
