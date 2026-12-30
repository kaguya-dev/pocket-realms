extends Node3D
## Title screen: pick who to play, host a party, or join one found on the network.

const OLD_SETTINGS := "user://settings.cfg"    # version 0.1 kept the name here

var _globe := Node3D.new()
var _hero_spot := Node3D.new()
var _hero: CharacterVisual
var _logo: Array[Label] = []
var _main_page := VBoxContainer.new()
var _join_page := PanelContainer.new()
var _join_button: Button
var _host_button: Button
var _time := 0.0
var _card := {}                   # the "Playing as" sign
var _shelf: LobbyShelf
var _sky: Node3D
var _language := ""
var _large := false
var _logo_spot := Node2D.new()
var _side := VBoxContainer.new()
var _corner: HBoxContainer        # Settings and Quit
var _found: LobbyKit.Badge        # how many parties are out there
var _again: Button                # back to the party you were in, if it is still there
var _join_title: Label
var _join_back: Button
var _nearby: ScrollContainer
var _by_address: VBoxContainer
var _type_it: Button
var _status_slip: PanelContainer
var _ip_box := LineEdit.new()
var _game_list := VBoxContainer.new()
var _status: Label
var _root := Control.new()
var _page := Control.new()        # everything a popup covers
var _popup: LobbyPopup
var _life := Pokes.new()          # your toy and the globe answer when you press them
var _whirl := 0.0                 # how fast the globe turns after that

func _ready() -> void:
	Toy.set_world_bend(false)
	RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -100, 0))
	NextMission.wish = {}
	_language = TranslationServer.get_locale()
	_large = LobbyKit.large()
	Sound.music("menu")
	_build_scene()
	_build_ui()
	Net.games_changed.connect(_show_games)
	Net.join_failed.connect(func(reason): _set_status(reason, true))
	Iris.open_on(self, _begin)
	Net.start_search()
	_show_games()
	_refresh_hero()
	if not Story.opening_due():
		_ask_for_toy.call_deferred()
	add_child(TitleCode.new(_globe, func(): return _popup == null and _page.visible))
	_root.add_child(StickerNote.new(func(): return _popup == null))
	if Net.last_message != "":
		_set_status(Net.last_message, true)
		Net.last_message = ""
	if Net.way_back:
		add_child(WayBack.new(_root, _page))

## Pictures get ready behind the opening logo.
func _begin() -> void:
	var tree := get_tree()
	var developed := [false]
	(func(): await Warmup.photos(tree); developed[0] = true).call()
	await OpeningLogo.show_on(self)
	while not developed[0]:
		await tree.process_frame
	_tell_all()      # not waited for: the iris opens on whatever plays first

## The first start after an update shows what is new, and the very first one the story.
func _tell_all() -> void:
	if UpdateFilm.due() and Cinema.wanted() != "off":
		await show_news()
		if not is_inside_tree():
			return
	UpdateFilm.seen()            # somebody new has nothing to catch up on
	if Profile.left_aside():
		await _ask_aside()
		if not is_inside_tree():
			return
	if Telemetry.should_ask():
		await _ask_playtest()
		if not is_inside_tree():
			return
	if Story.opening_due():
		_open_story()

func _exit_tree() -> void:
	Net.stop_search()

## The trailer of this version; also from "About the game".
func show_news() -> void: await UpdateFilm.show_on(self, [_globe, _sky, _hero_spot, _page])

## Whether this player wants to share how they play. Asked once.
func _ask_playtest() -> void:
	while _shelf:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_popup = TelemetryPopup.new(true)
	_popup.open(_root, _page)
	await _popup.closed

## A save that an older version put aside. Asked until it is answered.
func _ask_aside() -> void:
	if _shelf:      # it opened because the save here has no toy yet
		_shelf.queue_free()
		_shelf = null
		for node in [_globe, _sky, _hero_spot, _page]:
			node.visible = true
	var box := AsidePopup.new(Profile.left_aside())
	_popup = box
	box.open(_root, _page)
	await box.closed
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if AsidePopup.taken:
		get_tree().reload_current_scene()
	else:
		_ask_for_toy()

func _open_story() -> void:
	await StoryScenes.tell(self, "opening", [_globe, _sky, _hero_spot, _page])
	if is_inside_tree():
		_ask_for_toy()

func _ask_for_toy() -> void:
	if not Profile.has_character() or Profile.needs_class():
		open_shelf()

