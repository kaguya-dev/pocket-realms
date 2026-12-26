// What handmade things are made of. Every point knows its stuff (CUSTOM1.a, the order of LookParts.Kind) and where it
// was before anything moved it (CUSTOM0, CUSTOM1.rgb = its normal there). The threads are laid on by that place,
// so nothing needs a map of its own, and one material does for cloth, wood and brass at once.
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform sampler2DArray stuffs : filter_linear_mipmap_anisotropic, repeat_enable;                  // see stuffs() in tools/craft/pack.py
uniform sampler2DArray pictures : source_color, filter_linear_mipmap_anisotropic, repeat_enable;  // what pack.py found drawn on pieces
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float bend = 1.0;
uniform float glow = 0.0;

varying vec3 rest;
varying vec3 rest_up;                   // the normal at rest
varying vec2 drawn;                     // where on its own picture
varying flat int own;                   // which picture, -1 = none
varying flat int stuff;
varying float soft_shadow;              // for pictures; everything else has it in its colour

//                          skin                     hair                     felt                     knit                     plush
const vec4 WEAVE[15] = {vec4(5, 8.5, 0.0, 0.0), vec4(0, 5.0, 0.06, 0.025), vec4(0, 4.0, 0.16, 0.05), vec4(1, 5.0, 0.35, 0.13), vec4(2, 3.6, 0.32, 0.11),
//	leather                  wood                     paper                    clay                     plastic
	vec4(3, 5.0, 0.13, 0.06), vec4(4, 3.0, 0.10, 0.12), vec4(0, 6.0, 0.03, 0.01), vec4(7, 3.0, 0.06, 0.02), vec4(7, 2.0, 0.04, 0.02),
//	ceramic                  glass                    tin                      brass                    glow
	vec4(7, 1.6, 0.03, 0.0), vec4(7, 1.0, 0.0, 0.0), vec4(7, 3.0, 0.03, 0.02), vec4(7, 3.0, 0.03, 0.02), vec4(7, 1.0, 0.0, 0.0)};
const vec4 FINISH[15] = {vec4(0.05, 0.10, 0.35, 0.0), vec4(0.10, 0.12, 0.45, 0.0), vec4(0.03, 0.05, 0.75, 0.0), vec4(0.03, 0.05, 0.75, 0.0), vec4(0.02, 0.05, 1.10, 0.0),
	vec4(0.22, 0.25, 0.20, 0.0), vec4(0.16, 0.25, 0.10, 0.0), vec4(0.04, 0.10, 0.15, 0.0), vec4(0.10, 0.20, 0.15, 0.0), vec4(0.55, 0.60, 0.0, 0.0),
	vec4(0.85, 0.85, 0.0, 0.0), vec4(1.00, 1.00, 0.0, 0.0), vec4(0.75, 0.40, 0.0, 0.85), vec4(0.85, 0.45, 0.0, 0.80), vec4(0.0, 0.0, 0.0, 0.0)};
// Looked up at every pixel: a phone would have to keep eight more numbers for every corner between its two halves of the work.
#define weave WEAVE[stuff]              // which texture, tiles per metre, how deep, how much lighter and darker
#define finish FINISH[stuff]            // shine, how tight it is, fuzz, metal
const float CALM = 0.46;                // how much of the sky's own light reaches these things; see light()
const float FINEST = 0.0055;            // metres per pixel where no thread can be seen any more

// What a point is made of, as it is packed: the kind + 16 x (thickness of its ink line); below 0 on a second side, see CraftBacks.
int packed_kind(float w) {
	int k = int(round(w * 127.0));
	return k < 0 ? -1 - k : k;
}

// For vertex(), the only place that may fill these. UV2 = which picture (2 per layer, 0 = none) and where on it.
#define KNOW_STUFF \
	rest = CUSTOM0.xyz; \
	rest_up = CUSTOM1.xyz; \
	stuff = min(packed_kind(CUSTOM1.w) & 15, 14); \
	own = int(floor(UV2.x * 0.5)) - 1; \
	drawn = own < 0 ? vec2(0.0) : vec2(UV2.x - 2.0 * float(own + 1), UV2.y);

// The three ways to look at a thing: from the side, from above, from the front. Up stays up, so grain and yarn hang.
vec2 seen_from(int side, vec3 p) { return side == 0 ? p.zy : (side == 1 ? p.xz : p.xy); }

