extends Node
## LAN multiplayer: hosting, joining, finding games, and every RPC in the game.
##
## The host owns enemies, damage and health. Each player owns their own movement, so it
## feels instant, and reports it to the host. The host sends everyone a full snapshot
## 30 times a second, so a late joiner is up to date after a single packet.
##
## The party stays connected the whole time: lobby -> mission -> results -> lobby.

signal players_changed
signal games_changed
signal join_failed(reason: String)
signal notice(text: String)
signal mission_over(victory: bool)
signal emoted(id: int, which: int)       ## somebody shows an emote, in the workshop or on a mission

const PROTOCOL := 9
const MAX_PLAYERS := 6
const FAR_OUT := 5000.0        ## no level reaches this far
const QUERY := "POCKET_REALMS?"
const JOIN_TIMEOUT := 10.0
const SILENT_LIMIT := 15000    ## ms without a word before someone counts as gone. Poor Wi-Fi is often quiet for some seconds
const HOST_LIMIT := 10.0       ## seconds a guest in a mission goes without news before trying a new connection
const LOADING_LIMIT := 25000  ## the same while a world loads, which can freeze a slow phone for a while
const AWAY_LIMIT := 60000     ## ms a phone may show another app before it counts as gone
const GOODBYE_LIMIT := 800    ## ms a closing host waits for its goodbye to arrive
## Every way in which joining or playing together can end, so the play data can name them. See dev/telemetry_check.gd.
const REASONS := ["That isn't a valid IP address. It should look like 192.168.0.10", "Couldn't start the connection.", "Couldn't reach that game.",
	"Your game and the host's are different versions. Everyone needs the same one.", "The party is on a mission right now. Join when they are back in the lobby!", "That game is full.",
	"You are already playing in this party. If your game just crashed, try again in a few seconds.",
	"No answer from that game. Check that you are on the same Wi-Fi and the address is right. The host may need to allow the game in their firewall.",
	"The host closed the game.", "The connection to the host was lost."]
const RETURNS := 6             ## how often a guest whose line broke knocks again by itself, see WayBack
const ANSWER_LIMIT := 2.5      ## seconds a connected player gets to show that they are still there

var PORT := 24565            ## tests may move it with --port=
var DISCOVERY_PORT := 24566

var players := {}            ## peer id -> {name, slot, ready, loadout}, and for the host also "ride", see choose_ride
var phase := "lobby"         ## "lobby" or "mission"
var mission := {"seed": 7, "difficulty": 0, "world": "forest", "level": 1, "modifier": "", "run": 0, "boss": "boss", "hardcore": false, "rung": 0, "fights": 3, "resume": "", "lift": 0, "prologue": ""}   ## level: of the enemies, run: a number that is only this mission's, boss: which of the world's bosses waits; the rest: see Progress.plan_mission
var games := {}              ## ip -> {name, players, max, v, seen}
var world: Node = null       ## the running World, or null (always null in the lobby)
var active := false
var _silence := -1.0          ## guests in a mission: seconds since the last news; below 0 before the first
var _host_away := false
var last_message := ""       ## shown by the menu after a disconnect
var way_back := {}           ## guests whose line broke in a mission: {ip, name, run, tries}, see WayBack
var _goodbye := false        ## the host said that they close the game
var my_name: String:
	get: return Profile.data.name
	set(value): Profile.data.name = clean_name(value)

var _responder: PacketPeerUDP   # host: answers searches
var _searcher: PacketPeerUDP    # menu: searches
var _search_timer := 0.0
var _join_timer := 0.0
var _joining_ip := ""
var _last_marks := {}           # host: the same for marks on the ground, see HudPointers
var _last_emotes := {}          # host: peer id -> when, in ms
var _asker: PacketPeerUDP       # guest: asks the host for its version while joining
var _ask_timer := 0.0
var comeback := Comeback.new()  # host: who may re-enter a running mission
var _victory := false           # host: how the mission ended
var _waved := {}                # host: peer id -> it answered wave()
var _asked := {}                # host: peers whose greeting is being looked at
var _acting := 0                # host: the bot that asks for something right now, see as_bot()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			PORT = int(arg.get_slice("=", 1))
			DISCOVERY_PORT = PORT + 1
	Profile.changed.connect(_send_loadout)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail("Couldn't reach that game."))
	multiplayer.server_disconnected.connect(_on_line_gone)
	multiplayer.peer_connected.connect(func(id):
		if is_host() and Bots.is_id(id):      # these ids belong to the host's bots
			(multiplayer as SceneMultiplayer).disconnect_peer(id)
			return
		_be_patient(SILENT_LIMIT, id))
	multiplayer.peer_disconnected.connect(_on_peer_left)

