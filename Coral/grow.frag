#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

// The reef, one pixel per cell: two stuffs that react while they spread
// (Gray and Scott, 1984). Food is everywhere; coral eats it, doubles, and
// slowly dies. Food spreads twice as fast, so only what sticks out finds
// fresh food: that is why it grows into branches.
//
// One run is one step, and `steps=6` draws it six times a frame: each run
// goes on from what the run before drew, and the first from the last run of
// the frame before. Fingers plant in the first run of a frame. Before the
// first frame the reef is what seed.frag plants.
#pragma se pass scale=0.25 fps=60 steps=6
#pragma se output initial="seed.frag"
#pragma se input self frame=previous
uniform sampler2D reef;
#pragma se input "rocks.frag"
uniform sampler2D rocks;

#include "../lib/pack.glsl"

const float FEED = 0.0545; // food that comes in each step
const float DEATH = 0.0615; // coral that dies each step, besides
const float SAND = 0.0200; // how much more of it dies off the rocks

// `rocks` is the ground, and `reef` the coral one step before: food in red
// and green, coral in blue and alpha.
uniform vec2 resolution; // size of the reef in cells
uniform highp int frame; // runs of this pass since the start; highp, as it counts every run
uniform int pointerCount; // fingers on the screen now, 0..10
uniform vec3 pointers[10]; // x, y in cells of this picture, and pressure

vec2 reefAt(vec2 cell) {
	return unpackTwo(texture2D(reef, cell / resolution));
}

vec2 grow() {
	vec2 at = gl_FragCoord.xy;
	vec2 here = reefAt(at);
	vec2 spread = 0.2 * (reefAt(at + vec2(-1.0, 0.0)) + reefAt(at + vec2(1.0, 0.0)) +
			reefAt(at + vec2(0.0, -1.0)) + reefAt(at + vec2(0.0, 1.0))) +
		0.05 * (reefAt(at + vec2(-1.0, -1.0)) + reefAt(at + vec2(-1.0, 1.0)) +
			reefAt(at + vec2(1.0, -1.0)) + reefAt(at + vec2(1.0, 1.0))) - here;
	vec4 ground = texture2D(rocks, at / resolution);
	float death = DEATH + SAND * (1.0 - ground.b);
	// What spreads less makes finer branches; each rock has its own. At a
	// lower quality a cell is larger, so it spreads over fewer of them.
	float unit = min(resolution.x, resolution.y);
	float size = max(ground.a * min(unit * unit / (270.0 * 270.0), 1.0), 0.4);
	float eaten = here.x * here.y * here.y;
	return here + size * vec2(1.0, 0.5) * spread +
		vec2(FEED * (1.0 - here.x) - eaten, eaten - (FEED + death) * here.y);
}

void main(void) {
	vec2 next = grow();
	if (frame - frame / 6 * 6 == 0) {
		for (int i = 0; i < 10; ++i) {
			if (i >= pointerCount) {
				break;
			}
			if (distance(pointers[i].xy, gl_FragCoord.xy) < 4.0) {
				next = vec2(0.5, 0.4);
			}
		}
	}
	gl_FragColor = vec4(pack(next.x), pack(next.y));
}
