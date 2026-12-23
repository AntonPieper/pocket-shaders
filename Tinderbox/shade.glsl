// Day: a box with a pale back wall that stands in the sun.
vec3 shade(vec2 uv, vec4 here, vec3 own) {
	vec3 light = lightOf(texture(lamp, uv));
	vec3 deep = lightOf(textureLod(lamp, uv, 2.5)); // it goes a little way into things
	vec4 mist = texture(haze, uv);
	vec3 wall = vec3(0.68, 0.69, 0.69) * (0.12 + 0.72 * light);
	vec3 lit = vec3(0.8, 0.8, 0.82) + 0.32 * max(light, 0.8 * deep);
	vec3 rgb = mix(wall, here.rgb * lit, here.a);
	float veil = min(1.5 * mist.a, 0.85) * (1.0 - 0.45 * here.a);
	rgb = mix(rgb, mist.rgb / max(mist.a, 0.01) * (0.3 + 1.1 * light / (1.0 + 0.5 * max(light.r, light.g))), veil);
	return soft(rgb, own);
}
