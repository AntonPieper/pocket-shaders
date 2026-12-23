// Whether this is a frame that asks for new caves, at the start or by the
// command Caves, and their seed. Whoever includes this declares `controls`,
// `frame` and `startRandom` and includes layout.glsl and caves.glsl first.
#include "controls.glsl"

bool asksForCaves() {
	seed = floatBitsToInt(startRandom) + 7919 * frame;
	return frame == 0 || readControls().command == CAVES;
}
