#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif

// The pressure. Where more air flows in than out, pressure rises until as
// much leaves. One run brings a pixel closer to what its four neighbours
// and the air piling up at it ask for; `steps=4` draws it four times a
// frame, each run from what the run before left, and the first from the
// pressure of the frame before, so the next frame goes on from this one.
// Red and green hold the pressure, blue and alpha the air piling up.
#pragma se pass scale=0.125 fps=60 steps=4
#pragma se output initial="still.frag"
#pragma se input self frame=previous
uniform sampler2D last;
#pragma se input "push.frag"
uniform sampler2D push;

#include "fluid.glsl"

uniform highp int frame; // runs of this pass since the start; highp, as it counts every run

// One round of solving, given how much air piles up here.
vec4 solve(float piling) {
	vec2 px = 1.0 / resolution;
	vec2 at = gl_FragCoord.xy * px;
	float sum = unpackSigned(texture2D(last, at + vec2(px.x, 0.0))).x +
		unpackSigned(texture2D(last, at - vec2(px.x, 0.0))).x +
		unpackSigned(texture2D(last, at + vec2(0.0, px.y))).x +
		unpackSigned(texture2D(last, at - vec2(0.0, px.y))).x;
	// The room is open at the top: no pressure holds the smoke there.
	float closed = step(gl_FragCoord.y, resolution.y - 1.0);
	return packSigned(vec2(0.25 * closed * (sum - piling * FASTEST / PRESSURE), piling));
}

void main(void) {
	// The air that piles up is measured once, in the first run of a frame,
	// from the air pushed; the runs after it read it again from blue and alpha.
	float piling;
	if (frame - frame / 4 * 4 == 0) {
		vec2 px = 1.0 / resolution;
		vec2 at = gl_FragCoord.xy * px;
		piling = 0.5 * (unpackSigned(texture2D(push, at + vec2(px.x, 0.0))).x -
			unpackSigned(texture2D(push, at - vec2(px.x, 0.0))).x +
			unpackSigned(texture2D(push, at + vec2(0.0, px.y))).y -
			unpackSigned(texture2D(push, at - vec2(0.0, px.y))).y);
	} else {
		piling = unpackSigned(texture2D(last, gl_FragCoord.xy / resolution)).y;
	}
	gl_FragColor = solve(piling);
}
