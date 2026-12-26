#version 300 es
precision highp float;
precision highp int;

/// A protein that folds itself. Take it with two fingers and tear it to a
/// string: its light goes out. Let go, and it finds its shape again, and
/// shines. Shake the phone to boil it.
///
/// #science #molecule #simulation
///
/// Start reading in `chain.frag`: there are its laws. `home.frag` is the shape
/// it comes back to, and the only thing here that knows it is this protein.
// 60 at most: the chain goes 64 steps in a picture, so at 120 it would fold
// twice as fast, for twice the battery.
#pragma se pass orientation=portrait fps=60
#pragma se input "ribbon.frag" filter=linear mipmap=linear
uniform highp sampler2D ribbon;
#pragma se input "eye.frag"
uniform highp sampler2D eyes;
uniform vec2 resolution;
out vec4 color;

void main() {
	vec2 uv = gl_FragCoord.xy / resolution, p = (2.0 * gl_FragCoord.xy - resolution) / resolution.x;
	vec4 eye = texelFetch(eyes, ivec2(0), 0);
	vec4 sharp = textureLod(ribbon, uv, 0.0);
	vec3 back = mix(vec3(0.006, 0.010, 0.016), vec3(0.001, 0.002, 0.004), dot(p, p) / 4.0);
	vec3 c = back * (1.0 - sharp.a) + sharp.rgb;

	// What is bright spills over: the ribbon again, smaller and smaller.
	vec3 spill = vec3(0.0);
	for (int l = 3; l < 7; ++l) {
		// Four looks beside each other hide the pixels of the small pictures.
		vec2 e = 0.75 * exp2(float(l)) / resolution;
		for (int i = 0; i < 4; ++i) spill += 0.25 * textureLod(ribbon, uv + e * (vec2(i & 1, i >> 1) * 2.0 - 1.0), float(l)).rgb;
	}
	c += (0.02 + 0.10 * eye.z) * spill * vec3(0.5, 1.0, 0.6);

	c = 1.0 - exp(-1.5 * c);
	color = vec4(pow(c, vec3(1.0 / 2.2)), 1.0);
}
