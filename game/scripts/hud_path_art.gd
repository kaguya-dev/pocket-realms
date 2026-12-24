class_name HudPathArt
extends HudPerkArt
## Drawings for the class paths ("path_...") and for every number on the Totals page ("stat_...").

const SKY := Color("6fc3ff")
const FIRE := Color("ff8a3d")
const PALE := Color("fff0a0")
const RED := Color("e8433f")
const VIOLET := Color("a77bff")

## Which drawing stands for a number, when it isn't one of its own.
const STATS := {"power": "perk_might", "max_hp": "perk_vigor", "speed": "perk_light_feet", "crit": "perk_finisher", "haste": "perk_tempo", "lifesteal": "perk_mending",
	"focus": "perk_handy", "cooldown": "whirl", "gold_find": "gold", "luck": "perk_lucky_star", "dodge": "perk_quick_roll", "range": "perk_long_springs", "healing": "perk_soothing", "ult": "perk_warm_up"}

static func of_stat(stat: String) -> String: return STATS.get(stat, "stat_" + stat)

# --- Numbers --------------------------------------------------------------------------

func _draw_stat_phys() -> void:
	_draw_class_brawler()

func _draw_stat_magic() -> void:
	_draw_class_tinker()

func _draw_stat_armor() -> void:
	_shield(0, 0, 1.0, Color("3f8fd8"))

func _draw_stat_ward() -> void:
	_solid(_soft([Vector2(-0.7, -0.72), Vector2(0, -0.86), Vector2(0.7, -0.72), Vector2(0.7, 0.05), Vector2(0.42, 0.6), Vector2(0, 0.94), Vector2(-0.42, 0.6), Vector2(-0.7, 0.05)]), VIOLET)
	_solid(HudArt.wavy(Vector2(0, -0.06), 0.5, 5, 0.48, true), PALE, 0.07, 0.0)

# --- Pieces ---------------------------------------------------------------------------

func _sword(x: float, y: float, s: float, turn: float, blade := STEEL) -> void:
	var t := Transform2D(turn, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * PackedVector2Array([Vector2(-0.16, 0.34), Vector2(-0.16, -0.76), Vector2(0, -1.0), Vector2(0.16, -0.76), Vector2(0.16, 0.34)]), blade)
	_solid(t * _box(-0.1, 0.44, 0.2, 0.46), WOOD, 0.08, 0.0)
	_solid(t * _box(-0.4, 0.28, 0.8, 0.2), BRASS, 0.08, 0.05)

func _crown(x: float, y: float, s: float, color := BRASS) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * PackedVector2Array([Vector2(-0.86, -0.5), Vector2(-0.42, -0.02), Vector2(0, -0.76), Vector2(0.42, -0.02), Vector2(0.86, -0.5), Vector2(0.66, 0.6), Vector2(-0.66, 0.6)]), color)
	_flat(t * _oval(0, 0.26, 0.15), RUBY)

func _wings(y: float, color := CREAM) -> void:
	for side: float in [-1.0, 1.0]:
		_solid(_soft([Vector2(side * 0.2, y), Vector2(side * 0.6, y - 0.56), Vector2(side * 1.0, y - 0.5), Vector2(side * 0.92, y - 0.04), Vector2(side * 0.7, y + 0.26), Vector2(side * 0.3, y + 0.34)]), color)
		_stroke([Vector2(side * 0.5, y - 0.06), Vector2(side * 0.8, y - 0.24)], 0.06, INK, 0.0)

func _hammer(x: float, y: float, s: float, turn: float, head: Color) -> void:
	var t := Transform2D(turn, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * _box(-0.12, -0.3, 0.24, 1.3), WOOD)
	_solid(t * _box(-0.64, -0.82, 1.28, 0.66, 0.1), head)

func _hat(x: float, y: float, s: float, color: Color) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * _box(-0.46, -0.7, 0.92, 1.0, 0.08), color)
	_flat(t * _box(-0.46, -0.02, 0.92, 0.2, 0.01), BRASS)
	_solid(t * _oval(0, 0.36, 0.86, 0.18), color, 0.08, 0.04)