## A hidden window must keep its pace, because the host runs the game for everyone.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_background(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_background(false)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_step_away()
	elif what == NOTIFICATION_APPLICATION_RESUMED and active:
		# Our own patience ends once the first packets had time to arrive.
		get_tree().create_timer(5.0).timeout.connect(_be_patient.bind(SILENT_LIMIT))
		zoned_out.rpc(false)

## A host whose PC died says nothing any more. ENet needs up to 50 seconds to be sure of that, but in a
## mission news comes many times a second. Our own hiccups don't count, and neither does a host who said they'd be away.
func _listen(delta: float) -> void:
	if _silence < 0.0 or _host_away or not active or phase != "mission" or is_host():
		return
	_silence += minf(delta, 0.1)
	if _silence > HOST_LIMIT:
		_on_line_gone()

## Without a goodbye it was the line that broke and not the host who left. In a mission your place is kept, so the menu goes back in by itself.
func _on_line_gone() -> void:
	if _goodbye:
		leave("The host closed the game.")
		return
	var back := {"ip": _joining_ip, "name": Profile.account.last_host.get("name", ""), "run": mission.run, "tries": 0} if phase == "mission" and _joining_ip != "" and not Prologue.on() else {}
	leave("The connection to the host was lost.")
	way_back = back

func set_background(on: bool) -> void:
	Settings.set_background(on)

func is_host() -> bool:
	return active and multiplayer.is_server()

func my_id() -> int:
	return multiplayer.get_unique_id() if active else 0

## Android stops the whole game while another app is in front. The others are told, so nobody is
## thrown out for looking at a message.
func _step_away() -> void:
	if not active:
		return
	_be_patient(AWAY_LIMIT)
	zoned_out.rpc(true)
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer and peer.host:
		peer.host.flush()

## How many ms everyone we are connected to, or one of them, may stay silent.
func _be_patient(limit: int, only := 0) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null:
		return
	for id in multiplayer.get_peers():
		var link := peer.get_peer(id) if (only == 0 or id == only) and (multiplayer.is_server() or id == 1) else null
		if link:
			@warning_ignore("integer_division")
			link.set_timeout(32, SILENT_LIMIT / 2 if limit == SILENT_LIMIT else limit, limit)

## Godot numbers these messages by name. Any new one has to come after _reject in the alphabet, or
## games of other versions can't be told why they may not join.
@rpc("any_peer", "call_remote", "reliable")
func zoned_out(on: bool) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		_host_away = on
	_be_patient(AWAY_LIMIT if on else SILENT_LIMIT, multiplayer.get_remote_sender_id())

## The last words of a host who closes the game.
@rpc("authority", "call_remote", "reliable")
func say_goodbye() -> void: _goodbye = true

## Closing at once would throw the goodbye away if it got lost on the way, or let the closing overtake it, and every
## guest would knock at a closed door. So each one is let go only when it has arrived; nobody is waited for long.
func _see_off() -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if not peer or not peer.host:
		return
	for id in multiplayer.get_peers():
		peer.get_peer(id).peer_disconnect_later()
	var until := Time.get_ticks_msec() + GOODBYE_LIMIT
	while Time.get_ticks_msec() < until and peer.host.get_peers().any(func(p): return p.get_state() != ENetPacketPeer.STATE_DISCONNECTED):
		peer.host.service(10)

# --- Hosting and joining -------------------------------------------------------------

func host() -> String:
	var peer := ENetMultiplayerPeer.new()
	# A few spare connections, so a fifth player gets a proper "game is full" message.
	if peer.create_server(PORT, MAX_PLAYERS + 3) != OK:
		return tr("Couldn't host: port %d is already in use on this PC.") % PORT
	stop_search()
	multiplayer.multiplayer_peer = peer
	active = true
	phase = "lobby"
	players = {1: {"name": clean_name(my_name), "slot": 0, "ready": false, "loadout": Loadout.clean(Profile.loadout())}}
	comeback = Comeback.new()
	comeback.note(1, Profile.account.token)
	_responder = PacketPeerUDP.new()
	if _responder.bind(DISCOVERY_PORT) != OK:
		_responder = null
		push_warning("Discovery port busy; friends must join by IP.")
	Handheld.hear_broadcasts(_responder != null)
	_enter_phase()
	return ""

