class_name Hud
extends CanvasLayer
## Everything drawn over a running mission. It only reads the world; the parts live in hud_*.gd.

const EDGE := 20.0
## How much of a thing that rests is left on the screen, by "hud_show".
const REST := {"calm": 0.35, "normal": 0.65, "all": 1.0}
const OPENING := 3.2         ## seconds the name of the world is on the screen
const PURSE_STAYS := 4.0     ## seconds after the last coin
const ON_PHONE := 0.85       ## the size of the map between a phone's buttons
static var tray_place := "middle"      ## "life" is the other try: right beside them. See dev/hud_busy
var world: Node
var root := Control.new()
var pause_menu := HudPause.new()
var _hurt := TextureRect.new()
var _friends := VBoxContainer.new()
var _own_spot := Control.new()
var _own: HudOwn
var _party := ""                       # what refresh_party() last built
var gadgets: Array[HudGadget] = []
var belt: Array[HudBeltSlot] = []
var _tray := HudTray.new()
var _corner := VBoxContainer.new()     # the keys for newcomers, above the map
var news := HudNews.new()              ## everything a mission says goes through here
var _purse := UiKit.sign_text("0", 28, UiKit.GOLD)
var _purse_icon := IconView.new("gold", "", 44)
var _gold := 0.0
var _gold_news := 0.0     # seconds the purse stays bright
var _goal := HudGoal.new(news)
var _waiting: HudWaiting
var _boss := HudBoss.new()
var _down := HudDown.new()
var goals := HudGoals.new()
var _spot: HudSpot
var _pointers: HudPointers
var _items_shown := 0
var _bag_told := false
var _results: HudResults
var stage := ResultsStage.new()        # hidden until the mission ends
var _frame := Control.new()            # the part of the screen no notch covers
var _right := VBoxContainer.new()      # gold and extra goals
var _narrow := false                   # no room for the goal sign between the life bar and the compass
var _touch: TouchControls              # only while fingers are used
var ultimate: HudUltimate
var together: HudFinisher
var mini: HudMiniMap
var big: HudBigMap
var emotes: EmoteWheel
var _map_wait := 0.0
var _help: HudHelp
var _sticker: StickerNote
var _words: HudWords
var top_taken := 0.0       ## what already hangs along the top, see PrologueSign
var _fight_left := 0.0      # seconds until things count as calm again
## Where the maps get their rooms. A dev scene may put a made-up map here.
var map_source := func() -> Dictionary: return world.mission.map() if world.mission.world else {}

func setup(the_world: Node) -> void:
	world = the_world
	_items_shown = Profile.run.items.size()
	_gold = Profile.run.gold
	root.theme = UiKit.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(stage)
	_build_hurt()
	_pointers = HudPointers.new(world)
	root.add_child(_pointers)
	root.add_child(_down)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	Handheld.keep_safe(_frame)
	root.add_child(_frame)
	big = HudBigMap.new(world)
	_frame.add_child(big)
	_build_corners()
	_spot = HudSpot.new(world)
	_frame.add_child(_spot)
	_waiting = HudWaiting.new(world)
	for part: Control in [_waiting, _goal, news, _boss]:
		_frame.add_child(part)
		part.anchor_left = 0.5
		part.anchor_right = 0.5
	pause_menu.closed.connect(toggle_pause)
	root.add_child(pause_menu)
	_sticker = StickerNote.new(func(): return world.mission.eggs.quiet() and _results == null and not big.unrolled and not news.is_speaking() and not _spot.visible)
	_frame.add_child(_sticker)
	emotes = EmoteWheel.new(_toy_of, _can_emote, _stands_still)
	_frame.add_child(emotes)
	_build_hints()
	add_to_group("input_mode")
	HudIconStudio.prepare()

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

