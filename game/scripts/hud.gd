class_name Hud
extends CanvasLayer
## Everything drawn over a running mission. It only reads the world; the parts live in hud_*.gd.

const EDGE := 20.0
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
var _tray := HBoxContainer.new()
var _news := VBoxContainer.new()       # item cards and the control hints, bottom right
var _toasts := VBoxContainer.new()
var _purse := UiKit.sign_text("0", 28, UiKit.GOLD)
var _purse_icon := IconView.new("gold", "", 44)
var _gold := 0.0
var _goal := HudGoal.new()
var _waiting: HudWaiting
var _boss := HudBoss.new()
var _down := HudDown.new()
var goals := HudGoals.new()
var _spot: HudSpot
var _thumb_note: Control        # what thumbs can do, until it leaves
var _pointers: HudPointers
var _items_shown := 0
var _bag_told := false
var _results: HudResults
var stage := ResultsStage.new()        # hidden until the mission ends
var _frame := Control.new()            # the part of the screen no notch covers
var _right := VBoxContainer.new()      # gold and toasts
var _feed_ends := [0.0, 0.0]          # how far right it reaches: usually, and beside the button for the shared move
var _feed := VBoxContainer.new()       # toasts and item cards, while fingers are used
var _narrow := false                   # no room for the goal sign between the hearts and the compass
var _touch: TouchControls              # only while fingers are used
var ultimate: HudUltimate
var together: HudFinisher
var mini: HudMiniMap
var big: HudBigMap
var emotes: EmoteWheel
var _map_wait := 0.0
var _help: HudHelp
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
	for part: Control in [_waiting, _goal, _boss]:
		_frame.add_child(part)
		part.anchor_left = 0.5
		part.anchor_right = 0.5
	pause_menu.closed.connect(toggle_pause)
	root.add_child(pause_menu)
	_frame.add_child(StickerNote.new(func(): return world.mission.eggs.quiet() and _results == null and not big.unrolled))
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
	mini.anchor_top = 1.0
	mini.anchor_bottom = 1.0
	mini.position = Vector2(EDGE, _frame.size.y - 328)
	mini.visible = false

	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_theme_constant_override("separation", 10)
	_frame.add_child(_right)
	_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, int(EDGE))
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_right.add_child(_build_purse())
	_right.add_child(goals)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_theme_constant_override("separation", 12)
	_right.add_child(_toasts)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.add_theme_constant_override("separation", 12)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_frame.add_child(_feed)

	var corner := VBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.add_theme_constant_override("separation", 20)
	_frame.add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.add_theme_constant_override("separation", 16)
	corner.add_child(_news)
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.add_theme_constant_override("separation", 7)
	_tray.alignment = BoxContainer.ALIGNMENT_END
	corner.add_child(_tray)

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
		slot.size_flags_vertical = Control.SIZE_SHRINK_END
		belt.append(slot)
		_tray.add_child(slot)
	for i in 2:
		var gadget := HudGadget.new(abilities[i], "ability_%d" % (i + 1))
		gadgets.append(gadget)
		gadget.size_flags_vertical = Control.SIZE_SHRINK_END
		_tray.add_child(gadget)
	together = HudFinisher.new(world)
	together.size_flags_vertical = Control.SIZE_SHRINK_END
	_tray.add_child(together)
	_tray.move_child(together, 0)
	_frame.add_child(together.sign_box)
	ultimate = HudUltimate.new(ult)
	_tray.add_child(ultimate)

## Fingers need the pictures big and by the right thumb, and nothing important under the left one.
func input_mode_changed() -> void:
	if is_instance_valid(_help):
		_help.say(_attack_words())
	if InputMode.is_touch() == (_touch != null) or belt.is_empty():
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
		mini.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
		mini.position = Vector2(_frame.size.x - 308, 8)
		_right.offset_top = 98
		big.offset_left = 290
		big.offset_right = -340
		big.offset_top = 136
		big.offset_bottom = -112
		_touch.move_child(_touch.over, -1)
	else:
		_touch = null
		_own_spot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_own_spot.scale = Vector2.ONE
		_friends.position = Vector2(EDGE, 16)
		mini.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE)
		mini.position = Vector2(EDGE, _frame.size.y - 328)
		_right.offset_top = EDGE
		big.set_room()
	if _touch:
		_touch.arrange()
	else:
		_toasts.reparent(_right, false)
		_news.reparent(_tray.get_parent(), false)
		_news.get_parent().move_child(_news, 0)
		_narrow = false
		_boss.long = HudBoss.LONG
		_shift_signs(0.0)
	_fit_friends()
	var me: Player = world.local_player()
	if me:
		me.touch_aim = _touch.aim if _touch else Callable()