func _cog(x: float, y: float, r: float, color: Color) -> void:
	var out := PackedVector2Array()
	for i in 8:
		for k in [[-0.27, 0.7], [-0.17, 1.0], [0.17, 1.0], [0.27, 0.7]]:
			out.append(Vector2(x, y) + Vector2.from_angle(TAU * i / 8.0 + k[0]) * k[1] * r)
	_solid(out, color)
	_flat(_oval(x, y, r * 0.32), INK)

# --- Tin Guard ------------------------------------------------------------------------

func _draw_path_paladin() -> void:
	_burst(0, -0.1, 0.94, PALE)
	_sword(0, 0.02, 0.86, 0.0, VIOLET.lightened(0.45))

func _draw_path_bulwark() -> void:
	for row in 3:
		for i in 2 + row % 2:
			_solid(_box(-0.86 + i * (0.88 if row % 2 == 0 else 0.6), -0.5 + row * 0.46, 0.84 if row % 2 == 0 else 0.56, 0.42, 0.05), [TIN, STEEL, TIN][row], 0.07, 0.07)
	for x: float in [-0.86, -0.22, 0.42]:
		_solid(_box(x, -0.92, 0.42, 0.4, 0.04), STEEL, 0.07, 0.05)

func _draw_path_captain() -> void:
	_stroke([Vector2(-0.6, 0.9), Vector2(-0.6, -0.86)], 0.13, WOOD)
	var flag := _soft([Vector2(-0.54, -0.8), Vector2(0.1, -0.9), Vector2(0.9, -0.68), Vector2(0.72, -0.24), Vector2(0.9, 0.24), Vector2(0.1, 0.04), Vector2(-0.54, 0.2)])
	_solid(flag, Color("3f8fd8"))
	_solid(HudArt.wavy(Vector2(0.14, -0.32), 0.36, 5, 0.48, true), BRASS, 0.07, 0.0)

func _draw_path_juggernaut() -> void:
	_solid(_soft([Vector2(-0.7, 0.1), Vector2(-0.6, -0.6), Vector2(0, -0.86), Vector2(0.6, -0.6), Vector2(0.7, 0.1), Vector2(0.56, 0.72), Vector2(-0.56, 0.72)]), TIN)
	_flat(_box(-0.5, -0.2, 1.0, 0.2, 0.05), INK)
	for i in 3:
		_flat(_box(-0.26 + i * 0.22, 0.2, 0.09, 0.36, 0.02), INK)
	for side: float in [-1.0, 1.0]:
		_solid(_soft([Vector2(side * 0.6, -0.3), Vector2(side * 0.94, -0.44), Vector2(side * 0.96, -0.92), Vector2(side * 0.74, -0.7), Vector2(side * 0.54, -0.62)]), CREAM)

func _draw_path_last_wall() -> void:
	_shield(0, 0.06, 1.0, RED)
	_stroke([Vector2(0.16, -0.62), Vector2(-0.14, -0.2), Vector2(0.14, 0.08), Vector2(-0.06, 0.44)], 0.1, INK, 0.0)
	_solid(_oval(0.56, 0.52, 0.36), CREAM, 0.08, 0.0)
	_stroke([Vector2(0.56, 0.3), Vector2(0.56, 0.54), Vector2(0.72, 0.62)], 0.08, INK, 0.0)

func _draw_path_conqueror() -> void:
	_sword(-0.04, 0.12, 1.04, 0.86)
	_sword(0.04, 0.12, 1.04, -0.86)
	_crown(0, -0.6, 0.42)

# --- Spring Brawler -------------------------------------------------------------------

func _draw_path_berserker() -> void:
	_solid(_soft([Vector2(-0.7, 0.2), Vector2(-0.5, -0.5), Vector2(-0.24, -0.96), Vector2(0.0, -0.6), Vector2(0.34, -0.98), Vector2(0.52, -0.4), Vector2(0.72, 0.2), Vector2(0, 0.6)]), FIRE)
	_solid(_soft([Vector2(-0.6, 0.0), Vector2(0, -0.34), Vector2(0.6, 0.0), Vector2(0.5, 0.64), Vector2(0, 0.88), Vector2(-0.5, 0.64)]), RED)
	for side: float in [-1.0, 1.0]:
		_flat(PackedVector2Array([Vector2(side * 0.1, 0.22), Vector2(side * 0.46, 0.02), Vector2(side * 0.4, 0.32)]), CREAM)
	_flat(_box(-0.26, 0.48, 0.52, 0.16, 0.04), CREAM)