func _build_corners() -> void:
	_friends.position = Vector2(EDGE, 16)
	_friends.add_theme_constant_override("separation", 8)
	_friends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_friends)
	_own_spot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_own_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_own_spot)
	mini = HudMiniMap.new(world)
	_frame.add_child(mini)
	mini.visible = false
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_theme_constant_override("separation", 10)
	_frame.add_child(_right)
	_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, int(EDGE))
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_right.add_child(_build_purse())
	_right.add_child(goals)
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_corner)
	_corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(EDGE))
	_corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_corner.offset_bottom = -(HudMiniMap.SIZE.y + 44.0)
	_corner.offset_top = _corner.offset_bottom
	_frame.add_child(_tray)
	_tray.resized.connect(_place_desk)
	_frame.resized.connect(_place_desk)

func _build_purse() -> Control:
	var tag := HudArt.panel(HudPlate.Kind.TAG, UiKit.CREAM, Vector2(12, 1))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_purse_icon)
	row.add_child(_purse)
	tag.add_child(row)
	return tag

## Belt and gadgets need to know your build, so they appear together with you.
func _build_tray(abilities: Array, ult: String) -> void:
	for i in GameData.BELT.size():
		var slot := HudBeltSlot.new(GameData.BELT[i], "belt_%d" % (i + 1))
		belt.append(slot)
		_tray.add_child(slot)
	for i in 2:
		var gadget := HudGadget.new(abilities[i], "ability_%d" % (i + 1))
		gadgets.append(gadget)
		_tray.add_child(gadget)
	together = HudFinisher.new(world)
	_tray.add_child(together)
	_frame.add_child(together.sign_box)
	ultimate = HudUltimate.new(ult)
	_tray.add_child(ultimate)
	_tray.take(belt, gadgets, ultimate, together)

## Your life to the left, the map to the right, and the shelf in the middle between them.
func _place_desk() -> void:
	if _touch or InputMode.is_touch() or belt.is_empty():
		return
	var area := _frame.size
	mini.pivot_offset = mini.size
	mini.position = area - mini.size - Vector2(EDGE, EDGE + 4.0)
	var from := (_own.right() if _own else 380.0) + 16.0
	var to := mini.position.x - 14.0
	var wide := _tray.size.x
	_tray.scale = Vector2.ONE * minf(1.0, (to - from) / maxf(wide, 1.0))
	wide *= _tray.scale.x
	_tray.position = Vector2(from + 8.0 if tray_place == "life" else clampf((area.x - wide) / 2.0, from, maxf(to - wide, from)), area.y - _tray.size.y * _tray.scale.y - 10.0)
	_tray.position.x = minf(_tray.position.x, maxf(to - wide, from))
	for part: Control in [_spot, _down, together]: part.floor_at = _tray.position.y
	_shift_signs(0.0)

## Fingers need the pictures big and by the right thumb, and nothing important under the left one.
func input_mode_changed() -> void:
	if is_instance_valid(_help):
		_help.input_changed()
	if InputMode.is_touch() == (_touch != null) or belt.is_empty():
		_tray.arrange()      # a gamepad has its own order
		_place_desk()
		return
	if InputMode.is_touch():
		_touch = TouchControls.new(self)
		_frame.add_child(_touch)
		_frame.move_child(emotes, -1)      # hears a finger before the buttons under the wheel do
	else:
		_touch.queue_free()
	var buttons: Array = [together] + belt + gadgets + [ultimate]
	for button: Control in buttons:
		button.scale = Vector2.ONE
		button.reparent(_touch if InputMode.is_touch() else _tray, false)
	if InputMode.is_touch():
		_own_spot.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_own_spot.position = Vector2(-4, 126)
		_own_spot.scale = Vector2.ONE * 0.85
		_friends.position = Vector2(14, 140)
		_right.offset_top = 14.0 + HudMiniMap.SIZE.y * ON_PHONE + 6.0
		big.offset_left = 290
		big.offset_right = -340
		big.offset_top = 136
		big.offset_bottom = -112
		_touch.move_child(_touch.over, -1)
		_tray.visible = false
		_touch.arrange()
	else:
		_touch = null
		_own_spot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_own_spot.scale = Vector2.ONE
		_friends.position = Vector2(EDGE, 16)
		_right.offset_top = EDGE
		big.set_room()
		_narrow = false
		_boss.long = HudBoss.LONG
		_tray.modulate.a = 1.0
		_tray.visible = true
		_tray.arrange()
		_place_desk()
	_fit_friends()
	var me: Player = world.local_player()
	if me:
		me.touch_aim = _touch.aim if _touch else Callable()

