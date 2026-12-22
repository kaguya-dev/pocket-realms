class_name HudFriend
extends HBoxContainer
## A friend's corner portrait, name and hearts. Turns into a call for help when they fall.

var id := 0
var _portrait: Portrait
var _hearts := HeartRow.new(18.0, 150.0)
var _help: Label

func _init(peer_id: int, info: Dictionary) -> void:
	id = peer_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var color := GameData.SLOT_COLORS[info.slot]
	_portrait = Portrait.new(info.loadout.look, color, 56.0)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(_portrait)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.add_child(UiKit.sign_text(info.name, 18, color.lightened(0.5)))
	col.add_child(_hearts)
	_help = UiKit.sign_text("Wind me up!", 18, UiKit.GOLD)
	_help.visible = false
	col.add_child(_help)
	add_child(col)

func show_player(player: Player) -> void:
	_hearts.max_value = player.max_hp
	_hearts.value = player.hp
	_hearts.shield = player.shield
	if player.is_down() != _portrait.down:
		_portrait.down = player.is_down()
		_hearts.visible = not player.is_down()
		_help.visible = player.is_down()
		HudArt.bounce(_portrait, 1.4)
	_portrait.ring = player.revive if player.is_down() else 1.0
	if player.is_down():
		_help.modulate = Color.WHITE.lerp(Color("ff8a7a"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
