class_name HudOwn
extends Control
## The bottom left corner: you, your hearts, level and what's boosting you.

var _portrait: Portrait
var _hearts := HeartRow.new(38.0, 292.0)
var _badge := HudBadge.new(Profile.data.level, 42.0)
var _tape := HudTape.new(206, 17)
var _buffs := {}           # bit -> IconView

func _init(info: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color := GameData.SLOT_COLORS[info.slot]
	_portrait = Portrait.new(info.loadout, color, 112.0)
	_portrait.position = Vector2(18, -132)
	_portrait.size = Vector2.ONE * 112
	add_child(_portrait)
	_badge.position = Vector2(94, -58)
	add_child(_badge)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	col.alignment = BoxContainer.ALIGNMENT_END
	add_child(col)
	col.position = Vector2(138, -138)
	col.size = Vector2(292, 120)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	top.add_child(HudArt.name_sign(info.name, 25, color.lightened(0.5)))
	for buff in [[Player.OVERWIND, "ability", "overwind"], [Player.CANDY, "consumable", "candy"],
			[Player.MOMENTUM, "perk", "momentum"], [Player.PUPPETS, "ultimate", "puppet"], [Player.CONCERT, "ultimate", "maker"], [Player.MARCH, "ultimate", "maker_march"], [Player.RHYTHM_ALL, "perk", "in_rhythm"]]:
		var icon := IconView.new(buff[1], buff[2], 34)
		icon.visible = false
		_buffs[buff[0]] = icon
		top.add_child(icon)
	col.add_child(top)
	col.add_child(_hearts)
	_tape.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_tape)

func show_player(me: Player) -> void:
	_hearts.max_value = me.max_hp
	_hearts.value = me.hp
	_hearts.shield = me.shield
	if _portrait.down != me.is_down():
		_portrait.down = me.is_down()
	_portrait.ring = me.revive if me.is_down() else 1.0 - me.dodge_cooldown / Player.DODGE_COOLDOWN
	_badge.number = Profile.data.level
	_tape.part = lerpf(_tape.part, Profile.data.xp / float(Profile.xp_needed()), 0.12)
	for bit: int in _buffs:
		var icon: IconView = _buffs[bit]
		var on := me.buffs & bit != 0
		if on and not icon.visible:
			HudArt.bounce(icon, 1.8)
		icon.visible = on
		icon.pivot_offset = icon.size / 2.0
		icon.rotation = sin(Time.get_ticks_msec() * 0.01) * 0.14