// Leans the normal along the threads and makes them lighter and darker. Two looks at the texture at most, none from far away.
void feel_stuff(inout vec3 c, inout vec3 normal, vec3 at) {
	vec3 dx = dFdx(rest);
	vec3 dy = dFdy(rest);
	float dot_size = sqrt(max(dot(dx, dx), dot(dy, dy)));
	float close = 1.0 - smoothstep(FINEST * 0.45, FINEST, dot_size);
	if (close <= 0.0 || weave.z <= 0.0) return;
	vec3 n = abs(rest_up);
	int first = n.x > n.y ? (n.x > n.z ? 0 : 2) : (n.y > n.z ? 1 : 2);
	int last = n.x < n.y ? (n.x < n.z ? 0 : 2) : (n.y < n.z ? 1 : 2);
	int second = first == last ? first : 3 - first - last;
	float a = max(n[first], 0.001);
	float share = smoothstep(0.62, 1.0, n[second] / a) * 0.5;           // both only near the corner between two sides
	vec3 lean = vec3(0.0);                                              // along the screen x, along y, brightness
	for (int k = 0; k < 2; k++) {
		int side = k == 0 ? first : second;
		float part = k == 0 ? 1.0 - share : share;
		if (part < 0.01) continue;
		vec2 px = seen_from(side, dx);
		vec2 py = seen_from(side, dy);
		vec3 t = textureGrad(stuffs, vec3(seen_from(side, rest) * weave.y, weave.x), px * weave.y, py * weave.y).rgb * 2.0 - 1.0;
		lean += part * vec3(dot(t.xy, px), dot(t.xy, py), t.z);
	}
	c *= 1.0 + lean.z * weave.w * close;
	vec3 vx = dFdx(at);
	vec3 vy = dFdy(at);
	vec3 r1 = cross(vy, normal);
	vec3 r2 = cross(normal, vx);
	float flat_ = dot(vx, r1);
	normal = normalize(abs(flat_) * normal - sign(flat_) * (lean.x * r1 + lean.y * r2) * weave.z * close + normal * 1e-12);
}

// What is drawn on a piece covers its dye.
void show_picture(inout vec3 c) {
	if (own < 0) return;
	vec4 p = texture(pictures, vec3(drawn, float(own)));
	c = mix(c, p.rgb * soft_shadow, p.a);
}

// Metal and varnish mirror a bright sky and a warm floor. up = how far up the mirrored ray goes.
vec3 mirror(vec3 c, float up) {
	float sky = smoothstep(-0.25, 0.65, up);
	c *= mix(1.0, 0.52 + 0.74 * sky, finish.w);
	return c + vec3(0.050, 0.055, 0.065) * sky * finish.x * (1.0 - finish.w);
}

// Light as in a photographer's room: a wide soft step, and warm light that comes back from the floor where the sun does not reach,
// in place of a part of the sky's violet. Cloth has a halo of fuzz, polished things a round highlight.
void light() {
	float facing = dot(NORMAL, LIGHT);
	// Hard shadow streaks from hair and brims look like dirt on a face, and small shadows like blotches on hair.
	float shade = mix(ATTENUATION, 1.0, stuff == 0 ? 0.70 : (stuff == 1 ? 0.60 : 0.30));
	float lit = smoothstep(-0.55, 0.95, facing);
	vec3 back_ = (LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0) * vec3(0.36, 0.275, 0.165) * (1.0 - lit * shade);
	// The pink light from behind colours scenery; toys take only a third of its hue, or every hair turns red there.
	vec3 lamp = mix(vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))) * vec3(1.06, 1.0, 0.86), LIGHT_COLOR, stuff == 1 ? 0.30 : 0.65);
	if (stuff == 1) back_ *= vec3(1.35, 1.45, 1.0);
	DIFFUSE_LIGHT += (lit * shade * (0.95 - 0.2 * finish.w) + back_) * lamp / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float near = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float shine = pow(near, mix(14.0, 160.0, finish.y * finish.y)) * finish.x;
	vec3 sheen = shine * mix(vec3(1.0), ALBEDO * 2.2, finish.w);
	sheen += (ALBEDO + 0.04) * edge * finish.z * 0.8 + ALBEDO * edge * 0.25;
	SPECULAR_LIGHT += sheen * (0.25 + 0.75 * lit) * shade * lamp / PI;
}
