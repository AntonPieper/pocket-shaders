#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

/// A campfire at night in large pixels, with smoke, embers and a tent in its light.
///
/// Poke the fire with a finger: the flames grow, embers fly and the camp
/// gets brighter. Beside the fire a finger is a draught.
///
/// It costs next to nothing: each picture has a hundredth of the screen's
/// pixels and is drawn 15 times a second.
///
/// 1. `camp.frag`: the place, which never changes
/// 2. `fire.frag`: heat, smoke and embers, which rise, cool and break up
/// 3. `glow.frag`: how much light that fire gives
/// 4. this file: the light on the place, and the fire before it
///
/// Change first: `FLAME` in `fire.frag`, or `scale=` in the three large
/// files (smaller, larger pixels).

#pragma se pass scale=0.1 fps=15 present=nearest
#pragma se input "camp.frag"
uniform sampler2D camp;
#pragma se input "fire.frag"
uniform sampler2D fire;
#pragma se input "glow.frag"
uniform sampler2D glow;

uniform vec2 resolution; // size of this picture in its large pixels

// The colours of the fire from cool to hot, few and flat.
vec3 flame(float heat) {
	return heat < 0.16 ? vec3(0.35, 0.07, 0.06) : heat < 0.32 ? vec3(0.68, 0.15, 0.07) :
		heat < 0.50 ? vec3(0.92, 0.36, 0.09) : heat < 0.72 ? vec3(0.99, 0.65, 0.20) : vec3(1.0, 0.90, 0.58);
}

// 0..1 in an order that spreads evenly over 4 x 4 pixels (Bayer, 1973):
// it turns a smooth light into steps that still look smooth from afar.
float dither(vec2 p) {
	vec2 a = mod(p, 2.0);
	vec2 b = mod(floor(p / 2.0), 2.0);
	float fine = mod(2.0 * a.x + 3.0 * a.y, 4.0);
	float coarse = mod(2.0 * b.x + 3.0 * b.y, 4.0);
	return (4.0 * fine + coarse + 0.5) / 16.0;
}

void main(void) {
	float unit = min(resolution.x, resolution.y);
	vec2 cell = floor(gl_FragCoord.xy);
	vec2 hearth = vec2(0.5 * resolution.x, 0.27 * resolution.y);
	vec2 p = (cell - hearth) / unit;
	vec2 uv = gl_FragCoord.xy / resolution;

	// As bright as the fire burns, from as high as its flames stand.
	float light = texture2D(glow, vec2(0.5)).r;
	p.y -= 0.10 * light;
	float near = 2.0 * light / (1.0 + 13.0 * dot(p * vec2(0.9, 1.15), p * vec2(0.9, 1.15)));
	near = floor(near * 7.0 + dither(cell)) / 7.0;

	// Alpha of the camp says how much of this light a thing takes.
	vec4 place = texture2D(camp, uv);
	vec3 color = place.rgb + place.a * near * vec3(0.95, 0.40, 0.14);

	// Smoke hides the stars a little and takes the light from below.
	vec3 burning = texture2D(fire, uv).rgb;
	float smoke = floor(burning.g * 7.0 + dither(cell)) / 7.0;
	color = mix(color, vec3(0.055, 0.060, 0.075) + near * vec3(0.55, 0.26, 0.12), min(1.2 * smoke, 0.75));

	if (burning.b > 0.04) {
		color = mix(vec3(0.6, 0.14, 0.06), vec3(1.0, 0.75, 0.35), burning.b);
	}
	if (burning.r > 0.06) {
		color = flame(burning.r);
	}
	gl_FragColor = vec4(color, 1.0);
}
