class_name NextMission
extends LobbyPopup
## "Next boss" and "Once more" on the results: the host presses it instead of "Back to the lobby". The party comes
## back to the lobby all the same, where everything loads and is saved, and this sign counts down to the next start.
## Whoever wants to change something stops it: the host by "Stay here", a friend by asking.

const WAIT := 6.0

static var wish := {}            ## {world, difficulty, modifier, hardcore} of the mission to go on with, or {}

var _lobby: Node
var _left := WAIT
var _words := LobbyKit.wrapped(UiKit.label("", 20))

## What the button on the results says, and what it does. Empty for guests.
static func offer(victory: bool) -> Dictionary:
	if not Net.is_host():
		return {}
	var world: String = Net.mission.world
	var out := {"world": world, "difficulty": int(Net.mission.difficulty), "modifier": Net.mission.get("modifier", ""), "hardcore": Net.mission.get("hardcore", false), "boss": Net.mission.get("boss", ""), "text": "Once more"}
	if victory and Profile.progress.next_boss(world) != "":
		out.boss = ""
		out.text = "Next boss"
	elif victory:
		var fresh: Array = Profile.run.opened.filter(func(w): return Net.may_enter(w))
		if fresh:
			out.world = fresh[0]
			out.boss = ""
			out.text = "Next world"
	return out

## In the lobby, after a mission. Nothing happens when nobody asked for it.
static func ask(lobby: Node) -> void:
	var it := wish
	wish = {}
	if it.is_empty() or not Net.is_host():
		return
	lobby.choose_world(it.world)
	lobby.choose_difficulty(it.difficulty)
	lobby.choose_hardcore(it.hardcore)
	lobby.choose_modifier(it.modifier)
	lobby.choose_boss(it.boss)
	lobby.popup(NextMission.new(lobby))

func _init(lobby: Node) -> void:
	super("On we go!")
	_lobby = lobby
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_child(_words)
	buttons([["Stay here", UiKit.SAND, "ui_back", null], ["Go now", UiKit.TEAL, "", _go]])
	_say()

func _say() -> void:
	var world: String = _lobby.world_id
	var boss: String = _lobby.boss if _lobby.boss != "" else Profile.progress.next_boss(world)
	var where := tr(GameData.world(world).name)
	_words.text = (where + (": " + tr(GameData.enemies()[boss].name) if boss != "" else "")) + "\n" + tr("It begins in %d") % ceili(_left)

func _process(delta: float) -> void:
	if not is_inside_tree() or Net.phase != "lobby":
		return
	_left -= delta
	_say()
	if _left <= 0.0:
		set_process(false)
		close()
		_go()

func _go() -> void:
	if is_instance_valid(_lobby) and Net.phase == "lobby" and Net.is_host():
		_lobby.start()