## The map stands beside the pause button there. Called before the buttons are placed.
func place_touch_map() -> void:
	mini.pivot_offset = Vector2.ZERO
	mini.home = ON_PHONE
	mini.position = Vector2(_frame.size.x - 102.0 - mini.size.x * ON_PHONE, 8.0)

## Fits the signs along the top between the life bar and the map.
func fit_touch() -> void:
	# The boss bar hangs there with its key, 50 wide.
	var left := -4.0 + (_own.right() if _own else 380.0) * 0.85 + 14.0
	var right := mini.position.x - 10.0
	_narrow = right - left < 420.0
	_boss.long = minf(HudBoss.LONG, right - left - 50.0)
	for part: Control in [_spot, _down, together]: part.floor_at = _frame.size.y - 116.0      # over the belt
	var dodge: Dictionary = _touch._buttons.dodge
	if _frame.size.x / 2.0 + 270.0 > dodge.at.x - dodge.r:      # a tablet is too narrow for the note beside it
		_down.floor_at = minf(_down.floor_at, dodge.at.y - dodge.r)
	var middle := _frame.size.x / 2.0
	_shift_signs(minf(maxf(middle, left + _boss.long / 2.0), right - 50.0 - _boss.long / 2.0) - middle)

## Under the purse. With thumbs in the way they are only on the big map.
func _place_goals() -> void:
	var home: Control = _frame if _touch and big.unrolled else _right
	if goals.get_parent() != home:
		goals.reparent(home, false)
		goals.z_index = 21 if home == _frame else 0      # the big map is at 20 there
	goals.wanted = (not _touch or big.unrolled) and not pause_menu.visible      # on small screens it would lie on the card
	if home == _frame:
		goals.position = Vector2(36.0, _frame.size.y - goals.size.y - 36.0)

func _shift_signs(by: float) -> void:
	for part: Control in [_waiting, _goal, news, _boss]:
		part.offset_left = by
		part.offset_right = by
	# As wide as the party on the left and the purse on the right allow.
	news.room = _boss.long + 50.0 if _touch else minf(620.0, _frame.size.x - 480.0)

## For the sign of a vote, which hangs under the others.
func below_signs() -> float: return maxf(_waiting.bottom() if _waiting.visible else _goal.bottom() + 16.0, news.bottom() + 10.0 if news.is_speaking() else 0.0)

func sign_shift() -> float: return _waiting.offset_left

## The photo of somebody's toy, once it is taken, or null.
func face_of(id: int) -> Texture2D:
	var from: Array = [_own] if id == Net.my_id() else _friends.get_children().filter(func(f): return f.id == id)
	return from[0]._portrait._face.texture if from and from[0] else null

func showing_results() -> bool:
	return _results != null

## The controls on a paper note, until each was used once. The settings list the keys, too.
func _build_hints() -> void:
	if Prologue.on():      # it asks for everything itself
		return
	if InputMode.is_touch():
		_build_touch_hints()
	elif HudHelp.wanted():
		_help = HudHelp.new()
		for words: String in ([_aim_words()] if Profile.data.wins == 0 else []) + [_hold_words()]:
			news.say(words, HudNews.Rank.TIP)
		_help.gone.connect(_help.queue_free)
		_corner.add_child(_help)

## Buttons that show themselves need no list, only the parts nobody would guess. Once is enough.
func _build_touch_hints() -> void:
	if Profile.data.wins == 0:
		for words in ["Walk with your left thumb, anywhere on that side.", "Tap to attack. Hold until your weapon glows, then let go: a big move.", "Drag from a button to aim, then let go."]:
			news.say(words, HudNews.Rank.TIP)

