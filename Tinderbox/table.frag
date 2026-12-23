#version 300 es
precision highp float;
precision highp int;

// The materials as a picture that every pass can look into: a column for
// each, a row for each four numbers. It reads nothing that changes, so
// the app draws it once. table.glsl reads it.
#pragma se target size=100x10
#include "materials.glsl"
#include "rows.glsl"

out vec4 pixel;

vec2 bytes(float kelvins) {
	return vec2(floor(kelvins / 256.0), mod(floor(kelvins), 256.0)) / 255.0;
}

vec4 change(Change c) {
	float chance = c.chance > 1.0 ? 128.0 + c.chance / 16.0 : 127.0 * sqrt(c.chance);
	return vec4(ceil(chance), c.to, c.rare, c.oneIn) / 255.0;
}

void main() {
	Material m = material(int(gl_FragCoord.x));
	switch (int(gl_FragCoord.y)) {
	case LOOK: pixel = vec4(m.colour, m.push > 0.5 ? 1.0 : 0.0); break;
	case BODY: pixel = vec4(float(m.kind) / 3.0, m.density / 255.0, m.runny, m.kind == GAS ? min(5.0 * m.density, 150.0) / 255.0 : 0.0); break;
	case HEAT:
		// A quarter of a MJ is 1, and only 1, 2, 4, 8 and 16 there are: so heat goes over without a rest.
		pixel = vec4(sqrt(m.conduct), exp2(clamp(floor(log2(4.0 * m.capacity) + 0.5), 0.0, 4.0)) / 255.0,
			ceil(m.wire / 16.0) / 255.0, (m.warms / 4.0 + 128.0) / 255.0);
		break;
	case START: pixel = vec4(bytes(m.start), m.dim, float(m.mixes)); break;
	case BREAK: pixel = vec4(m.strength, float(m.shards) / 255.0, gainByte(m.flash), sqrt(m.push)); break;
	case LIMITS: pixel = vec4(bytes(m.hot.at), bytes(m.cold.at)); break;
	case STATES: pixel = vec4(bytes(m.melts), bytes(m.boils)); break;
	case TAKES: pixel = vec4(vec3(m.melting, m.boiling, m.most) / 4080.0, gainByte(m.gain)); break;
	case WHEN_HOT: pixel = change(m.hot); break;
	case WHEN_COLD: pixel = change(m.cold); break;
	}
}
