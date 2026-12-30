class_name WayBack
extends Node
## Lives in the title screen after the line to the host broke in the middle of a mission. Your place there is kept
## (see Comeback), so this knocks again by itself, a few times, until you are in or press Stop.

const PAUSE := 2.5       ## seconds between two tries
## Answers that won't change by asking again.
const FINAL := ["Your game and the host's are different versions. Everyone needs the same one.", "That game is full.",
	"The party is on a mission right now. Join when they are back in the lobby!"]

var _to := {}
var _sign: LobbyPopup
var _count: Label
var _root: Control
var _page: Control

func _init(root: Control, page: Control) -> void:
	_root = root
	_page = page
	_to = Net.way_back
	Net.way_back = {}

func _ready() -> void:
	_sign = LobbyPopup.new("Your connection dropped")
	var text := LobbyKit.wrapped(UiKit.label("Your place is kept. Going back to the party…", 20))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sign.body.add_child(text)
	_count = UiKit.label("", UiKit.BODY, UiKit.MUTED)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sign.body.add_child(_count)
	_sign.buttons([["Stop", UiKit.SAND, "ui_back", null]])
	_sign.closed.connect(_stop)
	_sign.open(_root, _page)
	Net.join_failed.connect(_on_failed)
	_try.call_deferred()

func _try() -> void:
	if _to.is_empty() or Net.active:
		return
	_to.tries += 1
	_count.text = LobbyKit.t("Try %d of %d") % [_to.tries, Net.RETURNS]
	Net.join(_to.ip)

func _on_failed(reason: String) -> void:
	if _to.is_empty():
		return
	if _to.tries >= Net.RETURNS or reason in FINAL:
		_to = {}
		_sign.close()      # the title screen shows the reason
		return
	get_tree().create_timer(PAUSE).timeout.connect(_try)

## Whoever presses Stop doesn't want to be pulled in a second later.
func _stop() -> void:
	if not _to.is_empty() and not Net.active:
		_to = {}
		Net.stop_joining()
	queue_free()