func join(ip: String) -> void:
	ip = ip.strip_edges()
	if not ip.is_valid_ip_address():
		join_failed.emit("That isn't a valid IP address. It should look like 192.168.0.10")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT) != OK:
		join_failed.emit("Couldn't start the connection.")
		return
	multiplayer.multiplayer_peer = peer
	_joining_ip = ip
	_join_timer = JOIN_TIMEOUT
	_asker = PacketPeerUDP.new()
	_asker.set_dest_address(ip, DISCOVERY_PORT)
	_ask_timer = 0.0

## Another version may not even understand our greeting, but every version answers a search.
func _ask_version(delta: float) -> void:
	_ask_timer -= delta
	if _ask_timer <= 0.0:
		_ask_timer = 1.0
		_asker.put_packet(QUERY.to_utf8_buffer())
	while _asker and _asker.get_available_packet_count() > 0:
		var info: Variant = JSON.parse_string(_asker.get_packet().get_string_from_utf8())
		if info is Dictionary and (info.get("v") is float) and int(info.v) != PROTOCOL:
			_fail("Your game and the host's are different versions. Everyone needs the same one.")

func leave(message := "") -> void:
	way_back = {}
	if is_host() and multiplayer.get_peers():
		say_goodbye.rpc()
		_see_off()
	_close()
	last_message = message
	get_tree().paused = false
	Iris.travel(get_tree(), "res://scenes/menu.tscn")

func _close() -> void:
	active = false
	_silence = -1.0
	_host_away = false
	_goodbye = false
	_join_timer = 0.0
	_asker = null
	players = {}
	if _responder:
		_responder.close()
		_responder = null
		Handheld.hear_broadcasts(false)
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

## Nobody wants to go there any more.
func stop_joining() -> void:
	if not active and _join_timer > 0.0:
		_close()

func _fail(reason: String) -> void:
	_close()
	join_failed.emit(reason)

func _on_connected() -> void:
	# The token travels only here, and only the host reads it (Loadout.clean drops it).
	_register.rpc_id(1, PROTOCOL, my_name, Profile.loadout().merged({"token": Profile.account.token}))

func _on_peer_left(id: int) -> void:
	if is_host() and players.has(id):
		var who: String = players[id].name
		if phase == "mission":
			comeback.left(id, players[id])
		players.erase(id)
		_check_ride()
		_sync_players.rpc(players)
		comeback.forget(id)
		_notice.rpc("%s left", who)

static func clean_name(text: String) -> String:
	var out := ""
	for c in text.strip_edges().left(16):
		if c.unicode_at(0) >= 32:
			out += c
	return out if out != "" else "Player"

