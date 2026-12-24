class_name KeyAsk
extends LobbyPopup
## "Press the new key for Dodge": listens for one key. If somebody else has it, the two may trade places.

var action := ""
var _on := "desk"
var _words := LobbyKit.wrapped(UiKit.label("", 20))
var _listening := true
var _since := 0.0

func _init(the_action: String, on: String) -> void:
	action = the_action
	_on = on
	super(LobbyKit.t("Change: %s") % LobbyKit.t(KeyMap.NAMES.get(action, "")) if action else "Back to the usual keys?", 480)
	theme = LobbyKit.theme()
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_words)
	if action:
		_ask()

## The question before every change is thrown away.
static func usual(on: String) -> KeyAsk:
	var box := KeyAsk.new("", on)
	box._listening = false
	box._words.text = LobbyKit.t("Every button on the gamepad does what it did at first." if on == "pad" else "Every key does what it did at first.")
	box.buttons([["Keep mine", UiKit.SAND, "ui_back", null], ["Usual keys", UiKit.CORAL, "ui_click", func(): Settings.set_value("keys", KeyMap.without(on))]])
	return box

func _ask(sorry := "") -> void:
	_listening = true
	_since = 0.0
	LobbyKit.clear(bar)
	bar.visible = false
	var wish := LobbyKit.t("Press the new button. Start keeps the old one." if _on == "pad" else "Press the new key or mouse button. Esc keeps the old one.")
	_words.text = (LobbyKit.t(sorry) + "\n" + wish) if sorry else wish

func _process(delta: float) -> void:
	_since += delta

## Before anything else hears it: the key may mean something in this menu, too.
func _input(event: InputEvent) -> void:
	if not _listening or _since < 0.15 or event is InputEventMouseMotion or event is InputEventScreenTouch:
		return
	var code := KeyMap.from_event(event)
	if code == "":
		return
	get_viewport().set_input_as_handled()
	if code in ["key:%d" % KEY_ESCAPE, "pad:%d" % JOY_BUTTON_START] or code == KeyMap.first(action, _on):
		close()
	elif not KeyMap.may_use(code, _on):
		_ask("That one can't be used here." if code.get_slice(":", 0) in (["key", "mouse"] if _on == "desk" else ["pad", "axis"]) else "Stay with the same device.")
	elif KeyMap.owner(code, _on) != "":
		_offer_trade(code)
	else:
		_take(code)

func _offer_trade(code: String) -> void:
	_listening = false
	var other := LobbyKit.t(KeyMap.NAMES[KeyMap.owner(code, _on)])
	_words.text = LobbyKit.t("%s already means %s. Trade places? Then %s gets %s.") % [KeyMap.words(code), other, other, KeyMap.words(KeyMap.first(action, _on))]
	LobbyKit.clear(bar)
	bar.visible = true
	for answer in [["Another one", UiKit.SAND, _ask], ["Trade", UiKit.TEAL, _take.bind(code)]]:
		var b := LobbyKit.button(answer[0], answer[1], 24)
		LobbyKit.grow(b)
		b.custom_minimum_size.y = LobbyKit.tap(58)
		b.pressed.connect(answer[2], CONNECT_DEFERRED)
		bar.add_child(b)
	(bar.get_child(1) as Button).grab_focus.call_deferred(true)

func _take(code: String) -> void:
	Settings.set_value("keys", KeyMap.with(action, _on, code))
	HudHelp.forget(action)
	close()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
