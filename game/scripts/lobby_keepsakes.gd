class_name LobbyKeepsakes
extends Control
## What you keep, beside the workbench: the sticker album and the collector's book as two signs under the
## beam, and the two animals of the workshop. The cat and the duck can be pressed like any button.

var _lobby: Node
var _signs := LobbyKit.column(10)
var _badge: LobbyKit.Badge
var _cat: LobbyCat
var _duck: LobbyDuck
var _press := {}               ## animal -> its button

func _init(the_lobby: Node) -> void:
	_lobby = the_lobby
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	_signs.position = Vector2(20, 90)
	add_child(_signs)
	var album := LobbyKit.sign_button("album", UiKit.GOLD, 52, "Sticker album")
	album.pressed.connect(func(): _lobby.popup(LobbyAlbum.new()))
	_badge = LobbyKit.badge(album)
	var book := LobbyKit.sign_button("lens", UiKit.SAND, 52, "Collector's book")
	book.pressed.connect(func(): _lobby.popup(LobbyBook.new()))
	for b in [album, book]:
		_signs.add_child(b)
	_cat = _animal("Cat", CraftLobby.cat()) as LobbyCat
	_duck = _animal("Duck", CraftLobby.duck()) as LobbyDuck
	_cat.looks = _may_look
	_press_on(_cat, "The workshop cat", _cat.pet)
	_press_on(_duck, "The rubber duck", func(): _duck.talk(self))
	add_child(StickerNote.new(_may_look, func(): return get_viewport_rect().size.x - _lobby._pages[_lobby.page].covers() - 24.0))
	Profile.changed.connect(_refresh)
	_refresh()

## The screen is made again in another size or language; the animals stay where they are.
func _animal(called: String, kind: GDScript) -> Node3D:
	if _lobby.stage.has_node(called):
		return _lobby.stage.get_node(called)
	var made: Node3D = kind.new()
	made.name = called
	_lobby.stage.add_child(made)
	return made

func _press_on(animal: Node3D, called: String, act: Callable) -> void:
	var b := Button.new()
	b.tooltip_text = called
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", LobbyKit.focus_ring(22))
	b.set_meta("sfx", "")
	b.pressed.connect(act)
	add_child(b)
	_press[animal] = b

func _may_look() -> bool: return visible and _lobby.page == "play" and _lobby._popup == null and _lobby._shelf == null

func _refresh() -> void:
	Stickers.note_things()
	_badge.count = Stickers.pages().filter(Stickers.can_claim).size()

func _process(_delta: float) -> void:
	var here: bool = _lobby.page == "play"
	_signs.visible = here
	for animal: Node3D in _press:
		var b: Button = _press[animal]
		var box: Rect2 = animal.on_screen(_lobby.stage.cam)
		var least := LobbyKit.tap()
		b.size = box.size.max(Vector2.ONE * least)
		b.position = box.get_center() - b.size / 2.0 - global_position
		b.visible = here and Rect2(Vector2(0, LobbyPage.TOP - 4.0), size - Vector2(0, LobbyPage.TOP - 4.0)).encloses(Rect2(b.position, b.size))
