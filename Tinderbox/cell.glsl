// What a cell holds, and how it fits into the two pixels matter.frag keeps
// of it. Everybody reads and writes cells through these functions.
//
//   what  r  the material, 7 bits; lit, 1 bit
//         g  heat, its lower 8 bits
//         b  heat, its upper 4 bits; shade, 4 bits
//         a  data, 6 bits; kind, 2 bits
//   way   r  speed to the right, 8 bits
//         g  speed upwards, 8 bits
//         ba press, 16 bits
#ifndef CELL_GLSL
#define CELL_GLSL

const int GAS = 0, LIQUID = 1, POWDER = 2, SOLID = 3;

struct Cell {
	int id; // which material: a number of materials.glsl
	int kind; // how it moves now: GAS, LIQUID, POWDER or SOLID
	int heat; // in kelvin, 0..4095
	int data; // 0..63, what the material makes of it: a charge, sap, what a spring gives
	bool lit; // it burns
	int shade; // 0..15, the look of a grain
	vec2 speed; // in cells a frame, up to FASTEST each way
	float press; // in a liquid: what weighs on it; below 0 it is pulled apart
};

const float FASTEST = 7.9;
const float DEEPEST = 64.0, TENSEST = -16.0; // the bounds of press

// Speeds are kept as roots, so that slow ones have fine steps.
float speedOf(int code) {
	float root = float(code - 127) / 127.0;
	return FASTEST * root * abs(root);
}

// What does not fit the steps, the dice decide: so a small push counts too.
int codeOf(float speed, float dice) {
	float root = sign(speed) * sqrt(min(abs(speed) / FASTEST, 1.0));
	return int(floor(root * 127.0 + 127.0 + clamp(dice, 0.02, 0.98)));
}

Cell unpack(vec4 what, vec4 way) {
	ivec4 a = ivec4(what * 255.0 + 0.5), b = ivec4(way * 255.0 + 0.5);
	return Cell(a.r & 127, a.a >> 6, a.g | (a.b & 15) << 8, a.a & 63, a.r > 127, a.b >> 4,
		vec2(speedOf(b.r), speedOf(b.g)), mix(TENSEST, DEEPEST, float(b.b | b.a << 8) / 65280.0));
}

// For who needs neither speed nor press.
Cell unpack(vec4 what) {
	return unpack(what, vec4(127.0, 127.0, 0.0, 51.0) / 255.0);
}

vec4 packWhat(Cell c) {
	return vec4(c.id | int(c.lit) << 7, c.heat & 255, c.heat >> 8 | c.shade << 4, c.data | c.kind << 6) / 255.0;
}

vec4 packWay(Cell c, vec2 dice) {
	int press = int(clamp((c.press - TENSEST) / (DEEPEST - TENSEST), 0.0, 1.0) * 65280.0 + 0.5);
	return vec4(codeOf(c.speed.x, dice.x), codeOf(c.speed.y, dice.y), press & 255, press >> 8) / 255.0;
}

// Four dice, 0..1. The same place at the same moment always throws the same.
vec4 roll(ivec2 at, int moment) {
	uint h = uint(at.x) * 0x9e3779b1u ^ uint(at.y) * 0x85ebca6bu ^ uint(moment) * 0xc2b2ae35u;
	h = (h ^ h >> 15) * 0x2c1b3c6du;
	h = (h ^ h >> 12) * 0x297a2d39u;
	h ^= h >> 15;
	uint g = (h ^ h >> 14) * 0x68e31da5u;
	g ^= g >> 13;
	return vec4(h & 65535u, h >> 16, g & 65535u, g >> 16) / 65536.0;
}

#endif
