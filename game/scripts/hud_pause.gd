class_name HudPause
extends ColorRect
## The break menu. The game goes on behind it.

signal closed
var _card := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(30, 18))
var _note := UiKit.label("", 17, UiKit.MUTED)
var _resume: Button
var _center := CenterContainer.new()
var _settings: SettingsPopup

func _init() -> void:
	color = Color(UiKit.INK, 0.5)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _ready() -> void:
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_card.custom_minimum_size.x = 430
	_center.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 11)
	_card.add_child(col)
	_line(col, UiKit.sign_text("Taking a break?", 38, UiKit.GOLD))
	_line(col, _note)
	_resume = _add_button(col, "Keep playing", func(): closed.emit(), UiKit.TEAL, 26)
	_resume.name = "Resume"
	_add_button(col, "Settings", _open_settings)
	if Net.is_host():
		_add_button(col, "Take everyone back to the lobby", func(): Net.return_to_lobby())
		_add_button(col, "Close game for everyone", func(): Net.leave())
		var ips := Net.lan_addresses()
		if ips:
			_line(col, UiKit.label(tr("Friends can join at %s") % ips[0], 17, UiKit.MUTED))
	else:
		_add_button(col, "Leave party", func(): Net.leave())
	_line(col, UiKit.label("Everything you found is already saved.", 17, UiKit.MUTED))

func _line(col: VBoxContainer, words: Label) -> void:
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(words)

func _add_button(col: VBoxContainer, words: String, action: Callable, tint := UiKit.SAND, size_px := 21) -> Button:
	var b := UiKit.button(words, tint, size_px)
	b.pressed.connect(func(): Sound.play("ui_click"); action.call())
	col.add_child(b)
	return b

func _open_settings() -> void:
	_settings = SettingsPopup.new()
	_settings.open(self, _center)

func open() -> void:
	visible = true
	_note.text = "The game keeps going for everyone else." if Net.players.size() > 1 else "Careful, the skeletons don't take breaks."
	UiKit.pop_in(_card)
	_resume.grab_focus(InputMode.is_touch())      # fingers need no focus ring

func close() -> void:
	if visible:
		visible = false
		if is_instance_valid(_settings):
			_settings.close()
