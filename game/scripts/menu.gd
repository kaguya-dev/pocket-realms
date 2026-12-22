extends Node3D
## Title screen: type your name, host a party, or join one found on the network.

const OLD_SETTINGS := "user://settings.cfg"    # version 0.1 kept the name here

var _globe := Node3D.new()
var _hero_spot := Node3D.new()
var _hero: CharacterVisual
var _logo: Array[Label] = []
var _main_page := VBoxContainer.new()
var _join_page := PanelContainer.new()
var _join_button: Button
var _time := 0.0
var _name_box := LineEdit.new()
var _ip_box := LineEdit.new()
var _game_list := VBoxContainer.new()
var _status: Label
var _root := Control.new()
var _page := Control.new()        # everything a popup covers
var _popup: LobbyPopup

func _ready() -> void:
	Toy.set_world_bend(false)
	RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -100, 0))
	_adopt_old_name()
	Sound.music("menu")
	_build_scene()
	_build_ui()
	Net.games_changed.connect(_show_games)
	Net.join_failed.connect(func(reason): _set_status(reason, true))
	Iris.open_on(self, Warmup.photos.bind(get_tree()))
	Net.start_search()
	_show_games()
	_show_toy()
	if Net.last_message != "":
		_set_status(Net.last_message, true)
		Net.last_message = ""

func _exit_tree() -> void:
	Net.stop_search()

func _process(delta: float) -> void:
	_time += delta
	_globe.rotation.y += delta * 0.1
	_globe.rotation.z = sin(_time * 0.9) * 0.025
	for i in _logo.size():
		_logo[i].rotation = sin(_time * 1.8 + i * 0.9) * 0.08
		_logo[i].scale = Vector2.ONE * (1.0 + sin(_time * 2.4 - i * 0.55) * 0.035)

# --- Backdrop: the forest inside its snow-globe --------------------------------------

func _build_scene() -> void:
	add_child(_globe)
	var realm := Realm.new()
	_globe.add_child(realm)
	realm.build(7, true)
	var sky := Realm.new()
	add_child(sky)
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

## Your saved toy, dressed as you left it.
func _show_toy() -> void:
	_hero = CharacterVisual.new()
	_hero_spot.add_child(_hero)
	_hero.setup_hero(Loadout.clean(Profile.loadout()))
	for part: MeshInstance3D in _hero.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hero.loop("Idle")
	_hero.once("Cheer", 1.1)
	_hero.squash(-1.4)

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

	_build_logo(_page)

	var side := VBoxContainer.new()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_left = 48
	side.offset_right = 408
	side.offset_top = 250
	side.offset_bottom = -30
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(side)
	_main_page.add_theme_constant_override("separation", 14)
	_join_page.visible = false
	side.add_child(_main_page)
	side.add_child(_join_page)
	_status = UiKit.label("", 19)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_status)
	_build_main_page()
	_build_join_page()
	_build_level_tag()

func _build_logo(root: Control) -> void:
	var colors := [UiKit.GOLD, Color("ff8a65"), Color("ff7eb0"), Color("7fd6e8"), Color("b9e35a")]
	var row_y := 34.0
	var n := 0
	for word in ["Pocket", "Realms"]:
		var x := 44.0 if row_y < 50.0 else 74.0
		for letter in word:
			var l := UiKit.sign_text(letter, 104, colors[n % colors.size()])
			root.add_child(l)
			l.position = Vector2(x, row_y)
			l.pivot_offset = Vector2(30, 60)
			l.rotation = 0.07 if n % 2 else -0.07
			x += UiKit.title_font().get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 104).x + 3.0
			_logo.append(l)
			n += 1
		row_y += 88.0

func _build_main_page() -> void:
	_name_box.text = Net.my_name
	_name_box.max_length = 16
	_name_box.placeholder_text = "Your name"
	_name_box.add_theme_font_size_override("font_size", 24)
	_main_page.add_child(_name_box)
	var host_button := LobbyKit.button("Host a party", UiKit.CORAL, 34)
	host_button.pressed.connect(host)
	_main_page.add_child(host_button)
	var last: Dictionary = Profile.data.last_host
	if last.get("ip", "") != "":
		var again := LobbyKit.button("Rejoin " + str(last.get("name", "")), UiKit.GOLD, 24)
		again.pressed.connect(join.bind(str(last.ip)))
		_main_page.add_child(again)
	_join_button = LobbyKit.button("Join a party", UiKit.TEAL, 34)
	_join_button.pressed.connect(show_join.bind(true))
	_main_page.add_child(_join_button)
	var small := LobbyKit.row(12)
	_main_page.add_child(small)
	var settings := LobbyKit.button("Settings")
	settings.pressed.connect(_open_settings)
	small.add_child(settings)
	var quit := LobbyKit.button("Quit")
	quit.pressed.connect(func(): get_tree().quit())
	small.add_child(quit)
	host_button.grab_focus.call_deferred(true)      # shows once a key or gamepad is used

