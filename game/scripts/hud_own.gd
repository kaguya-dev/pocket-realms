class_name HudOwn
extends Control
## The bottom left corner: you, your hearts, level and what's boosting you. Your name is not there: you
## know who you are.

signal grown                ## more hearts: what stands beside them must move

const REST_AFTER := 1.5      ## seconds of full hearts and peace before it steps back

var _portrait: Portrait
var _hearts := HeartRow.new(34.0, 262.0)
var _badge := HudBadge.new(Profile.data.level, 36.0)
var _tape := HudTape.new(170, 14)
var _col: VBoxContainer
var _peace := 0.0
var _tape_here := 1.0
var _xp := -1.0
var _news := 0.0            # seconds the tape stays after it grew
var _buffs := {}           # bit -> IconView

var _band := IconView.new("path", "trapper", 34)      ## Archer: the next roll leaves a rubber band

func _init(info: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color := GameData.SLOT_COLORS[info.slot]
	_portrait = Portrait.new(info.loadout, color, 92.0)
	_portrait.position = Vector2(16, -110)
	_portrait.size = Vector2.ONE * 92
	add_child(_portrait)
	_badge.position = Vector2(78, -50)
	add_child(_badge)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	col.alignment = BoxContainer.ALIGNMENT_END
	add_child(col)
	_col = col
	col.position = Vector2(118, -132)
	col.size = Vector2(262, 118)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	for buff in [[Player.OVERWIND, "ability", "overwind"], [Player.CANDY, "consumable", "candy"],
			[Player.MOMENTUM, "perk", "momentum"], [Player.PUPPETS, "ultimate", "puppet"], [Player.CONCERT, "ultimate", "maker"], [Player.MARCH, "ultimate", "maker_march"], [Player.RHYTHM_ALL, "perk", "in_rhythm"]]:
		var icon := IconView.new(buff[1], buff[2], 34)
		icon.visible = false
		_buffs[buff[0]] = icon
		top.add_child(icon)
	_band.visible = false
	top.add_child(_band)
	col.add_child(top)
	col.add_child(_hearts)
	_tape.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_tape)

func show_player(me: Player) -> void:
	if _hearts.max_value != me.max_hp or _hearts.own_max != me.own_max:
		_hearts.max_value = me.max_hp
		_hearts.own_max = me.own_max
		grown.emit()
	_hearts.value = me.hp
	_hearts.shield = me.shield
	_hearts.own_max = me.own_max
	_hearts.own = me.own
	_hearts.coming = me.buffs & Player.COMING != 0
	if _portrait.down != me.is_down():
		_portrait.down = me.is_down()
	_portrait.ring = me.revive if me.is_down() else 1.0 - me.dodge_cooldown / Player.DODGE_COOLDOWN
	_badge.number = Profile.data.level
	var xp: float = Profile.data.xp / float(Profile.xp_needed())
	if xp != _xp:
		_xp = xp
		_news = 3.0
	if absf(_tape.part - xp) > 0.002: _tape.part = lerpf(_tape.part, xp, 0.12)
	var ready := me.cls == "archer" and me.band_wait <= 0.0 and not me.is_down()
	if ready and not _band.visible:
		HudArt.bounce(_band, 1.4)
	_band.visible = ready
	for bit: int in _buffs:
		var icon: IconView = _buffs[bit]
		var on := me.buffs & bit != 0
		if on and not icon.visible:
			HudArt.bounce(icon, 1.8)
		icon.visible = on
		if not on: continue
		icon.pivot_offset = icon.size / 2.0
		icon.rotation = sin(Time.get_ticks_msec() * 0.01) * 0.14

## Hurt, down, shielded or fighting: everything is there. Otherwise it may fade to `rest`.
func step_back(me: Player, busy: bool, rest: float, delta: float) -> void:
	_peace = 0.0 if busy or me.is_down() or me.shield > 0.0 or me.own < me.own_max - 0.5 or me.hp < me.max_hp - 0.5 else _peace + delta
	modulate.a = Hud.toward(modulate.a, rest if _peace > REST_AFTER else 1.0, delta)
	# How far the next level is can wait until after the fight.
	_news -= delta
	_tape_here = Hud.toward(_tape_here, 1.0 if _news > 0.0 or not busy or HudNews.show_all() else 0.0, delta)
	_tape.modulate.a = _tape_here

## How far to the right the hearts reach.
func right() -> float: return _col.position.x + maxf(_hearts.custom_minimum_size.x, 170.0)
