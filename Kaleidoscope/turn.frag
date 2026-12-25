#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

/// How far the tube is turned, in two pixels.
///
/// 0: red and green the angle, blue and alpha the angle of the finger a frame
/// ago. Both are 0..1 of a full turn; 0 for the finger means that none was
/// down. 1: how many fingers there were.

#pragma se pass size=2x1
#pragma se input self frame=previous
uniform sampler2D before;

#include "../lib/pack.glsl"

const float REST = 150.0; // seconds for a turn while nobody touches it
const float START = 0.5; // 0..1, the turn it begins with

uniform int frame; // frames drawn since load
uniform float timeDelta; // seconds the frame before took
uniform vec2 mouse; // last touch, 0..1 of the screen
uniform int pointerCount; // fingers on the screen now, 0..10

void main(void) {
	vec4 was = texture2D(before, vec2(0.25, 0.5));
	float turn = frame == 0 ? START : unpack(was.rg);
	float last = frame == 0 ? 0.0 : unpack(was.ba);

	// Where a finger comes or goes, the first one may be another: it is
	// just put down, and has not moved.
	int fingers = int(255.0 * texture2D(before, vec2(0.75, 0.5)).r + 0.5);
	if (pointerCount != fingers) last = 0.0;

	float now = 0.0;
	if (pointerCount > 0) {
		vec2 p = mouse - 0.5;
		now = clamp(fract(atan(p.y, p.x + 1e-5) / 6.2831853), 0.001, 1.0);
	}
	if (now > 0.0 && last > 0.0) {
		// The shorter way round, so that passing 1 to 0 is a small step.
		turn += fract(now - last + 0.5) - 0.5;
	} else if (now == 0.0) {
		turn += min(timeDelta, 0.1) / REST;
	}
	gl_FragColor = vec4(pack(fract(turn)), pack(now));
	if (gl_FragCoord.x > 1.0) gl_FragColor.r = float(pointerCount) / 255.0;
}
