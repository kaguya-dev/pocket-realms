extends "res://scripts/future_boss_look.gd"
## DJ Jukes: a jukebox with an arch of light, headphones, two loud speakers and a record in each hand.

const WALNUT := Color("8a4fd0")
const FRONT := Color("ffb648")

func _build_box() -> void:
	phases = [Color("ffd23f"), Color("46e8f0"), Color("ff4fd0")]
	piece("cabinet", root, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		var turned := Basis(Vector3.UP, -PI / 2)      # slabs are cut from the side; this one from the front
		plastic.at(Vector3.ZERO, turned)
		slab(plastic, _arch(1.62, 0.7), -0.95, 0.85, WALNUT, WALNUT.darkened(0.1))
		slab(plastic, _arch(1.3, 0.8), 0.8, 1.0, FRONT, FRONT)
		plastic.at(Vector3.ZERO)
		# Tubes of light follow the arch.
		for wide: float in [1.46, 1.74]:
			var line := _arch(wide, 0.85)
			for i in line.size() - 1:
				var a: Vector2 = line[i]
				var b: Vector2 = line[i + 1]
				var mid := (a + b) / 2.0
				light.at(Vector3(mid.x, mid.y, 0.95 if wide < 1.6 else 0.2), Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x))).box(Vector3(a.distance_to(b) + 0.06, 0.17, 0.2), Vector3.ZERO, Color.WHITE, 0.05)
		light.at(Vector3.ZERO)
		# Speakers below, with rings that glow.
		for x: float in [-0.66, 0.66]:
			plastic.at(Vector3(x, 1.5, 0.98), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.62, 0.0, CREAM], [0.6, 0.14, CREAM], [0.5, 0.14, DARK], [0.22, 0.02, DARK], [0.2, 0.1, HOT], [0.0, 0.16, HOT]], 20)
			light.at(Vector3(x, 1.5, 1.12), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.5, -0.04, Color.WHITE], [0.56, 0.02, Color.WHITE], [0.5, 0.06, Color.WHITE]], 20)
		plastic.at(Vector3.ZERO)
		light.at(Vector3.ZERO)
		plastic.box(Vector3(2.5, 0.16, 0.3), Vector3(0, 2.24, 1.0), DARK, 0.05)
		for i in 7:
			plastic.box(Vector3(0.24, 0.12, 0.2), Vector3((i - 3) * 0.33, 2.33, 1.05), [YELLOW, CYAN, HOT][i % 3], 0.04)
		plastic.box(Vector3(2.4, 1.32, 0.12), Vector3(0, 3.18, 1.0), DARK, 0.05))
	# Headphones, of course.
	piece("phones", root, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		var last := Vector2(1.78, 3.9)
		for i in 13:
			var a := i * PI / 12
			var at := Vector2(cos(a) * 1.92, 3.9 + sin(a) * 1.8)
			if i > 0:
				plastic.at(Vector3((at.x + last.x) / 2.0, (at.y + last.y) / 2.0, -0.15), Basis(Vector3.BACK, atan2(at.y - last.y, at.x - last.x))).box(Vector3(at.distance_to(last) + 0.1, 0.24, 0.55), Vector3.ZERO, DARK, 0.08)
			last = at
		for side: float in [-1.0, 1.0]:
			plastic.at(Vector3(side * 1.72, 3.6, -0.1), Basis(Vector3.BACK, -side * PI / 2)).lathe([[0.0, 0.0, RUBBER], [0.8, 0.0, RUBBER], [0.86, 0.2, RUBBER], [0.72, 0.3, HOT], [0.62, 0.52, HOT], [0.0, 0.56, HOT]], 20)
			light.at(Vector3(side * 1.72, 3.6, -0.1), Basis(Vector3.BACK, -side * PI / 2)).lathe([[0.3, 0.52, Color.WHITE], [0.42, 0.6, Color.WHITE], [0.3, 0.62, Color.WHITE]], 16)
		plastic.at(Vector3.ZERO)
		light.at(Vector3.ZERO))
	_stick = piece("arm", root, Vector3(0.95, 2.4, 1.15), func(plastic: LevelKit, _light: LevelKit):
		plastic.post(0.06, 0.5, Vector3.ZERO, CREAM, 8)
		plastic.ball(0.13, Vector3(0, 0.52, 0), YELLOW, 10))

## Up one side, around the top and down the other, as (x, y).
func _arch(wide: float, foot: float) -> Array:
	var line := [Vector2(wide, foot)]
	for i in 13:
		var a := i * PI / 12
		line.append(Vector2(cos(a) * wide, 3.55 + sin(a) * wide * 0.92))
	line.append(Vector2(-wide, foot))
	return line

func _build_screens() -> void:
	_add_screens(Vector2(2.2, 1.18), Vector3(0, 3.18, 1.075), 0.0, Vector2(1.7, 0.45), Vector3(0, 4.28, 1.12), -0.35)

func _boot(plastic: LevelKit, light: LevelKit) -> void:
	plastic.box(Vector3(1.1, 0.5, 1.7), Vector3(0, 0.36, 0.14), HOT, 0.16)
	plastic.box(Vector3(1.2, 0.22, 1.85), Vector3(0, 0.12, 0.12), CREAM, 0.07)
	plastic.box(Vector3(0.55, 0.55, 0.55), Vector3(0, 0.72, -0.1), DARK, 0.1)
	light.box(Vector3(0.12, 0.3, 1.1), Vector3(0.56, 0.4, 0.1), Color.WHITE, 0.03)
	light.box(Vector3(0.12, 0.3, 1.1), Vector3(-0.56, 0.4, 0.1), Color.WHITE, 0.03)

## A glove that holds up a record.
func _fist(plastic: LevelKit, light: LevelKit, side: float) -> void:
	var up := Basis(Vector3.RIGHT, PI / 2)
	plastic.at(Vector3(0, 0.25, 0.5), up).lathe([[0.0, 0.0, DARK], [1.12, 0.0, DARK], [1.14, 0.07, RUBBER], [1.12, 0.14, DARK], [0.86, 0.15, RUBBER], [0.84, 0.13, DARK], [0.62, 0.15, RUBBER], [0.6, 0.13, DARK], [0.4, 0.15, FRONT], [0.08, 0.15, CREAM], [0.0, 0.16, CREAM]], 28)
	light.at(Vector3(0, 0.25, 0.5), up).lathe([[0.34, 0.14, Color.WHITE], [0.4, 0.18, Color.WHITE], [0.3, 0.17, Color.WHITE]], 20)
	plastic.at(Vector3.ZERO).box(Vector3(0.95, 0.8, 0.7), Vector3(0, -0.05, 0.0), CREAM, 0.24)
	for i in 3:
		plastic.box(Vector3(0.26, 0.56, 0.3), Vector3(-0.3 + i * 0.3, 0.0, 0.66), CREAM, 0.11)
	plastic.box(Vector3(0.3, 0.3, 0.6), Vector3(-side * 0.55, -0.1, 0.2), CREAM, 0.12)
	_cuff(plastic, light, WALNUT)
