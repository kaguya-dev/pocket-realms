// Loose cloth trails behind and ripples a little. loose: 0 = sewn on, 1 = free end; below 0 it is no cloth, see craft_ink.gdshader.
vec3 blow(vec3 at, float loose, vec3 pull, float now) {
	float wave = sin(now * 5.0 + at.y * 5.0 + at.x * 2.0) + 0.5 * sin(now * 8.3 + at.z * 4.0);
	float wind = 0.025 + length(pull) * 0.10;
	return at + max(loose, 0.0) * (pull + vec3(wave, 0.0, wave * 0.6) * wind);
}
