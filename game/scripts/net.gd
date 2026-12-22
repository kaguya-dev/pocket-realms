extends Node
## LAN multiplayer: hosting, joining, finding games, and every RPC in the game.
##
## The host owns enemies, damage and health. Each player owns their own movement, so it
## feels instant, and reports it to the host. The host sends everyone a full snapshot
## 30 times a second, so a late joiner is up to date after a single packet.

signal players_changed
signal games_changed
signal join_failed(reason: String)
signal notice(text: String)

const PORT := 24565
const DISCOVERY_PORT := 24566
const PROTOCOL := 1
const MAX_PLAYERS := 4
const QUERY := "POCKET_REALMS?"
const JOIN_TIMEOUT := 6.0

var players := {}            ## peer id -> {name, hero, slot}
var games := {}              ## ip -> {name, players, max, v, seen}
var world: Node = null       ## the running World, or null
var active := false
var last_message := ""       ## shown by the menu after a disconnect
var my_name := "Player"
var my_hero := 0

var _responder: PacketPeerUDP   # host: answers searches
var _searcher: PacketPeerUDP    # menu: searches
var _search_timer := 0.0
var _join_timer := 0.0

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail("Couldn't reach that game."))
	multiplayer.server_disconnected.connect(func(): leave("The host closed the game."))
	multiplayer.peer_disconnected.connect(_on_peer_left)

## Desktops slow hidden windows down to about 1 frame per second through vsync. The host runs
## the game for everyone, so it must keep its pace while the window is in the background.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_background(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_background(false)

func set_background(on: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if on else DisplayServer.VSYNC_ENABLED)
	Engine.max_fps = 60 if on else 120

func is_host() -> bool:
	return active and multiplayer.is_server()

func my_id() -> int:
	return multiplayer.get_unique_id() if active else 0

# --- Hosting and joining -------------------------------------------------------------

func host() -> String:
	var peer := ENetMultiplayerPeer.new()
	# A few spare connections, so a fifth player gets a proper "game is full" message.
	if peer.create_server(PORT, MAX_PLAYERS + 3) != OK:
		return "Couldn't host: port %d is already in use on this PC." % PORT
	stop_search()
	multiplayer.multiplayer_peer = peer
	active = true
	players = {1: {"name": clean_name(my_name), "hero": my_hero, "slot": 0}}
	_responder = PacketPeerUDP.new()
	if _responder.bind(DISCOVERY_PORT) != OK:
		_responder = null
		push_warning("Discovery port busy; friends must join by IP.")
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	return ""

func join(ip: String) -> void:
	ip = ip.strip_edges()
	if not ip.is_valid_ip_address():
		join_failed.emit("That isn't a valid IP address. It should look like 192.168.1.30")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT) != OK:
		join_failed.emit("Couldn't start the connection.")
		return
	multiplayer.multiplayer_peer = peer
	_join_timer = JOIN_TIMEOUT

func leave(message := "") -> void:
	_close()
	last_message = message
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _close() -> void:
	active = false
	_join_timer = 0.0
	players = {}
	if _responder:
		_responder.close()
		_responder = null
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func _fail(reason: String) -> void:
	_close()
	join_failed.emit(reason)

func _on_connected() -> void:
	_register.rpc_id(1, PROTOCOL, my_name, my_hero)

func _on_peer_left(id: int) -> void:
	if is_host() and players.has(id):
		var who: String = players[id].name
		players.erase(id)
		_sync_players.rpc(players)
		_notice.rpc(who + " left")

static func clean_name(text: String) -> String:
	var out := ""
	for c in text.strip_edges().left(16):
		if c.unicode_at(0) >= 32:
			out += c
	return out if out != "" else "Player"