func _draw_path_crusher() -> void:
	_hammer(0.06, -0.16, 0.8, 0.5, TIN)
	for rock in [[-0.62, 0.72, 0.2], [0.0, 0.8, 0.16], [0.62, 0.74, 0.2]]:
		_solid(_oval(rock[0], rock[1], rock[2], rock[2] * 0.8), CREAM, 0.07, 0.05)

func _draw_path_acrobat() -> void:
	for half in 2:      # two open halves, or the hoop would be filled in
		var hoop := []
		for i in 13:
			hoop.append(Vector2.from_angle(PI * half + PI * i / 12.0) * 0.76)
		_stroke(hoop, 0.18, BRASS)
	_stroke([Vector2(-0.06, 0.12), Vector2(-0.44, 0.34), Vector2(-0.8, 0.2)], 0.17, SKY)
	_stroke([Vector2(-0.04, 0.14), Vector2(0.28, -0.12)], 0.3, RED)
	_stroke([Vector2(0.3, -0.06), Vector2(0.7, 0.12)], 0.13, Color("ffd9b0"))
	_solid(_oval(0.46, -0.38, 0.23), Color("ffd9b0"), 0.08, 0.0)

func _draw_path_wrecker() -> void:
	_stroke([Vector2(0.72, -0.92), Vector2(0.2, -0.2)], 0.13, STEEL)
	_solid(_oval(-0.14, 0.24, 0.6), DARK)
	_shine(-0.36, 0.0, 0.13)
	_burst(-0.72, 0.6, 0.34)

func _draw_path_unstoppable() -> void:
	for y: float in [-0.4, 0.0, 0.4]:
		_stroke([Vector2(-0.96, y), Vector2(-0.6, y)], 0.1, CREAM, 0.06)
	_solid(_soft([Vector2(-0.4, -0.7), Vector2(0.3, -0.7), Vector2(0.66, -0.3), Vector2(0.62, 0.3), Vector2(0.24, 0.7), Vector2(-0.4, 0.64), Vector2(-0.56, 0.0)]), RED)
	_solid(_soft([Vector2(0.5, -0.5), Vector2(0.94, -0.3), Vector2(0.98, 0.3), Vector2(0.56, 0.5)]), STEEL)
	_shine(-0.2, -0.42, 0.12)

func _draw_path_champion() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.46, -0.6), Vector2(side * 0.88, -0.54), Vector2(side * 0.8, -0.08), Vector2(side * 0.4, 0.08)], 0.13, BRASS)
	_solid(_soft([Vector2(-0.56, -0.84), Vector2(0.56, -0.84), Vector2(0.48, -0.1), Vector2(0.14, 0.3), Vector2(-0.14, 0.3), Vector2(-0.48, -0.1)]), BRASS)
	_solid(_box(-0.1, 0.24, 0.2, 0.36, 0.03), BRASS)
	_solid(_box(-0.46, 0.56, 0.92, 0.3, 0.05), WOOD)
	_solid(HudArt.wavy(Vector2(0, -0.36), 0.28, 5, 0.48, true), CREAM, 0.05, 0.0)

# --- Spark Tinker ---------------------------------------------------------------------

func _draw_path_sparkmage() -> void:
	_solid(PackedVector2Array([Vector2(0.12, -0.96), Vector2(0.56, 0.44), Vector2(-0.56, 0.44)]), VIOLET)
	_solid(_oval(0, 0.5, 0.86, 0.22), VIOLET)
	_solid(HudArt.wavy(Vector2(0.02, -0.02), 0.28, 5, 0.48, true), BRASS, 0.06, 0.0)
	_burst(-0.68, -0.44, 0.24, PALE)

