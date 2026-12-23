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
var _gadgets: Array[HudGadget] = []
var _belt: Array[HudBeltSlot] = []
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
var _pointers: HudPointers
var _items_shown := 0
var _bag_told := false
var _results: HudResults
var _ultimate: HudUltimate
var _mini: HudMiniMap
var _big: HudBigMap
var _map_wait := 0.0
var _aim_hint: Label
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
	_build_hurt()
	_pointers = HudPointers.new(world)
	root.add_child(_pointers)
	root.add_child(_down)
	_big = HudBigMap.new(world)
	root.add_child(_big)
	_build_corners()
	_waiting = HudWaiting.new(world)
	for part: Control in [_waiting, _goal, _boss]:
		root.add_child(part)
		part.anchor_left = 0.5
		part.anchor_right = 0.5
	pause_menu.closed.connect(toggle_pause)
	root.add_child(pause_menu)
	_build_hints()
	Pointer.device_changed.connect(_device_changed)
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
	root.add_child(_friends)
	_own_spot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_own_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_own_spot)
	_mini = HudMiniMap.new(world)
	root.add_child(_mini)
	_mini.anchor_top = 1.0
	_mini.anchor_bottom = 1.0
	_mini.position = Vector2(EDGE, root.size.y - 328)
	_mini.visible = false

	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 10)
	root.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, int(EDGE))
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.add_child(_build_purse())
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_theme_constant_override("separation", 12)
	right.add_child(_toasts)

	var corner := VBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.add_theme_constant_override("separation", 20)
	root.add_child(corner)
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
func _build_tray(abilities: Array, cls: String) -> void:
	for i in GameData.BELT.size():
		var slot := HudBeltSlot.new(GameData.BELT[i], "belt_%d" % (i + 1))
		slot.size_flags_vertical = Control.SIZE_SHRINK_END
		_belt.append(slot)
		_tray.add_child(slot)
	for i in 2:
		var gadget := HudGadget.new(abilities[i], "ability_%d" % (i + 1))
		_gadgets.append(gadget)
		gadget.size_flags_vertical = Control.SIZE_SHRINK_END
		_tray.add_child(gadget)
	_ultimate = HudUltimate.new(cls)
	_tray.add_child(_ultimate)

## The controls on a paper note. It leaves once you've had time to read it.
func _build_hints() -> void:
	var note := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(14, 6))
	note.size_flags_horizontal = Control.SIZE_SHRINK_END
	var grid := GridContainer.new()
	grid.columns = 4
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 5)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(grid)
	note.add_child(col)
	if Profile.data.wins == 0:
		_aim_hint = UiKit.label(_aim_words(), 17, UiKit.CORAL.lerp(UiKit.INK, 0.35))
		_aim_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(_aim_hint)
	for pair in [["move", "Move"], ["gadgets", "Gadgets"], ["attack", "Attack"], ["belt", "Belt"], ["dodge", "Dodge"], ["map", "Map"], ["ultimate", "Ultimate"], ["pause", "Menu"]]:
		var cap := HudKeycap.new(pair[0], 15)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_END
		grid.add_child(cap)
		grid.add_child(UiKit.label(pair[1], 17))
	_news.add_child(note)
	UiKit.pop_in(note, 1.5)
	_leave(note, 16.0)

## Blades follow your feet, sparks follow your pointer. Worth saying once.
func _aim_words() -> String:
	if not shoots():
		return "You swing the way you move."
	return "Shots go where the right stick points." if HudKeycap.pad else "Shots go to your mouse pointer."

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
			if _belt.is_empty():
				_build_tray(Net.players[id].loadout.abilities, Net.players[id].loadout["class"])
		else:
			_friends.add_child(HudFriend.new(id, Net.players[id]))

