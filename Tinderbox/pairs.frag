#version 300 es
precision highp float;
precision highp int;

// rules.glsl and what burns, as a picture: the column is a cell, the row its
// neighbour. The left half says when they react and what becomes of the
// cell, the right half the rest, which is read only when they do. It reads
// nothing that changes, so the app draws it once.
#pragma se target size=200x100
#include "materials.glsl"
#include "rows.glsl"
#include "rules.glsl"

out vec4 pixel;

const float BACK = 0.35; // the part of a flame's heat that goes back into the fuel

// Burning: the fuel and the air beside it. Most of what a fire leaves of the
// air is nitrogen, for that is most of the air.
void burning(int fuel, int air) {
	Material f = material(fuel);
	if (r.isKnown || f.ignites == 0.0 || air != OXYGEN && (air != AIR || f.needsOxygen)) {
		return;
	}
	bool isPure = air == OXYGEN; // faster and hotter
	float flame = min(isPure ? 1.35 * f.flame : f.flame, HOTTEST);
	r = Rule(true, f.ignites, isPure ? 4.0 * f.chance : f.chance, flame,
		ivec2(fuel, isPure ? f.gas : NITROGEN), ivec2(f.residue, f.gas), ivec2(f.cells, 4),
		(flame - 293.0) * vec2(BACK / (4.0 * f.capacity), 1.0));
}

// The rule for a and b, in this order.
void finds(int a, int b) {
	pair = ivec2(a, b);
	rules();
	burning(a, b);
}

void main() {
	int me = int(gl_FragCoord.x) % 100, other = int(gl_FragCoord.y);
	int like = material(me).like, others = material(other).like;
	// First the two themselves, then what they are like. Both ask in the same
	// order, so that both find the same rule. A loop, so that the rules are
	// compiled once and not six times.
	ivec2 it = ivec2(me, like), that = ivec2(other, others), a = me < other ? it : that, b = me < other ? that : it;
	ivec2 asks[6] = ivec2[6](ivec2(a.x, b.x), ivec2(b.x, a.x), ivec2(a.y, b.x), ivec2(a.x, b.y), ivec2(b.x, a.y), ivec2(b.y, a.x));
	bool isFirst = false;
	int asked = me; // whose rule it is: what becomes that, stays itself
	r.isKnown = false;
	for (int i = 0; i < 6 && !r.isKnown; ++i) {
		if (asks[i].x == asks[i].y && me != other) {
			continue; // two of the same is a matter of charges
		}
		isFirst = (i == 0 || i == 2 || i == 3) == (me <= other);
		asked = isFirst ? asks[i].x : asks[i].y;
		isAlike = i > 1;
		finds(asks[i].x, asks[i].y);
	}
	if (!r.isKnown) {
		pixel = vec4(0.0);
		return;
	}
	if (me == other) { // the right half is for the second of the two
		pixel = gl_FragCoord.x < 100.0
			? vec4(float(r.to.x | 128) / 255.0, 0.0, chanceByte(r.chance), gainByte(0.0))
			: vec4(r.rare.y, r.oneIn.y, 255, r.to.y) / 255.0;
		return;
	}
	int i = isFirst ? 0 : 1;
	int to = r.to[i] == asked ? me : r.to[i], rare = r.rare[i] == asked ? me : r.rare[i];
	pixel = gl_FragCoord.x < 100.0
		? vec4(float(to | 1 - i << 7) / 255.0, ceil(r.from / 16.0) / 255.0, chanceByte(r.chance), gainByte(r.warms[i]))
		: vec4(rare, r.oneIn[i], r.most / 16.0, 0.0) / 255.0;
}