func _draw_path_engineer() -> void:
	_cog(-0.3, 0.2, 0.6, BRASS)
	_cog(0.5, -0.44, 0.42, SKY)

func _draw_path_storm() -> void:
	for puff in [[-0.46, -0.2, 0.36], [0.46, -0.24, 0.34], [0.0, -0.44, 0.44]]:
		_solid(_oval(puff[0], puff[1], puff[2]), SMOKE)
	_flat(_box(-0.6, -0.36, 1.2, 0.3, 0.1), SMOKE)
	_bolt(-0.34, 0.5, 0.44)
	_bolt(0.34, 0.42, 0.54)

func _draw_path_demolisher() -> void:
	for i in 3:
		_solid(_box(-0.62 + i * 0.42, -0.24, 0.38, 1.04, 0.08), RED, 0.08, 0.07)
	_solid(_box(-0.72, 0.12, 1.4, 0.24, 0.04), CREAM, 0.07, 0.0)
	_stroke([Vector2(0.0, -0.3), Vector2(0.06, -0.62), Vector2(0.4, -0.7)], 0.08, CREAM, 0.06)
	_spark(Vector2(0.56, -0.68), 0.3)

func _draw_path_archmage() -> void:      # a bright idea
	_burst(0, -0.18, 0.98, PALE)
	_solid(_soft([Vector2(-0.5, -0.3), Vector2(0, -0.8), Vector2(0.5, -0.3), Vector2(0.24, 0.24), Vector2(-0.24, 0.24)]), BRASS)
	_solid(_box(-0.24, 0.26, 0.48, 0.5, 0.08), STEEL)
	_flat(_box(-0.24, 0.42, 0.48, 0.08, 0.01), INK)
	_shine(-0.16, -0.42, 0.1)

func _draw_path_clockwork() -> void:
	_solid(_oval(0, 0, 0.84), BRASS)
	_flat(_oval(0, 0, 0.62), CREAM)
	for i in 4:
		_flat(HudArt.ellipse(Vector2.from_angle(i * PI / 2.0) * 0.48, 0.07, 0.07), INK)
	_stroke([Vector2(0, -0.36), Vector2(0, 0), Vector2(0.28, 0.16)], 0.12, INK, 0.0)
	_solid(_oval(0, 0, 0.12), RED, 0.05, 0.0)

# --- Shadow Puppet --------------------------------------------------------------------

func _draw_path_assassin() -> void:
	_solid(_oval(0, 0, 0.78), DARK)
	_solid(Transform2D(0.8, Vector2(0.02, -0.04)) * PackedVector2Array([Vector2(-0.18, 0.3), Vector2(0, -1.0), Vector2(0.18, 0.3)]), STEEL)
	_solid(Transform2D(0.8, Vector2(0.02, -0.04)) * _box(-0.36, 0.26, 0.72, 0.18), RED, 0.07, 0.0)
	_solid(Transform2D(0.8, Vector2(0.02, -0.04)) * _box(-0.1, 0.46, 0.2, 0.46), WOOD, 0.07, 0.0)

func _draw_path_shade() -> void:
	_solid(_soft([Vector2(-0.6, 0.0), Vector2(0, -0.92), Vector2(0.6, 0.0), Vector2(0.66, 0.8), Vector2(0.32, 0.6), Vector2(0, 0.86), Vector2(-0.32, 0.6), Vector2(-0.66, 0.8)]), DARK)
	for side: float in [-1.0, 1.0]:
		_flat(_oval(side * 0.22, -0.16, 0.12, 0.17), PALE)
	_burst(0.66, -0.58, 0.26, VIOLET.lightened(0.3))

func _draw_path_dancer() -> void:
	var ribbon := []
	for i in 25:
		ribbon.append(Vector2(-0.84 + i * 0.05, 0.36 + sin(i * 0.52) * 0.36 - i * 0.012))
	_stroke(ribbon, 0.2, PINK)
	_stroke([Vector2(0.36, 0.0), Vector2(0.84, -0.84)], 0.11, WOOD)
	_burst(-0.4, -0.54, 0.26, PALE)

