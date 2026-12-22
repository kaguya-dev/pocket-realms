class_name Hud
extends CanvasLayer
## Portraits, hearts, messages and the pause menu.

var world: Node
var root := Control.new()
var pause_menu: ColorRect
var _pause_card: PanelContainer
var _friends := VBoxContainer.new()
var _own := Control.new()
var _hearts := {}             # peer id -> HeartRow
var _dodge: Portrait
var _toasts := VBoxContainer.new()
var _hurt := TextureRect.new()

func setup(the_world: Node) -> void:
	world = the_world
	root.theme = UiKit.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_hurt()

	_friends.position = Vector2(20, 18)
	_friends.add_theme_constant_override("separation", 6)
	_friends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_friends)

	_own.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_own.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_own)

	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	_toasts.offset_top = 66
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	if Net.is_host():
		var ips := Net.lan_addresses()
		var where := UiKit.sign_text("Friends join at " + ips[0] if ips else "No network: playing alone", 20)
		root.add_child(where)
		where.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	_build_hints()
	_build_pause()

func _build_hurt() -> void:
	# Red at the screen edges only, so the middle stays readable.
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 0.2, 0.25, 0.0), Color(1, 0.2, 0.25, 0.8)])
	fade.offsets = PackedFloat32Array([0.6, 1.0])
	var vignette := GradientTexture2D.new()
	vignette.gradient = fade
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(0.5, 0.5)
	vignette.fill_to = Vector2(1.05, 1.05)
	_hurt.texture = vignette
	_hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hurt.modulate.a = 0.0
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hurt)

## Keycaps for the controls. They leave once you've had time to read them.
func _build_hints() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair in [["WASD", "Move"], ["Click", "Attack"], ["Space", "Dodge"], ["Esc", "Menu"]]:
		var cap := PanelContainer.new()
		var style := UiKit.block(UiKit.CREAM, 10, 5, 7)
		style.content_margin_left = 10
		style.content_margin_right = 10
		cap.add_theme_stylebox_override("panel", style)
		cap.add_child(UiKit.label(pair[0], 16))
		row.add_child(cap)
		var what := UiKit.sign_text(pair[1], 18)
		row.add_child(what)
	root.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	var tw := row.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(row, "modulate:a", 0.0, 0.8)

func _build_pause() -> void:
	pause_menu = ColorRect.new()
	pause_menu.color = Color(UiKit.INK, 0.45)
	pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_menu.visible = false
	root.add_child(pause_menu)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_menu.add_child(center)
	_pause_card = PanelContainer.new()
	_pause_card.custom_minimum_size.x = 380
	center.add_child(_pause_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_pause_card.add_child(col)
	var title := UiKit.sign_text("Taking a break?", 38, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var note := UiKit.label("The game keeps going for everyone else.", 17, UiKit.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	var resume := UiKit.button("Keep playing", UiKit.TEAL, 26)
	resume.name = "Resume"
	resume.pressed.connect(toggle_pause)
	col.add_child(resume)
	var quit := UiKit.button("Close game for everyone" if Net.is_host() else "Leave game")
	quit.pressed.connect(func(): Net.leave())
	col.add_child(quit)

func toggle_pause() -> void:
	pause_menu.visible = not pause_menu.visible
	var me: Player = world.local_player()
	if me:
		me.controls_enabled = not pause_menu.visible
	if pause_menu.visible:
		UiKit.pop_in(_pause_card)
		pause_menu.find_child("Resume", true, false).grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()

func refresh_party() -> void:
	for box in [_friends, _own]:
		for child in box.get_children():
			child.queue_free()
	_hearts.clear()
	for id in Net.players:
		var info: Dictionary = Net.players[id]
		var mine: bool = id == Net.my_id()
		var color := GameData.SLOT_COLORS[info.slot]
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12 if mine else 8)
		var portrait := Portrait.new(info.loadout.look, color, 116.0 if mine else 58.0)
		row.add_child(portrait)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		col.add_child(UiKit.sign_text(info.name, 26 if mine else 17, color.lightened(0.5)))
		var hearts := HeartRow.new(40.0 if mine else 17.0)
		col.add_child(hearts)
		row.add_child(col)
		_hearts[id] = hearts
		if mine:
			_dodge = portrait
			row.position = Vector2(22, -140)
			_own.add_child(row)
		else:
			_friends.add_child(row)

func _process(_delta: float) -> void:
	for id in _hearts:
		if world.players.has(id):
			_hearts[id].value = world.players[id].hp
	var me: Player = world.local_player()
	if me and is_instance_valid(_dodge):
		_dodge.ring = 1.0 - me.dodge_cooldown / Player.DODGE_COOLDOWN

func toast(text: String) -> void:
	var line := UiKit.sign_text(text, 20, UiKit.GOLD)
	line.size_flags_horizontal = Control.SIZE_SHRINK_END
	_toasts.add_child(line)
	UiKit.pop_in(line)
	var tw := line.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(line, "modulate:a", 0.0, 0.4)
	tw.tween_callback(line.queue_free)

func hurt_flash() -> void:
	_hurt.modulate.a = 1.0
	create_tween().tween_property(_hurt, "modulate:a", 0.0, 0.6)

## STUB: the HUD agent builds this. Shown when the mission ends.
func show_results(_victory: bool) -> void:
	pass