@rpc("any_peer", "call_remote", "reliable")
func _register(version: int, player_name: String, loadout: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or players.has(id) or _asked.has(id):
		return
	if version != PROTOCOL:
		_reject.rpc_id(id, "Your game and the host's are different versions. Everyone needs the same one.")
		return
	_asked[id] = true
	var token: String = await _settle_token(id, Comeback.token_of(loadout))
	_asked.erase(id)
	if not is_host() or players.has(id) or not id in multiplayer.get_peers() or token == "refused":
		return
	if phase == "mission":
		if comeback.may_return(token):
			_let_back_in(id, token)
		elif Prologue.on() and players.size() < MAX_PLAYERS or not Prologue.on() and Bots.make_room():
			_take_seat(id, player_name, loadout)
			if Prologue.on():      # anybody may come in, whenever they like
				Prologue.lend(players[id])
			comeback.note(id, token)
			comeback.joined(token)
			_be_patient(LOADING_LIMIT, id)
			_set_phase.rpc_id(id, phase, mission)
			_sync_players.rpc(players)
			_notice.rpc("%s joined", players[id].name)
		else:
			_reject.rpc_id(id, "The party is on a mission right now. Join when they are back in the lobby!")
		return
	if not Bots.make_room():
		_reject.rpc_id(id, "That game is full.")
		return
	_take_seat(id, player_name, loadout)
	comeback.note(id, token)
	_set_phase.rpc_id(id, phase, mission)
	_sync_players.rpc(players)
	_notice.rpc("%s joined", players[id].name)

func _take_seat(id: int, player_name: String, loadout: Dictionary) -> void:
	var used := players.values().map(func(p): return p.slot)
	if phase == "mission":
		used += comeback.places()
	var slot := 0
	while slot in used:
		slot += 1
	players[id] = {"name": clean_name(player_name), "slot": slot, "ready": false, "loadout": Loadout.clean(loadout)}

## The same save, but on a new connection.
func _let_back_in(id: int, token: String) -> void:
	players[id] = comeback.welcome(id, token)
	comeback.note(id, token)
	_be_patient(LOADING_LIMIT, id)      # until world_ready
	_set_phase.rpc_id(id, phase, mission)
	_sync_players.rpc(players)
	_notice.rpc("%s is back!", players[id].name)

## One save plays once. If a connection with this token no longer answers, it is the old one of a
## player who crashed, and makes room. Returns the token that counts, or "refused".
func _settle_token(id: int, token: String) -> String:
	while is_host() and id in multiplayer.get_peers():
		var twin := comeback.peer_with(token)
		if twin == 0:
			return token
		if await _answers(twin):
			if phase == "lobby":
				return ""       # two windows with one save may meet in the lobby, but only one can come back
			_reject.rpc_id(id, "You are already playing in this party. If your game just crashed, try again in a few seconds.")
			return "refused"
		if comeback.peer_with(token) == twin and players.has(twin):
			(multiplayer as SceneMultiplayer).disconnect_peer(twin)      # tells nobody, so:
			_on_peer_left(twin)
	return "refused"

func _answers(id: int) -> bool:
	if id == 1 or comeback.just_came(id):      # loading may keep it from answering for a while
		return true
	_waved.erase(id)
	wave.rpc_id(id)
	var end := Time.get_ticks_msec() + ANSWER_LIMIT * 1000.0
	while is_host() and players.has(id) and Time.get_ticks_msec() < end:
		if _waved.has(id):
			return true
		await get_tree().process_frame
	return false

@rpc("authority", "call_remote", "reliable")
func wave() -> void: wave_back.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func wave_back() -> void: _waved[multiplayer.get_remote_sender_id()] = true

@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void:
	_fail(reason)

@rpc("authority", "call_remote", "reliable")
func _set_phase(new_phase: String, new_mission: Dictionary) -> void:
	phase = new_phase
	mission = clean_mission(new_mission)
	if active:
		_enter_phase()

## A mission as it came over the network, with nothing in it that this game can't play.
static func clean_mission(new_mission: Dictionary) -> Dictionary:
	var out := {"seed": int(new_mission.get("seed", 7)), "difficulty": clampi(int(new_mission.get("difficulty", 0)), 0, GameData.DIFFICULTIES.size() - 1),
		"world": new_mission.world if new_mission.get("world", "") in GameData.WORLDS else "forest",
		"level": Loadout._int(new_mission.get("level"), 1, 55), "modifier": _rule(new_mission.get("modifier")), "run": Loadout._int(new_mission.get("run"), 0, 1 << 30),
		"hardcore": new_mission.get("hardcore") is bool and new_mission.hardcore, "rung": Loadout._int(new_mission.get("rung"), 0, 3),
		"fights": Loadout._int(new_mission.get("fights", 4), LevelPlan.FEWEST, LevelPlan.MOST), "resume": new_mission.resume.left(64) if new_mission.get("resume") is String else "", "lift": Loadout._int(new_mission.get("lift"), 0, Stats.MAX_LEVEL)}
	out.boss = GameData.known_boss(out.world, new_mission.get("boss"))
	out.prologue = new_mission.prologue if new_mission.get("prologue") in ["first", "book"] else ""
	return out

@rpc("authority", "call_local", "reliable")
func _sync_players(list: Dictionary) -> void:
	players = list
	if not active:
		active = true
		_join_timer = 0.0
		_asker = null
		stop_search()
		Profile.account.last_host = {"ip": _joining_ip, "name": list[1].name}
		Profile.save()
		_enter_phase()
	players_changed.emit()

func _enter_phase() -> void:
	_silence = -1.0
	if phase == "mission":
		Profile.settle_points()
		Profile.begin_run()
		Hardcore.began()
		if not is_host():      # so the join list knows which party is still waiting for you
			Profile.account.last_host.run = mission.run
			Profile.save(true)
		_be_patient(LOADING_LIMIT)          # the host goes back to normal at world_ready, guests after a while
		if not is_host():
			get_tree().create_timer(LOADING_LIMIT / 1000.0).timeout.connect(_be_patient.bind(SILENT_LIMIT))
	if phase == "mission":
		Iris.travel(get_tree(), "res://scenes/world.tscn", "", true)
	else:
		Iris.travel(get_tree(), "res://scenes/lobby.tscn")

# --- Party ---------------------------------------------------------------------------

func _send_loadout() -> void:
	if active:
		_submit_loadout.rpc_id(1, my_name, Profile.loadout())

@rpc("any_peer", "call_local", "reliable")
func _submit_loadout(player_name: String, loadout: Dictionary) -> void:
	var id := _sender()
	# Builds are locked in once a mission starts.
	if is_host() and players.has(id) and phase == "lobby":
		players[id].name = clean_name(player_name)
		players[id].loadout = Loadout.clean(loadout)
		_check_ride()
		_sync_players.rpc(players)

# --- The ride on the map ---

## Every ride somebody in the party owns: [{id, owners: [peer ids]}, ...], the wagon first; everybody has that one.
func party_rides() -> Array:
	var out := []
	for entry in GameData.looks().parts.ride:
		var owners := players.keys().filter(func(id): return entry[0] == "wagon" or entry[0] in players[id].loadout.get("rides", []))
		if owners:
			out.append({"id": entry[0], "owners": owners})
	return out

## The one ride the whole party sits in: what the host chose, or else the host's own favourite.
func party_ride() -> String:
	if not players.has(1):
		return "wagon"
	var chosen: String = players[1].get("ride", "")
	return chosen if chosen != "" else players[1].loadout.look.ride

## Host only, in the lobby: takes a ride that anybody in the party owns; "" goes back to the host's favourite.
## Everybody hears of it through players_changed, and whoever comes later gets it with the list of players.
func choose_ride(id: String) -> bool:
	if not is_host() or phase != "lobby" or id != "" and not party_rides().any(func(r): return r.id == id):
		return false
	players[1].ride = id
	_sync_players.rpc(players)
	return true

## Host: the chosen ride leaves together with its owner.
func _check_ride() -> void:
	if players.has(1) and players[1].get("ride", "") != "" and not party_rides().any(func(r): return r.id == players[1].ride):
		players[1].ride = ""

func set_ready(on: bool) -> void:
	_submit_ready.rpc_id(1, on)

@rpc("any_peer", "call_local", "reliable")
func _submit_ready(on: bool) -> void:
	var id := _sender()
	if is_host() and players.has(id):
		players[id].ready = on
		_sync_players.rpc(players)

## Host only: everyone leaves the lobby together.
func start_mission(difficulty: int, world_id := "forest", modifier := "", hardcore := false, boss := "") -> void:
	if not is_host() or phase == "mission":
		return
	Trade.stop_all()
	Bots.refresh()
	for id in players:
		players[id].ready = false
	_sync_players.rpc(players)
	mission = Profile.progress.plan_mission(difficulty, world_id, Hardcore.rule(_rule(modifier), hardcore), party_level(), strongest(), boss)
	mission.hardcore = hardcore
	comeback.began()
	phase = "mission"
	_set_phase.rpc(phase, mission)
	_enter_phase()

var _benched := {}              # host: the bots, who sit out the prologue
var _wished: Array = []         # host: the mission that comes after it, as start_mission() takes it

## Host only: the evening everything stopped. `wished` is the mission that waits behind it; without one it is
## played from the story book, and the party comes back to the lobby.
func start_prologue(wished := []) -> void:
	if not is_host() or phase == "mission":
		return
	Trade.stop_all()
	_wished = wished
	_benched.clear()
	for id in Bots.ids():
		_benched[id] = players[id]
		players.erase(id)
	for id in players:
		players[id].ready = false
		Prologue.lend(players[id])
	_sync_players.rpc(players)
	mission = clean_mission({"seed": 7, "run": randi_range(1, 1 << 30), "prologue": "first" if wished else "book"})
	comeback.began()
	phase = "mission"
	_set_phase.rpc(phase, mission)
	_enter_phase()

## Host only: it is over or was skipped.
func after_prologue() -> void:
	if not is_host() or not Prologue.on():
		return
	if mission.prologue == "book" or _wished.is_empty():
		return_to_lobby()
		return
	_end_prologue()
	phase = "lobby"
	start_mission.callv(_wished)

## Everybody has their own things again, and the bots their places, as far as there are any left.
func _end_prologue() -> void:
	for id in players:
		Prologue.give_back(players[id])
	for id in _benched:
		var slot := 0
		while players.values().any(func(p): return p.slot == slot):
			slot += 1
		if slot < MAX_PLAYERS and players.size() < MAX_PLAYERS:
			players[id] = _benched[id]
			players[id].slot = slot
	_benched.clear()

func may_enter(world_id: String) -> bool: return Profile.progress.may_enter(world_id)

static func _rule(id: Variant) -> String: return id if id is String and Modifiers.all().has(id) else ""

func party_level() -> float:
	var sum := 0.0
	for id in Bots.people():
		sum += Profile.data.level if id == my_id() else int(players[id].loadout.level)
	return sum / maxi(Bots.people().size(), 1)

func strongest() -> int:
	return Bots.people().map(func(id): return Profile.data.level if id == my_id() else int(players[id].loadout.level)).max() if Bots.people() else 0

## Host only: shows everyone the results. The party stays together.
func finish_mission(victory: bool) -> void:
	if is_host() and phase == "mission":
		comeback.ended()
		_victory = victory
		for id in Bots.people():      # everybody hears what they did, for their own feats
			_mission_over.rpc_id(id, victory, false, world.tally.all(id) if world else {})

## `again`: this PC has heard it before, but had to load the world once more.
@rpc("authority", "call_local", "reliable")
func _mission_over(victory: bool, again := false, counts := {}) -> void:
	if victory and not again:
		Profile.won(mission.world, int(mission.difficulty), mission.get("boss", ""))
	if not again:
		Hardcore.ended(victory)
		Profile.note_feats(Tally.clean(counts), victory, mission.world, int(mission.difficulty))
	Profile.save(true)
	mission_over.emit(victory)

## Host only: takes the whole party back to the lobby, still connected.
func return_to_lobby() -> void:
	if is_host() and phase == "mission":
		if Prologue.on():
			Profile.saw_scene("prologue")      # whoever leaves it is not asked again
			_end_prologue()
			_sync_players.rpc(players)
		phase = "lobby"
		comeback.clear()
		_set_phase.rpc(phase, mission)
		_enter_phase()
		_ask_loadouts.rpc()

@rpc("authority", "call_local", "reliable")
func _ask_loadouts() -> void:
	_send_loadout()

@rpc("authority", "call_local", "reliable")
func _notice(format: String, who: String) -> void:
	notice.emit(tr(format).replace("%s", who))

# --- Gameplay messages ---------------------------------------------------------------

func _sender() -> int:
	if _acting != 0:
		return _acting
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else my_id()

## Host only: one of its bots asks for the same thing a person would, and it is checked the same way.
func as_bot(id: int, what: StringName, args := []) -> void:
	_acting = id
	callv(what, args)
	_acting = 0

## Only registered players may talk to the host's world.
func _accepts(id: int) -> bool:
	return is_host() and world != null and players.has(id)

## A spot in the world, not a made-up number.
static func _is_spot(pos: Vector3) -> bool:
	return pos.is_finite() and absf(pos.x) < FAR_OUT and absf(pos.y) < FAR_OUT and absf(pos.z) < FAR_OUT

@rpc("any_peer", "call_local", "unreliable_ordered", 1)
func submit_state(pos: Vector3, yaw: float, state: int) -> void:
	var id := _sender()
	if _accepts(id) and _is_spot(pos) and is_finite(yaw):
		world.host_player_state(id, pos, yaw, clampi(state, 0, 5))

@rpc("any_peer", "call_local", "reliable")
func submit_attack(step: int, pos: Vector3, yaw: float) -> void:
	var id := _sender()
	if _accepts(id) and _is_spot(pos) and is_finite(yaw):
		world.host_attack(id, step, pos, yaw)

@rpc("any_peer", "call_local", "reliable")
func submit_charge(on: bool) -> void:
	var id := _sender()
	if _accepts(id):
		world.skills.host_charge(id, on)

@rpc("any_peer", "call_local", "reliable")
func submit_fell() -> void:
	var id := _sender()
	if _accepts(id):
		world.host_fell(id)

@rpc("any_peer", "call_local", "reliable")
func submit_ability(slot: int, pos: Vector3, yaw: float, aim: Vector3) -> void:
	var id := _sender()
	if _accepts(id) and _is_spot(pos) and is_finite(yaw) and aim.is_finite():
		world.host_ability(id, clampi(slot, 0, 1), pos, yaw, aim)

@rpc("any_peer", "call_local", "reliable")
func submit_ultimate(pos: Vector3, aim: Vector3) -> void:
	var id := _sender()
	if _accepts(id) and _is_spot(pos) and aim.is_finite():
		world.ults.host_use(id, pos, aim)

## Calls the others to a shared ultimate, or joins the call.
@rpc("any_peer", "call_local", "reliable")
func submit_together() -> void:
	var id := _sender()
	if _accepts(id):
		world.finisher.host_press(id)

@rpc("any_peer", "call_local", "reliable")
func submit_consumable(item: String, pos: Vector3, aim: Vector3) -> void:
	var id := _sender()
	if _accepts(id) and _is_spot(pos) and aim.is_finite() and GameData.consumables().has(item):
		world.host_consumable(id, item, pos, aim)

## This toy has just reached a new level: its shield is full again.
@rpc("any_peer", "call_local", "reliable")
func submit_levelled() -> void:
	var id := _sender()
	if _accepts(id) and world.sheets.has(id):
		world.guard.levelled(id)

## A guest tells which scenes it knows, so the host plays those that are new to somebody.
@rpc("any_peer", "call_remote", "reliable")
func story_seen(pages: Array) -> void:
	var id := _sender()
	if _accepts(id):
		world.mission.scenes.host_heard(id, pages)

## Votes to skip film number `n`, takes that back, or wants to keep watching, see SkipVote.Say.
@rpc("any_peer", "call_local", "reliable")
func submit_vote(n: int, say: int) -> void:
	var id := _sender()
	if _accepts(id):
		world.mission.vote.host_heard(id, n, say)

@rpc("any_peer", "call_local", "reliable")
func submit_mark(pos: Vector3, foe: int) -> void:
	var id := _sender()
	var now := Time.get_ticks_msec()
	if not is_host() or world == null or not world.sheets.has(id) or world.over or not pos.is_finite() or now - int(_last_marks.get(id, -9999)) < 500 or not _is_spot(pos) or world.sheets[id].pos.distance_to(pos) > 40.0:
		return
	_last_marks[id] = now
	show_mark.rpc(id, pos, foe if world.enemies.has(foe) else 0)
	world.crew.marked(id, foe)

@rpc("authority", "call_local", "reliable")
func show_mark(id: int, pos: Vector3, foe: int) -> void:
	if world and world.hud and players.has(id):
		world.hud._pointers.mark(id, pos, foe)

@rpc("any_peer", "call_local", "reliable")
func submit_emote(which: int) -> void:
	var id := _sender()
	if not is_host() or not players.has(id) or which < 0 or which >= Emotes.KINDS.size():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_emotes.get(id, -9999)) < Emotes.WAIT * 1000.0 or (world and (not world.sheets.has(id) or world.sheets[id].down)):
		return
	_last_emotes[id] = now
	show_emote.rpc(id, which)