func _draw_path_cutthroat() -> void:
	_solid(_soft([Vector2(-0.8, 0.7), Vector2(-0.56, -0.2), Vector2(0.1, -0.82), Vector2(0.84, -0.84), Vector2(0.5, -0.4), Vector2(-0.1, 0.02), Vector2(-0.4, 0.5)]), STEEL)
	_solid(_soft([Vector2(-0.1, 0.84), Vector2(0.1, 0.2), Vector2(0.5, -0.1), Vector2(0.94, -0.1), Vector2(0.66, 0.16), Vector2(0.36, 0.44), Vector2(0.2, 0.8)]), RED)

func _draw_path_phantom() -> void:
	for ghost in [[-0.42, 0.45], [-0.06, 0.7]]:
		_solid(_oval(ghost[0], 0.04, 0.4, 0.66), Color(SMOKE.lerp(DARK, 0.7 - ghost[1] * 0.6)), 0.07, 0.0)
	_mask(0.4, 0.0, 0.88, CREAM.darkened(0.05))
	for side: float in [-1.0, 1.0]:
		_flat(_oval(0.4 + side * 0.24, -0.1, 0.1, 0.13), INK)

func _draw_path_maestro() -> void:
	_solid(HudArt.wavy(Vector2(0, 0.02), 0.96, 5, 0.5, true), BRASS)
	for side: float in [-1.0, 1.0]:
		_flat(_oval(side * 0.17, -0.06, 0.08, 0.12), INK)
	_stroke([Vector2(-0.2, 0.18), Vector2(0, 0.3), Vector2(0.2, 0.18)], 0.08, INK, 0.0)

# --- Music Maker ----------------------------------------------------------------------

func _draw_path_healer() -> void:
	_solid(_box(-0.8, -0.36, 1.6, 1.16, 0.16), CREAM)
	_stroke([Vector2(-0.3, -0.4), Vector2(-0.3, -0.74), Vector2(0.3, -0.74), Vector2(0.3, -0.4)], 0.13, WOOD)
	_solid(HudArt.moved(HudArt.heart(), Vector2(0, 0.22), 0.94), RUBY, 0.07, 0.05)

func _draw_path_bard() -> void:
	_stroke([Vector2(0.24, -0.24), Vector2(0.78, -0.78)], 0.18, WOOD)
	_solid(_soft([Vector2(-0.8, 0.3), Vector2(-0.4, -0.3), Vector2(0.1, -0.42), Vector2(0.42, -0.08), Vector2(0.3, 0.42), Vector2(-0.3, 0.8)]), Color("e8a04c"))
	_flat(_oval(-0.12, 0.1, 0.18), INK)
	_stroke([Vector2(-0.5, 0.46), Vector2(0.7, -0.7)], 0.04, CREAM, 0.0)

func _draw_path_conductor() -> void:
	_stroke([Vector2(-0.6, 0.72), Vector2(0.4, -0.62)], 0.1, CREAM)
	_solid(_soft([Vector2(-0.84, 0.76), Vector2(-0.68, 0.36), Vector2(-0.36, 0.36), Vector2(-0.38, 0.72), Vector2(-0.62, 0.94)]), WOOD)
	for i in 2:
		var wave := []
		for k in 7:
			wave.append(Vector2(0.4, -0.62) + Vector2.from_angle(0.4 + k * 0.24) * (0.5 + i * 0.36))
		_stroke(wave, 0.12, SKY, 0.07)
	_burst(0.44, -0.66, 0.24)

func _draw_path_soloist() -> void:
	_solid(Transform2D(0.6, Vector2(-0.1, 0.2)) * _box(-0.18, -0.1, 0.36, 1.0, 0.1), DARK)
	_solid(_oval(0.18, -0.24, 0.5), STEEL)
	for i in 3:
		_on(Transform2D(0.6, Vector2(0.18, -0.24)) * _box(-0.6, -0.34 + i * 0.28, 1.2, 0.07, 0.01), _oval(0.18, -0.24, 0.5), DARK)
	_solid(Transform2D(0.6, Vector2(-0.04, 0.1)) * _box(-0.34, -0.1, 0.68, 0.2, 0.05), BRASS, 0.07, 0.0)

