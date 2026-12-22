class_name HudPause
extends ColorRect
## The break menu. The game goes on behind it.

signal closed
var _card := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(30, 18))
var _note := UiKit.label("", 17, UiKit.MUTED)
var _resume: Button

func _init() -> void:
	color = Color(UiKit.INK, 0.5)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_card.custom_minimum_size.x = 430
	center.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 11)
	_card.add_child(col)
	_line(col, UiKit.sign_text("Taking a break?", 38, UiKit.GOLD))
	_line(col, _note)
	_resume = _add_button(col, "Keep playing", func(): closed.emit(), UiKit.TEAL, 26)
	_resume.name = "Resume"
	for bus in [["music", "Music"], ["sfx", "Effects"]]:
		_add_volume(col, bus[0], bus[1])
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

func _add_volume(col: VBoxContainer, bus: String, words: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var name_label := UiKit.label(words, 20)
	name_label.custom_minimum_size.x = 80
	row.add_child(name_label)
	var slider := HudSlider.new(float(Profile.account.volume.get(bus, 0.8)))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float):
		Profile.account.volume[bus] = v
		Sound.set_volume(bus, v))
	row.add_child(slider)
	col.add_child(row)

func open() -> void:
	visible = true
	_note.text = "The game keeps going for everyone else." if Net.players.size() > 1 else "Careful, the skeletons don't take breaks."
	UiKit.pop_in(_card)
	_resume.grab_focus()

func close() -> void:
	if visible:
		visible = false
		Profile.save()      # keeps the volume
