class_name HudSpot
extends Control
## The offer of a coin spot, while you stand near it: what you get, how much is missing, what you have.

const START := 5.0          ## the name of the world is still on the screen

var world: Node
var _note := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(20, 8))
var _title := LobbyKit.title("", 20)
var _bar := HudTape.new(240, 14)
var _line := UiKit.label("", UiKit.BODY)
var _shown := false
var floor_at := 1e6         ## where the shelf with the gadgets begins

func _init(the_world: Node) -> void:
	world = the_world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(_note)
	var col := LobbyKit.column(3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(col)
	for label: Label in [_title, _line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for part in [_title, _bar, _line]:
		col.add_child(part)

func show_spot(quiet: bool) -> void:
	var spots: CoinSpots = world.mission.spots
	var at := -1 if quiet or world.now() < START else spots.here(3.4)
	visible = at != -1
	if visible:
		var spot: Dictionary = world.mission.state.spots[at]
		var left: int = int(spot.price) - int(spot.paid)
		var mine: int = Profile.data.gold
		_title.text = offer(spot)
		_bar.part = float(spot.paid) / float(spot.price)
		_line.text = tr("%d coins to go. You have %d.") % [left, mine] if mine > 0 else tr("%d coins to go. Your purse is empty.") % left
		if mine > 0 and spots.here() != -1 and spot.paid == 0:      # on the coin, and nothing happens yet
			_line.text = tr("Stand still on the coin to pay.")
		_note.size = Vector2.ZERO
		_note.position = Vector2((size.x - _note.size.x) / 2.0, minf(size.y * 0.72 - _note.size.y / 2.0, floor_at - _note.size.y - 14.0))
		if not _shown:
			UiKit.pop_in(_note)
	_shown = visible

func offer(spot: Dictionary) -> String:
	match spot.kind:
		"stall":
			match spot.what:
				"oil": return tr("One more Oil Can for everyone")
				"luck": return tr("A surprise for everyone")
			return tr({"sharp": "Sharp springs: everyone hits 12% harder until the end", "thick": "Thick tin: everyone's shield is a quarter bigger until the end", "wound": "A big wind-up: half an ultimate for everyone, now"}[spot.who])
		"chest": return tr("Coin chest: better treasure for everyone")
		"pad": return tr("Skip %s") % tr(world.realm.plan.islands[int(spot.island) + 1].name)
	var info: Dictionary = GameData.helpers()[spot.who]
	return "%s: %s" % [info.name, tr(info.text)]
