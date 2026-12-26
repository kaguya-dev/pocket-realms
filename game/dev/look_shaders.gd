extends Node
## Development only: compiles the handmade shaders and lights one thing of each. Errors are printed by the engine.
func _ready() -> void:
	for made: ShaderMaterial in [Toy.look(LookPlan.palette()), Toy.craft(), Toy.craft(true), Toy.craft(false, 0.5)]:
		print(made.shader.resource_path, " ", made.shader.get_shader_uniform_list().size(), " settings")
	get_tree().quit()
