shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A soap bubble around a toy. It is a round film that always faces the camera and stands BEHIND the toy:
// no hat, hair or sword can ever be cut by it, and the toy keeps its own colours.
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float size = 1.4;                 // metres from the middle to the rim
uniform float behind = 0.9;               // metres
uniform float shown : hint_range(0.0, 1.0) = 1.0;
uniform vec3 film : source_color = vec3(0.62, 0.91, 0.88);

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec2 d = at.xz - bend_center.xz;
	at.y -= dot(d, d) * bend_amount;
	vec2 on = UV * 2.0 - 1.0;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	at += normalize(at - INV_VIEW_MATRIX[3].xyz) * behind;
	VERTEX = at + (right * on.x - up * on.y) * size * 1.06;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.06;
	float r = length(p);
	float soft = fwidth(r) * 1.2;
	float inside = 1.0 - smoothstep(1.0 - soft, 1.0 + soft, r);
	float rim = smoothstep(0.80, 0.99, r);
	float line = smoothstep(0.955 - soft, 0.955 + soft, r);
	// Two gleams, up on the left and small below on the right, as on a drawn bubble.
	float way = atan(-p.y, p.x);
	float gleam = smoothstep(0.42, 0.34, abs(way - 2.3)) * smoothstep(0.07, 0.045, abs(r - 0.82));
	gleam += smoothstep(0.20, 0.14, abs(way + 0.75)) * smoothstep(0.05, 0.03, abs(r - 0.84));
	vec3 tint = mix(film, vec3(1.0, 0.86, 0.95), 0.35 * rim * (0.5 + 0.5 * sin(way * 2.0 + TIME * 0.8)));
	ALBEDO = mix(tint, vec3(1.0), clamp(gleam + line * 0.5, 0.0, 1.0));
	ALPHA = inside * clamp(0.07 + 0.30 * rim + 0.45 * line + 0.8 * gleam, 0.0, 0.9) * shown;
}