@rpc("any_peer", "call_remote", "reliable")
func _register(version: int, player_name: String, hero: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or players.has(id):
		return
	if version != PROTOCOL:
		_reject.rpc_id(id, "Your game version is different from the host's.")
		return
	if players.size() >= MAX_PLAYERS:
		_reject.rpc_id(id, "That game is full.")
		return
	var used := players.values().map(func(p): return p.slot)
	var slot := 0
	while slot in used:
		slot += 1
	var who := clean_name(player_name)
	players[id] = {"name": who, "hero": clampi(hero, 0, GameData.heroes().size() - 1), "slot": slot}
	_sync_players.rpc(players)
	_notice.rpc(who + " joined")

@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void:
	_fail(reason)

@rpc("authority", "call_local", "reliable")
func _sync_players(list: Dictionary) -> void:
	players = list
	if not active:
		active = true
		_join_timer = 0.0
		stop_search()
		get_tree().change_scene_to_file("res://scenes/world.tscn")
	players_changed.emit()

@rpc("authority", "call_local", "reliable")
func _notice(text: String) -> void:
	notice.emit(text)

# --- Gameplay messages ---------------------------------------------------------------

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else my_id()

## Only registered players may talk to the host's world.
func _accepts(id: int) -> bool:
	return is_host() and world != null and players.has(id)

@rpc("any_peer", "call_local", "unreliable_ordered", 1)
func submit_state(pos: Vector3, yaw: float, state: int) -> void:
	var id := _sender()
	if _accepts(id) and pos.is_finite() and is_finite(yaw):
		world.host_player_state(id, pos, yaw, clampi(state, 0, 3))

@rpc("any_peer", "call_local", "reliable")
func submit_attack(step: int, pos: Vector3, yaw: float) -> void:
	var id := _sender()
	if _accepts(id) and pos.is_finite() and is_finite(yaw):
		world.host_attack(id, clampi(step, 0, GameData.combat().combo.size() - 1), pos, yaw)

@rpc("any_peer", "call_local", "reliable")
func submit_fell() -> void:
	var id := _sender()
	if _accepts(id):
		world.host_fell(id)

@rpc("authority", "call_local", "unreliable_ordered", 2)
func snapshot(player_rows: Array, enemy_rows: Array) -> void:
	if world:
		world.apply_snapshot(player_rows, enemy_rows)

@rpc("authority", "call_local", "reliable")
func attack_started(id: int, step: int) -> void:
	if world:
		world.on_attack_started(id, step)

@rpc("authority", "call_local", "reliable")
func enemy_hit(enemy_id: int, damage: int, attacker: int, heavy: bool, killed: bool) -> void:
	if world:
		world.on_enemy_hit(enemy_id, damage, attacker, heavy, killed)

@rpc("authority", "call_local", "reliable")
func player_hurt(id: int, damage: int) -> void:
	if world:
		world.on_player_hurt(id, damage)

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
	if _join_timer > 0.0:
		_join_timer -= delta
		if _join_timer <= 0.0:
			_fail("No answer from that game. Check the IP and the host's firewall.")
	if _responder:
		_answer_searches()
	if _searcher:
		_search(delta)

func _answer_searches() -> void:
	while _responder.get_available_packet_count() > 0:
		if _responder.get_packet().get_string_from_utf8() != QUERY:
			continue
		_responder.set_dest_address(_responder.get_packet_ip(), _responder.get_packet_port())
		_responder.put_packet(JSON.stringify({"name": players[1].name, "players": players.size(),
			"max": MAX_PLAYERS, "v": PROTOCOL}).to_utf8_buffer())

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
				"max": int(info.max), "v": int(info.v), "seen": Time.get_ticks_msec()}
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

## This PC's home-network IPv4 addresses, ignoring VPN, container and VM adapters.
func lan_addresses() -> Array[String]:
	var out: Array[String] = []
	for iface in IP.get_local_interfaces():
		var label: String = (str(iface.name) + str(iface.friendly)).to_lower()
		if ["docker", "br-", "veth", "virbr", "tailscale", "vethernet"].any(func(s): return label.contains(s)):
			continue
		for ip: String in iface.addresses:
			var second := int(ip.get_slice(".", 1))
			if ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and second >= 16 and second <= 31):
				out.append(ip)
	return out
