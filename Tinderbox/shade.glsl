// Night: the only light is what shines. A wall far behind catches it, and
// shadows fall on it.
vec3 shade(vec2 uv, vec4 here, vec3 own) {
	vec3 light = pow(lightOf(texture(lamp, uv)), vec3(0.65)); // as an eye gets used to the dark
	vec3 deep = pow(lightOf(textureLod(lamp, uv, 2.5)), vec3(0.65)); // it goes a little way into things
	vec4 mist = texture(haze, uv);
	vec3 wall = vec3(0.018, 0.025, 0.036) + vec3(0.34, 0.32, 0.32) * light;
	vec3 lit = vec3(0.5, 0.52, 0.56) + 0.9 * max(light, 0.8 * deep);
	vec3 rgb = mix(wall, here.rgb * lit, here.a);
	float veil = min(1.5 * mist.a, 0.85) * (1.0 - 0.45 * here.a);
	rgb = mix(rgb, mist.rgb / max(mist.a, 0.01) * (0.2 + 0.8 * light / (1.0 + 0.5 * max(light.r, light.g))), veil);
	return soft(rgb, own);
}
