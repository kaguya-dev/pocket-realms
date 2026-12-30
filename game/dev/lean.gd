class_name Lean
extends RefCounted
## Development only: a game without a screen skips what only a screen shows, so that many more missions fit
## into an hour. The rules, the paths and the hits stay as they are.
##   Lean.start() before the mission loads, Lean.world(world) once it stands.
##   --lean=none switches it off, --lean=paint,hud,draw,anim chooses parts.
const ALL := ["paint", "hud", "draw", "anim"]

static var parts: Array = []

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

static func world(the_world: Node) -> void:
	if "hud" in parts:
		the_world.hud.hide()
		the_world.hud.process_mode = Node.PROCESS_MODE_DISABLED
	if "anim" in parts:
		var tree := the_world.get_tree()
		if not tree.node_added.is_connected(_soon):
			tree.node_added.connect(_soon)
		for node in the_world.find_children("*", "", true, false):
			_still(node)

## A node switches its own work on when it is ready, so it is stilled just after that.
static func _soon(node: Node) -> void:
	if node is UltCut:      # it slows the world down and gives the speed back itself: it has to tick although the HUD is off
		node.process_mode = Node.PROCESS_MODE_ALWAYS
	elif node is Skeleton3D or node is AudioStreamPlayer3D or node is CPUParticles3D or node is AnimationPlayer or node is CharacterVisual or node is LookLife:
		node.ready.connect(_still.bind(node), CONNECT_ONE_SHOT)

## No rule reads a pose: strokes, shots and hits have clocks of their own.
static func _still(node: Node) -> void:
	if node is Skeleton3D or node is AudioStreamPlayer3D or node is CPUParticles3D:
		node.set_process_internal(false)
	elif node is AnimationPlayer:
		node.active = false
	elif node is CharacterVisual or node is LookLife:
		node.set_process(false)

## Milliseconds of processor time the game itself has used (its main thread): the clock on the wall says little
## when several tests share the processor.
static func busy() -> float:
	var file := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(file.get_line().get_slice(" ", 0)) / 1e6 if file else float(Time.get_ticks_msec())
