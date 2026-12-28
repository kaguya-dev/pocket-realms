extends Node3D
## Where the party lives between missions. Everybody stays connected the whole time.
## This script holds the screen together; the pages are in lobby_play/gear/build/look/shop.gd.

const BEAM := 74.0             ## how tall the wooden beam with the tags is
## width and felt colour of each page
const PAGES := {"play": [440.0, "3b7f6e"], "gear": [844.0, "3f6f9e"], "build": [844.0, "6d4f9a"], "look": [676.0, "b04f78"], "shop": [844.0, "2f7d5b"]}
const TABS := [["play", "Play", "play", "ff6b52"], ["gear", "Gear", "shield", "3f8fe0"], ["build", "Build", "cog", "9a63d8"],
	["look", "Look", "hat", "f0709f"], ["shop", "Shop", "bag", "2f9e6a"]]

## Shortcuts a page may use, as in HudKeycap.KEYS.
const PAGE_KEYS := {"keep": [KEY_F, JOY_BUTTON_Y], "tidy": [KEY_T, JOY_BUTTON_X]}

var stage := CraftLobby.stage()
var difficulty := 0            ## the host's choice; guests are told
var world_id := ""             ## the snow globe the host picked; guests are told
var boss := ""                ## who waits: the host's choice among the beaten ones, "" for whose turn it is
var hardcore := false          ## one life and double XP: the host's switch, guests are told
var modifier := ""             ## the house rule the host picked (see Modifiers); guests are told
var page := ""

var _layer: CanvasLayer
var _root := Control.new()
var _main := Control.new()     # everything a popup covers
var _pages := {}
var _trays := Control.new()    # where the pages stand, behind the beam
var _tags := {}
var _plates: Array = []
var _plates_wide := false      ## how many stands there were when they were written
var _popup: LobbyPopup
var _notes := LobbyKit.column(4)
var _gold: Label
var _gold_shown := 0.0
var _gems: Label
var _level: Label
var _xp: XpBar
var _dirty := false
var _told := []                # guests whose lobby is ready for our messages
var _heard := false            # a guest knows what the host picked
var _shelf: LobbyShelf
var _switch: Button            # "Change toy", under your own plate
var _emote: Button             # and the emotes beside it
var _book: Button              # and the story so far
var _photo: Button             # and the photo mode
var _wheel: EmoteWheel
var _trophies: TrophyDoor
var map := WorldMap.new(self)  # where the party picks the next world
var _host_map := false         # guests: the host looks at the map
var _map_by_host := false      # and that is why ours is open
var _host_worlds: Array = []   # what the host may enter
var _pointed := {}             # guest -> when they last pointed at something
var _view: TrophyView          # standing in front of the cabinet
var _made_for := []            # language and size the screen was made for
var _footer := MarginContainer.new()
var _bar := Control.new()      # the beam with everything on it
var _bar_shown := true
var _bar_glide: Tween

func _ready() -> void:
	Toy.set_world_bend(false)
	RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -100, 0))
	Sound.music("menu")
	add_child(stage)
	add_child(map)
	_build_ui()
	difficulty = usual_difficulty() if Net.is_host() else int(Net.mission.difficulty)
	if Net.is_host():
		Net.mission.world = Globes.last_chosen()      # friends who join get it with their welcome
	world_id = Net.mission.world
	modifier = Net.mission.get("modifier", "")
	hardcore = Net.mission.get("hardcore", false)
	stage.show_world(world_id, false)
	Net.players_changed.connect(_changed)
	Profile.changed.connect(_changed)
	Net.notice.connect(note)
	_gold_shown = Profile.data.gold
	stage.show_party(Net.players, Net.my_id())
	open_page("play")
	Iris.open_on(self, _load)
	if not Net.is_host() and Net.active:
		_ask_until_told()
	_show_gains()
	add_child(TradeDesk.new(self))
	_end_act()
	if RoadLetter.due():      # one thing at a time: the prologue is offered at the next visit then
		popup(RoadLetter.new())
	elif NextMission.wish.is_empty():
		_offer_prologue()
	if _popup == null:
		NextMission.ask(self)
	NextMission.wish = {}

## What takes a moment is made while the iris is closed.
func _load() -> void:
	await Globes.prepare()
	if is_inside_tree():
		await stage.trophies.fill()
	if is_inside_tree():
		await map.build()
	_follow_host()

# --- For the pages and the test bot --------------------------------------------------

