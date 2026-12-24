shader_type spatial;
// Every solid object uses this: soft clay shading, a bright rim, and the "tiny planet" bend.
render_mode world_vertex_coords, cull_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
global uniform vec3 hero_pos;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D baked : filter_linear, repeat_disable;   // rgb = light / 2, a = dirt path
uniform bool has_texture = false;
uniform bool has_baked = false;
uniform bool vertex_tint = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 path_color : source_color = vec4(0.90, 0.72, 0.47, 1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 leaves : source_color = vec4(0.0);   // repaints green parts when a > 0
uniform float dye = 0.0;            // hue shift for clothes, 0..1
uniform bool see_through = false;   // dissolve when standing between the camera and the player
uniform int peers = 0;              // the same for more toys than your own; see FinisherFx
uniform vec3 peer_pos[8];
uniform float bend = 1.0;
uniform float sway = 0.0;
uniform float rim = 0.55;
uniform float glow = 0.0;

vec3 shift_hue(vec3 c, float by) {
	const vec3 k = vec3(0.57735);
	float a = by * TAU;
	return max(c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a)), vec3(0.0));
}

// How much stays of a spot that stands between the camera and a toy, both as the camera sees them.
float hole(vec3 spot, vec3 toy, float from, float to) {
	return spot.z > toy.z + 0.6 ? smoothstep(from, to, length(spot.xy * (toy.z / spot.z) - toy.xy)) : 1.0;
}

void vertex() {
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
		float keep = hole(VERTEX, hero, 2.3, 3.8);
		for (int i = 0; i < peers; i++) keep = min(keep, hole(VERTEX, (VIEW_MATRIX * vec4(peer_pos[i], 1.0)).xyz, 1.1, 2.0));
		if (keep < 1.0) {
			float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (keep < dither) discard;
		}
	}
	vec3 c = tint.rgb;
	if (has_texture) c *= texture(albedo_tex, UV).rgb;
	if (dye > 0.0) {
		// Bare hands keep their colour: skin is the bright, warm, soft part of the palette.
		vec3 g = pow(max(c, vec3(0.0)), vec3(0.4545));
		float skin = 1.0 - smoothstep(0.10, 0.17, distance(g / max(g.r, 0.01), vec3(1.0, 0.80, 0.68)));
		c = mix(shift_hue(c, dye), c, skin * smoothstep(0.75, 0.85, g.r));
	}
	if (leaves.a > 0.0) {
		float green = smoothstep(1.05, 1.5, c.g / max(max(c.r, c.b), 0.01));
		c = mix(c, leaves.rgb * clamp(c.g * 2.6, 0.45, 1.25), green * leaves.a);
	}
	if (vertex_tint) c *= pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2))      /* at an edge it can run below zero */;
	if (has_baked && UV.x >= 0.0) {
		vec4 b = texture(baked, UV);
		c = mix(c, path_color.rgb, b.a) * b.rgb * 2.0;
	}
	ALBEDO = mix(c, flash.rgb, flash.a);
	EMISSION = c * glow + flash.rgb * flash.a * 0.7;
	if (sway >= 1.0) NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);   // grass is lit like the ground
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.12, 0.45, facing);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float sheen = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 24.0) * 0.12;
	SPECULAR_LIGHT += (edge * rim * smoothstep(-0.3, 0.5, facing) + sheen) * ATTENUATION * LIGHT_COLOR / PI;
}
