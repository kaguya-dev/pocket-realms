class_name RidePopup
extends LobbyPopup
## What the party rides in on the map. The host takes any ride that somebody here has won; whose it is stands
## below it. The others say whose boss has them. A guest marks the one they would like to bring along.

const TILE := Vector2(158, 162)

var _tiles := {}               ## id -> Button

func _init() -> void:
	super("Our ride" if Net.is_host() else "Your favourite ride", 4 * TILE.x + 3 * 10)
	if not Net.is_host():
		var line := LobbyKit.wrapped(UiKit.label(LobbyKit.t("%s picks what everybody rides in.") % Net.players[1].name if Net.players.has(1) else "", 18))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(line)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(LobbyKit.centered(grid))
	for entry in choices():
		var tile := _tile(entry[0], entry[1])
		_tiles[entry[0]] = tile
		grid.add_child(tile)
	buttons([["OK", UiKit.TEAL, "ui_back", null]])
	_mark()

## [[id, name], ...]. Without the ride's data there is still the wagon.
static func choices() -> Array: return GameData.looks().parts.get("ride", [["wagon", "Steam wagon"]])

static func called(id: String) -> String:
	for entry in choices():
		if entry[0] == id:
			return LobbyKit.t(entry[1])
	return LobbyKit.t("Steam wagon")

## Everybody here who owns it.
static func owners(id: String) -> Array:
	for one in Net.party_rides():
		if one.id == id:
			return one.owners
	return []

## "Ghost coach, from Rui". The wagon is everybody's.
static func whose(id: String) -> String:
	var all := owners(id)
	return called(id) if id == "wagon" or all.is_empty() else LobbyKit.t("%s, from %s") % [called(id), Net.players[1 if 1 in all else all[0]].name]

static func chosen() -> String: return Net.party_ride() if Net.is_host() else str(Profile.loadout().look.get("ride", "wagon"))

static func may_take(id: String) -> bool: return not owners(id).is_empty() if Net.is_host() else Profile.ride(id).owned

func _tile(id: String, name_shown: String) -> Button:
	var free := may_take(id)
	var tile := LobbyKit.button("", UiKit.SAND)
	tile.custom_minimum_size = TILE
	var stack := LobbyKit.column(0)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	var photo := TextureRect.new()
	photo.texture = _photo(id)
	photo.custom_minimum_size = Vector2(0, 80)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.modulate = Color.WHITE if free else Color(0.42, 0.34, 0.42, 0.75)
	stack.add_child(photo)
	var line := LobbyKit.wrapped(LobbyKit.title(name_shown, 17))
	line.add_theme_constant_override("line_spacing", -4)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(line)
	var all := owners(id)
	var note := ""
	var tint := LobbyKit.BAD
	if not free:
		note = LobbyKit.t("Beat %s") % LobbyKit.t(GameData.enemies()[Profile.ride(id).boss].name)
	elif Net.is_host() and id != "wagon" and Net.players.size() > 1:
		note = LobbyKit.t("From %s") % Net.players[1 if 1 in all else all[0]].name
		tint = UiKit.MUTED
	if note != "":
		var small := LobbyKit.wrapped(LobbyKit.as_is(UiKit.label(note, UiKit.SMALL, tint)))
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		small.add_theme_constant_override("line_spacing", -4)
		stack.add_child(small)
	LobbyKit.hold(tile, stack, Vector4(6, 9, 6, 15))
	tile.pressed.connect(_pick.bind(id))
	return tile

func _pick(id: String) -> void:
	if not may_take(id):
		LobbyKit.wiggle(_tiles[id])
		Sound.play("ui_error", null, 0.4)
		return
	if Profile.ride(id).owned:
		Profile.set_look("ride", id)      # the favourite for next time
	if Net.is_host():
		Net.choose_ride(id)
	_mark()

func _mark() -> void:
	for id in _tiles:
		LobbyKit.recolor(_tiles[id], UiKit.GOLD if id == chosen() else UiKit.SAND)

## One picture of each, taken once when somebody looks.
func _photo(id: String) -> Texture2D:
	var room := SubViewport.new()
	room.size = Vector2i(220, 150)
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(room)
	var one := MapRide.new(id)
	one.live(1.0, 0.0, 2.0, 0.0)
	one.rotation.y = 0.75
	room.add_child(one)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -28, 0)
	sun.light_energy = 1.1
	room.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-12, 60, 0)
	fill.light_color = Color("b9b0ff")
	fill.light_energy = 0.55
	room.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 31.0      # sails and towers, too
	cam.position = Vector3(0, 2.75, 5.4)
	cam.rotation.x = -0.36
	room.add_child(cam)
	return room.get_texture()
