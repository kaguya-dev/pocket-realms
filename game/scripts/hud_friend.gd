class_name HudFriend
extends HBoxContainer
## A friend's corner portrait, name and life. Turns into a call for help when they fall. While nothing
## is wrong with them the portrait is enough.

const FINE := 0.95           ## this much health needs no bar
const LINGER := 2.0          ## seconds the bar stays once all is well again

var id := 0
var _portrait: Portrait
var _life: LifeBar
var _help: Label
var _emblem: IconView
var _glow := Control.new()      # behind the emblem while their ultimate is ready
var _ready_now := false
var _words: VBoxContainer
var _name: Label
var _well := 0.0             ## seconds without anything to worry about

func _init(peer_id: int, info: Dictionary) -> void:
	id = peer_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var color := GameData.SLOT_COLORS[info.slot]
	_portrait = Portrait.new(info.loadout, color, 52.0)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(_portrait)
	_glow.position = Vector2(42, 41)
	_glow.visible = false
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	_portrait.add_child(_glow)
	_emblem = IconView.new("class", info.loadout["class"], 30)
	_emblem.position = Vector2(27, 26)
	_emblem.size = Vector2.ONE * 30
	_portrait.add_child(_emblem)
	_life = LifeBar.new(color, 104.0, 11.0)
	_life.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var col := VBoxContainer.new()
	_words = col
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	_name = HudArt.name_sign(info.name, 17, color.lightened(0.5))
	col.add_child(_name)
	col.add_child(_life)
	_help = UiKit.sign_text("Wind me up!", 18, UiKit.GOLD)
	_help.visible = false
	col.add_child(_help)
	add_child(col)

func _draw_glow() -> void:
	var ci := _glow.get_canvas_item()
	HudArt.begin(ci)
	HudArt.fill(ci, HudArt.wavy(Vector2.ZERO, 25, 8, 0.72, true), UiKit.INK)
	HudArt.fill(ci, HudArt.wavy(Vector2.ZERO, 21, 8, 0.72, true), UiKit.GOLD)
	HudArt.end()

func show_player(player: Player) -> void:
	var charged := player.ult >= 1.0 and not player.is_down()
	if charged != _ready_now:
		_ready_now = charged
		_glow.visible = charged
		HudArt.bounce(_emblem, 1.5)
	if charged: _glow.rotation += get_process_delta_time() * 0.5
	_life.max_value = player.max_hp
	_life.value = player.hp
	_life.shield = player.shield
	_life.own_max = player.own_max
	_life.own = player.own
	_life.coming = player.buffs & Player.COMING != 0
	if player.is_down() != _portrait.down:
		_portrait.down = player.is_down()
		_life.visible = not player.is_down()
		_help.visible = player.is_down()
		HudArt.bounce(_portrait, 1.4)
	_portrait.ring = maxf(player.revive, 0.0) if player.is_down() else 1.0
	if player.is_down():
		_help.text = "Wind me up!" if player.revive >= 0.0 and not Hardcore.on() else "Out" if Hardcore.on() else "Out for now"
		_help.modulate = Color.WHITE.lerp(Color("ff8a7a"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))

## `rest`: how much of a healthy friend's plate stays. The space stays too, so nothing jumps.
func step_back(player: Player, rest: float, delta: float) -> void:
	var worry := player.is_down() or player.hp < player.max_hp * FINE or player.shield > 0.0 or player.own < player.own_max - 0.5
	_well = 0.0 if worry else _well + delta
	var well := _well > LINGER and rest < 1.0
	modulate.a = Hud.toward(modulate.a, maxf(rest, 0.55) if well else 1.0, delta)
	_words.modulate.a = Hud.toward(_words.modulate.a, 0.0 if well else 1.0, delta)
	_words.visible = _words.modulate.a > 0.0
