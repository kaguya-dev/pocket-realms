class_name HudWaiting
extends Control
## A tag under the goal sign while the next room waits for the whole party.

var world: Node
var _tag := HudArt.panel(HudPlate.Kind.TAG, UiKit.GOLD, Vector2(14, 5))
var _title := UiKit.label("", 20)
var _missing := UiKit.label("", 16, UiKit.INK.lerp(UiKit.MUTED, 0.4))
var _shown := false

func _init(the_world: Node) -> void:
	world = the_world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_child(_tag)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -2)
	_tag.add_child(col)
	for label: Label in [_title, _missing]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED      # put together from translated pieces
		col.add_child(label)

## `words` come from the mission, already counted and translated.
func show_state(waiting: Variant, words: String, map: Dictionary, below: float) -> void:
	visible = waiting is Dictionary
	if visible:
		_title.text = words
		var names := _who_is_missing(map, int(waiting.get("need", 0)) - int(waiting.get("here", 0)))
		_missing.visible = not names.is_empty()
		_missing.text = tr("Not here yet: %s") % ", ".join(names)
		_tag.size = Vector2.ZERO
		_tag.position = Vector2(-_tag.size.x / 2.0, below)
		if not _shown:
			UiKit.pop_in(_tag)
	_shown = visible

func bottom() -> float: return _tag.position.y + _tag.size.y + 10.0

## The room being entered holds some of the party. Whoever is not in it is missing; if that
## does not add up to the host's count, better to name nobody.
func _who_is_missing(map: Dictionary, count: int) -> Array:
	var rooms: Array = map.get("rooms", [])
	# From outside that room is "open"; for those standing in it, it is "here".
	for room in rooms.filter(func(r): return r.status == "open") + rooms.filter(func(r): return r.status == "here"):
		var away: Array = world.players.values().filter(func(p): return not Bots.is_id(p.id) and not Geometry2D.is_point_in_polygon(HudMap.flat(p.global_position), room.shape))
		if away.size() == count and away.size() < world.players.size():
			return away.map(func(p): return Net.players.get(p.id, {}).get("name", ""))
	return []
