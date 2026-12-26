#version 300 es
precision highp float;
precision highp int;

/// How near each piece of the ribbon is.
#pragma se pass size=1135x1
#pragma se input "chain.frag" output=place
uniform highp sampler2D chain;
#pragma se input "eye.frag"
uniform highp sampler2D eyes;
#include "view.glsl"
#include "ribbon.glsl"
#pragma se output format=r32f
out vec4 near;

void main() {
	int n = int(gl_FragCoord.x);
	near = vec4(seen(curve(n / PIECES, (float(n % PIECES) + 0.5) / float(PIECES)), texelFetch(eyes, ivec2(0), 0)).z);
}
