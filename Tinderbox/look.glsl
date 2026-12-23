// How a cell looks and how it shines, in the room and on the toolbox.
#include "switch.glsl"

// The light of something that hot: none below 800 kelvin, then a dull red,
// orange, yellow and white.
vec3 embers(float kelvin) {
	float t = clamp((kelvin - 780.0) / 2400.0, 0.0, 1.0);
	return vec3(3.6 * t, 3.2 * pow(t, 1.5), 3.0 * pow(t, 2.8));
}

// Gas that is so hot that it shines: a flame. How bright it is, is its heat.
bool isFlame(Cell c) {
	return c.kind == GAS && c.id != AIR && c.heat > 800;
}

float bright(Cell c) {
	return smoothstep(850.0, 1550.0, float(c.heat));
}

// Its colour, and how much it hides.
vec4 flame(Cell c) {
	return vec4(mix(vec3(0.8, 0.18, 0.04), vec3(1.0, 0.78, 0.3), bright(c)), 0.8 * bright(c));
}

// A gas that is drawn as a haze. Nitrogen is as clear as air.
bool isHaze(Cell c) {
	return c.kind == GAS && c.id != AIR && c.id != NITROGEN && c.id != SPARK && !isFlame(c);
}

// How a switch looks, one of two ways. SLATS: closed a bright plate, open cut
// into slanted slats with the wall between them. FRAME: closed a filled
// brass plate, open only its rim (world.frag empties it).
const int SLATS = 0, FRAME = 1, SWITCH_LOOK = SLATS;

vec4 switchLook(Cell c, ivec2 at) {
	bool isOpen = isCut(c);
	if (SWITCH_LOOK == FRAME) {
		return vec4(isOpen ? vec3(0.62, 0.42, 0.2) : vec3(1.0, 0.8, 0.36), 1.0);
	}
	if (!isOpen) {
		return vec4(0.66, 0.96, 0.92, 1.0);
	}
	return vec4(0.3, 0.55, 0.6, (at.x + 2 * at.y) % 9 < 4 ? 1.0 : 0.0);
}

// The light a cell gives. A hot gas gives none, unless it burns.
vec3 shine(Cell c, vec4 look) {
	vec3 light = look.rgb * look.a;
	if (c.id == SPARK) {
		light *= 2.0;
	} else if (isFlame(c)) {
		light = mix(vec3(0.95, 0.33, 0.06), vec3(1.8, 1.05, 0.3), bright(c)) * bright(c);
	} else if (c.kind == LIQUID) { // a skin of darker flecks drifts on a melt
		float fleck = float(c.shade) / 15.0;
		light = (light + embers(float(c.heat))) * (1.1 - 0.5 * fleck * fleck);
	} else if (c.kind != GAS || look.a > 0.0) {
		light += embers(float(c.heat));
	}
	if (c.id == SWITCH && !isCut(c)) { // closed is seen in the dark
		light += 0.22 * switchLook(c, ivec2(0)).rgb;
	}
	if (c.id == LAMP) {
		light += vec3(2.4, 1.9, 1.15) * min(float(c.data) / 25.0, 1.0);
	} else if (c.data > 0 && about(c.id, HEAT).z < 1.0) {
		light += vec3(0.1, 0.17, 0.22) * float(c.data) / 12.0;
	}
	return light;
}

// How much light a cell swallows on the way through, for red, green and
// blue: its own colour gets through best. 0 is clear, 1 a wall.
vec3 dims(Cell c, vec4 look) {
	if (isFlame(c)) {
		return vec3(0.02 + 0.06 * bright(c));
	}
	float dark = about(c.id, START).z;
	if (c.kind == GAS) {
		dark = min(dark, 0.06); // the vapour of a metal is no wall
	}
	return dark == 1.0 ? vec3(1.0) : dark * (1.6 - 1.3 * look.rgb / max(look.r, max(look.g, look.b)));
}

// Its colour in white light, and how much it hides what is behind it. `open`
// says whether there is air above it and below it.
vec4 looks(Cell c, ivec2 at, bvec2 open) {
	vec4 look = about(c.id, LOOK);
	vec3 rgb = look.rgb;
	float hides = 1.0;
	float grain = float(c.shade) / 15.0 - 0.5;
	if (c.kind == POWDER) {
		rgb *= 1.0 + 0.36 * grain;
	} else if (c.kind == LIQUID) {
		hides = 0.9;
		rgb *= !open.x ? 1.0 : open.y ? 0.85 : 1.35; // a drop is darker than a surface
	} else if (c.kind == SOLID) {
		rgb *= open.x ? 1.22 : open.y ? 0.8 : 1.0;
	}
	if (isFlame(c)) {
		return flame(c);
	}
	switch (c.id) {
	case SWITCH: {
		vec4 face = switchLook(c, at);
		rgb = face.rgb * (open.x ? 1.15 : open.y ? 0.85 : 1.0);
		hides = face.a;
		break;
	}
	case STONE: rgb *= 0.94 + 0.16 * roll(at / 3, 1).x + 0.06 * grain; break;
	case WOOD: rgb *= 0.86 + 0.24 * roll(ivec2(at.x / 11, at.y / 2), 2).x + 0.06 * grain; break;
	case PLANT: rgb = c.data == 0 && c.shade == 15 ? vec3(0.95, 0.62, 0.72) : rgb * (1.0 + 0.5 * grain); break;
	case GLASS: hides = open.x || open.y ? 0.75 : 0.4; break;
	case ICE: hides = 0.8; rgb *= 0.95 + 0.14 * roll(at / 2, 3).x; break;
	case TNT: rgb *= at.y % 6 == 0 ? 0.7 : 1.0; break;
	case BATTERY: rgb *= at.x % 4 == 0 ? 1.35 : 1.0; break;
	case HEATER: case COOLER: rgb *= (at.x + at.y) % 4 < 2 ? 1.2 : 0.9; break;
	case FUSE: rgb *= (at.x + at.y) % 3 == 0 ? 0.7 : 1.05; break;
	case SPRING: rgb = c.data + c.shade > 0 && (at.x + at.y) % 3 != 0 ? mix(rgb, about(c.data | c.shade << 6, LOOK).rgb, 0.85) : rgb; break;
	case DRAIN: rgb *= 0.8 + 1.2 * roll(at, 4).x; break;
	}
	return vec4(min(rgb, 1.0), hides);
}