@rpc("authority", "call_local", "reliable")
func show_emote(id: int, which: int) -> void:
	emoted.emit(id, clampi(which, 0, Emotes.KINDS.size() - 1))

## Coins somebody puts into one of the CoinSpots. They are gone from that purse already; the host
## answers with the change.
@rpc("any_peer", "call_local", "reliable")
func submit_coins(spot: int, coins: int) -> void:
	var id := _sender()
	if _accepts(id):
		world.mission.spots.host_paid(id, spot, clampi(coins, 0, 9999))

@rpc("authority", "call_local", "unreliable_ordered", 2)
func snapshot(player_rows: PackedFloat32Array, enemy_rows: PackedFloat32Array) -> void:
	_silence = 0.0
	if world:
		world.apply_snapshot(player_rows, enemy_rows)

## Something happened in the world that everyone should see. Host only.
@rpc("authority", "call_local", "reliable")
func world_event(kind: String, data: Array) -> void:
	if world:
		world.on_event(kind, data)

## Level progress (goal text, gates, boss...). Resent to players who join midway.
@rpc("authority", "call_local", "reliable")
func mission_state(state: Dictionary) -> void:
	if world:
		world.mission.apply_state(state)

@rpc("any_peer", "call_local", "reliable")
func world_ready() -> void:
	var id := _sender()
	if _accepts(id):
		_be_patient(SILENT_LIMIT, id)
		comeback.loaded(id)
		mission_state.rpc_id(id, world.mission.state)
		world.finisher.host_greet(id)
		world.engineer.host_greet(id)
		world.mission.vote.host_greet(id)
		world.healing.host_greet(id)
		if world.twist and world.twist.has_method("host_greet"):
			world.twist.host_greet(id)       # shows a latecomer what is going on
		if world.over:
			_mission_over.rpc_id(id, _victory, not comeback.missed_end(id), world.tally.all(id))