func _process(delta: float) -> void:
	_time += delta
	_whirl = move_toward(_whirl, 0.0, delta * maxf(_whirl, 0.2))
	_globe.rotation.y += delta * (0.1 + _whirl)
	_globe.rotation.z = sin(_time * 0.9) * 0.025
	for i in _logo.size():
		_logo[i].rotation = sin(_time * 1.8 + i * 0.9) * 0.08
		_logo[i].scale = Vector2.ONE * (1.0 + sin(_time * 2.4 - i * 0.55) * 0.035)

# --- Backdrop: the world you chose last, inside its snow globe -----------------------

func _build_scene() -> void:
	add_child(_globe)
	var little := WorldGlobe.new(1.0)
	_globe.add_child(little)
	little.show_now(Globes.last_chosen())
	var sky := Realm.new()
	sky.world_id = Globes.last_chosen()
	add_child(sky)
	_sky = sky
	sky.add_atmosphere(false)

	var glass := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 17.5
	ball.height = 35.0
	ball.radial_segments = 96
	ball.rings = 48
	glass.mesh = ball
	glass.material_override = ShaderMaterial.new()
	glass.material_override.shader = preload("res://shaders/glass.gdshader")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_globe.add_child(glass)
	for ring in [[11.5, 13.5, 4.0, -15.5, "e2574c"], [13.6, 14.4, 1.4, -18.0, "ffc53d"]]:
		var base := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = ring[0]
		cylinder.bottom_radius = ring[1]
		cylinder.height = ring[2]
		base.mesh = cylinder
		base.position.y = ring[3]
		base.material_override = Toy.solid(Color(ring[4]))
		_globe.add_child(base)

	var snow := CPUParticles3D.new()
	snow.amount = 160
	snow.lifetime = 9.0
	snow.preprocess = 9.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	snow.emission_sphere_radius = 11.0
	snow.position.y = 4.0
	snow.gravity = Vector3(0, -0.25, 0)
	snow.initial_velocity_max = 0.6
	snow.spread = 180.0
	var flake := SphereMesh.new()
	flake.radius = 0.09
	flake.height = 0.18
	flake.radial_segments = 6
	flake.rings = 3
	flake.material = Toy.flat(Color.WHITE)
	snow.mesh = flake
	_globe.add_child(snow)

	var cam := Camera3D.new()
	cam.fov = 35
	cam.position = Vector3(0, 13, 60)
	add_child(cam)
	cam.look_at(Vector3(0, -1.5, 0))
	cam.h_offset = -3.0
	cam.add_child(_hero_spot)
	_hero_spot.position = Vector3(0.15, -1.75, -9.5)
	_hero_spot.rotation_degrees = Vector3(12, -20, 0)
	add_child(_life)
	_life.cam = cam
	_life.add(_hero_spot, 1.0, 0.8, func(_node): _poke())
	_life.add(_globe, 0.0, 16.0, func(_node): _whirl = 2.4; _life._click())

func _poke() -> void:
	if _hero:
		_hero.once("Jump_Full_Short", 0.55)
		_hero.squash(-1.1)
		_hero.life.feel("joy", 1.6)
		_life._click()

## Nothing lies over the scene.
func _is_free() -> bool: return _shelf == null and not is_instance_valid(_popup) and _page.is_visible_in_tree()

## The pointer turns into a hand there.
func can_press(at: Vector2) -> bool: return _is_free() and not _life.at(at).is_empty()

## The toy you play, dressed as you left it, and its name on the sign.
func _refresh_hero() -> void:
	if _hero:
		_hero.queue_free()
		_hero = null
	_card.button.visible = Profile.has_character()
	if not Profile.has_character():
		return
	var hero: Dictionary = Profile.data
	_card.name.text = hero.name
	_card.what.text = LobbyKit.t("Level %d %s") % [hero.level, LobbyKit.t(GameData.classes().get(hero["class"], {}).get("name", ""))]
	_hero = CharacterVisual.new()
	_hero_spot.add_child(_hero)
	_hero.setup_hero(Loadout.clean(Profile.loadout()))
	_hero.life.watch_pointer = true
	for part: MeshInstance3D in _hero.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hero.loop("Idle")
	_hero.once("Cheer", 1.1)
	_hero.squash(-1.4)

