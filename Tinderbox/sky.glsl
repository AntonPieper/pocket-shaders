// Day. The room is open to the front, so the sky gets in everywhere: the
// more, the more room there is.
const float OPEN = 0.03; // a cell of air

vec3 sky(vec2 way) {
	return vec3(0.68, 0.76, 0.86) * (0.8 + 0.4 * way.y);
}

// The sun, from the front, the left and above. A thing as deep as the room
// throws a shadow of DEEP cells on the wall, soft at its end.
vec3 sun(vec2 uv) {
	const vec2 WAY = vec2(-0.55, 0.835);
	const float DEEP = 36.0;
	vec2 cells = vec2(textureSize(walls, 0));
	float clear = 1.0;
	for (float far = 1.0; far < DEEP;) {
		float stride = max(1.0, 0.15 * far);
		float dim = 0.9 * textureLod(walls, uv + WAY * far / cells, log2(stride) + 1.0).g; // a lone grain hardly counts
		clear *= mix(exp(-dim * stride), 1.0, far * far / DEEP / DEEP);
		far += stride;
	}
	return vec3(0.62, 0.55, 0.42) * clear;
}
