// Calm: everything keeps its colour, and what shines glows around it.
vec3 shade(vec2 uv, vec4 here, vec3 own) {
	vec3 light = lightOf(texture(lamp, uv));
	vec4 mist = texture(haze, uv);
	vec3 wall = mix(vec3(0.045, 0.075, 0.095), vec3(0.075, 0.13, 0.16), uv.y);
	vec3 rgb = mix(wall + 0.2 * light, here.rgb * (0.85 + 0.8 * light), here.a);
	float veil = min(1.5 * mist.a, 0.85) * (1.0 - 0.45 * here.a);
	rgb = mix(rgb, mist.rgb / max(mist.a, 0.01) * (0.6 + 0.8 * light), veil);
	return soft(rgb, own);
}