## Five boxes of toys; also where the first one is made.
func open_shelf() -> void:
	if _shelf:
		return
	Iris.melt(self)
	for node in [_globe, _sky, _hero_spot, _page]:
		node.visible = false
	_shelf = LobbyShelf.new()
	_shelf.suggested = _old_name()
	_shelf.done.connect(func():
		Iris.melt(self)
		_shelf = null
		for node in [_globe, _sky, _hero_spot, _page]:
			node.visible = true
		_refresh_hero()
		_host_button.grab_focus.call_deferred(true))
	add_child(_shelf)

# --- Interface -----------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for node in [_root, _page]:
		node.set_anchors_preset(Control.PRESET_FULL_RECT)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = LobbyKit.theme()
	layer.add_child(_root)
	_root.add_child(_page)
	Handheld.keep_safe(_page)

	_page.add_child(_logo_spot)
	_build_logo(_logo_spot)
	_side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_side.offset_left = 48
	_side.offset_right = 448
	_side.offset_bottom = -16
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_side)
	_main_page.add_theme_constant_override("separation", 12)
	_join_page.visible = false
	_side.add_child(_main_page)
	_side.add_child(_join_page)
	_build_main_page()
	_build_join_page()
	_build_corner()
	if Telemetry.alpha:
		_page.add_child(TelemetryPopup.menu_line())
	_build_status()
	_page.resized.connect(_fit)
	_fit()

## Short screens get a smaller logo, so the buttons keep their size.
func _fit() -> void:
	var small := _page.size.y <= 640.0
	_logo_spot.scale = Vector2.ONE * (0.62 if small else 1.0)
	_logo_spot.position = Vector2(20, -4) if small else Vector2.ZERO
	_side.offset_top = 154 if small else 244

func _build_logo(root: Node) -> void:
	var colors := [UiKit.GOLD, Color("ff8a65"), Color("ff7eb0"), Color("7fd6e8"), Color("b9e35a")]
	var row_y := 34.0
	var n := 0
	for word in ["Pocket", "Realms"]:
		var x := 44.0 if row_y < 50.0 else 74.0
		for letter in word:
			var l := UiKit.sign_text(letter, 104, colors[n % colors.size()])
			root.add_child(l)
			l.set_meta("over", true)      # the letters of the name lean on each other
			l.position = Vector2(x, row_y)
			l.pivot_offset = Vector2(30, 60)
			l.rotation = 0.07 if n % 2 else -0.07
			x += UiKit.title_font().get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 104).x + 3.0
			_logo.append(l)
			n += 1
		row_y += 88.0

func _build_main_page() -> void:
	_main_page.add_child(_hero_card())
	_host_button = _two_lines("Play", 34, "Alone, or friends can join you", UiKit.TEAL)
	_host_button.custom_minimum_size.y = 88
	_host_button.pressed.connect(host)
	_main_page.add_child(_host_button)
	_join_button = LobbyKit.button("Join a friend", UiKit.SAND, 26)
	_join_button.custom_minimum_size.y = LobbyKit.tap(62)
	_join_button.pressed.connect(show_join.bind(true))
	_main_page.add_child(_join_button)
	_found = LobbyKit.badge(_join_button)
	_again = LobbyKit.as_is_button(LobbyKit.button(LobbyKit.t("Rejoin %s") % Profile.account.last_host.get("name", "")))
	_again.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_again.custom_minimum_size.y = LobbyKit.tap(52)
	_again.pressed.connect(func(): join(str(Profile.account.last_host.ip)))
	_main_page.add_child(_again)
	_host_button.grab_focus.call_deferred(true)      # shows once a key or gamepad is used

## Settings and Quit, out of the way in the corner.
func _build_corner() -> void:
	_corner = LobbyKit.row(12)
	_corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	_corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_page.add_child(_corner)
	var settings := LobbyKit.SignedButton.new("cog", "Settings")
	settings.pressed.connect(_open_settings)
	_corner.add_child(settings)
	var about := LobbyKit.SignedButton.new("info", "About")
	about.pressed.connect(_open_about)
	_corner.add_child(about)
	if Handheld.is_phone():      # phones close games in their own way
		return
	var quit := LobbyKit.SignedButton.new("door", "Quit")
	quit.pressed.connect(func(): get_tree().quit())
	_corner.add_child(quit)

