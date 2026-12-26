shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Vinyl, glaze, paint, wood, leather and metal.
uniform float rough = 0.4;
uniform float metal = 0.0;
uniform float coat = 0.0;
uniform float skin = 0.0;
uniform float glow = 0.0;
uniform float grain = 0.0;       // wood
uniform float wear = 0.0;        // small scratches and uneven shine
varying vec3 rest;
float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { rest = CUSTOM0.xyz; }
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float close = clamp(1.5 - length(fwidth(rest)) * 30.0, 0.0, 1.0);
	float big = noise(rest * 6.0);
	if (grain > 0.0) { float w = noise(vec3(rest.x * 16.0, rest.y * 1.6, rest.z * 16.0)) ; c *= 1.0 + grain * (sin(w * 24.0) * 0.5) * (0.35 + 0.65 * close); }
	c *= 1.0 + wear * (big - 0.5) * 0.5;
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = clamp(rough + wear * (noise(rest * 23.0) - 0.4) * 0.5, 0.05, 1.0);
	SPECULAR = 0.5;
	CLEARCOAT = coat; CLEARCOAT_ROUGHNESS = 0.12;
	EMISSION = c * glow;
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.4;
	if (skin > 0.0) { float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5); EMISSION += c * vec3(1.0, 0.42, 0.30) * edge * skin; }
}
