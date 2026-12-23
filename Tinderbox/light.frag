#version 300 es
precision highp float;
precision highp int;

// The light at every place, with shadows. Rays go out from points all over
// the world: near ones from many points in few directions, far ones from
// few points in many (radiance cascades, by Alexander Sannikov). A run is
// one distance, the farthest first, and adds what the run before it found
// further out. The last one sums up. So it costs the same whatever shines.
// All of it takes two frames, half in each; lamp.frag waits for the end.
#pragma se target size=128x160 fps=60 steps=3

#pragma se input "light.frag" frame=previous filter=linear
uniform sampler2D farther;
#pragma se input "glow.frag" output=lamps filter=linear mipmap=linear
uniform sampler2D lamps;
#pragma se input "glow.frag" output=walls filter=linear mipmap=linear
uniform sampler2D walls;
#pragma se input "controls.frag"
uniform sampler2D controls;

uniform int frame; // runs since the start

#include "rays.glsl"
#include "sky.glsl"
#include "layout.glsl"
#include "controls.glsl"

out vec4 pixel;

const int LEVELS = 5; // and the sum: twice the steps= above
const int STRIDES = 10; // of a ray

// What one of n x n directions found, around uv.
vec3 found(vec2 uv, int n, int way) {
	vec2 size = vec2(textureSize(farther, 0)), part = size / float(n);
	vec2 at = clamp(uv * part, vec2(0.5), part - 0.5);
	return lightOf(textureLod(farther, (vec2(way % n, way / n) * part + at) / size, 0.0));
}

// The light that comes to `at` from between `from` and `from + far`, in cells.
vec3 ray(vec2 at, vec2 way, float from, float far, bool day, out vec3 clear) {
	vec2 cells = vec2(textureSize(walls, 0));
	float stride = far / float(STRIDES), air = open(day);
	float blur = max(log2(stride) - 0.5, 0.0);
	vec3 light = vec3(0.0);
	clear = vec3(1.0);
	for (int i = 0; i < STRIDES; ++i) {
		vec2 p = (at + way * (from + (float(i) + 0.5) * stride)) / cells;
		if (any(lessThan(p, vec2(0.0))) || any(greaterThan(p, vec2(1.0)))) {
			light += clear * sky(way, day);
			clear = vec3(0.0);
			break;
		}
		vec3 dim = textureLod(walls, p, blur).rgb * DENSE + air;
		vec3 past = exp(-dim * stride);
		vec3 gives = textureLod(lamps, p, blur).rgb * GLARE * DENSE + air * sky(way, day);
		light += clear * gives / dim * (1.0 - past);
		clear *= past;
	}
	return light;
}

// What the four points around uv found further out, in the directions of
// this one. Their rays begin beside its end: one behind a wall from there
// does not count, else light would leak through thin walls.
vec3 further(vec2 uv, int n, int way, vec2 end) {
	vec2 cells = vec2(textureSize(walls, 0));
	ivec2 part = textureSize(farther, 0) / n;
	vec2 at = uv * vec2(part) - 0.5;
	vec3 sum = vec3(0.0);
	float all = 1e-3;
	for (int i = 0; i < 4; ++i) {
		vec2 point = floor(at) + vec2(i & 1, i >> 1);
		vec2 near = 1.0 - abs(at - point);
		vec2 gap = (point + 0.5) / vec2(part) * cells - uv * cells;
		float dim = textureLod(walls, (end + 0.5 * gap) / cells, log2(length(gap)) - 1.0).g * DENSE;
		float counts = near.x * near.y * exp(-dim * length(gap));
		ivec2 from = clamp(ivec2(point), ivec2(0), part - 1);
		for (int k = 4 * way; k < 4 * way + 4; ++k) {
			sum += 0.25 * counts * lightOf(texelFetch(farther, ivec2(k % n, k / n) * part + from, 0));
		}
		all += counts;
	}
	return sum / all;
}

// The sun, from the front, the left and above. A thing as deep as the room
// throws a shadow of DEEP cells on the wall, soft at its end.
vec3 sun(vec2 uv) {
	const vec2 WAY = vec2(-0.55, 0.835);
	const float DEEP = 72.0;
	vec2 cells = vec2(textureSize(walls, 0));
	float clear = 1.0;
	for (float far = 1.0; far < DEEP;) {
		float stride = max(1.0, 0.15 * far);
		float dim = 0.9 * textureLod(walls, uv + WAY * far / cells, log2(stride) + 1.0).g; // a lone grain hardly counts
		clear *= mix(exp(-dim * stride), 1.0, far * far / DEEP / DEEP);
		far += stride;
	}
	return vec3(0.62, 0.55, 0.42) * clear;
}

void main() {
	ivec2 size = textureSize(farther, 0), at = ivec2(gl_FragCoord.xy);
	vec2 cells = vec2(textureSize(walls, 0));
	bool day = readControls().day;
	int level = LEVELS - 1 - frame % (LEVELS + 1);
	if (level < 0) {
		vec2 uv = gl_FragCoord.xy / vec2(size);
		vec3 sum = vec3(0.0);
		for (int i = 0; i < 4; ++i) {
			sum += 0.25 * found(uv, 2, i);
		}
		pixel = packLight(day ? sum + sun(uv) : sum);
		return;
	}
	int n = 2 << level;
	ivec2 part = size / n;
	vec2 uv = (vec2(at % part) + 0.5) / vec2(part);
	int way = at.x / part.x + at.y / part.y * n;
	float angle = 6.2831853 * (float(way) + 0.5) / float(n * n);
	float near = 2.0 * cells.x / float(size.x); // the first ray, in cells
	float far = near * float(1 << 2 * level);
	vec2 heading = vec2(cos(angle), sin(angle));
	vec3 clear;
	vec3 light = ray(uv * cells, heading, (far - near) / 3.0, far, day, clear);
	if (level < LEVELS - 1 && clear.g > 0.01) {
		light += clear * further(uv, 2 * n, way, uv * cells + heading * (far + (far - near) / 3.0));
	}
	pixel = vec4(packLight(light).rgb, 0.0); // not the sum yet
}