## Blades follow your feet, sparks follow your pointer. Worth saying once.
func _aim_words() -> String:
	if not shoots():
		return "You swing the way you move."
	return "Shots go where the right stick points." if HudKeycap.pad else "Shots go to your mouse pointer."

## The same for every weapon, only a bow has one thing more to say.
static func _hold_words() -> String:
	return "Hold to draw, let go in the golden moment." if Profile.equipped("weapon") and GameData.items()[Profile.equipped("weapon").id].moves == "bow" else "Hold attack until your weapon glows, then let go: a big move."

## Whether your weapon fires at the mouse.
static func shoots() -> bool:
	return GameData.combat().moves[GameData.items()[Profile.equipped("weapon").id].moves][0].has("bolt")

func refresh_party() -> void:
	var party := str(Net.players.keys().map(func(id): return [id, Net.players[id].name, Net.players[id].slot, Net.players[id].loadout]))
	if party == _party:
		return
	_party = party
	for box in [_friends, _own_spot]:
		for child in box.get_children():
			child.queue_free()
	for id: int in Net.players:
		if id == Net.my_id():
			_own = HudOwn.new(Net.players[id])
			_own_spot.add_child(_own)
			if belt.is_empty():
				_build_tray(Net.players[id].loadout.abilities, Net.players[id].loadout.get("ult", Net.players[id].loadout["class"]))
				input_mode_changed()
		else:
			_friends.add_child(HudFriend.new(id, Net.players[id]))
	_fit_friends()
	# The Spare Key is only for playing alone.
	if belt:
		belt[GameData.BELT.find("spare_key")].visible = Bots.people().size() < 2
		if _touch:
			_touch.arrange()
		_tray.arrange()
		_place_desk()
	UltCut.prepare(self)

## A long list shrinks, so it ends above the map, or above the left thumb.
func _fit_friends() -> void:
	var tall := (Net.players.size() - 1) * 60.0
	var room := (_frame.size.y * 0.6 if _touch else _frame.size.y - 150.0) - _friends.position.y
	_friends.scale = Vector2.ONE * minf(1.0, room / maxf(tall, 1.0))

func _process(delta: float) -> void:
	var me: Player = world.local_player()
	var state: Dictionary = world.mission.state
	var foe_id := int(state.get("boss", -1)) if int(state.get("boss", -1)) != -1 else int(state.get("rival", {}).get("duel", -1))
	_boss.show_boss(world.enemies.get(foe_id))
	var busy := _is_busy(me, delta)
	_speak(busy)
	_goal.lowered = 84.0 if _boss.active or _narrow else 0.0
	_goal.under_boss = _boss.active
	_goal.busy = busy
	_goal.show_state(state, foe_id != -1)
	_waiting.show_state(null if big.unrolled or news.is_speaking() else state.get("waiting"), str(state.get("text", "")), mini.map, _goal.bottom() + 16.0)
	goals.full = _touch == null and _frame.size.y > 600.0 or big.unrolled
	goals.show_goals(state.get("goals", []), not big.unrolled and (busy or not HudNews.show_all()))
	if is_instance_valid(_help) and not _touch:
		_help.step(busy, delta)
	_place_goals()
	if big.visible and not _touch:      # below whatever hangs along the top
		big.offset_top = maxf(150.0 if _boss.active else 96.0, _right.position.y + goals.position.y + goals.size.y + 16.0 if goals.visible else 0.0)
	_spot.show_spot(big.unrolled or pause_menu.visible or state.get("waiting") != null or together.sign_box.visible if together else true)
	_count_gold(delta)
	_refresh_map(delta)
	if me:
		_show_me(me)
	_step_back(me, busy, delta)
	while _items_shown < Profile.run.items.size():
		_show_card(Profile.run.items[_items_shown])
		_items_shown += 1
	if not _bag_told and Profile.run.sold:
		_bag_told = true
		toast("Your bag is full. The least useful things turn into gold.", 0.0, HudNews.Rank.TIP)

