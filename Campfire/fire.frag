#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

/// The fire, in large pixels: red its heat, green its smoke, blue the
/// embers that fly.
///
/// Every pixel takes what was a little below it in the picture before.
/// Heat loses some on the way, and which pixel it comes from and how much
/// it loses is left to chance: that makes the tongues. Heat that has cooled
/// is smoke, which only thins. One step a draw: `fps=` is the fire's speed.

#pragma se pass scale=0.1 fps=15
#pragma se output initial="first.frag"
#pragma se input self frame=previous
uniform sampler2D before;
#pragma se input "glow.frag" frame=previous
uniform sampler2D glow;

#include "../lib/noise.glsl"

uniform vec2 resolution; // size of this picture in its large pixels
uniform float time; // seconds since load
uniform int pointerCount; // fingers on the screen now, 0..10
uniform vec3 pointers[10]; // x, y in pixels of this picture, and pressure

const float FLAME = 1.0; // height of the flames
const float WIDTH = 0.13; // half the width of the fire, in screen widths

vec3 was(vec2 aside) {
	return texture2D(before, (gl_FragCoord.xy - aside) / resolution).rgb;
}

void main(void) {
	float unit = min(resolution.x, resolution.y);
	vec2 cell = floor(gl_FragCoord.xy);
	vec2 hearth = vec2(0.5 * resolution.x, 0.27 * resolution.y);
	vec2 p = (cell - hearth) / unit;
	float t = mod(time, 600.0);
	float stirred = texture2D(glow, vec2(0.5)).g; // 1 just poked, 0 long ago

	// Gusts as wide as a tongue push it aside, chance frays its rim.
	float chance = hash21(cell + 91.0 * fract(t * 0.317));
	float other = hash21(cell.yx + 57.0 * fract(t * 0.713));
	float gust = valueNoise(vec2(p.x * 9.0, p.y * 5.0 - 1.8 * t)) - 0.5;
	// A finger beside the fire is a draught that blows away from it.
	for (int i = 0; i < 10; ++i) {
		if (i >= pointerCount) {
			break;
		}
		vec2 d = (gl_FragCoord.xy - pointers[i].xy) / unit;
		gust += 0.12 * d.x / (dot(d, d) + 0.02) * exp(-8.0 * dot(d, d));
	}
	float aside = floor(gust * 2.4 + 0.5 + 0.9 * (chance - 0.5));
	// One row up or two, by chance: always two, and the odd rows would
	// burn apart from the even ones.
	float rise = 1.0 + step(0.3, other);
	float heat = was(vec2(aside, rise)).r;
	// Away from the middle the air is cold: so the fire comes to a point.
	// Stirred embers give more gas, and the flames go higher.
	float cold = 0.066 + 0.07 * p.x * p.x / (WIDTH * WIDTH) + 0.10 * max(p.y - 0.25, 0.0);
	cold *= (0.6 + 0.6 * chance) * (0.25 + 1.1 * valueNoise(vec2(p.x * 22.0 + 40.0, p.y * 5.0 - 2.0 * t)));
	float hot = heat;
	heat -= cold / (FLAME * (1.0 + 0.9 * stirred));

	// The embers: always hot, in the middle more than at the sides.
	if (p.y >= 0.0 && p.y < 0.03) {
		float bed = 1.0 - pow(abs(p.x) / WIDTH, 2.0);
		heat = max(heat, bed * (0.65 + 0.5 * valueNoise(vec2(p.x * 20.0, t * 3.0)) + 0.3 * stirred));
	}

	// Where a flame goes out, smoke begins. It rises slower than the flames,
	// wanders, and spreads: each pixel is the mean of two below it.
	float sway = floor(2.0 * (valueNoise(vec2(p.x * 3.0 + 9.0, p.y * 2.5 - 0.35 * t)) - 0.5) + 2.0 * chance - 0.5);
	float up = 1.0 + step(0.6, other);
	float smoke = 0.5 * (was(vec2(sway, up)).g + was(vec2(sway - 1.0, up)).g);
	smoke -= step(other, 0.4 + 0.5 * max(p.y - 0.6, 0.0)) / 255.0;
	if (hot > 0.0 && heat <= 0.0) {
		smoke += 0.22;
	}

	// Embers fly up with the hot air, each a single pixel, and burn down.
	// Poke the fire and it throws out a swarm. The wind is the same along a
	// row, so that no ember is lost or doubled on the way.
	float wind = floor(3.4 * valueNoise(vec2(p.y * 7.0 - 1.2 * t, 3.0)) - 1.2);
	float ember = was(vec2(wind, 2.0)).b - 0.012 - 0.05 * step(0.7, chance);
	if (p.y > 0.05 && p.y < 0.12 && abs(p.x) < 0.6 * WIDTH && hash21(cell + 31.0 * fract(t * 0.531)) < 0.004 + 0.03 * stirred) {
		ember = 0.6 + 0.4 * other;
	}
	gl_FragColor = vec4(heat, smoke, ember, 1.0);
}
