class_name LobbyDuck
extends Node3D
## The rubber duck on the window sill. Tell it your problem: it looks at your toy and says what it
## would do. It is right quite often.

const PLACE := Vector3(-4.55, 1.35, -7.1)      ## see LobbyStage
const YELLOW := Color("ffd23f")
const SPEAKS := 7.0

var _time := 0.0
var _hop := 0.0
var _last := -1
var _paper: Control

## What it says when there is nothing to do.
const WISE := ["Explain it to me slowly. Start at the beginning.", "Roll through the red circles, not away from them.", "Stand still beside things that look important.",
	"Two of you wind a friend up faster.", "The last blow of a combo hits the hardest.", "Sometimes the answer is behind the big thing.", "Quack."]

func _ready() -> void:
	position = PLACE
	Inked.put(self, "bench_duck", func(kit: LevelKit):
		kit.ball(0.46, Vector3(0, 0.34, 0), YELLOW, 18, Vector3(1.0, 0.74, 1.25))
		kit.at(Vector3(0, 0.5, -0.52), Basis(Vector3.RIGHT, 0.7)).ball(0.16, Vector3.ZERO, YELLOW, 10, Vector3(1, 0.7, 1.4)).at(Vector3.ZERO)
		kit.ball(0.34, Vector3(0, 0.88, 0.22), YELLOW, 18)
		kit.ball(0.15, Vector3(0, 0.80, 0.55), Color("ff8a3d"), 12, Vector3(1.15, 0.4, 1.0)).ball(0.12, Vector3(0, 0.74, 0.52), Color("e8702c"), 10, Vector3(1.1, 0.35, 1.0))
		for side: float in [-1.0, 1.0]:
			kit.ball(0.055, Vector3(side * 0.16, 0.96, 0.50), UiKit.INK, 10, Vector3(0.9, 1.2, 0.5)).ball(0.018, Vector3(side * 0.16 + 0.015, 0.99, 0.53), Color.WHITE, 6)
			kit.ball(0.22, Vector3(side * 0.42, 0.40, -0.05), YELLOW.lightened(0.18), 12, Vector3(0.4, 0.7, 1.25)), Vector3.ZERO, 0.028)
	rotation.y = 0.3

func _process(delta: float) -> void:
	_time += delta
	_hop = maxf(_hop - delta * 2.2, 0.0)
	position.y = PLACE.y + sin(_hop * PI) * 0.3
	rotation.z = sin(_time * 0.9) * 0.04

## The most useful thing it can see: [text, ...numbers].
func advice() -> Array:
	var points := Profile.talent_points_free()
	if points > 0:
		return ["You have %d free points. The Build page would like to meet them.", points] if points > 1 else ["You have a free point. The Build page would like to meet it."]
	if not Profile.paths_waiting().is_empty():
		return ["A path is waiting on the Build page. Pick the one that sounds like you."]
	if LobbyItems.slots_to_improve() > 0:
		return ["Something in your bag is stronger than what you wear. Look at Gear."]
	if Profile.data.bag.size() >= Profile.bag_size() - 4:
		return ["Your bag is nearly full. The shop takes old things."]
	_last = (_last + 1) % WISE.size()
	return [WISE[_last]]

func talk(on: Control) -> void:
	_hop = 1.0
	Stickers.find("r_duck")
	if is_instance_valid(_paper):
		_paper.queue_free()
	var words := advice()
	var paper := LobbyKit.paper(LobbyKit.PAPER, 12)
	var text := LobbyKit.wrapped(UiKit.label(LobbyKit.t(words[0]) % words.slice(1) if words.size() > 1 else words[0], 18))
	text.custom_minimum_size.x = 270
	paper.add_child(text)
	LobbyKit.ignore_mouse(paper)
	on.add_child(paper)
	paper.reset_size()
	_paper = paper
	var box := on_screen(get_viewport().get_camera_3d())
	paper.position = (Vector2(box.get_center().x - 60.0, box.position.y - paper.size.y - 12.0) - on.global_position).clamp(Vector2(96, 90), on.size - paper.size)
	UiKit.pop_in(paper)
	var tw := paper.create_tween()
	tw.tween_interval(SPEAKS)
	tw.tween_property(paper, "modulate:a", 0.0, 0.4)
	tw.tween_callback(paper.queue_free)

func on_screen(cam: Camera3D) -> Rect2:
	var foot := cam.unproject_position(PLACE)
	var tall := foot.distance_to(cam.unproject_position(PLACE + Vector3.UP * 1.25))
	return Rect2(foot - Vector2(tall * 0.5, tall), Vector2.ONE * tall)
