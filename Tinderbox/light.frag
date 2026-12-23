#version 300 es
precision highp float;
precision highp int;

// The light around what shines, a pixel for 4 x 4 cells. Each frame it
// spreads a pixel further and fades; a wall lets little of it in.
#pragma se target size=45x100 fps=60

#pragma se input "light.frag" frame=previous
uniform sampler2D before;
#pragma se input "glow.frag" output=lamps filter=linear mipmap=linear
uniform sampler2D lamps;
#pragma se input "glow.frag" output=walls filter=linear mipmap=linear
uniform sampler2D walls;

#include "rays.glsl"

out vec4 pixel;

void main() {
	ivec2 at = ivec2(gl_FragCoord.xy), size = textureSize(before, 0);
	vec2 uv = gl_FragCoord.xy / vec2(size);
	vec3 old = vec3(0.0);
	for (int i = 0; i < 9; ++i) {
		ivec2 way = ivec2(i % 3, i / 3) - 1;
		old += lightOf(texelFetch(before, clamp(at + way, ivec2(0), size - 1), 0)) / 9.0;
	}
	vec3 clear = exp(-textureLod(walls, uv, 2.0).rgb * DENSE);
	pixel = packLight(0.95 * clear * old + 0.6 * textureLod(lamps, uv, 2.0).rgb * GLARE);
}
