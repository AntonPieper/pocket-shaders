// Night. The room is open to the front, so a little of the sky gets in
// everywhere: the more, the more room there is.
const float OPEN = 0.012; // a cell of air

vec3 sky(vec2 way) {
	return vec3(0.20, 0.30, 0.46) * (0.7 + 0.5 * way.y);
}

vec3 sun(vec2 uv) {
	return vec3(0.0);
}
