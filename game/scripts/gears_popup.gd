class_name GearsPopup
extends LobbyPopup
## The seven gears of a world: what each asks for, and which are found. With `shut`, what opens a closed world.

func _init(world_id: String, shut := false) -> void:
	super("Still locked" if shut else "Gears", 580)
	body.add_theme_constant_override("separation", 5 if _low() else 10)
	body.add_child(LobbyKit.centered(LobbyKit.title(GameData.world(world_id).name, 26)))
	if shut:
		_what_opens(world_id)
	else:
		for gear: String in Progress.gears_of(world_id):
			body.add_child(line(words(gear), Profile.progress.has_gear(world_id, gear)))
		var next := next_closed()
		if next != "":
			_note(LobbyKit.t("%s opens with %d gears, once %s is beaten. You have %d.") % [LobbyKit.t(GameData.world(next).name), Progress.gears_needed(next), _great_before(next), Profile.progress.gears()])
	buttons([["OK", UiKit.TEAL, "ui_back", null]])

static func _low() -> bool: return (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.y <= 640.0

func _what_opens(world_id: String) -> void:
	for need: String in Progress.openers(world_id):
		body.add_child(line(words(Progress.great_of(need)), Profile.progress.is_done(need)))
	var have: int = Profile.progress.gears()
	var need := Progress.gears_needed(world_id)
	body.add_child(line(LobbyKit.t("Gears: %d of %d") % [have, need], have >= need))
	if world_id in Profile.account.pioneer.get("shut", []):
		_note("It was open before the worlds got their new order. You got Ultra Gems for it.")
	if have < need:
		_note("Gears still waiting for you:")
		for one: Array in waiting(3):
			body.add_child(line(LobbyKit.t(GameData.world(one[0]).name) + ": " + words(one[1]), false))

func _note(text: String) -> void:
	var note := LobbyKit.wrapped(UiKit.label(text, 17, UiKit.MUTED))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(note)

## A box, ticked or not, and what it is about.
static func line(text: String, done: bool) -> Control:
	var out := LobbyKit.row(10)
	out.add_child(LobbyKit.centered(HudGoals.Box.new("check" if done else "", LobbyKit.GOOD, 26)))
	var label := LobbyKit.grow(LobbyKit.wrapped(LobbyKit.as_is(UiKit.label(text, 19))))
	out.add_child(label)
	return out

## What a gear asks for.
static func words(gear: String) -> String:
	match gear:
		"secret": return LobbyKit.t("Find the secret room")
		"tricky", "fierce": return LobbyKit.t("Win on %s or harder") % LobbyKit.t(GameData.DIFFICULTIES[Progress.WINS[gear] - 1])
	return LobbyKit.t("Beat %s") % LobbyKit.t(GameData.enemies()[gear].name)

static func _great_before(world_id: String) -> String:
	return LobbyKit.t(GameData.enemies()[Progress.great_of(Progress.openers(world_id)[0])].name)

## The first world on the road that is still shut, or "".
static func next_closed() -> String:
	for id: String in Progress.order():
		if not Profile.is_unlocked(id):
			return id
	return ""

## [[world, gear]]: what can be had now, one of each world first.
static func waiting(most: int) -> Array:
	var out := []
	var left := {}
	for id: String in Progress.order().filter(Profile.is_unlocked):
		left[id] = Progress.gears_of(id).filter(func(g): return not Profile.progress.has_gear(id, g))
	for i in 7:
		for id: String in left:
			if i < left[id].size() and out.size() < most:
				out.append([id, left[id][i]])
	return out
