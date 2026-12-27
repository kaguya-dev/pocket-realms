class_name TrophyView
extends Control
## Standing in front of the trophy cabinet. Point at a place, walk through it with the keys or a gamepad,
## or tap it: the figure comes forward, and a paper plate tells who it is.

signal done

var _stage: LobbyStage
var _buttons: Array[Button] = []
var _name := LobbyKit.title("", 28)
var _where := UiKit.label("", 19, UiKit.MUTED)
var _text := LobbyKit.wrapped(UiKit.label("", UiKit.BODY))
var _stars := LobbyKit.row(3)
var _count := UiKit.sign_text("", 24, UiKit.GOLD)
var _plate: PanelContainer

func _init(stage: LobbyStage) -> void:
	_stage = stage
	theme = LobbyKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	for i in _stage.trophies.places.size():
		var b := Button.new()
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus", LobbyKit.focus_ring(14))
		b.set_meta("sfx", "")
		b.focus_entered.connect(_show.bind(i))
		b.mouse_entered.connect(b.grab_focus.bind(true))
		add_child(b)
		_buttons.append(b)
	_plate = LobbyKit.paper(LobbyKit.PAPER, 14)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	var stack := LobbyKit.column(2)
	_plate.add_child(stack)
	for line: Label in [_name, _where, _text]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stars.alignment = BoxContainer.ALIGNMENT_CENTER
	for part: Control in [_name, _where, _stars, _text]:
		stack.add_child(part)
	var back := LobbyKit.SignedButton.new("back", "Back", UiKit.SAND, 20, "ui_back")
	back.custom_minimum_size.y = LobbyKit.tap(50)
	back.pressed.connect(close)
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	back.position = Vector2(18, 16)
	add_child(_count)
	_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count.offset_right = -22.0
	_count.offset_top = 24.0
	_count.text = LobbyKit.t("%d of %d bosses") % [_stage.trophies.beaten(), _stage.trophies.places.size()]
	_stage.look_at_trophies(true, _open_share())
	resized.connect(func(): _stage.look_at_trophies(true, _open_share()))
	_buttons[_first()].grab_focus.call_deferred(true)

## The newest thing worth a look: the hardest fight won, or the first place.
func _first() -> int:
	var best := 0
	for i in _buttons.size():
		if TrophyShelf.medal(_stage.trophies.places[i].boss) > TrophyShelf.medal(_stage.trophies.places[best].boss):
			best = i
	return best

## The share of the height that the plate leaves free.
func _open_share() -> float: return 1.0 - 168.0 / maxf(size.y, 300.0)

func _show(index: int) -> void:
	var place: Dictionary = _stage.trophies.places[index]
	var info: Dictionary = GameData.enemies()[place.boss]
	var step := TrophyShelf.medal(place.boss)
	var world: String = LobbyKit.t(GameData.world(place.world).name)
	_stage.trophies.look_at_place(index)
	if _stage.trophies.places[index].node:
		Sound.play("ui_click", null, 0.5)
	LobbyKit.clear(_stars)
	for i in GameData.DIFFICULTIES.size():
		_stars.add_child(LobbyGlyph.new("star", 20, Color("d99a1c") if i < step else Color(UiKit.INK, 0.18)))
	var skull := Hardcore.skull(place.boss)
	if skull > 0:
		_stars.add_child(LobbyGlyph.new("skull", 22, Hardcore.RED))
	_name.text = LobbyKit.t(info.name) if step > 0 else LobbyKit.t("Still waiting for you")
	_where.text = world
	if step == 0:
		_text.text = "Win a mission in this world to see who it is." if place.row == 0 else "Now and then somebody else waits at the end of this world."
	elif TrophyShelf.is_gold(place.boss):
		_text.text = "Beaten on Overwound. It doesn't get any better than gold!"
	else:
		_text.text = LobbyKit.t("Beaten on %s. On Overwound it turns to gold.") % LobbyKit.t(GameData.DIFFICULTIES[step - 1])
	if step > 0 and Profile.account.medals.has("bots:" + place.boss):
		_text.text = LobbyKit.t(_text.text) + " (" + LobbyKit.t("with bots") + ")"
	if skull > 0:
		_text.text = LobbyKit.t(_text.text) + "\n" + LobbyKit.t("Skull: with one life on %s.") % LobbyKit.t(GameData.DIFFICULTIES[skull - 1])
		if Hardcore.with_bots(place.boss):
			_text.text += " (" + LobbyKit.t("with bots") + ")"

func _process(_delta: float) -> void:
	for i in _buttons.size():
		var box := _stage.trophy_rect(i)
		_buttons[i].position = box.position - global_position
		_buttons[i].size = box.size
	var wide := minf(size.x - 32.0, 620.0)
	_plate.size = Vector2(wide, 0)
	_plate.position = Vector2((size.x - wide) / 2.0, size.y - _plate.size.y - 14.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Sound.play("ui_back")
		close()

func close() -> void:
	if is_queued_for_deletion():
		return
	_stage.trophies.look_at_place(-1)
	_stage.look_at_trophies(false)
	done.emit()
	queue_free()
