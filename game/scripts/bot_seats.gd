class_name BotSeats
extends Control
## The host's signs in the lobby: "Add a bot" at every free place, and a cog under every bot. It finds its places
## by itself, so the lobby only has to add it: _main.add_child(BotSeats.new(self)).

var _lobby: Node
var _signs: Array[Button] = []
var _cogs: Array[Control] = []

func _init(lobby: Node) -> void:
	_lobby = lobby
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for slot in Net.MAX_PLAYERS:
		var b := LobbyKit.button("Add a bot", UiKit.SAND, 18)
		b.visible = false
		b.pressed.connect(_press.bind(slot))
		add_child(b)
		_signs.append(b)
		var cog := LobbyGlyph.new("cog", 1)
		LobbyKit.fill(b, cog, Vector4(8, 6, 8, 11))
		_cogs.append(cog)

func _who(slot: int) -> int:
	for id in Net.players:
		if int(Net.players[id].slot) == slot:
			return id
	return 0

func _press(slot: int) -> void:
	var id := _who(slot)
	if Bots.may_change() and (id == 0 or Bots.is_id(id)):
		_lobby.popup(BotPicker.new(id))

func _process(_delta: float) -> void:
	var open: bool = Bots.may_change() and _lobby.page == "play" and not _lobby.map.is_open and _lobby._popup == null
	for slot in _signs.size():
		var b := _signs[slot]
		var id := _who(slot)
		var free: bool = id == 0 and _lobby.stage.has_stand(slot)
		b.visible = open and (free or Bots.is_id(id)) and (Bots.ids().size() < Bots.MOST or id != 0)
		if not b.visible:
			continue
		var plate: Control = _lobby._plates[slot].plate
		var at: Vector2 = _lobby.stage.plate_point(slot) - _lobby._main.position
		if id != 0:      # on the corner of its name plate
			b.text = ""
			_cogs[slot].visible = true
			b.custom_minimum_size = Vector2.ZERO
			b.size = Vector2.ONE * maxf(LobbyKit.tap(34.0) * 0.75, 34.0)
			b.position = plate.position + Vector2(plate.size.x - b.size.x * 0.7, -b.size.y * 0.55)
			continue
		_cogs[slot].visible = false
		b.text = "+" if _lobby.stage.is_wide() else "Add a bot"      # where nobody stands yet
		b.custom_minimum_size = Vector2.ONE * LobbyKit.tap(44.0)
		b.reset_size()
		var foot := at.y - 22.0
		if plate.visible:      # never on the words that say how to join
			foot = minf(foot, plate.position.y - 6.0)
		b.position = Vector2(maxf(at.x - b.size.x / 2.0, 0.0), foot - b.size.y)
