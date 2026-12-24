class_name LightsOut
extends Node3D
## The house rule "Lights out": sun and sky almost gone, a lamp around every player, one on the found
## helper and one over the boss. Warnings on the floor shine by themselves, so they stay readable.

const SUN := 0.03
const SKY := 0.05
const AIR := 0.07
const LAMP := Color("ffdca0")

var world: Node
var _lamps := {}               ## whoever carries it -> light

func _ready() -> void:
	for light: DirectionalLight3D in world.realm.find_children("*", "DirectionalLight3D", true, false):
		light.light_energy *= SUN
	for node: WorldEnvironment in world.realm.find_children("*", "WorldEnvironment", true, false):
		node.environment.background_energy_multiplier *= SKY
		node.environment.ambient_light_energy *= AIR
		node.environment.fog_light_energy *= SKY

func _process(_delta: float) -> void:
	var carriers: Array = world.players.values()
	var boss: Enemy = world.enemies.get(int(world.mission.state.boss))
	if boss and not boss.is_dead():
		carriers.append(boss)
	if is_instance_valid(world.mission.helper):
		carriers.append(world.mission.helper)
	for who in _lamps.keys():
		if not is_instance_valid(who) or not who in carriers:
			_lamps[who].queue_free()
			_lamps.erase(who)
	for who: Node3D in carriers:
		if not _lamps.has(who):
			var mine: bool = who is Player and who.is_local
			var lamp := OmniLight3D.new()
			lamp.light_color = LAMP
			lamp.light_energy = 2.4 if mine else 1.5
			lamp.omni_range = 9.5 if mine else 11.0 if who == boss else 6.0
			lamp.omni_attenuation = 0.9
			lamp.shadow_enabled = false
			add_child(lamp)
			_lamps[who] = lamp
		_lamps[who].global_position = who.global_position + Vector3.UP * 3.0
