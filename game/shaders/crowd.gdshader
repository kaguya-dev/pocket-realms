shader_type spatial;
// The audience of the circus: one small figure, drawn many times with one call. Every one hops, claps or grumbles in its own time.
// INSTANCE_CUSTOM: rgb = its coat, a = its own beat. Vertex alpha: 0 = coat, about 0.5 = hat (only some wear one), 1 = its own colour.
render_mode world_vertex_coords;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float mood = 0.0;         // -1 = they boo, 1 = they are beside themselves
varying flat vec4 coat;

void vertex() {
	float beat = INSTANCE_CUSTOM.a * 6.2831853;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float up = VERTEX.y - at.y;
	float joy = max(mood, 0.0);
	float anger = max(-mood, 0.0);
	float hop = abs(sin(TIME * (3.0 + 4.0 * joy) + beat)) * (0.05 + 0.42 * joy * joy) + 0.03 * sin(TIME * 1.3 + beat);
	if (COLOR.a > 0.3 && COLOR.a < 0.7) {
		float has = step(0.45, fract(INSTANCE_CUSTOM.a * 7.3));
		VERTEX = mix(at + vec3(0.0, 0.5, 0.0), VERTEX, has);
	}
	VERTEX.y += hop;
	VERTEX.xz += vec2(sin(TIME * 2.1 + beat), cos(TIME * 1.7 + beat)) * up * 0.05;
	VERTEX.x += sin(TIME * 19.0 + beat) * anger * up * 0.14;
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
	coat = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 own = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 cloth = pow(max(coat.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = COLOR.a < 0.3 ? cloth * own : COLOR.a < 0.7 ? cloth.gbr * own : own;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

void light() {
	DIFFUSE_LIGHT += smoothstep(-0.12, 0.45, dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