func _speak(busy: bool) -> void:
	news.busy = busy
	news.under = maxf(84.0 if _boss.active or _narrow else 0.0, top_taken)
	news.held = world.now() < OPENING or world.mission.state.get("waiting") != null or pause_menu.visible or is_instance_valid(_words) or is_instance_valid(_sticker._slip) or together != null and together.sign_box.visible or Cinema.is_on()

## Fades in at once and out slowly.
static func toward(now: float, want: float, delta: float) -> float:
	return now if now == want else move_toward(now, want, delta * (8.0 if want > now else 0.8))

## What nobody needs right now steps back, and returns the moment it matters.
func _step_back(me: Player, busy: bool, delta: float) -> void:
	var rest: float = REST[Settings.get_value("hud_show")]
	for friend: HudFriend in _friends.get_children():
		if world.players.has(friend.id):
			friend.show_player(world.players[friend.id])
			friend.step_back(world.players[friend.id], rest, delta)
	if me and _own:
		_own.step_back(me, busy, rest, delta)
	_gold_news -= delta
	var purse: Control = _right.get_child(0)
	purse.modulate.a = toward(purse.modulate.a, 1.0 if _gold_news > 0.0 or big.unrolled else 0.0 if _touch or busy and rest < 0.5 else rest, delta)
	goals.modulate.a = toward(goals.modulate.a, 1.0 if big.unrolled or not goals.is_folded() else rest, delta)
	mini.shrunk = busy and rest < 1.0 and _touch == null
	if not _touch and ultimate:
		_tray.modulate.a = toward(_tray.modulate.a, rest if not busy and _tray.is_idle() else 1.0, delta)

## A fight is on, or was until a moment ago, so nothing folds and unfolds between two enemies.
func _is_busy(me: Player, delta: float) -> bool:
	_fight_left -= delta
	if _boss.active or me and not HudPointers.calm(world, me):
		_fight_left = 2.5
	return _fight_left > 0.0

## Twice a second is plenty for rooms; the maps move the players themselves.
func _refresh_map(delta: float) -> void:
	_map_wait -= delta
	if _map_wait > 0.0:
		return
	_map_wait = 0.5
	var map := HudMap.flatten(map_source.call())
	var known: bool = not map.rooms.is_empty()
	mini.map = map
	mini.visible = known and not big.unrolled
	if big.visible:
		big.map = map

func _toggle_map(on: bool) -> void:
	if not on:
		big.close()
	elif not (pause_menu.visible or _results or mini.map.is_empty() or mini.map.rooms.is_empty()):
		big.open()
	_map_wait = 0.0
	_refresh_map(0.0)

func _show_me(me: Player) -> void:
	ultimate.show_charge(me.ult)
	if _own:
		_own.show_player(me)
	_down.show_player(me, world)
	for i in gadgets.size():
		var kind: Dictionary = GameData.abilities()[me.abilities[i]]
		gadgets[i].show_wait(me.ability_wait[i], kind.cooldown * (1.0 - me.stats.cooldown) + Engineer.stands(me.abilities[i], kind.numbers, me.stats))
		gadgets[i].show_again(me.again[i])
	for i in belt.size():
		belt[i].show_count(Profile.count(GameData.BELT[i]), me.is_down(), me.cans_left if GameData.BELT[i] == "oil_can" else 99)
		belt[i].show_wait(me.belt_wait.get(GameData.BELT[i], [0.0, 1.0]))

## All the Oil Cans this mission allows are used up.
func no_more_cans() -> void:
	belt_not_yet("oil_can")
	toast("No more Oil Cans on this mission", 0.0, HudNews.Rank.TIP)

## Pressed before it is ready again.
func belt_not_yet(id: String) -> void:
	if belt:
		belt[GameData.BELT.find(id)].not_yet()

func _count_gold(delta: float) -> void:
	var goal := float(Profile.run.gold)
	if _gold == goal:
		return
	_gold_news = PURSE_STAYS
	var before := int(_gold)
	_gold = move_toward(_gold, goal, delta * maxf(25.0, (goal - _gold) * 4.0))
	if int(_gold) != before:
		_purse.text = str(int(_gold))
		if _purse_icon.scale.is_equal_approx(Vector2.ONE):
			HudArt.bounce(_purse_icon, 1.3)

