#version 300 es
precision highp float;
precision highp int;

/// One pixel that remembers: x the angle we look from, y how many ångström
/// half the picture is wide, z how strongly the light burns, w the warmth.
#pragma se pass size=1x1
#pragma se input self frame=previous
uniform highp sampler2D before;
#pragma se input "chain.frag" frame=previous output=place
uniform highp sampler2D chain;
#pragma se input "shape.frag"
uniform highp sampler2D shape;
#include "view.glsl"

uniform float timeDelta; // seconds since the last frame
uniform int frame; // number of the frame, from 0
uniform int pointerCount; // fingers on the screen
uniform vec3 linear; // how the phone is shaken, in m/s²
#pragma se output format=rgba32f
out vec4 eye;

void main() {
	eye = frame == 0 ? vec4(0.0, 42.0, 1.0, 0.0) : texelFetch(before, ivec2(0), 0);
	// Kept within one turn, so that it stays exact after hours.
	if (pointerCount == 0) eye.x = mod(eye.x + 0.25 * timeDelta, 6.2831853);

	// Step back until the whole chain is in the picture, however the screen
	// is turned.
	vec2 room = texelFetch(shape, ivec2(0), 0).xy * vec2(1.0, 0.85);
	float far = 0.0, lost = 0.0;
	for (int i = 0; i < BEADS; ++i) {
		vec4 p = texelFetch(chain, ivec2(i, 0), 0);
		vec3 v = seen(p.xyz, vec4(eye.x, 1.0, 0.0, 0.0));
		far = max(far, max(abs(v.x) / room.x, abs(v.y) / room.y));
		// The light needs its cage: count what is missing round the core.
		if (distance(p.xyz, texelFetch(chain, ivec2(CORE, 0), 0).xyz) < 14.0) lost += 1.0 - p.w;
	}
	eye.y += (max(1.15 * far, 34.0) - eye.y) * (1.0 - exp(-1.5 * timeDelta));
	eye.z += (smoothstep(28.0, 50.0, lost) - eye.z) * (1.0 - exp(-5.0 * timeDelta));

	// Shaking is heat, and heat leaves again.
	eye.w = min(eye.w * exp(-1.2 * timeDelta) + 0.35 * max(length(linear) - 3.0, 0.0) * timeDelta, 3.0);
}