## Fits everything else around the touch buttons, which come in different sizes.
func fit_touch(ult_at: Vector2, ult_radius: float, together_left: float) -> void:
	# The boss bar (with its key, 50 wide) and the goal sign hang between the hearts and the compass.
	var left := 372.0
	var right := _frame.size.x - 312.0
	_narrow = right - left < 420.0
	_boss.long = minf(HudBoss.LONG, right - left - 50.0)
	var middle := _frame.size.x / 2.0
	_shift_signs(minf(maxf(middle, left + _boss.long / 2.0), right - 50.0 - _boss.long / 2.0) - middle)
	# Item cards queue up under the toasts, clear of both thumbs: above the ultimate or beside it.
	var beside := ult_at.y - ult_radius < 395.0
	for part: Control in [_toasts, _news]:
		part.reparent(_feed, false)
	_feed_ends = [ult_at.x - ult_radius - 14.0 if beside else _frame.size.x - EDGE, together_left - 14.0]
	_feed.position.y = 212.0
	_place_feed()

## The button for the shared move only comes now and then; the cards make room for it.
func _place_feed() -> void:
	_feed.position.x = (minf(_feed_ends[0], _feed_ends[1]) if together.visible else _feed_ends[0]) - _feed.size.x

## Under the purse. With thumbs in the way it moves over to the toasts, and onto the big map.
func _place_goals() -> void:
	var home: Control = _right if not _touch else _frame if big.unrolled else _feed
	if goals.get_parent() != home:
		goals.reparent(home, false)
		home.move_child(goals, {_feed: 0, _right: 1, _frame: -1}[home])
		goals.z_index = 21 if home == _frame else 0      # the big map is at 20 there
	if home == _frame:
		goals.position = Vector2(36.0, _frame.size.y - goals.size.y - 36.0)
	if _touch:
		_place_feed()
	if _spot.visible and is_instance_valid(_thumb_note):
		_thumb_note.visible = false

func _shift_signs(by: float) -> void:
	for part: Control in [_waiting, _goal, _boss]:
		part.offset_left = by
		part.offset_right = by

## For the sign of a vote, which hangs under the others.
func below_signs() -> float: return _waiting.bottom() if _waiting.visible else _goal.bottom() + 16.0

func sign_shift() -> float: return _waiting.offset_left

## The photo of somebody's toy, once it is taken, or null.
func face_of(id: int) -> Texture2D:
	var from: Array = [_own] if id == Net.my_id() else _friends.get_children().filter(func(f): return f.id == id)
	return from[0]._portrait._face.texture if from and from[0] else null

func showing_results() -> bool:
	return _results != null

## The controls on a paper note, until each was used once. The settings list the keys, too.
func _build_hints() -> void:
	if InputMode.is_touch():
		_build_touch_hints()
	elif HudHelp.wanted():
		_help = HudHelp.new(_attack_words())
		_help.gone.connect(_help.queue_free)
		_news.add_child(_help)

## Buttons that show themselves need no list, only the parts nobody would guess. Once is enough.
func _build_touch_hints() -> void:
	if Profile.data.wins > 0:
		return
	var note := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(18, 8))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(col)
	for words in ["Walk with your left thumb, anywhere on that side.", "Tap to attack. Hold until your weapon glows, then let go: a big move.", "Drag from a button to aim, then let go."]:
		var line := UiKit.label(words, 18)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(line)
	_frame.add_child(note)
	_thumb_note = note
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	note.offset_bottom = -130 if _frame.size.x > 1100.0 else -200      # beside the dodge button, or above it
	UiKit.pop_in(note, 1.5)
	_leave(note, 12.0)

func _attack_words() -> String:
	return (tr(_aim_words()) + "\n" if Profile.data.wins == 0 else "") + tr(_hold_words())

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

func _leave(node: Control, after: float) -> void:
	var tw := node.create_tween()
	tw.tween_interval(after)
	tw.tween_property(node, "modulate:a", 0.0, 0.4)
	tw.tween_callback(node.queue_free)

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
		belt[GameData.BELT.find("spare_key")].visible = Net.players.size() < 2
		if _touch:
			_touch.arrange()
	UltCut.prepare(self)

## A long list shrinks, so it ends above the map, or above the left thumb.
func _fit_friends() -> void:
	var tall := (Net.players.size() - 1) * 64.0
	var room := (_frame.size.y * 0.6 if _touch else mini.position.y - 8.0) - _friends.position.y
	_friends.scale = Vector2.ONE * minf(1.0, room / maxf(tall, 1.0))

