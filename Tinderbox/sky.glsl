// Night or day: where light comes from but from the things themselves.
const bool DAY = false;

// The room is open to the front, so a little of the sky gets in everywhere:
// the more, the more room there is. This much through a cell of air.
const float OPEN = DAY ? 0.013 : 0.005;

vec3 sky(vec2 way, bool day) {
	return day ? vec3(0.68, 0.76, 0.86) * (0.8 + 0.4 * way.y) : vec3(0.2, 0.3, 0.46) * (0.7 + 0.5 * way.y);
}