func _draw_path_guardian_angel() -> void:
	_wings(0.0)
	_love(0, 0.2, 1.1)
	_stroke([Vector2(-0.3, -0.7), Vector2(0, -0.82), Vector2(0.3, -0.7), Vector2(0, -0.6), Vector2(-0.3, -0.7)], 0.09, BRASS, 0.07)

func _draw_path_virtuoso() -> void:
	_solid(_box(-0.86, -0.36, 1.72, 1.1, 0.08), DARK)
	for i in 5:
		_flat(_box(-0.76 + i * 0.31, -0.24, 0.27, 0.86, 0.03), CREAM)
	for i in [0, 1, 3]:
		_flat(_box(-0.56 + i * 0.31, -0.24, 0.18, 0.5, 0.02), INK)
	_crown(0, -0.64, 0.44)

# --- Tiny actors for the gadget plays, see LobbyGadgetShow -----------------------------

func _draw_mini_toy() -> void:
	_solid(_box(-0.86, -0.02, 0.3, 0.12, 0.04), BRASS, 0.08, 0.0)      # the key on its back
	_solid(_oval(-0.92, 0.04, 0.13, 0.24), BRASS, 0.08, 0.0)
	for x: float in [-0.34, 0.06]:
		_solid(_box(x, 0.6, 0.3, 0.38, 0.08), DARK, 0.09, 0.0)
	_solid(_box(-0.52, 0.0, 1.0, 0.72, 0.24), RED)
	_flat(_box(-0.52, 0.42, 1.0, 0.12, 0.01), CREAM)
	_solid(_oval(0, -0.38, 0.56, 0.5), Color("ffd9b0"))
	_solid(_soft([Vector2(-0.58, -0.36), Vector2(-0.46, -0.86), Vector2(0.1, -1.0), Vector2(0.56, -0.7), Vector2(0.5, -0.5), Vector2(0.0, -0.62), Vector2(-0.3, -0.4)]), WOOD, 0.08, 0.05)
	for x: float in [0.06, 0.36]:
		_flat(_oval(x, -0.32, 0.07, 0.11), INK)

func _draw_mini_foe() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(PackedVector2Array([Vector2(side * 0.3, -0.6), Vector2(side * 0.74, -0.98), Vector2(side * 0.68, -0.36)]), CREAM, 0.1, 0.0)
	_solid(_soft([Vector2(-0.78, 0.2), Vector2(-0.56, -0.52), Vector2(0, -0.74), Vector2(0.56, -0.52), Vector2(0.78, 0.2), Vector2(0.62, 0.86), Vector2(-0.62, 0.86)]), Color("7a68c8"), 0.11, 0.13)
	for side: float in [-1.0, 1.0]:
		_flat(_oval(side * 0.28, -0.1, 0.17, 0.2), CREAM)
		_flat(_oval(side * 0.24, -0.06, 0.08, 0.11), INK)
	_flat(_box(-0.3, 0.3, 0.6, 0.16, 0.05), INK)

func _draw_mini_heart() -> void:
	_love(0, 0, 1.8)

func _draw_mini_note() -> void:
	_tune(-0.1, 0.1, 1.1, PALE)

func _draw_mini_key() -> void:
	_wind_key(Vector2(0, -0.2), 1.0, 0.0, BRASS)

func _draw_mini_spark() -> void:
	_spark(Vector2.ZERO, 0.9)

# --- Level 40 and 50 -------------------------------------------------------------------

func _draw_path_sentinel() -> void:
	_shield(-0.12, 0.06, 0.94, SKY)
	_burst(0.44, -0.44, 0.46)

func _draw_path_warden() -> void:
	for side: float in [-1.0, 1.0]:
		_shield(side * 0.56, 0.22, 0.56, BRASS, side * 0.18)
	_shield(0, -0.04, 0.84, Color("4cae57"))

