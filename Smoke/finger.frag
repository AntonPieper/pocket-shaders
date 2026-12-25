#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

/// The finger, in two pixels, for the next frame to know how far it moved.
///
/// 0: where it was in this frame; 0, 0 without a finger. 1: how many
/// fingers there were.

#pragma se pass size=2x1 fps=60
#include "../lib/pack.glsl"

uniform vec2 resolution; // size of this picture: 2, 1
uniform int pointerCount; // fingers on the screen now
uniform vec3 pointers[10]; // x, y in pixels of this picture

void main(void) {
	gl_FragColor = vec4(0.0);
	if (pointerCount > 0) {
		vec2 at = pointers[0].xy / resolution;
		gl_FragColor = vec4(pack(at.x), pack(at.y));
		if (gl_FragCoord.x > 1.0) gl_FragColor = vec4(float(pointerCount) / 255.0);
	}
}
