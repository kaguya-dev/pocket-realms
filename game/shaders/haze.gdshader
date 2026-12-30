shader_type spatial;
// Soft round light that only ever brightens: lantern pools on the ground, halos and low mist.
render_mode unshaded, fog_disabled, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.5;
uniform bool facing = false;     // turned to the camera (a halo) instead of lying flat
uniform float drift = 0.0;       // mist wanders slowly and is a little ragged
uniform float flicker = 0.0;
varying float beat;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (facing) {
		float size = length(MODEL_MATRIX[0].xyz);
		world = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x - INV_VIEW_MATRIX[1].xyz * VERTEX.z + INV_VIEW_MATRIX[2].xyz * 0.5) * size;
	}
	world.xz += vec2(sin(TIME * 0.21 + at.x), cos(TIME * 0.17 + at.z)) * drift;
	vec2 d = world.xz - bend_center.xz;
	world.y -= dot(d, d) * bend_amount;
	beat = 1.0 + flicker * (sin(TIME * 7.0 + at.x * 3.0) * 0.6 + sin(TIME * 11.3 + at.z * 5.0) * 0.4);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (drift > 0.0) d += 0.13 * sin(p.x * 5.0 + TIME * 0.3) * cos(p.y * 4.0 - TIME * 0.2);
	float soft = smoothstep(1.0, 0.0, d);
	ALBEDO = tint.rgb * strength * soft * soft * beat;
}
