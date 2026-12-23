// A cell in the light that falls on it. Behind the room is a wall, dark at
// night and pale by day; light and shadows fall on it too.
vec3 shade(vec2 uv, vec4 here, vec3 own, bool day) {
	vec3 light = lightOf(texture(lamp, uv));
	vec3 deep = lightOf(textureLod(lamp, uv, 2.5)); // it goes a little way into things
	vec4 mist = texture(haze, uv);
	vec3 wall, lit, veil;
	if (day) {
		light /= 1.0 + 0.15 * max(light.r, light.g); // fire does not blind
		wall = vec3(0.61, 0.58, 0.53) * (0.12 + 0.83 * light);
		lit = vec3(0.8, 0.8, 0.82) + 0.32 * min(max(light, 0.8 * deep), 3.0);
		veil = 0.45 + 0.75 * light;
	} else {
		light = seen(light);
		wall = vec3(0.018, 0.025, 0.036) + vec3(0.34, 0.32, 0.32) * light;
		lit = min(max(light, 0.8 * seen(deep)), 1.8);
		lit = vec3(0.5, 0.52, 0.56) + 0.9 * mix(lit, vec3(max(lit.r, lit.b)), 0.4); // water by a fire stays blue
		veil = 0.34 + 0.8 * light;
	}
	vec3 rgb = mix(wall, here.rgb * lit + (day ? 0.0 : 0.035), here.a);
	vec3 cloud = mist.rgb / max(mist.a, 0.01);
	cloud = mix(cloud, vec3(max(cloud.r, max(cloud.g, cloud.b))), 0.5) * veil / (1.0 + 0.4 * max(light.r, light.g));
	return soft(mix(rgb, cloud, min(1.5 * mist.a, 0.85) * (1.0 - 0.45 * here.a)), own);
}