func _draw_path_living_fortress() -> void:
	_solid(PackedVector2Array([Vector2(-0.8, -0.7), Vector2(-0.46, -0.7), Vector2(-0.46, -0.42), Vector2(-0.17, -0.42), Vector2(-0.17, -0.7), Vector2(0.17, -0.7), Vector2(0.17, -0.42),
		Vector2(0.46, -0.42), Vector2(0.46, -0.7), Vector2(0.8, -0.7), Vector2(0.7, 0.86), Vector2(-0.7, 0.86)]), STEEL)
	_shield(0, 0.26, 0.56, RED)

func _draw_path_last_banner() -> void:
	_stroke([Vector2(-0.56, -0.9), Vector2(-0.56, 0.92)], 0.14, WOOD)
	_solid(_soft([Vector2(-0.5, -0.78), Vector2(0.1, -0.62), Vector2(0.88, -0.84), Vector2(0.62, -0.3), Vector2(0.88, 0.2), Vector2(0.1, 0.36), Vector2(-0.5, 0.2)]), RED)
	_crown(0.1, -0.2, 0.34)

func _draw_path_earthshaker() -> void:
	_hammer(0.04, -0.24, 0.74, 0.0, FIRE)
	for way in [[-0.1, -0.5, -0.92], [0.1, 0.5, 0.92]]:
		_stroke([Vector2(way[0], 0.72), Vector2(way[1], 0.56), Vector2(way[2], 0.86)], 0.12, BRASS)

func _draw_path_one_two() -> void:
	for glove in [[-0.4, 0.3, 0.42, SKY], [0.26, -0.22, 0.6, RED]]:
		_solid(_oval(glove[0], glove[1], glove[2]), glove[3])
		_solid(_oval(glove[0] - glove[2] * 0.72, glove[1] + glove[2] * 0.3, glove[2] * 0.36), glove[3], 0.08, 0.04)
		_solid(_box(glove[0] - glove[2] * 0.5, glove[1] + glove[2] * 0.82, glove[2], glove[2] * 0.46), CREAM, 0.08, 0.04)

func _draw_path_big_appetite() -> void:
	_solid(_oval(0, 0.04, 0.82), Color("ffb14a"))
	_solid(_soft([Vector2(-0.6, 0.06), Vector2(0, -0.06), Vector2(0.6, 0.06), Vector2(0.4, 0.6), Vector2(0, 0.76), Vector2(-0.4, 0.6)]), RUBY, 0.08, 0.0)
	for x: float in [-0.3, 0.0, 0.3]:
		_flat(PackedVector2Array([Vector2(x - 0.13, 0.06), Vector2(x + 0.13, 0.06), Vector2(x, 0.28)]), CREAM)
	for x: float in [-0.3, 0.3]:
		_flat(_oval(x, -0.32, 0.11, 0.15), INK)

func _draw_path_knockout() -> void:
	_solid(_oval(0, 0.26, 0.6), Color("8fd66a"))
	for x: float in [-0.24, 0.24]:
		_stroke([Vector2(x - 0.12, 0.06), Vector2(x + 0.12, 0.3)], 0.08, INK, 0.0)
		_stroke([Vector2(x + 0.12, 0.06), Vector2(x - 0.12, 0.3)], 0.08, INK, 0.0)
	for star in [[-0.62, -0.5, 0.26], [0.0, -0.72, 0.32], [0.62, -0.5, 0.26]]:
		_burst(star[0], star[1], star[2])

func _draw_path_chain_reaction() -> void:
	_stroke([Vector2(-0.56, 0.48), Vector2(0, -0.36), Vector2(0.56, 0.44)], 0.12, SKY)
	for one in [[-0.56, 0.48, 0.36, BRASS], [0.0, -0.42, 0.48, FIRE], [0.58, 0.46, 0.36, BRASS]]:
		_burst(one[0], one[1], one[2], one[3])

func _draw_path_twin_tools() -> void:
	_cog(-0.34, -0.28, 0.54, BRASS)
	_cog(0.38, 0.38, 0.5, SKY)

func _draw_path_overload() -> void:
	_burst(0, 0, 0.96, VIOLET)
	_bolt(0, 0, 0.72)

