class_name Lean
extends RefCounted
## Development only: a game without a screen skips what only a screen shows, so that many more missions fit
## into an hour. The rules, the paths and the hits stay as they are, and the same seed gives the same mission.
##   Lean.start() before the mission loads, Lean.world(world) once it stands.
##   --lean=none switches it off, --lean=paint,hud,draw,anim,looks,same chooses parts. Leaving out "looks" must
##   not change a HEAL line; leaving out "same" does, from run to run.
const ALL := ["paint", "hud", "draw", "anim", "looks", "same"]

static var parts: Array = []
static var _hooked := false

static func start() -> void:
	parts = ALL.duplicate()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lean="):
			parts = Array(arg.get_slice("=", 1).split(",")).filter(func(part): return part in ALL)
	if DisplayServer.get_name() != "headless":
		parts = []
	LevelGround.painted = not "paint" in parts
	if "draw" in parts:
		RenderingServer.render_loop_enabled = false
	if "same" in parts:
		_by_the_seed()

## Three things roll the game's dice, or set its beat, by the clock on the wall. Without them a seed is enough:
## a sound that finds a free voice (voices free up in real time), the star of a blow, which Fx.burst leaves out
## when blows come close together in real time, and the Frozen Music Box, which follows the music it hears.
## To test it, stop a run again and again for a moment (kill -STOP, -CONT): its HEAL line must stay the same.
static func _by_the_seed() -> void:
	Sound._streams = {}
	for sound in Sound.SOUNDS:
		Sound._unknown[sound] = true      # no warning about each
	if not _hooked:
		_hooked = true
		(Engine.get_main_loop() as SceneTree).physics_frame.connect(func():
			if is_instance_valid(Net.world):      # counted by the step: a blow that "began" at the end of time never gets old
				for player: Node in Net.world.players.values():
					Fx._bursts[player.name] = [1 << 60, 0]
			for deck in Sound._decks:
				if deck.playing:
					deck.stop())

static func world(the_world: Node) -> void:
	if parts.is_empty():
		return
	if "same" in parts or "looks" in parts:
		# The far islands are dressed now, not whenever a worker thread happens to be done: that rolls dice too.
		var realm: Realm = the_world.realm
		while not realm._far.is_empty():
			while not WorkerThreadPool.is_task_completed(realm._far[0][2]):
				OS.delay_usec(200)
			realm._finish_one()
		if "looks" in parts:
			realm.set_process(false)      # only windmills turn and lanterns bob there from now on
	if "hud" in parts:
		the_world.hud.hide()
		the_world.hud.process_mode = Node.PROCESS_MODE_DISABLED
	var tree := the_world.get_tree()
	if not tree.node_added.is_connected(_soon):
		tree.node_added.connect(_soon)
	for node in the_world.find_children("*", "", true, false):
		_still(node)

## A node switches its own work on when it is ready, so it is stilled just after that.
static func _soon(node: Node) -> void:
	if node is UltCut:      # it slows the world down and gives the speed back itself: it has to tick although the HUD is off
		node.process_mode = Node.PROCESS_MODE_ALWAYS
	elif _moves(node) or _shows(node):
		node.ready.connect(_still.bind(node), CONNECT_ONE_SHOT)

## No rule reads a pose: strokes, shots and hits have clocks of their own.
static func _moves(node: Node) -> bool:
	return node is Skeleton3D or node is AudioStreamPlayer3D or node is CPUParticles3D or node is AnimationPlayer or node is CharacterVisual or node is LookLife

## Butterflies, toys that wave, outlines, price tags: looks only, and none of them rolls dice while it ticks.
static func _shows(node: Node) -> bool:
	return node is LevelSky or node is EggProp or node is HiddenLine or node is CoinSpot

static func _still(node: Node) -> void:
	if _moves(node):
		if not "anim" in parts:
			return
		if node is AnimationPlayer:
			node.active = false
		elif node is CharacterVisual or node is LookLife:
			node.set_process(false)
		else:
			node.set_process_internal(false)
	elif _shows(node) and "looks" in parts:
		node.set_process(false)

## Milliseconds of processor time the game itself has used (its main thread): the clock on the wall says little
## when several tests share the processor.
static func busy() -> float:
	var file := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(file.get_line().get_slice(" ", 0)) / 1e6 if file else float(Time.get_ticks_msec())