## News about joining, on a slip of paper above everything else.
func _build_status() -> void:
	_status_slip = LobbyKit.paper(LobbyKit.PAPER, 14)
	_status_slip.visible = false
	_status_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_slip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_status_slip.offset_right = -20
	_status_slip.offset_left = -20
	_status_slip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status_slip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_status_slip.offset_top = -LobbyKit.tap() - 40
	_status_slip.offset_bottom = _status_slip.offset_top
	_status = UiKit.label("", UiKit.BODY)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.x = 340
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_slip.add_child(_status)
	_page.add_child(_status_slip)

## A list of parties, or a field to type an address in, never both.
func _build_join_page() -> void:
	_join_page.add_theme_stylebox_override("panel", UiKit.block(LobbyKit.PAPER, 18, 16, 9))
	var col := LobbyKit.column(12)
	_join_page.add_child(col)
	_join_title = LobbyKit.title("Parties near you", UiKit.HEAD)
	col.add_child(_join_title)
	_nearby = ScrollContainer.new()
	_nearby.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nearby.follow_focus = true
	LobbyKit.grow(_game_list)
	_game_list.add_theme_constant_override("separation", 12)
	_nearby.add_child(LobbyKit.inset(_game_list, 9, 7))
	_game_list.minimum_size_changed.connect(func(): _nearby.custom_minimum_size.y = clampf(_game_list.get_combined_minimum_size().y + 14.0, 68.0, 150.0 if _page.size.y <= 640.0 else 236.0))
	col.add_child(_nearby)
	_by_address = LobbyKit.column(10)
	_by_address.visible = false
	col.add_child(_by_address)
	_by_address.add_child(LobbyKit.wrapped(UiKit.label("Your friend finds it in the pause menu of their game, or in the lobby.", UiKit.BODY, UiKit.MUTED)))
	var line := LobbyKit.row(12)
	_by_address.add_child(line)
	_ip_box.placeholder_text = "192.168.0.10"
	_ip_box.text = str(Profile.account.last_host.get("ip", ""))
	_ip_box.custom_minimum_size.y = LobbyKit.tap(52)
	_ip_box.add_theme_font_size_override("font_size", UiKit.BUTTON)
	LobbyKit.grow(_ip_box)
	_ip_box.text_submitted.connect(func(text): join(text))
	line.add_child(_ip_box)
	var go := LobbyKit.go_button("Join")
	go.custom_minimum_size.x = 96
	go.pressed.connect(func(): join(_ip_box.text))
	line.add_child(go)
	var bottom := LobbyKit.row(12)
	col.add_child(bottom)
	_join_back = LobbyKit.button("Back", UiKit.SAND, UiKit.BUTTON, "ui_back")
	_join_back.custom_minimum_size = Vector2(110, LobbyKit.tap(52))
	_join_back.pressed.connect(_step_back)
	bottom.add_child(_join_back)
	_type_it = LobbyKit.button("Type an address")
	_type_it.custom_minimum_size.y = LobbyKit.tap(52)
	LobbyKit.grow(_type_it)
	_type_it.pressed.connect(show_address.bind(true))
	bottom.add_child(_type_it)