## Waits a moment, so the card arrives together with the item that flies to you.
func _show_card(item: Dictionary) -> void:
	await get_tree().create_timer(1.3).timeout
	if _results:
		return
	news.found(["item", item.id, item.rarity], GameData.items()[item.id].name, tr("%s, level %d") % [tr(GameData.rarity(item.rarity).name), item.level])

## Says something at the top of the screen, when it is its turn; see HudNews. `stays` 0: as long as it takes to read.
func toast(text: String, stays := 0.0, rank := HudNews.Rank.GOAL, still := Callable()) -> void:
	news.say(text, rank, stays, still)

## Where the list with the extra goals is seen it opens by itself.
func goal_done(words: String) -> void:
	if _touch:
		toast(tr("Goal done: %s") % words)

## What a thing on the belt is for, the first time you find one.
func explain(id: String) -> void:
	var known: Array = Settings.get_value("learned")
	if "found_" + id in known:
		return
	Settings.set_value("learned", known + ["found_" + id])
	var kind: Dictionary = GameData.consumables()[id]
	var action := "belt_%d" % (GameData.BELT.find(id) + 1)
	toast("%s%s: %s" % [tr(kind.name), "" if InputMode.is_touch() else " (%s)" % HudKeycap.label(action), tr(kind.text)], 0.0, HudNews.Rank.TIP)

## Says what happened the first three times. After that the glint and the note are enough.
func close_call(at: Vector3) -> void:
	var known: Array = Settings.get_value("learned")
	var times := known.filter(func(k): return k.begins_with("close_call_")).size()
	if times < 3:
		Settings.set_value("learned", known + ["close_call_%d" % times])
		Fx.pop_text(world, at, "Close call!", UiKit.CREAM, 72)
	if times == 0:
		toast("Close call! You hit 20% harder for two seconds.", 0.0, HudNews.Rank.TIP)

func show_last_words(words: String, who: String) -> void:
	if not _results:
		_words = HudWords.new(words, who)
		_frame.add_child(_words)

func hurt_flash() -> void:
	_hurt.modulate.a = Settings.flash()
	create_tween().tween_property(_hurt, "modulate:a", 0.0, 0.6)

func toggle_pause() -> void:
	if _results:
		return
	if pause_menu.visible:
		pause_menu.close()
	else:
		pause_menu.open()
	var me: Player = world.local_player()
	if me:
		me.controls_enabled = not pause_menu.visible

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		_toggle_map(not big.unrolled)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("mark") and not has_menu() and not Cinema.is_on():
		_pointers.point()
	elif event.is_action_pressed("pause"):
		if big.unrolled:
			_toggle_map(false)
		else:
			toggle_pause()

## Something to click covers the mission, so the mouse is a pointer and not an aim.
func has_menu() -> bool: return pause_menu.visible or _results != null or big.unrolled or emotes.open

# --- Emotes ----------------------------------------------------------------------------

func _toy_of(id: int) -> CharacterVisual:
	return world.players[id].visual if world.players.has(id) else null

func _can_emote() -> bool:
	var me: Player = world.local_player()
	return me != null and not me.is_down() and not (pause_menu.visible or _results != null or big.unrolled)

func _stands_still() -> bool:
	var me: Player = world.local_player()
	return me != null and me.state == Player.State.IDLE

## After the last film: nothing of the fight shows again before the results.
func clear_away() -> void:
	for part: CanvasItem in root.get_children():
		if part != stage and part != pause_menu: part.modulate.a = 0.0

func show_results(victory: bool) -> void:
	if _results:
		return
	pause_menu.close()
	big.close()
	for part: CanvasItem in root.get_children():      # nothing else matters now
		if part != stage:
			part.create_tween().tween_property(part, "modulate:a", 0.0, 0.4)
	_results = HudResults.new(victory, stage)
	root.add_child(_results)
	root.move_child(stage, _results.get_index())
	_results.z_index = 1
