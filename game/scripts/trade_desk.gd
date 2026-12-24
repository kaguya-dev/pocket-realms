class_name TradeDesk
extends Node
## Opens what belongs to a trade over the lobby: a friend asks, you wait, the table, and how it ended.

var _lobby: Node
var _box: LobbyPopup
var _kind := ""                  # "ask", "wait" or "table"
var _theirs := {}                # what they had on the table last

func _init(lobby: Node) -> void: _lobby = lobby

func _ready() -> void:
	Trade.changed.connect(_look)
	Trade.over.connect(_ended)
	Profile.changed.connect(func(): if _kind == "table": _box.refresh())

## Whatever is open (a crate, your shelf of toys) comes first; the friend waits.
func _process(_delta: float) -> void:
	if _box == null and not Trade.deal.is_empty() and _free():
		_look()

func _free() -> bool: return _lobby._popup == null and _lobby._shelf == null and not (_lobby._pages.has("shop") and _lobby._pages.shop.stall.is_opening())

func _look() -> void:
	var d := Trade.deal
	if d.is_empty():
		return
	if not d.theirs.is_empty():
		_theirs = d.theirs
	var want := "table" if d.open else "ask" if d.asked else "wait"
	if want == _kind:
		if want == "table":
			_box.refresh()
		return
	if _box:
		_put_away()
	elif not _free():
		return
	_kind = want
	match want:
		"table": _box = TradeWindow.new()
		"ask": _box = _ask(d.name)
		"wait": _box = _wait(d.name)
	_box.closed.connect(_closed.bind(_box))
	_lobby.popup(_box)

func _put_away() -> void:
	var old := _box
	_box = null
	_kind = ""
	if is_instance_valid(old):
		old.close()

## Closed by hand, with Escape for example: that is a no.
func _closed(which: LobbyPopup) -> void:
	if which != _box:
		return
	var was := _kind
	_box = null
	_kind = ""
	if Trade.deal.is_empty():
		return
	if was == "ask":
		if not Trade.deal.open:
			Trade.answer(false)
	else:
		Trade.stop()

func _ask(name: String) -> LobbyPopup:
	var box := LobbyPopup.new(LobbyKit.t("%s wants to swap") % name, 460)
	_say(box, "One thing of yours for one of theirs. You both see everything before you agree.")
	Sound.play("ui_ready")
	box.buttons([["Not now", UiKit.SAND, "ui_back", null], ["Let's see", UiKit.TEAL, "ui_click", null]])
	# The answer has to go out before closing the box says no.
	var yes: Button = box.bar.get_child(-1)
	for link in yes.pressed.get_connections():
		yes.pressed.disconnect(link.callable)
	yes.pressed.connect(func():
		Trade.answer(true)
		_put_away())
	return box

func _wait(name: String) -> LobbyPopup:
	var box := LobbyPopup.new(LobbyKit.t("Asking %s") % name, 420)
	_say(box, "Waiting for an answer...")
	box.buttons([["Never mind", UiKit.SAND, "ui_back", null]])
	return box

func _say(box: LobbyPopup, text: String) -> void:
	var words := LobbyKit.wrapped(UiKit.label(text, 20))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.body.add_child(words)

func _ended(why: String, who: String) -> void:
	var mine := _box != null
	_put_away()
	if why == "done":
		_show_what_came(who)
	elif why != "" and mine:
		Sound.play("ui_back")
		var text: String = LobbyKit.t(Trade.ENDS[why])
		_lobby.note(text % who if "%s" in text else text)

func _show_what_came(_who: String) -> void:
	var got: Dictionary = Profile.data.bag[-1] if Profile.data.bag else {}
	if got.get("id", "") != _theirs.get("id", "-") or not got.get("traded", false):
		return
	var box := LobbyPopup.new("Swapped!", 420)
	var rays := LobbyShop.Rays.new(Color(GameData.rarity(got.rarity).color))
	box.body.add_child(rays)
	var icon := IconView.new("item", got.id, 116, int(got.rarity))
	rays.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	UiKit.pop_in(icon)
	for l: Label in [LobbyKit.wrapped(LobbyKit.title(GameData.items()[got.id].name, 26)), UiKit.label(LobbyItems.grade(got), 19, LobbyItems.rarity_ink(got))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.body.add_child(l)
	Sound.play("item")
	box.buttons([["Into the bag", UiKit.SAND, "ui_back", null], ["Equip", UiKit.TEAL, "ui_equip", func(): Profile.equip(got.uid)]])
	_lobby.popup(box)
	_lobby.stage.cheer(int(_lobby.mine().get("slot", 0)))
