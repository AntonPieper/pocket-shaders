#version 300 es
precision highp float;
precision highp int;

// The plan of the caves (caves.glsl), a line of pixels for each room: its
// place, its size, what it is like, the ways out of it and its basin. It holds
// worlds of up to about 1200 x 1100 cells.
#pragma se target size=12x256

#pragma se input "controls.frag"
uniform sampler2D controls;

uniform int frame; // frames since the start
uniform float startRandom; // another one at each start

out vec4 pixel;

#include "cell.glsl"
#include "materials.glsl"
#include "layout.glsl"
#include "caves.glsl"
#include "asked.glsl"

// The middle of a room. The rows are shifted by turns, so the room below
// never lies right below.
float middleOf(int i, int j) {
	vec4 dice = lot(0, j, 1);
	float shift = (j & 1) == 0 ? 0.04 * dice.x : 0.17 + 0.04 * dice.x;
	return floor((float(i) + 0.5 - shift) * ACROSS + 6.0 * lot(i, j, 2).x - 3.0);
}

// Where the way up from a room starts, whether there is one or not, and half its width.
float shaftOf(int i, int j) {
	return middleOf(i, j) + floor(4.0 * lot(i, j, 3).x) - 2.0;
}

float widthOf(int i, int j) {
	float dice = lot(i, j, 3).y;
	return 10.0 + 8.0 * dice * dice;
}

// The ways on. At the rim of the world only one of them is left; a room it
// cuts through its middle is open to the side.
bool isLast(int i, int j) {
	return middleOf(i + 1, j) > WORLD.x - ASIDE;
}

bool goesRight(int i, int j) {
	return j == 0 || middleOf(i, j) < ASIDE || isLast(i, j) || lot(i, j, 4).x < 0.5;
}

bool goesUp(int i, int j) {
	float x = middleOf(i, j);
	return j > 0 && x >= ASIDE && x <= WORLD.x - ASIDE && (isLast(i, j) || lot(i, j, 4).x >= 0.5);
}

float ground(int i, int j) {
	return bottomOf(j) + 24.0 + 14.0 * lot(i, j, 5).x + 28.0 * wave(middleOf(i, j) / 190.0, 0, 18); // all rows go up and down together
}

float highOf(int i, int j) {
	return 42.0 + 24.0 * lot(i, j, 5).y;
}

float neckOf(int i, int j) {
	return lot(i, j, 4).y;
}

int likeOf(int i, int j, int stratum) {
	return pick(stratum == 0 ? ivec4(GARDEN, GARDEN, FROST, MINE) : stratum == 1 ? ivec4(MINE, VAULT, CELLAR, VAULT) : ivec4(FORGE, FORGE, VAULT, MINE), lot(i, j, 7).x);
}

int stratumOf(int i, int j) {
	return stratumOf(bottomOf(j) + 0.5 * TALL, lot(i, j, 7).w);
}

Room roomOf(int i, int j) {
	Room r;
	vec4 dice = lot(i, j, 7);
	int stratum = stratumOf(i, j);
	r.like = likeOf(i, j, stratum);
	// Hot air goes from a room with lava to the next and up: there nothing lies that burns, melts or boils.
	// A lamp is warm: none where ice is near.
	bool isCalm = true, isByFrost = false;
	bvec3 isJoined = bvec3(goesRight(i - 1, j), goesUp(i, j + 1), goesRight(i, j));
	for (int k = 0; k < 3; ++k) {
		ivec2 other = ivec2(i, j) + ivec2(k - 1, k == 1);
		int beside = likeOf(other.x, other.y, stratumOf(other.x, other.y));
		isCalm = isCalm && !(isJoined[k] && beside == FORGE);
		isByFrost = isByFrost || isJoined[k] && beside == FROST;
	}
	if (!isCalm && (r.like == FROST || r.like == MINE)) {
		r.like = VAULT;
	}
	r.middle = middleOf(i, j);
	r.way = shaftOf(i, j + 1);
	r.side = widthOf(i, j + 1);
	r.isOpen = goesUp(i, j + 1);
	vec4 size = lot(i, j, 8);
	r.wide = floor(min(21.0 + 13.0 * size.x, 0.5 * (58.0 + abs(r.way - r.middle) - r.side))); // it stays in its room
	r.deep = (r.like == FORGE ? 20.0 : 14.0) + 8.0 * size.y;
	r.pool = r.way - sign(r.way - r.middle) * (r.side + 7.0 + r.wide);
	r.rim = floor(min(plain(r.pool - r.wide, j).x, plain(r.pool + r.wide, j).x));
	r.level = r.rim - 2.0 - floor(3.0 * size.z);
	r.fills = r.like == GARDEN || r.like == CELLAR ? WATER : r.like == FROST ? ICE : r.like == FORGE ? LAVA
		: r.like == MINE ? pick(ivec4(OIL, WATER, AIR, SALTWATER), size.w)
		: pick(!isCalm ? ivec4(MERCURY, AIR, MERCURY, AIR) : stratum < 2 ? ivec4(ACID, OIL, PETROL, ACID) : ivec4(ACID, MERCURY, LYE, ACID), size.w);
	r.hasLamp = !isByFrost && (r.like == MINE || r.like != FROST && r.like != FORGE && dice.z < 0.4);
	r.heap = r.like == GARDEN ? pick(ivec4(SAND, SOIL, GRAVEL, SOIL), dice.y) : r.like == FROST ? SNOW : r.like == CELLAR ? SOIL
		: r.like == FORGE ? pick(ivec4(OBSIDIAN, GRAVEL, OBSIDIAN, SAND), dice.y)
		: pick(isCalm ? ivec4(SULFUR, COAL, SALTPETER, SAND) : ivec4(SAND, GRAVEL, SALT, RUST), dice.y);
	return r;
}

void main() {
	if (!asksForCaves()) {
		discard;
	}
	int n = int(gl_FragCoord.y), field = int(gl_FragCoord.x), across = roomsAcross();
	int i = FIRST_ROOM.x + n % across, j = FIRST_ROOM.y + n / across;
	Room r = roomOf(i, j);
	int nature = r.like | r.fills << 4 | r.heap << 11 | int(r.isOpen) << 18 | int(r.hasLamp) << 19 | int(goesRight(i, j)) << 20 | int(goesUp(i, j)) << 21;
	float of[12] = float[](r.middle, 0.0, r.way, r.side, r.pool, r.wide, r.deep, r.rim, r.level, ground(i, j), highOf(i, j), neckOf(i, j));
	pixel = kept(field == NATURE ? uint(nature) : floatBitsToUint(of[field]));
}