## The whole sign opens the shelf of toys.
func _hero_card() -> Control:
	var b := LobbyKit.button("", UiKit.SAND)
	b.custom_minimum_size.y = 92
	b.tooltip_text = "Change, make or throw away toys"
	b.pressed.connect(open_shelf)
	var line := LobbyKit.row(12)
	var words := LobbyKit.column(-3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(words)
	line.add_child(words)
	words.add_child(UiKit.label("Playing as", UiKit.SMALL, UiKit.MUTED))
	var name := LobbyKit.trimmed(LobbyKit.as_is(LobbyKit.title("", 26)))
	var what := LobbyKit.trimmed(UiKit.label("", UiKit.SMALL))
	words.add_child(name)
	words.add_child(what)
	line.add_child(LobbyKit.centered(LobbyGlyph.new("turn", 26)))
	line.add_child(LobbyKit.centered(LobbyKit.title("Change", UiKit.BUTTON)))
	LobbyKit.fill(b, line, Vector4(16, 3, 16, 9))
	_card = {"button": b, "name": name, "what": what}
	return b

func _two_lines(big: String, big_size: int, small: String, color: Color) -> Button:
	var b := LobbyKit.button("", color)
	var bright := color == UiKit.TEAL
	var words := LobbyKit.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	for line in [[big, big_size], [small, UiKit.SMALL]]:
		var l := UiKit.sign_text(line[0], line[1], Color.WHITE) if bright else LobbyKit.title(line[0], line[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if bright else HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(LobbyKit.trimmed(l))
	LobbyKit.fill(b, words, Vector4(16, 3, 16, 9))
	return b

func _open_settings() -> void:
	_popup = LobbyPopup.settings()
	_popup.closed.connect(func():
		if _language != TranslationServer.get_locale() or _large != LobbyKit.large():
			_make_again.call_deferred())
	_popup.open(_root, _page)

## Everything once more, in the new language or size.
func _make_again() -> void:
	Iris.melt(self)
	get_tree().reload_current_scene()

func _open_about() -> void:
	_popup = AboutPopup.new()
	_popup.trailer_asked.connect(show_news)
	_popup.open(_root, _page)

func _unhandled_input(event: InputEvent) -> void:
	if _shelf:
		return
	if _is_free() and _life.hear(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_popup):
			_popup.close()
		elif _join_page.visible:
			_step_back()
		elif Handheld.is_phone() and event is InputEventAction:      # Android's back, with nothing left to close
			get_tree().quit()

func show_join(on: bool) -> void:
	_main_page.visible = not on
	_join_page.visible = on
	_corner.visible = not on
	_set_status("")
	if on:
		show_address(false)
		UiKit.pop_in(_join_page)
	else:
		_join_button.grab_focus(true)

func show_address(on: bool) -> void:
	_by_address.visible = on
	_nearby.visible = not on
	_type_it.visible = not on
	_join_title.text = "Type an address" if on else "Parties near you"
	(_ip_box if on else _join_back).grab_focus(true)

func _step_back() -> void:
	if _by_address.visible:
		show_address(false)
	else:
		show_join(false)

func _show_games() -> void:
	var at := -1                      # the row a key or gamepad was on
	for child in _game_list.get_children():
		if child is Button and child.has_focus():
			at = child.get_index()
	LobbyKit.clear(_game_list)
	_found.count = Net.games.size()
	_again.visible = _can_join(Net.games.get(str(Profile.account.last_host.get("ip", "")), {}))
	if Net.games.is_empty():
		_game_list.add_child(LobbyKit.wrapped(UiKit.label("Looking for games on your Wi-Fi…", UiKit.BODY, UiKit.MUTED)))
	for ip in Net.games:
		var game: Dictionary = Net.games[ip]
		var away: bool = game.get("phase", "lobby") == "mission"
		var state := LobbyKit.t("%d of %d, in the workshop") % [game.players, game.max]
		if game.v != Net.PROTOCOL:
			state = "Another version. Update to match"
		elif away:
			state = "Your party is on a mission. Hop back in!" if Net.is_waiting(game) else "On a mission. Join when they are back"
		elif game.players >= game.max:
			state = "Full"
		var b := _two_lines(LobbyKit.t("%s's party") % game.name, UiKit.BUTTON, state, UiKit.SAND)
		b.custom_minimum_size.y = 68
		b.disabled = not _can_join(game)
		b.pressed.connect(join.bind(ip))
		_game_list.add_child(b)
	if at >= 0:
		var next := _game_list.get_child(mini(at, _game_list.get_child_count() - 1))
		(next if next is Button else _join_back).grab_focus()

## Only those who started a mission can return to it.
func _can_join(game: Dictionary) -> bool:
	return game.get("v") == Net.PROTOCOL and (Net.is_waiting(game) if game.get("phase", "lobby") == "mission" else game.players < game.max)

func _set_status(text: String, _bad := false) -> void:
	_status.text = text
	_status_slip.visible = text != ""

func host() -> void:
	if not _has_hero():
		return
	var problem := Net.host()
	if problem != "":
		_set_status(problem, true)

func join(ip: String) -> void:
	if not _has_hero():
		return
	_set_status("Joining…")
	Net.join(ip)

## You need somebody to play before you can go anywhere.
func _has_hero() -> bool:
	if Profile.has_character() and not Profile.needs_class():
		return true
	open_shelf()
	return false

## Version 0.1 had no characters, only a name. Offer it for the first one.
func _old_name() -> String:
	var cfg := ConfigFile.new()
	if Autopilot.active or cfg.load(OLD_SETTINGS) != OK:
		return ""
	return str(cfg.get_value("player", "name", "")).left(LobbyCreate.NAME_LENGTH)
