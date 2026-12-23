#version 300 es
precision highp float;
precision highp int;

// The light at every place, with shadows. Rays go out from points all over
// the world: near ones from many points in few directions, far ones from
// few points in many (radiance cascades, by Alexander Sannikov). A run is
// one distance, the farthest first, and adds what the run before it found
// further out. The last one sums up. So it costs the same whatever shines.
#pragma se target size=192x416 fps=60 steps=6

#pragma se input "light.frag" frame=previous filter=linear
uniform sampler2D farther;
#pragma se input "glow.frag" output=lamps filter=linear mipmap=linear
uniform sampler2D lamps;
#pragma se input "glow.frag" output=walls filter=linear mipmap=linear
uniform sampler2D walls;

uniform int frame; // runs since the start

#include "rays.glsl"
#include "sky.glsl"

out vec4 pixel;

const int LEVELS = 5; // steps= is one more
const int STRIDES = 16; // of a ray

// What one of n x n directions found, around uv.
vec3 found(vec2 uv, int n, int way) {
	vec2 size = vec2(textureSize(farther, 0)), part = size / float(n);
	vec2 at = clamp(uv * part, vec2(0.5), part - 0.5);
	return lightOf(textureLod(farther, (vec2(way % n, way / n) * part + at) / size, 0.0));
}

// The light that comes to `at` from between `from` and `from + far`, in cells.
vec3 ray(vec2 at, vec2 way, float from, float far, out vec3 clear) {
	vec2 cells = vec2(textureSize(walls, 0));
	float stride = far / float(STRIDES);
	float blur = max(log2(stride) - 0.5, 0.0);
	vec3 light = vec3(0.0);
	clear = vec3(1.0);
	for (int i = 0; i < STRIDES; ++i) {
		vec2 p = (at + way * (from + (float(i) + 0.5) * stride)) / cells;
		if (any(lessThan(p, vec2(0.0))) || any(greaterThan(p, vec2(1.0)))) {
			light += clear * sky(way);
			clear = vec3(0.0);
			break;
		}
		vec3 dim = textureLod(walls, p, blur).rgb * DENSE + OPEN;
		vec3 past = exp(-dim * stride);
		vec3 gives = textureLod(lamps, p, blur).rgb * GLARE * DENSE + OPEN * sky(way);
		light += clear * gives / dim * (1.0 - past);
		clear *= past;
	}
	return light;
}

void main() {
	ivec2 size = textureSize(farther, 0), at = ivec2(gl_FragCoord.xy);
	vec2 cells = vec2(textureSize(walls, 0));
	int level = LEVELS - 1 - frame % (LEVELS + 1);
	if (level < 0) {
		vec2 uv = gl_FragCoord.xy / vec2(size);
		vec3 sum = vec3(0.0);
		for (int i = 0; i < 4; ++i) {
			sum += 0.25 * found(uv, 2, i);
		}
		pixel = packLight(sum + sun(uv));
		return;
	}
	int n = 2 << level;
	ivec2 part = size / n;
	vec2 uv = (vec2(at % part) + 0.5) / vec2(part);
	int way = at.x / part.x + at.y / part.y * n;
	float angle = 6.2831853 * (float(way) + 0.5) / float(n * n);
	float near = 2.0 * cells.x / float(size.x); // the first ray, in cells
	float far = near * float(1 << 2 * level);
	vec3 clear;
	vec3 light = ray(uv * cells, vec2(cos(angle), sin(angle)), (far - near) / 3.0, far, clear);
	if (level < LEVELS - 1) {
		for (int i = 0; i < 4; ++i) {
			light += 0.25 * clear * found(uv, 2 * n, 4 * way + i);
		}
	}
	pixel = packLight(light);
}
