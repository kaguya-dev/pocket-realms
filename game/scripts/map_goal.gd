class_name MapGoal
extends Node3D
## Where the road goes on: a golden arrow over that globe while the party is somewhere else, and beside the globe
## the boss that waits there, as a small figure on a cotton reel.

const SPOT := Vector3(-2.1, 0.0, 3.42)      ## in front of the globe, to its left
const FIGURE := 1.75                        ## times its size on the shelf

var goal := {}                 ## {world, gear}, see Progress.next_goal()
var _arrow: MeshInstance3D
var _reel: MeshInstance3D
var _figure: MeshInstance3D
var _boss := ""
var _at := Vector3.ZERO
var _time := 0.0

func _init() -> void:
	var kit := LevelKit.new()
	kit.lathe([[0.0, 0.0, Color("ffd86b")], [0.62, 0.72, Color("ffc53d")], [0.6, 0.8, Color("e89a24")], [0.27, 0.8, Color("e89a24")], [0.27, 1.5, Color("ffc53d")], [0.2, 1.58, Color("ffe9a8")], [0.0, 1.6, Color("ffe9a8")]], 20)
	_arrow = kit.node(self, Vector3.ZERO, LevelKit.tinted(false, 0.0, 0.35))
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reel = LevelKit.new().lathe([[0.0, 0.0, Color("e8b06c")], [0.66, 0.0, Color("e8b06c")], [0.66, 0.09, Color("f4c78c")], [0.52, 0.12, Color("e2574c")], [0.55, 0.24, Color("e2574c")], [0.52, 0.36, Color("c9473d")], [0.66, 0.39, Color("e8b06c")], [0.66, 0.48, Color("f4c78c")], [0.0, 0.48, Color("f4c78c")]], 20).node(self)
	_figure = MeshInstance3D.new()
	add_child(_figure)
	show_goal({}, Vector3.ZERO, false)

## `at`: the middle of its place. `here`: the party stands there, so nobody has to be shown the way.
func show_goal(to: Dictionary, at: Vector3, here: bool) -> void:
	goal = to
	_at = at
	visible = not to.is_empty()
	_arrow.visible = visible and not here
	var boss: String = to.get("gear", "") if GameData.enemies().has(to.get("gear", "")) else ""
	_reel.visible = boss != ""
	_figure.visible = boss != ""
	_reel.position = at + SPOT
	_figure.position = at + SPOT + Vector3.UP * 0.48
	_figure.scale = Vector3.ONE * FIGURE
	_figure.rotation.y = 0.25
	if boss != _boss and boss != "" and DisplayServer.get_name() != "headless":
		_figure.queue_free()
		_figure = TrophyFigure.node(boss, false)
		add_child(_figure)
		_boss = boss
		show_goal(to, at, here)

func points() -> bool: return visible and _arrow.visible

## Its tip, high over the glass.
func tip() -> Vector3: return _at + Vector3.UP * (MapStop.HIGH + MapStop.radius() + 0.35)

func live(delta: float, wide: float) -> void:
	_time += delta
	if points():
		_arrow.position = tip() + Vector3.UP * 0.22 * (1.0 + sin(_time * 3.2))
		_arrow.rotation.y = _time * 1.1
		_arrow.scale = Vector3.ONE * lerpf(0.62, 1.15, clampf(wide, 0.0, 1.0))      # as easy to see from afar
