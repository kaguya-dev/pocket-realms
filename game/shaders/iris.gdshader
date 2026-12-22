shader_type canvas_item;
uniform float open = 0.0;
uniform float aspect = 1.78;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	COLOR.a = smoothstep(open - 0.004, open, length(p));
}
