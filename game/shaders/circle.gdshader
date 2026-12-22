shader_type canvas_item;
void fragment() { COLOR.a *= smoothstep(0.5, 0.48, length(UV - 0.5)); }
