class_name HudDown
extends Control
## Shown while you lie on the floor: dimmed edges and a note about what can be done.

var _note := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(26, 10))
var _friends := UiKit.label("", 19)
var _key_row := HBoxContainer.new()
var _key_label := UiKit.label("", 19)
var _press: Label
var _shade := TextureRect.new()
var _revive := 0.0
var floor_at := 1e6:       ## where the shelf with the gadgets begins
	set(value):
		if value == floor_at: return
		floor_at = value
		_place()
var _drawn := -1.0
var _says := ""
var _title: Label
var _out_for := 0.0        ## seconds since the one life was over; after a while only a small note stays
var _ready_in := 3         ## frames; until then the note is laid out and drawn unseen, so it costs nothing later

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("2a1840", 0.12), Color("2a1840", 0.8)])
	fade.offsets = PackedFloat32Array([0.35, 1.0])
	var round_fade := GradientTexture2D.new()
	round_fade.gradient = fade
	round_fade.fill = GradientTexture2D.FILL_RADIAL
	round_fade.fill_from = Vector2(0.5, 0.5)
	round_fade.fill_to = Vector2(1.0, 1.0)
	_shade.texture = round_fade
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	add_child(_note)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	_note.add_child(col)
	var title := UiKit.sign_text("You've wound down!", 26, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_title = title
	_friends.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_friends.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_friends.custom_minimum_size.x = 460
	col.add_child(_friends)
	_key_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_key_row.add_theme_constant_override("separation", 7)
	_press = UiKit.label("Press", 19)
	_key_row.add_child(_press)
	_key_row.add_child(HudKeycap.new("belt_4", 18))
	_key_row.add_child(_key_label)
	_key_row.add_child(IconView.new("consumable", "spare_key", 38))
	col.add_child(_key_row)
	draw.connect(_draw_ring)
	_note.resized.connect(_place)
	resized.connect(_place)

func _place() -> void:
	_note.position = Vector2((size.x - _note.size.x) / 2.0, size.y * 0.76 - _note.size.y / 2.0)
	_note.position.y = minf(_note.position.y, floor_at - _note.size.y - 22.0)

## A Spare Key only helps the only person, with bots or without.
static func key_works() -> bool: return Bots.people().size() < 2 and not Hardcore.no_help()

func show_player(me: Player, world: Node) -> void:
	var down: bool = me.is_down() and not world.over
	if _ready_in > 0 and not down:
		_ready_in -= 1
		visible = _ready_in > 0
		_note.modulate.a = 0.004 if visible else 1.0
		_shade.modulate.a = 0.0
		_say(Profile.count("spare_key") if key_works() else 0, "Someone is winding you up. Hold on!")
		return
	_ready_in = 0
	_note.modulate.a = 1.0
	if down and not visible:
		UiKit.pop_in(_note)
		_shade.modulate.a = 0.0
		create_tween().tween_property(_shade, "modulate:a", 1.0, 0.5)
	visible = down
	_out_for = _out_for + get_process_delta_time() if down and Hardcore.on() else 0.0
	var small := _out_for > 6.0
	if small:
		_shade.modulate.a = move_toward(_shade.modulate.a, 0.0, get_process_delta_time())
	if _title.visible == small:
		_title.visible = not small
		_friends.custom_minimum_size.x = 280 if small else 460
		_says = ""
	if not down:
		return
	var up: int = world.players.values().filter(func(p): return p != me and not p.is_down()).size()
	var keys := Profile.count("spare_key") if key_works() else 0
	var rests := me.belt_left("spare_key") > 0.0
	_revive = me.revive
	var help := ""
	if Hardcore.on():
		help = "That was your one life. Watch your friends!\nIf they win, you get the double XP, too." if up > 0 else "That was your one life."
	elif me.revive < 0.0:
		help = "Nobody can wind you up any more. Cheer for your friends!" if world.mission.state.rested else "You are out until the checkpoint.\nYour friends will get there!"
	elif me.revive > 0.02:
		help = "Someone is winding you up. Hold on!"
	elif up > 0:
		help = "A friend next to you winds you up."
	elif keys > 0 and rests:
		help = "Your Spare Key still needs a rest. So soon after the last time, it can't help."
	elif keys > 0:
		help = "Quick, before the last spring stops!"
	elif Net.players.size() > 1:
		help = "Nobody is left standing."
	elif Modifiers.current() == "no_revive":
		help = "No reviving this time. That was the rule!"
	else:
		help = "Alone, only a Spare Key winds you up again, and you have none. Tic sells them in the shop."
	if small and world.camera.target and world.camera.target != me:
		help = LobbyKit.t("You are watching %s") % Net.players[world.camera.target.id].name
	_say(0 if rests else keys, help)
	if _revive != _drawn:
		_drawn = _revive
		queue_redraw()

func _say(keys: int, help: String) -> void:
	_friends.text = help
	_key_row.visible = keys > 0
	_press.text = "Tap" if InputMode.is_touch() else "Press"
	_key_label.text = tr("to use a Spare Key (you have %d)") % keys
	# Measuring and drawing the note is slow, so only when it says something new.
	var says := _friends.text + str(keys)
	if says != _says:
		_says = says
		_note.size = Vector2.ZERO

func _draw_ring() -> void:
	if _revive > 0.02:
		var at := Vector2(size.x / 2.0, _note.position.y - 30)
		var bar := Rect2(at - Vector2(110, 8), Vector2(220, 16))
		HudArt.begin(get_canvas_item())
		HudArt.enamel(get_canvas_item(), HudArt.rounded(bar, 8), Color("8a5a78"), 4, 3)
		bar.size.x = maxf(bar.size.x * _revive, 8)
		HudArt.fill(get_canvas_item(), HudArt.rounded(bar, 8), UiKit.GOLD)
		HudArt.end()
