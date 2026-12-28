class_name BossFinale
## What makes the last boss of a world a great one: a wider floor, a fourth phase with a move of its own, and wilder
## music for it. Numbers: data/progress.json, "great". Every boss script has `arena`, `marks`, `phase` and `finale`.
## In the finale `phase` stays at 2, so the moves everybody knows by then get no faster; only the list is a new one.

const GOLD := Color("ffd23f")
const PAUSE := 3.0           ## seconds before the finale begins: time to stand up and look

## Before the boss is built, on every PC.
static func prepare(boss: Node, kind: String) -> void:
	if Progress.is_a_great_one(kind):
		boss.arena = float(Progress.great().floor)
		boss.marks = Progress.great().marks

## How many phases are behind it.
static func step(boss: Node) -> int: return boss.phase + int(boss.finale)

static func climb(boss: Node) -> void:
	boss.finale = boss.phase == 2
	boss.phase = mini(boss.phase + 1, 2)

## Host: has it lost enough for the next phase? One big hit can't skip one.
static func is_due(boss: Enemy) -> bool:
	var next := step(boss)
	if next >= boss.marks.size() or boss.hp > boss.max_hp * boss.marks[next]:
		return false
	boss.hp = boss.max_hp * boss.marks[next]
	return true

## How wild its music is, 0 to 1: more with every phase, all of it in the last one.
static func heat(boss: Enemy) -> float:
	var marks: Array = boss.get("marks") if boss.get("marks") else [0.66, 0.33]
	var behind := marks.filter(func(m): return boss.hp <= boss.max_hp * m + 0.5).size()
	return 0.0 if behind == 0 else lerpf(0.6, 1.0, (behind - 1.0) / (marks.size() - 1.0))

## Everyone: the last phase opens with more than the others did.
static func show(world: Node, boss: Enemy, number: int) -> void:
	if number < 3:
		return
	for i in 3:
		Fx.ring(world, boss.global_position, 6.0 + i * 5.0, GOLD)
	Fx.star(world, world.bent(boss.global_position) + Vector3.UP * 3.0, 17.0, GOLD)
	Fx.dust(world, boss.global_position, Color("fff0d2"), 30, 1.1)
	world.camera.shake(0.6)
