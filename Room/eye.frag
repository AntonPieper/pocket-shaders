#version 300 es
precision highp float;

/// Where the eye is (left pixel) and where the lamp hangs (right pixel).
///
/// The lamp's alpha is how far it has just moved. Both are passes' inputs
/// rather than uniforms so that `light.frag` can also ask for those of the
/// last frame.

#pragma se pass size=2x1
#pragma se input self frame=previous
uniform sampler2D before;

#include "room.glsl"

uniform vec2 resolution; // 2 x 1
uniform int frame; // frames drawn since load
uniform float timeDelta; // seconds since the last one
uniform vec3 gravity; // m/s^2 along the phone's axes; 0 without the sensor
uniform vec3 linear; // m/s^2, the phone's own movement
uniform vec2 mouse; // last touch, 0..1 of the screen
uniform int pointerCount; // fingers on the screen now
#pragma se output format=rgba16f
out vec4 place;

void main() {
	vec3 eye = texelFetch(before, ivec2(0, 0), 0).xyz;
	vec4 lamp = texelFetch(before, ivec2(1, 0), 0);
	bool start = frame == 0;

	// Tilting looks around the things; held at 45 degrees is straight on.
	vec2 tilt = -gravity.xy / 9.81 + vec2(0.0, 0.7);
	vec3 goal = vec3(clamp(1.2 * tilt, -0.8, 0.8), 2.05) + vec3(0.0, 0.2, 0.0);
	eye = start ? goal : mix(goal, eye, exp(-6.0 * timeDelta));

	// The lamp goes where the finger is, and stays there.
	vec3 hangs = start ? vec3(-0.25, 1.0, -0.2) : lamp.xyz;
	if (pointerCount > 0) {
		vec3 finger = vec3(mix(-0.8, 0.8, mouse.x), mix(-1.3, 1.5, mouse.y), -0.1);
		hangs = mix(finger, hangs, exp(-12.0 * timeDelta));
	}
	place = gl_FragCoord.x < 1.0 ? vec4(eye, 0.0) : vec4(hangs, distance(hangs, lamp.xyz));
}