func open_page(id: String) -> void:
	if not PAGES.has(id) or id == page:
		return
	_make_page(id)
	if page != "":
		close_map()
		_pages[page].closed()
	page = id
	stage.try_on({})
	for key in _pages:
		_pages[key].visible = key == id
	for key in _tags:
		_tags[key].chosen = key == id
	if not _bar_shown:
		show_bar(true)
	var shown: LobbyPage = _pages[id]
	stage.view(id != "play", 1.0 - (shown.width + 24.0) / _root_width())
	shown.opened()
	shown.refresh()
	_fill_footer()
	shown.position.x += 60.0
	shown.modulate.a = 0.0
	var tw := shown.create_tween().set_parallel()
	tw.tween_property(shown, "position:x", shown.position.x - 60.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(shown, "modulate:a", 1.0, 0.15)
	_focus_page.call_deferred()
	_follow_host.call_deferred()

## Slides the beam with the tags out of view and back, while something wants the whole screen. The line with
## the keys stays at the bottom left and may be as wide as the screen meanwhile. A page that opens brings it back.
func show_bar(on: bool, seconds := 0.25) -> void:
	_bar_shown = on
	_bar.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if on else Control.FOCUS_BEHAVIOR_DISABLED
	_bar.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if on else Control.MOUSE_BEHAVIOR_DISABLED
	if _bar_glide:
		_bar_glide.kill()
	var to := 0.0 if on else -(BEAM + 40.0 + _main.position.y)
	if on:
		_bar.visible = true
	if seconds <= 0.0:
		_bar.position.y = to
		_bar.visible = on
		return
	_bar_glide = _bar.create_tween()
	_bar_glide.tween_property(_bar, "position:y", to, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)
	_bar_glide.tween_callback(func(): _bar.visible = on)

func bar_shown() -> bool: return _bar_shown

## Which keys work here. Pages have theirs beside the tags.
func _fill_footer() -> void:
	LobbyKit.clear(_footer)
	var prompts: Array = _pages[page].prompts()
	_footer.add_child(LobbyKit.footer(prompts + [["lobby_emote", "Emotes"], ["back", "Leave" if page == "play" and not map.is_open else "Back"]]))

func _focus_page() -> void:
	var first: Control = _pages[page].first_focus()
	if first and _popup == null:
		first.grab_focus(true)     # the ring stays hidden until a key or gamepad is used

# --- The map ---------------------------------------------------------------------------

func open_map() -> void:
	if not map.is_built:      # a slow phone still sets it up: it opens as soon as it stands
		if not map.built.is_connected(open_map):
			map.built.connect(open_map, CONNECT_ONE_SHOT)
			map.build()
		return
	if map.is_open or page != "play" or _shelf or _view or _popup:
		return
	Iris.melt(self)
	map.open(_main, open_worlds())
	Sound.play("map_open", null, 0.6)
	_map_changed()

func close_map() -> void:
	if not map.is_open:
		return
	Iris.melt(self)
	map.close()
	stage.cam.jump()
	Sound.play("map_close", null, 0.6)
	_map_by_host = false
	_map_changed()

func _map_changed() -> void:
	if Net.is_host():
		for id in _told:
			if Net.players.has(id):
				_tell_map.rpc_id(id, map.is_open, open_worlds())
	_pages.play.refresh()
	_fill_footer()
	_focus_page.call_deferred()

## Worlds the party can go to. Only the host's own counts.
func open_worlds() -> Array: return GameData.WORLDS.filter(Net.may_enter) if Net.is_host() else _host_worlds

## Keys belong to the map, not to a popup or the emotes.
func can_steer() -> bool: return _popup == null and _shelf == null and _view == null and not _wheel.open

func card_width() -> float: return _pages.play.covers()

func tell_locked(id: String) -> void: _pages.play.tell_locked(id)

func map_arrived() -> void: _pages.play.arrive()

## The host opened or closed the map: guests come along, unless they are busy with something of their own.
@rpc("authority", "call_remote", "reliable")
func _tell_map(on: bool, worlds: Array) -> void:
	_host_worlds = GameData.WORLDS.filter(func(w): return w in worlds)
	if on != _host_map:
		_host_map = on
		if on:
			_follow_host()
		elif _map_by_host:
			close_map()
	map.refresh(_host_worlds)

func _follow_host() -> void:
	if _host_map and not map.is_open and is_inside_tree():
		open_map()
		_map_by_host = map.is_open

## A guest shows everybody which globe they would like.
func point_at(id: String) -> void:
	_ask_point.rpc_id(1, id)

@rpc("any_peer", "call_remote", "reliable")
func _ask_point(world: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	if not Net.is_host() or not Net.players.has(id) or not world in GameData.WORLDS or now - int(_pointed.get(id, -9999)) < 400:
		return
	_pointed[id] = now
	var slot: int = Net.players[id].slot
	map.show_point(slot, world)
	for other in _told:
		if Net.players.has(other):
			_show_point.rpc_id(other, slot, world)

@rpc("authority", "call_remote", "reliable")
func _show_point(slot: int, world: String) -> void: map.show_point(clampi(slot, 0, Net.MAX_PLAYERS - 1), world)

## Opens the shelf of toys. The party stays connected.
func change_character() -> void:
	if _shelf:
		return
	Iris.melt(self)
	stage.visible = false
	_main.visible = false
	var before := Profile.data
	_shelf = LobbyShelf.new()
	_shelf.done.connect(func():
		Iris.melt(self)
		_shelf = null
		stage.visible = true
		_main.visible = true
		_gold_shown = Profile.data.gold
		if Net.is_host() and not is_same(before, Profile.data):
			choose_difficulty(usual_difficulty())      # a new toy shouldn't meet the old one's enemies
		_changed()
		_focus_page.call_deferred())
	add_child(_shelf)

## Goes up to the trophy cabinet for a closer look.
func show_trophies() -> void:
	if _view or _shelf or _popup:
		return
	_main.visible = false
	_view = TrophyView.new(stage)
	_view.done.connect(func():
		_view = null
		_main.visible = true
		_changed()
		if _trophies.is_visible_in_tree():
			_trophies.grab_focus(true))
	_root.add_child(_view)
	Handheld.keep_safe(_view)

## Shows a page of the story book, then the book again.
func watch(scene: String) -> void:
	await StoryScenes.show_page(self, scene, [stage, _main])
	if is_inside_tree():
		popup(StoryBook.new(self))

## The key is whole: that has consequences, once everything else has been looked at.
func _end_act() -> void:
	if not Story.cliffhanger_due():
		return
	await get_tree().create_timer(1.5).timeout
	while is_inside_tree() and (_popup or _shelf or _view):
		await get_tree().process_frame
	if is_inside_tree():
		StoryScenes.tell(self, "cliffhanger", [stage, _main])

## Somebody who played before there was one is asked once.
func _offer_prologue() -> void:
	if not Net.is_host() or not Story.prologue_offer_due() or Story.cliffhanger_due():
		return
	await get_tree().create_timer(2.0).timeout
	while is_inside_tree() and (_popup or _shelf or _view or Cinema.is_on()):
		await get_tree().process_frame
	if not is_inside_tree() or Net.phase != "lobby":
		return
	Profile.saw_scene("prologue_offer")
	var box := LobbyPopup.new("How it all began")
	for words in ["Now you can play the evening the clock stopped. It takes about five minutes, and nothing of yours is at stake.", "You also find it in the story book, any time."]:
		var line := LobbyKit.wrapped(UiKit.label(words, 20))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.body.add_child(line)
	box.buttons([["Maybe later", UiKit.SAND, "ui_back", null], ["Play it", UiKit.TEAL, "", func(): Net.start_prologue()]])
	popup(box)

func take_photo() -> void:
	_layer.visible = false
	var photo := PhotoMode.in_lobby(stage)
	photo.closed.connect(func():
		_layer.visible = true
		_focus_page.call_deferred())
	add_child(photo)

func start() -> void:
	Profile.data.difficulty = difficulty
	Profile.save()
	var wished := [difficulty, world_id, modifier, hardcore, boss]
	if Story.prologue_due():      # nobody meets the forest before the shop
		Net.start_prologue(wished)
	else:
		Net.start_mission.callv(wished)

func choose_difficulty(value: int) -> void:
	difficulty = value
	_tell_friends()

func choose_world(id: String) -> void:
	if not Net.is_host() or not Net.may_enter(id) or id == world_id:
		return
	world_id = id
	boss = ""
	Net.mission.world = id
	Settings.set_value("world", id)
	_tell_friends()

## Only a beaten boss or whose turn it is, see Progress.may_fight().
func choose_boss(id: String) -> void:
	if Net.is_host() and (id == "" or Profile.progress.may_fight(world_id, id)):
		boss = id
		_tell_friends()

func choose_hardcore(value: bool) -> void:
	hardcore = value
	Net.mission.hardcore = value
	choose_modifier(modifier)

func choose_modifier(id: String) -> void:
	modifier = Hardcore.rule(Net._rule(id), hardcore)
	Net.mission.modifier = modifier
	_tell_friends()

func _tell_friends() -> void:
	_changed()
	for id in _told:
		if Net.players.has(id):
			_tell_choice.rpc_id(id, difficulty, world_id, modifier, hardcore)

## Gentle for a new toy and in a world ahead of it, harder once it has reached the last level there, and Fierce when it
## has outgrown the world: from there on the foes keep up.
func fitting_difficulty() -> int:
	var own := int(Profile.data.level)
	var band := Progress.band(world_id if world_id != "" else "forest")
	return 0 if own <= 2 or own < band.x - 1 else 1 if own < band.y else 2 if own == band.y else 3

## How hard this toy played last time, or what fits it.
func usual_difficulty() -> int:
	return clampi(int(Profile.data.get("difficulty", fitting_difficulty())), 0, GameData.DIFFICULTIES.size() - 1)

func mine() -> Dictionary: return Net.players.get(Net.my_id(), {})

func host_name() -> String: return Net.players[1].name if Net.players.has(1) else LobbyKit.t("The host")

## Names of guests who haven't said they are ready.
func not_ready() -> Array:
	return Net.players.keys().filter(func(id): return id != 1 and not Bots.is_id(id) and not Net.players[id].ready).map(func(id): return Net.players[id].name)

func popup(box: LobbyPopup) -> void:
	if _view:
		_view.close()
	if _popup:
		_popup.close()
	_popup = box
	box.closed.connect(func():
		if _popup == box:
			_popup = null
			_check_made.call_deferred())
	box.open(_root, _main)

func _wanted() -> Array: return [TranslationServer.get_locale(), LobbyKit.tap(), get_viewport().get_visible_rect().size.y <= 640.0, _is_narrow()]

## Settings may have changed the language or the size: make every page again.
func _check_made() -> void:
	if not is_inside_tree() or _made_for == _wanted() or _popup or _shelf or _view:
		return
	Iris.melt(self)
	var shown := page
	page = ""
	_root.queue_free()
	_root = Control.new()
	_main = Control.new()
	_trays = Control.new()
	_pages.clear()
	_notes = LobbyKit.column(4)
	_footer = MarginContainer.new()
	_bar = Control.new()
	_plates.clear()
	_build_ui()
	var bar := _bar_shown
	open_page(shown)
	if not bar:
		show_bar(false, 0.0)
	if map.is_open:
		map.put_signs(_main)
	_refresh()

func note(text: String) -> void:
	var l := UiKit.sign_text(text, 21, UiKit.GOLD)
	_notes.add_child(l)
	UiKit.pop_in(l)
	var tw := l.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

# --- Telling guests what the host picked ---------------------------------------------

## A question or answer can get lost while one side is still loading its lobby.
func _ask_until_told() -> void:
	while not _heard and Net.active:
		if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_ask_choice.rpc_id(1)
		await get_tree().create_timer(1.0).timeout

@rpc("any_peer", "call_remote", "reliable")
func _ask_choice() -> void:
	var id := multiplayer.get_remote_sender_id()
	if Net.is_host() and Net.players.has(id):
		if not id in _told:
			_told.append(id)
		_tell_choice.rpc_id(id, difficulty, world_id, modifier, hardcore)
		_tell_map.rpc_id(id, map.is_open, open_worlds())

@rpc("authority", "call_remote", "reliable")
func _tell_choice(value: int, world: String, rule := "", one_life := false) -> void:
	_heard = true
	difficulty = clampi(value, 0, GameData.DIFFICULTIES.size() - 1)
	world_id = world if world in GameData.WORLDS else GameData.WORLDS[0]
	modifier = Net._rule(rule)
	hardcore = one_life
	_changed()

# --- Input ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _shelf or _view:
		return
	if _popup == null and (map.hear(event) if map.is_open else _life().hear(event)):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif _popup == null and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_cycle(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
	elif _popup == null and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_Q, KEY_E] and not get_viewport().gui_get_focus_owner() is LineEdit:
		_cycle(-1 if event.physical_keycode == KEY_Q else 1)
	elif _popup == null and _page_key(event):
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and page != "play":
		_pages[page].turn_toy(event.relative.x * 0.012)
	elif _popup == null and get_viewport().gui_get_focus_owner() == null and _is_steering(event):
		# The focused thing was hidden or sold: start again from the page's main control.
		var first: Control = _pages[page].first_focus()
		if first:
			first.grab_focus()
			get_viewport().set_input_as_handled()

func _page_key(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo() or get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	for what in PAGE_KEYS:
		if event is InputEventKey and event.physical_keycode == PAGE_KEYS[what][0] or event is InputEventJoypadButton and event.button_index == PAGE_KEYS[what][1]:
			return _pages[page].shortcut(what)
	return false

## The pointer turns into a hand where dragging turns your toy.
func can_turn_toy() -> bool: return _shelf == null and _popup == null and page != "play"

## And into a pointing one over the small things on the bench.
func can_press(at: Vector2) -> bool: return _shelf == null and _popup == null and _view == null and (map.stop_at(at) != "" if map.is_open else not _life().at(at).is_empty())

## The things that can be pressed where the camera is now.
func _life() -> Pokes: return _pages.shop.stall.life if page == "shop" else stage.life

func _is_steering(event: InputEvent) -> bool:
	return ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_accept"].any(func(a): return event.is_action_pressed(a))

func _cycle(by: int) -> void:
	var ids := TABS.map(func(t): return t[0])
	open_page(ids[posmod(ids.find(page) + by, ids.size())])
	Sound.play("ui_click")

func _back() -> void:
	Sound.play("ui_back")
	if _popup:
		_popup.close()
	elif page != "play":
		open_page("play")
	elif map.is_open:
		close_map()
	else:
		_ask_leave()

func _ask_leave() -> void:
	var alone := Bots.people().size() < 2
	var box := LobbyPopup.new("Back to the title screen?" if alone else "Leave the party?")
	var text := "Your things are safe." if alone else "You host this party, so it ends for everyone." if Net.is_host() else "You can come back any time with Rejoin."
	var label := LobbyKit.wrapped(UiKit.label(text, 20))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.body.add_child(label)
	box.buttons([["Stay", UiKit.TEAL, "ui_back", null], ["Leave", UiKit.CORAL, "ui_click", func(): Net.leave()]])
	popup(box)

# --- Keeping the screen up to date ---------------------------------------------------

## Several changes often arrive together; draw them once.
func _changed() -> void:
	if not _dirty:
		_dirty = true
		_refresh.call_deferred()

func _refresh() -> void:
	_dirty = false
	if not is_inside_tree() or Net.players.is_empty():
		return
	stage.show_party(Net.players, Net.my_id())
	stage.show_world(world_id)
	map.refresh()
	_pages[page].refresh()
	_refresh_plates()
	_refresh_badges()
	stage.trophies.refresh()
	_trophies.refresh()

func _process(delta: float) -> void:
	var gold: float = Profile.data.gold
	_gold_shown = move_toward(_gold_shown, gold, maxf(40.0, absf(gold - _gold_shown) * 6.0) * delta)
	_gold.text = _brief(roundi(_gold_shown))
	_gold.tooltip_text = str(int(gold))
	_gems.text = str(int(Profile.account.gems))
	_level.text = str(Profile.data.level)
	_xp.show_xp(Profile.data.xp, Profile.xp_needed())
	_place_plates()
	_footer.visible = not LobbyKit.touch() and (page == "play" or not _bar_shown or _footer.size.x < _root_width() - _pages[page].covers() - 24.0)
	_xp.visible = not _is_narrow()

## 1234567 is 1.23M where the beam has little room.
func _brief(many: int) -> String:
	if not _is_narrow() or many < 100000:
		return str(many)
	var out := "%.2fM" % (many / 1000000.0) if many >= 1000000 else "%dk" % (many / 1000)
	return out.replace(".", ",") if TranslationServer.get_locale().begins_with("pt") else out

## Numbers on the tags: something waits for you there.
func _refresh_badges() -> void:
	_tags.gear.count = LobbyItems.slots_to_improve()
	_tags.shop.count = Profile.new_looks().size()
	_tags.build.count = maxi(Profile.talent_points_free(), 0) + Profile.paths_waiting().size()

## Too narrow for everything: signs have to do where there were words.
func _is_narrow() -> bool: return _root_width() < 1200.0

func _root_width() -> float: return get_viewport().get_visible_rect().size.x

# --- Building the screen -------------------------------------------------------------

func _build_ui() -> void:
	_made_for = _wanted()
	if _layer == null:
		_layer = CanvasLayer.new()
		add_child(_layer)
	for node in [_root, _main, _trays]:
		node.set_anchors_preset(Control.PRESET_FULL_RECT)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = LobbyKit.theme()
	_layer.add_child(_root)
	_root.add_child(_main)
	Handheld.keep_safe(_main)
	_build_plates()
	_main.add_child(LobbyKeepsakes.new(self))
	_notes.position = Vector2(36 + LobbyKit.tap(52), 90)
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.add_child(_notes)
	_main.add_child(_trays)
	_make_pages(_trays)
	_build_beam()
	_main.add_child(_footer)
	_wheel = EmoteWheel.new(_toy_of, func(): return _popup == null and _shelf == null and _view == null, func(): return true, true)
	_main.add_child(_wheel)
	_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_footer.offset_left = 20
	_footer.offset_bottom = -12
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_badges()
	_root.resized.connect(func():
		_check_made.call_deferred()
		if page != "":
			stage.view(page != "play", 1.0 - (_pages[page].width + 24.0) / _root_width())
			_pages[page].placed())

## One page a frame, so entering the lobby stays smooth. Opening one that isn't there yet makes it at once.
func _make_pages(trays: Control) -> void:
	for id in PAGES:
		await get_tree().process_frame
		if not is_instance_valid(trays) or trays != _trays or not is_inside_tree():
			return      # left, or everything is being made again
		_make_page(id)

func _make_page(id: String) -> void:
	if _pages.has(id):
		return
	var kind: GDScript = {"play": LobbyPlay, "gear": LobbyGear, "build": LobbyBuild, "look": LobbyLook, "shop": LobbyShop}[id]
	var made: LobbyPage = kind.new()
	_trays.add_child(made)
	made.setup(self, minf(PAGES[id][0] + (64.0 if id == "look" and LobbyKit.tap() > 44.0 else 0.0), _root_width() - 32.0), Color(PAGES[id][1]))
	made.visible = false
	_pages[id] = made

func _build_beam() -> void:
	var press := LobbyKit.tap(48)
	var tags := LobbyKit.row(3 if _is_narrow() else 6)
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.add_child(_bar)
	_bar.add_child(tags)
	if not _is_narrow():      # there the tags need the room, and the arrows of Q and E are missed least
		tags.add_child(LobbyKit.centered(HudKeycap.new("prev", UiKit.SMALL)))
	for tab in TABS:
		var tag := LobbyKit.Tag.new(tab[1], tab[2], Color(tab[3]), true)
		if _is_narrow():
			tag.custom_minimum_size.x = 102
		tag.pressed.connect(open_page.bind(tab[0]))
		tags.add_child(tag)
		_tags[tab[0]] = tag
	if not _is_narrow():
		tags.add_child(LobbyKit.centered(HudKeycap.new("next", UiKit.SMALL)))
	tags.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tags.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tags.offset_right = -(2.0 * press + 12.0 + 16.0 + 14.0)
	var beam := LobbyKit.board(LobbyKit.DARK_OAK, 8, 0)
	_bar.add_child(beam)
	beam.set_anchors_preset(Control.PRESET_TOP_WIDE)
	beam.offset_left = -8 - Handheld.safe_margins(get_window()).x
	beam.offset_right = 8 + Handheld.safe_margins(get_window()).z
	beam.offset_top = -8
	beam.offset_bottom = BEAM
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.move_child(tags, beam.get_index())      # strings hang in front of the beam
	var line := LobbyKit.row(12)
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	line.offset_left = 18
	line.offset_right = -16
	line.offset_top = 0
	line.offset_bottom = BEAM - 6
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(line)
	line.add_child(_level_badge())
	_xp = XpBar.new()
	_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_xp)
	line.add_child(LobbyKit.centered(IconView.new("gold", "", 34)))
	_gold = UiKit.sign_text("0", 28, UiKit.GOLD)
	line.add_child(_gold)
	_gems = UiKit.sign_text("0", 28, Color("8ff5ea"))
	line.add_child(LobbyKit.centered(IconView.new("gem", "", 34)))
	line.add_child(_gems)
	line.add_child(LobbyKit.space())
	var settings := LobbyKit.sign_button("cog", UiKit.SAND, press, "Settings")
	settings.pressed.connect(func():
		var sign := LobbyPopup.settings()
		sign.closed.connect(_changed)      # the gadgets page names keys
		popup(sign))
	var door := LobbyKit.sign_button("door", UiKit.SAND, press, "Leave the party")
	door.pressed.connect(_ask_leave)
	for b in [settings, door]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(b)

func _level_badge() -> Control:
	var badge := PanelContainer.new()
	var tin := UiKit.block(UiKit.TEAL, 23, 0, 7)
	badge.add_theme_stylebox_override("panel", tin)
	badge.custom_minimum_size = Vector2(48, 48)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.tooltip_text = "Your level"
	_level = UiKit.sign_text("1", 24)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(_level)
	return badge

# --- Name plates under each stand ----------------------------------------------------

func _build_plates() -> void:
	for slot in Net.MAX_PLAYERS:
		var plate := LobbyKit.paper(LobbyKit.PAPER, 8)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.custom_minimum_size.x = 138 if _is_narrow() else 176
		var stack := LobbyKit.column(-2)
		plate.add_child(stack)
		var name := LobbyKit.as_is(LobbyKit.title("", 18 if _is_narrow() else 21))
		var status := LobbyKit.row(5)
		status.alignment = BoxContainer.ALIGNMENT_CENTER
		var kind := LobbyGlyph.new("shield", 18)
		status.add_child(kind)
		var sign := LobbyGlyph.new("check", 17, LobbyKit.GOOD)
		var word := UiKit.label("", UiKit.SMALL if _is_narrow() else 17)
		status.add_child(sign)
		status.add_child(word)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if _is_narrow():
			LobbyKit.trimmed(name)
			LobbyKit.trimmed(word)
			status.alignment = BoxContainer.ALIGNMENT_BEGIN
		stack.add_child(name)
		stack.add_child(status)
		LobbyKit.ignore_mouse(plate)
		_main.add_child(plate)
		_plates.append({"plate": plate, "name": name, "sign": sign, "word": word, "kind": kind, "needed": true})
	_trophies = TrophyDoor.new(stage)
	_trophies.pressed.connect(show_trophies)
	_main.add_child(_trophies)
	_switch = LobbyKit.button("Change" if _is_narrow() else "Change toy", UiKit.SAND, 18)
	_switch.tooltip_text = "Change toy"
	_switch.custom_minimum_size.y = LobbyKit.tap()
	_switch.pressed.connect(change_character)
	_main.add_child(_switch)
	_emote = LobbyKit.button("", UiKit.CREAM, 18)
	_emote.tooltip_text = "Emotes"
	_emote.custom_minimum_size = Vector2(maxf(LobbyKit.tap(), 48.0), LobbyKit.tap())
	var picture := Control.new()
	LobbyKit.fill(_emote, picture, Vector4.ZERO)
	picture.draw.connect(func(): EmoteArt.face(picture, "wave", picture.size / 2.0 - Vector2(0, 2), picture.size.y * 0.36))
	_emote.pressed.connect(func(): _wheel.show_wheel(_emote.position + _emote.size / 2.0))
	_main.add_child(_emote)
	_book = LobbyKit.sign_button("book", UiKit.CREAM, maxf(LobbyKit.tap(), 48.0), "Story book")
	_book.custom_minimum_size = _emote.custom_minimum_size
	_book.pressed.connect(func(): popup(StoryBook.new(self)))
	_main.add_child(_book)
	_photo = LobbyKit.sign_button("camera", UiKit.CREAM, maxf(LobbyKit.tap(), 48.0), "Photo mode")
	_photo.custom_minimum_size = _emote.custom_minimum_size
	_photo.pressed.connect(take_photo)
	_main.add_child(_photo)
	_main.add_child(BotSeats.new(self))
	_refresh_plates()

func _refresh_plates() -> void:
	var by_slot := {}
	for id in Net.players:
		by_slot[int(Net.players[id].slot)] = id
	var invited := false
	# Six plates side by side only have room for a short name and a level.
	var small := _is_narrow() or stage.is_wide()
	var tiny := _is_narrow() and stage.is_wide()
	_plates_wide = stage.is_wide()
	for slot in Net.MAX_PLAYERS:
		var p: Dictionary = _plates[slot]
		p.plate.custom_minimum_size.x = (_root_width() - PAGES.play[0] - 24.0) / 6.0 - 8.0 if stage.is_wide() else 138.0 if _is_narrow() else 176.0
		for label: Label in [p.name, p.word]:
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if small else TextServer.OVERRUN_NO_TRIMMING
			label.clip_text = small
		p.name.add_theme_constant_override("line_spacing", -5)
		p.word.size_flags_horizontal = Control.SIZE_EXPAND_FILL if small else Control.SIZE_FILL
		p.word.add_theme_font_size_override("font_size", UiKit.SMALL if small else 17)
		var style := UiKit.block(LobbyKit.PAPER if by_slot.has(slot) else Color("d9c19a"), 12, 8, 7)
		if by_slot.has(slot):
			var id: int = by_slot[slot]
			p.needed = true
			var who: Dictionary = Net.players[id]
			style.border_color = UiKit.INK
			style.bg_color = LobbyKit.PAPER.lerp(GameData.SLOT_COLORS[slot], 0.3)
			p.name.text = who.name
			p.sign.visible = id == 1 or who.ready and not Bots.is_id(id)
			p.sign.kind = "crown" if id == 1 else "check"
			p.sign.color = Color("b87a00") if id == 1 else LobbyKit.GOOD
			var level: int = Profile.data.level if id == Net.my_id() else int(who.loadout.level)
			var line := "Lv. %d" if tiny else "Level %d" if small else "Level %d, host" if id == 1 else "Level %d" if Bots.is_id(id) else "Level %d, ready" if who.ready else "Level %d"
			var trying: bool = id == Net.my_id() and stage.is_trying()
			p.word.text = "Trying it on" if trying else LobbyKit.t(line) % level
			p.sign.visible = p.sign.visible and not (trying and small)
			p.kind.visible = not stage.is_wide() and not _is_narrow() and not (trying and small)      # words need the room, and the toy shows its class
			p.kind.kind = LobbyClasses.SIGNS.get(who.loadout["class"], "shield")
			p.kind.color = Color(GameData.classes().get(who.loadout["class"], GameData.classes().guard).color).darkened(0.4)
		else:
			p.sign.visible = false
			p.kind.visible = false
			p.name.text = _address()
			p.word.text = "Join" if tiny else "Join here" if small else "Friends join here"
			p.needed = not invited      # one sign tells how to join; the other empty places keep quiet
			invited = true
		p.plate.add_theme_stylebox_override("panel", style)
		_fit_name(p.name, UiKit.SMALL if tiny else 18 if small else 21, p.plate.custom_minimum_size.x - style.get_minimum_size().x if small else INF)
		p.plate.reset_size()

## A long name gets smaller letters, and two lines if that isn't enough: nobody's name is cut off.
func _fit_name(label: Label, size: int, room: float) -> void:
	var font := label.get_theme_font("font")
	while size > UiKit.SMALL and font.get_string_size(tr(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	var two := font.get_string_size(tr(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room
	label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY if two else TextServer.AUTOWRAP_OFF
	label.max_lines_visible = 2 if two else -1
	label.add_theme_font_size_override("font_size", size)

## Plates never lie on each other: each keeps clear of the one before it, and the last of the page beside them.
func _keep_apart(open: float) -> void:
	var shown: Array = _plates.map(func(p): return p.plate).filter(func(plate): return plate.visible)
	shown.sort_custom(func(a, b): return a.position.x < b.position.x)
	var left := 0.0
	for plate: Control in shown:
		plate.position.x = maxf(plate.position.x, left)
		left = plate.position.x + plate.size.x + 4.0
	var right := maxf(open + 8.0 - _main.position.x, 0.0)
	for i in range(shown.size() - 1, -1, -1):
		shown[i].position.x = minf(shown[i].position.x, right - shown[i].size.x)
		right = shown[i].position.x - 4.0

func _address() -> String:
	var ips := Net.lan_addresses()
	if not Net.is_host():
		return str(Profile.account.last_host.get("ip", ips[0] if ips else LobbyKit.t("No network")))
	return ips[0] if ips else LobbyKit.t("No network")

func _place_plates() -> void:
	_trophies.place(page == "play" and not map.is_open, Rect2(-_main.position + Vector2(0, BEAM + 4.0), Vector2(maxf(_root_width() - _pages[page].covers() - 24.0, 0.0), _root.size.y)))
	var open: float = _root_width() - _pages[page].covers() - 24.0
	if not _pages[page].uses_bench():
		for p in _plates:
			p.plate.visible = false
		_switch.visible = false
		_emote.visible = false
		_book.visible = false
		_photo.visible = false
		if map.is_open and LobbyKit.touch():      # fingers have no key for it
			_emote.visible = true
			_emote.position = Vector2(20, _root.size.y - _emote.size.y - 20.0) - _main.position
		return
	var floor: float = _root.size.y - (12.0 if LobbyKit.touch() else 48.0)      # the keys stand below
	if _plates_wide != stage.is_wide():      # the fourth friend can come after the plates were written
		_refresh_plates()
	for slot in _plates.size():
		var plate: Control = _plates[slot].plate
		var at := stage.plate_point(slot)
		var lowest := floor - plate.size.y - (_switch.size.y + 8 if page == "play" else 0.0)
		plate.position = Vector2(maxf(at.x - plate.size.x / 2, _main.position.x), minf(at.y, lowest)) - _main.position
		plate.visible = page == "play" and stage.has_stand(slot) and _plates[slot].needed
		if slot == int(mine().get("slot", 0)):
			# Close up you know who you are. The plate only says when you're trying something on.
			var fits := at.x + plate.size.x / 2 < open + 20
			plate.visible = page == "play" or fits and stage.is_trying()
	if page == "play":
		_keep_apart(open)
	for slot in _plates.size():
		var plate: Control = _plates[slot].plate
		var at := stage.plate_point(slot)
		if slot == int(mine().get("slot", 0)):
			_switch.visible = page == "play" or _pages[page].shows_helpers() and at.x + _switch.size.x / 2 < open and not stage.is_trying()
			_switch.position.x = maxf(8.0, plate.position.x + (plate.size.x - _switch.size.x) / 2)
			_switch.position.y = plate.position.y + plate.size.y + 8 if page == "play" else minf(at.y, floor - _switch.size.y) - _main.position.y

			_emote.visible = _switch.visible
			_emote.position = _switch.position + Vector2(_switch.size.x + 6, 0)
			_book.visible = page == "play"
			_book.position = _emote.position + Vector2(_emote.size.x + 6, 0)
			_photo.visible = page == "play"
			_photo.position = _book.position + Vector2(_book.size.x + 6, 0)

func _toy_of(id: int) -> CharacterVisual:
	return stage.toy(int(Net.players[id].slot)) if Net.players.has(id) else null

# --- What the last mission brought ---------------------------------------------------

func _show_gains() -> void:
	var run: Dictionary = Profile.run
	Profile.begin_run()
	if run.has("pet"):
		_welcome_pet(run.pet)
	if run.get("seen", false):      # the results screen has shown it all
		return
	if run.gold == 0 and run.xp == 0 and run.items.is_empty() and run.get("gems", 0) == 0:
		return
	var box := LobbyPopup.new("Back at the workshop", 560)
	var sums := LobbyKit.row(26)
	sums.alignment = BoxContainer.ALIGNMENT_CENTER
	sums.add_child(LobbyKit.price(run.gold, 34))
	sums.add_child(LobbyKit.title(LobbyKit.t("%d XP") % run.xp, 34))
	if run.get("gems", 0) > 0:
		sums.add_child(IconView.new("gem", "", 46))
		sums.add_child(LobbyKit.title("+%d" % run.gems, 34))
	box.body.add_child(sums)
	for id in run.get("opened", []):
		box.body.add_child(HudMedals._opened(id))
	if Profile.data.level > run.level_before:
		var up := UiKit.sign_text(LobbyKit.t("Level %d!") % Profile.data.level, 32, UiKit.GOLD)
		up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.body.add_child(up)
	var things := HFlowContainer.new()
	things.alignment = FlowContainer.ALIGNMENT_CENTER
	things.add_theme_constant_override("h_separation", 8)
	things.add_theme_constant_override("v_separation", 8)
	var best: Array = LobbyItems.sorted(run.items)
	for item in best.slice(0, 14):
		var icon := LobbyItems.icon(item, 62)
		things.add_child(icon)
		UiKit.pop_in(icon, 0.3 + things.get_child_count() * 0.06)
	for id in run.consumables:
		var many := LobbyKit.row(2)
		many.add_child(IconView.new("consumable", id, 62))
		many.add_child(LobbyKit.title("x%d" % run.consumables[id], 20))
		things.add_child(many)
	if things.get_child_count() > 0:
		box.body.add_child(things)
	if best.size() > 14:
		var more := UiKit.label(LobbyKit.t("and %d more in your bag") % (best.size() - 14), 19, UiKit.MUTED)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.body.add_child(more)
	var go := [["Nice!", UiKit.TEAL, "ui_click", null]]
	if best:
		go.append(["Look in the bag", UiKit.SAND, "ui_click", func(): open_page("gear"); _pages.gear.pick(best[0].uid)])
	box.buttons(go)
	popup(box)
	stage.cheer(int(mine().get("slot", 0)))

## A pet of the last world came along.
func _welcome_pet(id: String) -> void:
	for entry in GameData.looks().parts.pet:
		if entry[0] == id:
			note(LobbyKit.t("%s followed you home! Find it under Look, Pet.") % LobbyKit.t(entry[1]))

## Experience as a filling glass tube.
class XpBar extends Control:
	var _have := 0
	var _need := 1

	func _init() -> void:
		custom_minimum_size = Vector2(150, 48)
		tooltip_text = "Experience until your next level"

	func show_xp(have: int, need: int) -> void:
		if have != _have or need != _need:
			_have = have
			_need = need
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(0, 10, size.x, 28)
		draw_style_box(UiKit.block(UiKit.INK.lightened(0.15), 14, 0, 4), r)
		var part := clampf(float(_have) / _need, 0.0, 1.0)
		var inner := r.grow(-4)
		if part > 0.0:
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color("8fe07a")
			fill.set_corner_radius_all(10)
			draw_style_box(fill, Rect2(inner.position, Vector2(maxf(20.0, inner.size.x * part), inner.size.y)))
		var text := tr("%d/%d XP") % [_have, _need]
		var font := UiKit.title_font()
		var x := (size.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) / 2
		draw_string_outline(font, Vector2(x, 30), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, UiKit.INK)
		draw_string(font, Vector2(x, 30), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.CREAM)
