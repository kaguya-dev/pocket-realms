shader_type spatial;
// Carved ice: clear and deep where you look straight in, milky and bright along its edges, with
// little glints that come and go. It is never really see-through, so it costs no more than clay.
render_mode world_vertex_coords, cull_back;
global uniform vec3 bend_center;
global uniform float bend_amount;
global uniform vec3 hero_pos;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform bool see_through = false;   // dissolve when standing between the camera and the player
uniform float glow = 0.12;
uniform float glint = 1.0;          // 0 for toys that move, or the glints would swim over them
varying vec3 place;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void vertex() {
	place = VERTEX;
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
}

void fragment() {
	if (see_through && !IN_SHADOW_PASS) {
		vec3 hero = (VIEW_MATRIX * vec4(hero_pos + vec3(0.0, 1.0, 0.0), 1.0)).xyz;
		if (VERTEX.z > hero.z + 1.2) {
			float gap = length(VERTEX.xy * (hero.z / VERTEX.z) - hero.xy);
			float keep = smoothstep(1.6, 3.4, gap);
			float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (keep < dither) discard;
		}
	}
	vec3 c = tint.rgb * pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 deep = c * vec3(0.52, 0.74, 0.95);
	c = mix(deep, mix(c, vec3(0.86, 0.97, 1.0), 0.6), smoothstep(0.1, 0.85, edge));
	float spark = step(0.988, hash(floor(place * 7.0))) * glint;
	spark *= smoothstep(0.75, 1.0, sin(TIME * 1.6 + hash(floor(place * 7.0) + 3.0) * 60.0));
	ALBEDO = mix(c, flash.rgb, flash.a);
	EMISSION = c * glow + vec3(0.7, 0.95, 1.0) * spark * 0.8 + flash.rgb * flash.a * 0.7;
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.35, 0.5, facing);       // light gets through, so shade stays soft
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	float sheen = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 40.0) * 0.55;
	SPECULAR_LIGHT += sheen * ATTENUATION * LIGHT_COLOR / PI;
}
