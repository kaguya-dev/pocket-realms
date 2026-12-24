shader_type spatial;
// Glossy toy plastic for Neon Skyworks. Like toy.gdshader, but every vertex may glow:
// alpha 1 = plain plastic, alpha 0 = lit from inside. That keeps a lamp and its bulb in one mesh.
render_mode world_vertex_coords, cull_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
global uniform vec3 hero_pos;
uniform bool see_through = false;   // dissolve when standing between the camera and the player
uniform float bend = 1.0;
uniform float sway = 0.0;
uniform float glow = 0.75;
uniform vec2 flow = vec2(0.0);      // light runs along the glowing parts this way
varying vec3 world;

void vertex() {
	world = VERTEX;
	if (sway > 0.0) {
		float h = max(VERTEX.y, 0.0);
		VERTEX.xz += vec2(sin(TIME * 1.7 + VERTEX.x * 0.6), cos(TIME * 1.3 + VERTEX.z * 0.7)) * h * h * 0.12 * sway;
		vec2 away = VERTEX.xz - hero_pos.xz;
		VERTEX.xz += normalize(away + 0.001) * smoothstep(1.3, 0.2, length(away)) * min(h, 0.5) * 0.9 * sway;
	}
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
}

void fragment() {
	if (see_through && !IN_SHADOW_PASS) {
		vec3 hero = (VIEW_MATRIX * vec4(hero_pos + vec3(0.0, 1.0, 0.0), 1.0)).xyz;
		if (VERTEX.z > hero.z + 0.6) {
			float gap = length(VERTEX.xy * (hero.z / VERTEX.z) - hero.xy);
			float keep = smoothstep(2.3, 3.8, gap);
			float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (keep < dither) discard;
		}
	}
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float lit = 1.0 - COLOR.a;
	float beat = 0.92 + 0.08 * sin(TIME * 1.6 + world.x * 0.35 + world.z * 0.35);
	if (flow != vec2(0.0)) beat = 0.6 + 0.9 * pow(0.5 + 0.5 * sin(dot(world.xz, flow) * 1.3 - TIME * 3.0), 6.0);
	ALBEDO = c * (1.0 - lit * 0.35);
	EMISSION = c * lit * glow * beat;
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += smoothstep(-0.12, 0.45, facing) * ATTENUATION * LIGHT_COLOR / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float shine = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 40.0) * 0.55;
	SPECULAR_LIGHT += (edge * 0.45 * smoothstep(-0.3, 0.5, facing) + shine) * ATTENUATION * LIGHT_COLOR / PI;
}
