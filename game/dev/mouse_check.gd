extends Node
## Development only: in a mission, a click anywhere on the screen must reach the toy, whatever is shown there.
##   tools/run --headless res://dev/mouse_check.tscn -- --autopilot=none --port=40480

var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data.wins = 0             # with the help card
	Net.host()
	await wait(0.5)
	Net.start_mission(0)
	while Net.world == null or not Net.world.mission._running or not Net.world.local_player():
		await get_tree().process_frame
	await wait(2.0)
	var hud: Hud = Net.world.hud
	for i in 3:
		hud._show_card(Loot.make("ruler_greatsword", i, 3))
		hud.toast("A runaway piggy bank! Catch it!")
	hud.show_last_words("Tick, tock.", "The Grand Winder")
	await wait(1.7)
	var bad := _in_the_way(hud.root)
	ok(bad.is_empty(), "nothing on the display takes clicks%s" % ("" if bad.is_empty() else ": " + ", ".join(bad)))
	var seen := [0]
	var ear := Ear.new()
	ear.heard = seen
	add_child(ear)
	var size := get_viewport().get_visible_rect().size
	var many := 0
	for x in 16:
		for y in 9:
			for down in [true, false]:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = down
				click.position = size * Vector2(x + 0.5, y + 0.5) / Vector2(16, 9)
				click.global_position = click.position
				get_viewport().push_input(click, true)
			many += 1
	ok(seen[0] == many, "%d of %d clicks across the screen arrive" % [seen[0], many])
	print("MOUSE CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _in_the_way(node: Node) -> Array:
	var out := []
	for child in node.get_children():
		if child is Control and not child.is_visible_in_tree():
			continue
		if child is Control and child.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out.append("%s %s" % [child.get_class(), child.get_global_rect()])
		out += _in_the_way(child)
	return out

class Ear extends Node:
	var heard: Array
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			heard[0] += 1