func _process(delta: float) -> void:
	for friend: HudFriend in _friends.get_children():
		if world.players.has(friend.id):
			friend.show_player(world.players[friend.id])
	var me: Player = world.local_player()
	if me:
		_show_me(me)
	var state: Dictionary = world.mission.state
	_boss.show_boss(world.enemies.get(int(state.get("boss", -1))))
	_goal.lowered = 84.0 if _boss.active else 0.0
	_goal.show_state(state, _boss.active)
	_waiting.show_state(null if _big.unrolled else state.get("waiting"), str(state.get("text", "")), _mini.map, _goal.bottom() + 16.0)
	_count_gold(delta)
	_refresh_map(delta)
	while _items_shown < Profile.run.items.size():
		_show_card(Profile.run.items[_items_shown])
		_items_shown += 1
	if not _bag_told and Profile.run.sold:
		_bag_told = true
		toast("Your bag is full. The least useful things turn into gold.")

## Twice a second is plenty for rooms; the maps move the players themselves.
func _refresh_map(delta: float) -> void:
	_map_wait -= delta
	if _map_wait > 0.0:
		return
	_map_wait = 0.5
	var map := HudMap.flatten(map_source.call())
	var known: bool = not map.rooms.is_empty()
	_mini.map = map
	_mini.visible = known and not _big.unrolled
	if _big.visible:
		_big.map = map

func _toggle_map(on: bool) -> void:
	if not on:
		_big.close()
	elif not (pause_menu.visible or _results or _mini.map.is_empty() or _mini.map.rooms.is_empty()):
		_big.open()
	_map_wait = 0.0
	_refresh_map(0.0)

func _show_me(me: Player) -> void:
	_ultimate.show_charge(me.ult)
	if _own:
		_own.show_player(me)
	_down.show_player(me, world)
	for i in _gadgets.size():
		var kind: Dictionary = GameData.abilities()[me.abilities[i]]
		_gadgets[i].show_wait(me.ability_wait[i], kind.cooldown * (1.0 - me.stats.cooldown))
	for i in _belt.size():
		_belt[i].show_count(Profile.count(GameData.BELT[i]), me.is_down())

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
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -3)
	col.add_child(UiKit.label(GameData.items()[item.id].name, 19))
	col.add_child(UiKit.label(tr("%s, level %d") % [tr(grade.name), item.level], 15, Color(grade.color).lerp(UiKit.INK, 0.55)))
	row.add_child(col)
	_news.add_child(card)
	_news.move_child(card, 0)
	var cards := _news.get_children().filter(func(c): return c.has_meta("card") and not c.is_queued_for_deletion())
	if cards.size() >= 3:
		cards.back().queue_free()
	card.set_meta("card", true)
	UiKit.pop_in(card)
	_leave(card, 4.0)

func toast(text: String) -> void:
	var tag := HudArt.panel(HudPlate.Kind.TAG, UiKit.GOLD, Vector2(12, 4))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	tag.add_child(UiKit.label(text, 18))
	_toasts.add_child(tag)
	if _toasts.get_child_count() > 4:
		_toasts.get_child(0).queue_free()
	UiKit.pop_in(tag)
	_leave(tag, 3.5)

func hurt_flash() -> void:
	_hurt.modulate.a = 1.0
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
		_toggle_map(not _big.unrolled)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if _big.unrolled:
			_toggle_map(false)
		else:
			toggle_pause()

func _device_changed() -> void:
	get_tree().call_group("hud_keycaps", "refresh")
	get_tree().call_group("hud_keycaps_mouse", "set_visible", not HudKeycap.pad)
	if is_instance_valid(_aim_hint):
		_aim_hint.text = _aim_words()

## Something to click covers the mission, so the mouse is a pointer and not an aim.
func has_menu() -> bool: return pause_menu.visible or _results != null or _big.unrolled

func show_results(victory: bool) -> void:
	if _results:
		return
	pause_menu.close()
	_big.close()
	for part: CanvasItem in root.get_children():      # nothing else matters now
		part.create_tween().tween_property(part, "modulate:a", 0.0, 0.4)
	_results = HudResults.new(victory)
	root.add_child(_results)