func _draw_path_perpetual() -> void:
	var ring := []
	for i in 14:
		ring.append(Vector2.from_angle(-0.4 + TAU * 0.8 * i / 13.0) * 0.8)
	_stroke(ring, 0.16, Color("4cae57"))
	_solid(PackedVector2Array([Vector2(0.34, -0.84), Vector2(0.86, -0.72), Vector2(0.42, -0.34)]), Color("4cae57"), 0.07, 0.0)
	_cog(0, 0, 0.44, BRASS)

func _draw_path_ambush() -> void:
	_sword(0.1, -0.24, 0.8, 0.5)
	_solid(_soft([Vector2(-0.94, 0.8), Vector2(-0.8, 0.2), Vector2(-0.4, 0.34), Vector2(-0.1, 0.0), Vector2(0.3, 0.3), Vector2(0.72, 0.14), Vector2(0.94, 0.8)]), Color("4c9a35"))
	for x: float in [-0.34, 0.02]:
		_flat(_oval(x, 0.5, 0.1, 0.13), PALE)

func _draw_path_perfect_exit() -> void:
	for puff in [[-0.58, 0.44, 0.34], [-0.2, 0.6, 0.3], [-0.52, 0.02, 0.26]]:
		_solid(_oval(puff[0], puff[1], puff[2]), CREAM, 0.08, 0.05)
	_solid(PackedVector2Array([Vector2(-0.3, -0.16), Vector2(0.24, -0.34), Vector2(0.14, -0.7), Vector2(0.92, -0.38), Vector2(0.52, 0.34), Vector2(0.4, 0.0), Vector2(-0.14, 0.2)]), VIOLET)

func _draw_path_grand_finale() -> void:
	_burst(0, 0.0, 0.62)
	for side: float in [-1.0, 1.0]:
		_solid(_soft([Vector2(side * 0.96, -0.86), Vector2(side * 0.16, -0.86), Vector2(side * 0.4, -0.2), Vector2(side * 0.72, 0.1), Vector2(side * 0.62, 0.86), Vector2(side * 0.96, 0.86)]), RED)

func _draw_path_last_act() -> void:
	_sword(-0.1, 0.0, 0.92, 0.7, VIOLET)
	_solid(_soft([Vector2(0.4, 0.92), Vector2(0.04, 0.5), Vector2(0.1, 0.16), Vector2(0.4, 0.3), Vector2(0.7, 0.16), Vector2(0.78, 0.5)]), RED)

func _note_at(x: float, y: float, s: float, color: Color) -> void:
	_stroke([Vector2(x + 0.26 * s, y + 0.5 * s), Vector2(x + 0.26 * s, y - 0.7 * s), Vector2(x + 0.72 * s, y - 0.4 * s)], 0.17 * s, color)
	_solid(_oval(x, y + 0.54 * s, 0.34 * s, 0.26 * s), color, 0.08, 0.04)

func _draw_path_harmony() -> void:
	_shield(0, 0.02, 1.0, Color("4cae57"))
	_note_at(-0.12, -0.02, 0.66, CREAM)

func _draw_path_ensemble() -> void:
	_note_at(-0.6, 0.14, 0.7, SKY)
	_note_at(0.38, 0.2, 0.7, RED)
	_note_at(-0.12, -0.16, 0.8, BRASS)

func _draw_path_big_band() -> void:
	_solid(PackedVector2Array([Vector2(-0.7, -0.12), Vector2(0.1, -0.3), Vector2(0.86, -0.8), Vector2(0.86, 0.72), Vector2(0.1, 0.26), Vector2(-0.7, 0.1)]), BRASS)
	_solid(_oval(-0.76, 0, 0.14, 0.2), STEEL, 0.07, 0.0)
	for x: float in [-0.44, -0.2, 0.04]:
		_stroke([Vector2(x, 0.2), Vector2(x, 0.56)], 0.1, STEEL, 0.06)

func _draw_path_crescendo() -> void:
	for i in 5:
		var tall := 0.3 + i * 0.32
		_solid(_box(-0.92 + i * 0.38, 0.84 - tall, 0.28, tall, 0.06), [SKY, Color("4cae57"), BRASS, FIRE, RED][i], 0.07, 0.04)
