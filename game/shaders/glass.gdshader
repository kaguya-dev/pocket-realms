shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	// Two painted window highlights, like a cartoon glass ball.
	vec2 n = NORMAL.xy;
	float arc = smoothstep(0.70, 0.73, length(n)) * smoothstep(0.86, 0.83, length(n));
	float ang = atan(n.y, n.x);
	float shine = arc * (smoothstep(0.05, 0.0, abs(ang - 0.80) - 0.38) + smoothstep(0.05, 0.0, abs(ang - 1.42) - 0.07));
	ALBEDO = mix(vec3(1.0, 0.93, 0.82), vec3(1.0), shine);
	ALPHA = clamp(0.04 + rim * 0.75 + shine * 0.7, 0.0, 1.0);
}
