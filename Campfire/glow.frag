#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

/// How bright the fire burns, in one pixel: red the light it gives, green
/// how lately somebody poked it.
///
/// The light is the mean of the heat over the hearth. So the camp is as
/// bright as the flames are high, and nothing has to pretend a flicker.

#pragma se pass size=1x1 fps=15
#pragma se input self frame=previous
uniform sampler2D before;
#pragma se input "fire.frag"
uniform sampler2D fire;

uniform vec2 resolution; // size of this picture: one pixel
uniform int pointerCount; // fingers on the screen now, 0..10
uniform vec3 pointers[10]; // x, y in pixels of this picture, and pressure

void main(void) {
	vec2 last = texture2D(before, vec2(0.5)).rg;
	float heat = 0.0;
	for (int y = 0; y < 12; ++y) {
		for (int x = 0; x < 8; ++x) {
			vec2 at = vec2(0.36 + 0.04 * float(x), 0.275 + 0.02 * float(y));
			heat += texture2D(fire, at).r / 96.0;
		}
	}
	// An eye, and the smoke around, take a moment to follow.
	float light = mix(last.r, clamp(4.0 * heat, 0.0, 1.0), 0.6);

	// A poke lasts about four seconds.
	float stirred = max(last.g - 4.0 / 255.0, 0.0);
	for (int i = 0; i < 10; ++i) {
		if (i >= pointerCount) {
			break;
		}
		vec2 d = abs(pointers[i].xy / resolution - vec2(0.5, 0.30));
		if (d.x < 0.2 && d.y < 0.08) {
			stirred = 1.0;
		}
	}
	gl_FragColor = vec4(light, stirred, 0.0, 1.0);
}
