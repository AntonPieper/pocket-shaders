#version 300 es
precision highp float;
precision highp int;

/// The light without its specks: the mean with the neighbours, three times over.
///
/// First those 1 pixel away, then 2 and 4: nine looks a run reach 7 pixels
/// far. Only neighbours on the same thing, facing the same way and lit
/// about alike count, so edges and shadows stay. After Dammertz 2010
/// ("a-trous") and Schied 2017 (SVGF).

#pragma se pass scale=0.5 steps=3
#pragma se input "light.frag" output=lit
uniform sampler2D lit;
#pragma se input "light.frag" output=place
uniform sampler2D place;
uniform sampler2D backbuffer; // what the run before drew

uniform int frame; // runs since load, not frames
#pragma se output format=rgba16f
out vec4 smoothed;

const float ALIKE = 4.0; // more blurs shadows, less leaves specks

// The first run reads the light as it came, the others this picture.
vec4 lightAt(ivec2 pixel, int run) {
	return run == 0 ? texelFetch(lit, pixel, 0) : texelFetch(backbuffer, pixel, 0);
}

void main() {
	int run = frame % 3; // as many as `steps` above
	ivec2 here = ivec2(gl_FragCoord.xy), last = textureSize(lit, 0) - 1;
	vec4 mine = lightAt(here, run), me = texelFetch(place, here, 0);
	const vec3 GREEN = vec3(0.2126, 0.7152, 0.0722); // how bright a colour is
	float bright = dot(mine.rgb, GREEN);
	// The more frames are in it, the less two pixels differ by chance;
	// every run halves that again.
	float chance = ALIKE * (bright + 0.02) / sqrt(mine.a) / float(1 << run);

	vec4 sum = vec4(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		ivec2 there = here + ivec2(x, y) * (1 << run);
		if (any(lessThan(there, ivec2(0))) || any(greaterThan(there, last))) continue;
		vec4 other = texelFetch(place, there, 0);
		if (other.w != me.w) continue;
		vec3 its = lightAt(there, run).rgb;
		float weight = (x == 0 ? 2.0 : 1.0) * (y == 0 ? 2.0 : 1.0)
			* pow(max(dot(other.xyz, me.xyz), 0.0), 64.0)
			* exp(-abs(dot(its, GREEN) - bright) / chance);
		sum += weight * vec4(its, 1.0);
	}
	smoothed = vec4(sum.rgb / sum.a, mine.a);
}
