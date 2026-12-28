class_name BackdropCircus
## Behind the Wind-Up Circus: the nursery floor on which somebody has built it. A cardboard tent as big as a house, the rest of the toy
## box, and everything that is ever thrown into the air. See BackdropThings; runs on a worker thread, too.

const RED := CircusKit.RED
const CREAM := CircusKit.CREAM
const GOLD := CircusKit.GOLD
const SEA := CircusKit.TEAL
const PINK := CircusKit.PINK
const NAVY := CircusKit.NAVY

static func fill(on: BackdropThings) -> void:
	on.floor_of([Color("8a4f78"), Color("7f4870"), Color("93557c")], 9.0, 34.0, Color("5f3560"), Vector2(-20, 44), 66.0)
	on.stand(_rug(), 0.0, 40.0, 1.0)
	on.stand(_tent(), 30.0, 44.0, 9.0, -0.3)
	on.stand(_ball(RED, CREAM), -40.0, 36.0, 7.0, 0.4, Vector3(0.3, 0, 0.2), 7.0)
	on.stand(_drum(), -58.0, 46.0, 8.0, 0.3)
	on.stand(BackdropThings.trunk(), 60.0, 36.0, 4.2, -0.5)
	if on.back.more():
		on.stand(_ball(SEA, GOLD), 6.0, 32.0, 4.4, 0.9, Vector3(0, 0, 0.4), 4.4)
		on.stand(BackdropThings.hat_box(NAVY, GOLD), -20.0, 46.0, 5.0, 0.2)
		on.stand(_top_hat(), -21.0, 46.0, 4.6, 0.5, Vector3.ZERO, 9.4)
		for i in 5: on.stand(_club([RED, SEA, GOLD, PINK, NAVY][i]), -6.0 + i * 4.6, 56.0 + 2.0 * (i % 2), 9.0, 0.0, Vector3(0, 0, 0.12 * (i - 2)))
		on.stand(_ball(PINK, CREAM), 50.0, 54.0, 5.6, 0.2, Vector3(0.5, 0, 0), 5.6)
		on.stand(_popcorn(), -36.0, 58.0, 8.0, 0.2)
	on.drift([BackdropThings.balloon(RED, GOLD), _ball(SEA, CREAM), _hoop(GOLD), BackdropThings.balloon(SEA, PINK), _club(RED), _top_hat()], 15, Vector2(1.7, 2.7), 0.5)
	on.scatter([_ball(PINK, CREAM), BackdropThings.star(GOLD), _hoop(RED), BackdropThings.button(SEA), _club(NAVY), BackdropThings.star(PINK)], Vector2(0.65, 1.1), 0.8)

## The round carpet in the middle of the room: wedges, like a ring for giants.
static func _rug() -> Array:
	return BackdropThings.kit("c_rug", func(k: LevelKit):
		k.lathe([[52.0, 0.12, GOLD], [49.0, 0.14, CircusKit.stripes(Color("b8566a"), Color("d9b48a"), 36, 2)], [16.0, 0.16, GOLD], [14.5, 0.18, Color("5a5f9e")], [0.0, 0.2, Color("5a5f9e")]], 36, Vector3.ZERO, Vector3(1, 1, 0.42)))

static func _tent() -> Array:
	return BackdropThings.kit("c_tent", func(k: LevelKit):
		var wall := CircusKit.stripes(RED, CREAM, 16)
		k.lathe([[2.45, 0.0, wall], [2.3, 1.75, wall]], 16)
		CircusKit.roof(k, 2.65, 1.85, 2.1, RED, CREAM)
		CircusKit.roof(k, 0.75, 3.5, 0.9, NAVY, GOLD, Vector3.ZERO, 12, 1)
		CircusKit.pennant(k, 1.0, GOLD, Vector3(0, 4.3, 0), 1.6)
		k.box(Vector3(1.3, 1.6, 0.2), Vector3(0, 0.8, 2.3), Color("4a2a4a"), 0.02))

static func _ball(one: Color, two: Color) -> Array:
	return BackdropThings.kit("c_ball" + one.to_html() + two.to_html(), func(k: LevelKit): CircusKit.play_ball(k, 1.0, Vector3.ZERO, one, two, 18))

static func _drum() -> Array: return BackdropThings.kit("c_drum", func(k: LevelKit): CircusKit.pedestal(k, 1.2, 1.1, Vector3.ZERO, SEA, CREAM, 18))
static func _club(color: Color) -> Array: return BackdropThings.kit("c_club" + color.to_html(), func(k: LevelKit): CircusKit.club(k, 1.6, color, Vector3(0, -0.2, 0)))
static func _popcorn() -> Array: return BackdropThings.kit("c_popcorn", func(k: LevelKit): CircusKit.popcorn(k, 1.6, 1.5))

static func _top_hat() -> Array:
	return BackdropThings.kit("c_top_hat", func(k: LevelKit):
		var cloth := Color("4a3866")
		k.lathe([[1.0, 0.0, cloth], [1.0, 0.1, cloth.lightened(0.15)], [0.62, 0.14, RED], [0.6, 0.42, cloth], [0.68, 1.3, cloth.lightened(0.12)], [0.0, 1.32, cloth.lightened(0.12)]], 18))

static func _hoop(color: Color) -> Array:
	return BackdropThings.kit("c_hoop" + color.to_html(), func(k: LevelKit):
		for i in 16:
			var a := TAU * i / 16.0
			k.at(Vector3(sin(a), cos(a), 0), Basis(Vector3.BACK, -a)).box(Vector3(0.44, 0.17, 0.17), Vector3.ZERO, color if i % 2 else CREAM, 0.03)
		k.at(Vector3.ZERO))
