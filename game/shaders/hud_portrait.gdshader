shader_type canvas_item;
// A round picture that loses its colour when its toy has wound down.
uniform float down = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float grey = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	c.rgb = mix(c.rgb, mix(vec3(0.23, 0.13, 0.30), vec3(0.72, 0.68, 0.82), grey) * c.a, down);
	COLOR = c;
	COLOR.a *= smoothstep(0.5, 0.48, length(UV - 0.5));
}