# --- Finding games on the network ----------------------------------------------------

func start_search() -> void:
	games.clear()
	_searcher = PacketPeerUDP.new()
	_searcher.set_broadcast_enabled(true)
	if _searcher.bind(0) != OK:
		_searcher = null
	_search_timer = 0.0

func stop_search() -> void:
	if _searcher:
		_searcher.close()
		_searcher = null

func _process(delta: float) -> void:
	_listen(delta)
	if _join_timer > 0.0:
		_join_timer -= delta
		if _join_timer <= 0.0:
			_fail("No answer from that game. Check that you are on the same Wi-Fi and the address is right. The host may need to allow the game in their firewall.")
	if _asker:
		_ask_version(delta)
	if _responder:
		_answer_searches()
	if _searcher:
		_search(delta)

func _answer_searches() -> void:
	while _responder.get_available_packet_count() > 0:
		if _responder.get_packet().get_string_from_utf8() != QUERY:
			continue
		_responder.set_dest_address(_responder.get_packet_ip(), _responder.get_packet_port())
		_responder.put_packet(JSON.stringify({"name": players[1].name, "players": Bots.people().size(),
			"max": MAX_PLAYERS, "v": PROTOCOL, "phase": "lobby" if Bots.door_open() or Prologue.on() and players.size() < MAX_PLAYERS else phase, "run": mission.run if phase == "mission" else 0}).to_utf8_buffer())

