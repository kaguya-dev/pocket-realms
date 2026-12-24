class_name HudFriend
extends HBoxContainer
## A friend's corner portrait, name and hearts. Turns into a call for help when they fall.

var id := 0
var _portrait: Portrait
var _hearts := HeartRow.new(18.0, 150.0)
var _help: Label
var _emblem: IconView
var _glow := Control.new()      # behind the emblem while their ultimate is ready
var _ready_now := false

func _init(peer_id: int, info: Dictionary) -> void:
	id = peer_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var color := GameData.SLOT_COLORS[info.slot]
	_portrait = Portrait.new(info.loadout, color, 56.0)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(_portrait)
	_glow.position = Vector2(45, 44)
	_glow.visible = false
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	_portrait.add_child(_glow)
	_emblem = IconView.new("class", info.loadout["class"], 30)
	_emblem.position = Vector2(30, 29)
	_emblem.size = Vector2.ONE * 30
	_portrait.add_child(_emblem)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.add_child(HudArt.name_sign(info.name, 18, color.lightened(0.5)))
	col.add_child(_hearts)
	_help = UiKit.sign_text("Wind me up!", 18, UiKit.GOLD)
	_help.visible = false
	col.add_child(_help)
	add_child(col)

func _draw_glow() -> void:
	var ci := _glow.get_canvas_item()
	HudArt.fill(ci, HudArt.wavy(Vector2.ZERO, 25, 8, 0.72, true), UiKit.INK)
	HudArt.fill(ci, HudArt.wavy(Vector2.ZERO, 21, 8, 0.72, true), UiKit.GOLD)

func show_player(player: Player) -> void:
	var charged := player.ult >= 1.0 and not player.is_down()
	if charged != _ready_now:
		_ready_now = charged
		_glow.visible = charged
		HudArt.bounce(_emblem, 1.5)
	_glow.rotation += get_process_delta_time() * 0.5
	_hearts.max_value = player.max_hp
	_hearts.value = player.hp
	_hearts.shield = player.shield
	if player.is_down() != _portrait.down:
		_portrait.down = player.is_down()
		_hearts.visible = not player.is_down()
		_help.visible = player.is_down()
		HudArt.bounce(_portrait, 1.4)
	_portrait.ring = maxf(player.revive, 0.0) if player.is_down() else 1.0
	if player.is_down():
		_help.text = "Wind me up!" if player.revive >= 0.0 else "Out for now"
		_help.modulate = Color.WHITE.lerp(Color("ff8a7a"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
