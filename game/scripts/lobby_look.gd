class_name LobbyLook
extends LobbyPage
## Changes how your toy looks.

var _editor := LobbyEditor.new()
var _part := "whole"

func build_page() -> void:
	_editor.part = "hat"
	_editor.sells = true
	tray.add_child(_editor)
	_editor.picked.connect(Profile.set_look)
	_editor.shuffled.connect(func(changes: Dictionary):
		Profile.data.look.merge(changes, true)
		Profile.save())
	_editor.framed.connect(_frame)
	_editor.wanted.connect(func(part: String, id: String): lobby.stage.try_look({part: id} if part != "" else {}))
	_editor.shop.connect(_go_shopping)

func opened() -> void: (func(): _editor.open_part(_editor.part)).call_deferred()

func closed() -> void: lobby.stage.try_look({})

## To the mirror in the shop, where this look can be bought.
func _go_shopping(part: String, id: String) -> void:
	lobby.open_page("shop")
	lobby._pages.shop.show_look(part, id)

func shows_helpers() -> bool: return false

## The window changed its size.
func placed() -> void: _frame(_part, lobby.stage.looks_back())

func first_focus() -> Control: return _editor.first_focus()

func _frame(part: String, back: bool) -> void:
	if visible:
		if part != "":
			_part = part
			lobby.stage.dress(part)
		lobby.stage.look_back(back)
		_editor.turned(back)

func refresh() -> void:
	var covered := {}
	for slot in ["hat", "armor"]:
		var worn := Profile.equipped(slot)
		if not worn.is_empty() and not Profile.data.look.hide[slot]:
			covered[slot] = LobbyKit.t("Covered by your %s. Hide it in Gear.") % LobbyKit.t(GameData.items()[worn.id].name)
	_editor.show_look(Profile.data.look, covered)