func _search(delta: float) -> void:
	_search_timer -= delta
	if _search_timer <= 0.0:
		_search_timer = 1.0
		for address in _broadcast_addresses():
			_searcher.set_dest_address(address, DISCOVERY_PORT)
			_searcher.put_packet(QUERY.to_utf8_buffer())
	var changed := false
	while _searcher.get_available_packet_count() > 0:
		var info: Variant = JSON.parse_string(_searcher.get_packet().get_string_from_utf8())
		var ip := _searcher.get_packet_ip()
		if info is Dictionary and info.has_all(["name", "players", "max", "v"]) and games.size() < 20:
			# The host on this very PC answers on loopback and on its LAN address.
			if ip in lan_addresses():
				ip = "127.0.0.1"
			games[ip] = {"name": clean_name(str(info.name)), "players": int(info.players),
				"max": int(info.max), "v": int(info.v), "phase": str(info.get("phase", "lobby")), "run": Loadout._int(info.get("run"), 0, 1 << 30), "seen": Time.get_ticks_msec()}
			changed = true
	for ip in games.keys():
		if Time.get_ticks_msec() - games[ip].seen > 3500:
			games.erase(ip)
			changed = true
	if changed:
		games_changed.emit()

func _broadcast_addresses() -> Array[String]:
	var out: Array[String] = ["127.0.0.1", "255.255.255.255"]
	for ip in lan_addresses():
		out.append(ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255")
	return out

## Your own mission is still going on over there.
func is_waiting(game: Dictionary) -> bool:
	return game.get("phase") == "mission" and int(game.get("run", 0)) > 0 and int(game.run) == int(Profile.account.last_host.get("run", 0))

## This PC's home-network IPv4 addresses, ignoring VPN, container, VM and mobile data adapters.
func lan_addresses() -> Array[String]:
	var out: Array[String] = []
	for iface in IP.get_local_interfaces():
		var label: String = (str(iface.name) + str(iface.friendly)).to_lower()
		if ["docker", "br-", "veth", "virbr", "tailscale", "vethernet", "rmnet", "ccmni", "wwan"].any(func(s): return label.contains(s)):
			continue
		for ip: String in iface.addresses:
			if not "." in ip:
				continue      # IPv6 is no number
			var second := int(ip.get_slice(".", 1))
			if ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and second >= 16 and second <= 31):
				out.append(ip)
	return out