func _build_join_page() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_join_page.add_child(col)
	col.add_child(UiKit.label("Parties near you", 24))
	_game_list.custom_minimum_size.y = 66
	_game_list.add_theme_constant_override("separation", 8)
	col.add_child(_game_list)
	col.add_child(UiKit.label("Not listed? Type the host's IP", 16, UiKit.MUTED))
	var by_ip := HBoxContainer.new()
	by_ip.add_theme_constant_override("separation", 8)
	col.add_child(by_ip)
	_ip_box.placeholder_text = "192.168.1.30"
	_ip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ip_box.text_submitted.connect(func(text): join(text))
	by_ip.add_child(_ip_box)
	var go := LobbyKit.button("Join")
	go.pressed.connect(func(): join(_ip_box.text))
	by_ip.add_child(go)
	var back := LobbyKit.button("Back", UiKit.SAND, 22, "ui_back")
	back.pressed.connect(show_join.bind(false))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(back)

func _build_level_tag() -> void:
	var tag := LobbyKit.paper(LobbyKit.PAPER, 9)
	_page.add_child(tag)
	var line := LobbyKit.row(18)
	tag.add_child(line)
	line.add_child(LobbyKit.title("Level %d" % Profile.data.level, 24))
	line.add_child(LobbyKit.price(Profile.data.gold, 24))
	LobbyKit.ignore_mouse(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tag.position.x -= 250 - tag.size.x / 2      # under the toy
	tag.position.y -= 40

func _open_settings() -> void:
	_popup = LobbyPopup.settings()
	_popup.open(_root, _page)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_popup):
			_popup.close()
		elif _join_page.visible:
			show_join(false)

func show_join(on: bool) -> void:
	_main_page.visible = not on
	_join_page.visible = on
	_set_status("")
	if on:
		UiKit.pop_in(_join_page)

func _show_games() -> void:
	for child in _game_list.get_children():
		child.queue_free()
	_join_button.text = "Join a party" if Net.games.is_empty() else "Join a party (%d)" % Net.games.size()
	if Net.games.is_empty():
		_game_list.add_child(UiKit.label("Looking around…", 19, UiKit.MUTED))
	for ip in Net.games:
		var game: Dictionary = Net.games[ip]
		var away: bool = game.get("phase", "lobby") == "mission"
		var state := "%d of %d%s" % [game.players, game.max, ", on a mission" if away else ", in the workshop"]
		if game.v != Net.PROTOCOL:
			state = "Has another game version"
		elif game.players >= game.max:
			state = "Full"
		var b := LobbyKit.button("", UiKit.TEAL)
		b.custom_minimum_size.y = 70
		var lines := LobbyKit.column(-2)
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.add_child(LobbyKit.trimmed(UiKit.sign_text(game.name + "'s party", 22)))
		lines.add_child(LobbyKit.trimmed(UiKit.sign_text(state, 16)))
		LobbyKit.fill(b, lines, Vector4(14, 3, 14, 9))
		b.disabled = game.players >= game.max or game.v != Net.PROTOCOL
		b.pressed.connect(join.bind(ip))
		_game_list.add_child(b)

func _set_status(text: String, _bad := false) -> void:
	_status.text = text

func host() -> void:
	_save_name()
	var problem := Net.host()
	if problem != "":
		_set_status(problem, true)

func join(ip: String) -> void:
	_save_name()
	_set_status("Joining…")
	Net.join(ip)

func _save_name() -> void:
	Net.my_name = _name_box.text
	Profile.save()

func _adopt_old_name() -> void:
	var cfg := ConfigFile.new()
	if not Autopilot.active and cfg.load(OLD_SETTINGS) == OK:
		if Profile.data.name == "Player":
			Net.my_name = str(cfg.get_value("player", "name", "Player"))
			Profile.save()
		DirAccess.rename_absolute(OLD_SETTINGS, OLD_SETTINGS + ".old")