func _process(delta: float) -> void:
	for friend: HudFriend in _friends.get_children():
		if world.players.has(friend.id):
			friend.show_player(world.players[friend.id])
	var me: Player = world.local_player()
	if me:
		_show_me(me)
	var state: Dictionary = world.mission.state
	var foe_id := int(state.get("boss", -1)) if int(state.get("boss", -1)) != -1 else int(state.get("rival", {}).get("duel", -1))
	_boss.show_boss(world.enemies.get(foe_id))
	_goal.lowered = 84.0 if _boss.active or _narrow else 0.0
	_goal.under_boss = _boss.active
	_goal.show_state(state, foe_id != -1)
	_waiting.show_state(null if big.unrolled else state.get("waiting"), str(state.get("text", "")), mini.map, _goal.bottom() + 16.0)
	goals.full = _touch == null and _frame.size.y > 600.0 or big.unrolled
	var busy := _is_busy(me, delta)
	goals.show_goals(state.get("goals", []), busy and not big.unrolled)
	if is_instance_valid(_help) and not _touch:
		_help.step(busy, delta)
	_place_goals()
	_spot.show_spot(big.unrolled or pause_menu.visible or state.get("waiting") != null)
	_count_gold(delta)
	_refresh_map(delta)
	while _items_shown < Profile.run.items.size():
		_show_card(Profile.run.items[_items_shown])
		_items_shown += 1
	if not _bag_told and Profile.run.sold:
		_bag_told = true
		toast("Your bag is full. The least useful things turn into gold.")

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
	_news.visible = _touch == null or not me.is_down()      # the note needs that room
	for i in gadgets.size():
		var kind: Dictionary = GameData.abilities()[me.abilities[i]]
		gadgets[i].show_wait(me.ability_wait[i], kind.cooldown * (1.0 - me.stats.cooldown))
		gadgets[i].show_again(me.again[i])
	for i in belt.size():
		belt[i].show_count(Profile.count(GameData.BELT[i]), me.is_down())
		belt[i].show_wait(me.belt_wait.get(GameData.BELT[i], [0.0, 1.0]))

## Pressed before it is ready again.
func belt_not_yet(id: String) -> void:
	if belt:
		belt[GameData.BELT.find(id)].not_yet()

func _count_gold(delta: float) -> void:
	var goal := float(Profile.run.gold)
	if _gold == goal:
		return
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
	var grade := GameData.rarity(item.rarity)
	var card := HudArt.panel(HudPlate.Kind.TAG, UiKit.CREAM, Vector2(9, 3))
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	row.add_child(IconView.new("item", item.id, 50, item.rarity))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -3)
	col.add_child(UiKit.label(GameData.items()[item.id].name, 19))
	col.add_child(UiKit.label(tr("%s, level %d") % [tr(grade.name), item.level], 15, Color(grade.color).lerp(UiKit.INK, 0.55)))
	row.add_child(col)
	_news.add_child(card)
	_news.move_child(card, 0)
	var cards := _news.get_children().filter(func(c): return c.has_meta("card") and not c.is_queued_for_deletion())
	if cards.size() >= (2 if _touch else 3):
		cards.back().queue_free()
	card.set_meta("card", true)
	UiKit.pop_in(card)
	_leave(card, 4.0)

func toast(text: String, stays := 3.5) -> void:
	var tag := HudArt.panel(HudPlate.Kind.TAG, UiKit.GOLD, Vector2(12, 4))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	tag.add_child(UiKit.label(text, 18))
	_toasts.add_child(tag)
	if _toasts.get_child_count() > 4:
		_toasts.get_child(0).queue_free()
	UiKit.pop_in(tag)
	_leave(tag, stays)

## What a thing on the belt is for, the first time you find one.
func explain(id: String) -> void:
	var known: Array = Settings.get_value("learned")
	if "found_" + id in known:
		return
	Settings.set_value("learned", known + ["found_" + id])
	var kind: Dictionary = GameData.consumables()[id]
	var action := "belt_%d" % (GameData.BELT.find(id) + 1)
	toast("%s%s: %s" % [tr(kind.name), "" if InputMode.is_touch() else " (%s)" % HudKeycap.label(action), tr(kind.text)], 7.0)

## Says what happened the first three times. After that the glint and the note are enough.
func close_call(at: Vector3) -> void:
	var known: Array = Settings.get_value("learned")
	var times := known.filter(func(k): return k.begins_with("close_call_")).size()
	if times < 3:
		Settings.set_value("learned", known + ["close_call_%d" % times])
		Fx.pop_text(world, at, "Close call!", UiKit.CREAM, 72)
	if times == 0:
		toast("Close call! You hit 20% harder for two seconds.", 6.0)

func show_last_words(words: String, who: String) -> void:
	if not _results:
		_frame.add_child(HudWords.new(words, who))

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
