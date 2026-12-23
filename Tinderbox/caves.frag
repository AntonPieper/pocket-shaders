#version 300 es
precision highp float;
precision highp int;

// The world one starts in, a pixel for a cell, as matter.frag keeps it. It
// is drawn only in the frame that asks for new caves, so the program that
// runs sixteen times a frame does not carry what makes them. See caves.glsl.
#pragma se target size=384x640

#pragma se input "plan.frag"
uniform sampler2D plan;
#pragma se input "table.frag"
uniform sampler2D table;
#pragma se input "controls.frag"
uniform sampler2D controls;

uniform int frame; // frames since the start
uniform float startRandom; // another one at each start

layout(location = 0) out vec4 what;
layout(location = 1) out vec4 way;

#include "cell.glsl"
#include "materials.glsl"
#include "table.glsl"
#include "fresh.glsl"
#include "layout.glsl"
#include "caves.glsl"
#include "asked.glsl"

// What plan.frag wrote.
uint planned(int i, int j, int field) {
	return bitsIn(texelFetch(plan, ivec2(field, i - FIRST_ROOM.x + (j - FIRST_ROOM.y) * roomsAcross()), 0));
}

float number(int i, int j, int field) {
	return uintBitsToFloat(planned(i, j, field));
}

float middleOf(int i, int j) {
	return number(i, j, MIDDLE);
}

float ground(int i, int j) {
	return number(i, j, GROUND);
}

float highOf(int i, int j) {
	return number(i, j, HIGH);
}

float neckOf(int i, int j) {
	return number(i, j, NECK);
}

bool goesRight(int i, int j) {
	return (planned(i, j, NATURE) & 1u << 20) != 0u;
}

bool goesUp(int i, int j) {
	return (planned(i, j, NATURE) & 1u << 21) != 0u;
}

float shaftOf(int i, int j) {
	return number(i, j - 1, WAY);
}

float widthOf(int i, int j) {
	return number(i, j - 1, SIDE);
}

Room roomOf(int i, int j) {
	int nature = int(planned(i, j, NATURE));
	return Room(nature & 15, middleOf(i, j), number(i, j, WAY), number(i, j, SIDE), (nature & 1 << 18) != 0, (nature & 1 << 19) != 0,
		number(i, j, POOL), number(i, j, WIDE), number(i, j, DEEP), number(i, j, LOW_RIM), number(i, j, LEVEL), nature >> 4 & 127, nature >> 11 & 127);
}

int nearest(float x, int j) {
	float way;
	int i = leftOf(x, j, way);
	return way < 0.5 ? i : i + 1;
}

// How much rock there is around p at least, to a cave or the rim of the world.
float rockAt(vec2 p) {
	int j = int(floor((WORLD.y - p.y) / TALL));
	float gap = min(min(p.x, WORLD.x - p.x), min(p.y, WORLD.y - p.y));
	for (int k = j - 1; k <= j + 1; ++k) {
		int i = nearest(p.x, k);
		Room r = roomOf(i, k);
		float aside = p.x + clamp(r.middle - p.x, -8.0, 8.0); // the walls are steep: ask nearer to the room too
		gap = min(gap, min(gapTo(r, p, k), gapTo(r, vec2(aside, p.y), k)));
		gap = min(gap, gapToShaft(p, i, k));
	}
	return gap;
}

// A lump in the rock, one in each piece of a grid and never over its edge.
// Below 0 it is inside; `dice` are the lump's.
float lump(vec2 p, vec2 grid, int use, out vec4 dice, out vec2 middle) {
	ivec2 at = ivec2(floor(p / grid));
	dice = lot(at.x, at.y, use);
	vec4 size = lot(at.x, at.y, use + 1);
	vec2 reach = grid * mix(vec2(0.22), vec2(0.37), size.xy);
	middle = (vec2(at) + 0.5) * grid + (size.zw - 0.5) * (grid - 2.5 * reach);
	return (length((p - middle) / reach) - 1.0 + 0.5 * (wave(p / 9.0, use + 2) - 0.5)) * min(reach.x, reach.y);
}

// What two halves of a pocket hold. They wait for a hole in the wall between.
ivec2 pocket(int stratum, float dice) {
	int n = int(dice * 7.999);
	switch (stratum * 8 + n) {
	case 0: return ivec2(WATER);
	case 1: return ivec2(METHANE);
	case 2: return ivec2(COAL);
	case 3: return ivec2(CARBIDE, WATER);
	case 4: return ivec2(QUICKLIME, WATER);
	case 5: return ivec2(GRAVEL);
	case 6: return ivec2(SAND, WATER);
	case 7: return ivec2(SALTPETER, CHARCOAL);
	case 8: return ivec2(METHANE);
	case 9: return ivec2(HYDROGEN, OXYGEN);
	case 10: return ivec2(COAL);
	case 11: return ivec2(ACID, LIMESTONE);
	case 12: return ivec2(SODIUM, WATER);
	case 13: return ivec2(PETROL);
	case 14: return ivec2(PEROXIDE, RUST);
	case 15: return ivec2(LYE, ALUMINIUM);
	case 16: return ivec2(THERMITE);
	case 17: return ivec2(METHANE);
	case 18: return ivec2(SULFUR, SALTPETER);
	case 19: return ivec2(HYDROGEN, CHLORINE);
	case 20: return ivec2(THERMITE, MAGNESIUM);
	case 21: return ivec2(SULFUR);
	case 22: return ivec2(ACETYLENE, OXYGEN);
	}
	return ivec2(ACID, IRON);
}

// The rock, and what it hides.
int rock(vec2 p, bool isLining, bool isNear, float heat) {
	vec4 dice;
	vec2 middle;
	float far = lump(p, vec2(76.0, 58.0), 20, dice, middle);
	if (far < SHELL && dice.x < 0.85) {
		ivec2 holds = pocket(stratumOf(middle.y, dice.y), dice.z);
		float side = p.x - middle.x + 0.3 * (p.y - middle.y);
		int id = (side < 0.0) == (dice.w < 0.5) ? holds.x : holds.y;
		float clear = 99.0;
		for (int k = 0; k < 2; ++k) { // around the pocket's middle and here
			clear = min(clear, rockAt(k == 0 ? middle : p) - (k == 0 ? THICK : kindOf(id) == GAS ? THICK : SHELL));
		}
		if (far >= 0.0 || isLining || isNear || clear < 0.0 || holds.x != holds.y && abs(side) < 2.5) {
			return STONE;
		}
		return id;
	}
	if (isLining || heat > 300.0) {
		return STONE;
	}
	int stratum = stratumOf(p.y, wave(p / 40.0, 26));
	if (lump(p, vec2(49.0, 37.0), 30, dice, middle) < 0.0 && dice.x < 0.8) {
		return pick(stratum == 0 ? ivec4(CLAY, CLAY, COPPER, CLAY) : stratum == 1 ? ivec4(LIMESTONE, COPPER, IRON, LIMESTONE) : ivec4(IRON, GOLD, BRICK, COPPER), dice.y);
	}
	return stratum == 0 && wave(p * vec2(0.03, 0.08), 27) > 0.62 ? CLAY : STONE;
}

// How far p is from a basin; below 0 it is in its bowl.
float basinAt(Room r, vec2 p) {
	vec2 q = vec2(p.x - r.pool, p.y - r.level), size = vec2(r.wide, r.deep);
	if (q.y > 0.0) {
		return length(vec2(max(abs(q.x) - r.wide, 0.0), q.y));
	}
	float near = length(q / size);
	return near * (near - 1.0) / max(length(q / size / size), 1e-3);
}

// How high the thin cover of a floor lies at a column. It ends before the
// basin, the way down and the next room.
float coverAt(Room r, float x, int j) {
	float free = min(abs(x - r.pool) - r.wide - (r.like == FORGE ? 8.0 : 0.0), 67.0 - abs(x - r.middle));
	if (r.isOpen) {
		free = min(free, abs(x - r.way) - r.side - 4.0);
	}
	return plain(x, j).z + 4.6 - 5.6 * (1.0 - smoothstep(0.0, 17.0, free));
}

// What lies and stands in a room, above its floor. `top` is where a liquid ends.
int inRoom(Room r, vec2 p, float column, vec2 at, int j, inout int data, inout float top) {
	float x = p.x, y = p.y;
	if (r.fills != AIR && abs(x - r.pool) < r.wide && y < r.level + 1.0) {
		top = r.level + 1.0;
		float bed = floor(plain(r.pool, j).x - r.deep) + 5.0;
		return r.fills == ICE && y > r.level - 1.0 ? SNOW : y < bed && (r.fills == WATER || r.fills == SALTWATER) ? SAND : r.fills;
	}
	if (r.hasLamp) { // a battery under the ceiling, a lamp below it
		float hook = r.middle + 32.0 * sign(r.pool - r.middle);
		vec2 q = vec2(x - hook, y - floor(hollow(r, hook, j).y));
		if (abs(q.x) < 5.0 && q.y > -5.0) return BATTERY;
		if (abs(q.x) < 1.0 && q.y > -12.0) { data = 11; return COPPER; }
		if (length(q - vec2(0.0, -15.0)) < 5.0) { data = charge(LAMP); return LAMP; }
	}
	float off = abs(x - r.pool);
	if (r.like == MINE && off < r.wide + 4.0 && off > 0.35 * r.wide && y > r.rim - 1.0 && y < r.rim + 3.0) {
		return WOOD; // broken planks over the basin
	}
	float side = sign(r.way - r.middle), aside = (x - r.way) * side; // away from the basin
	float low = plain(r.way, j).x;
	if (!r.isOpen) {
		if (r.like == MINE && abs(aside - 2.0) < 9.0 && y < floor(low) + 13.0) {
			return TNT;
		}
		if (r.like == MINE && aside > 10.0 && aside < 34.0 && y < floor(at.x) + 3.0) {
			return FUSE;
		}
		if (r.like != MINE && y < floor(plain(r.way, j).z + min(15.0 - 0.5 * abs(aside - 8.0), 0.5 * min(68.0 - abs(x - r.middle), off - r.wide - 3.0)))) {
			return r.heap;
		}
	}
	if (r.like == MINE || r.like == VAULT) {
		return AIR;
	}
	if (off > r.wide + 1.0 && y < floor(coverAt(r, x, j))) {
		return r.like == GARDEN || r.like == CELLAR ? SOIL : r.like == FROST ? SNOW : OBSIDIAN;
	}
	// What grows. It stands upright, from the floor or the ceiling as they are
	// in its middle, so it is whole.
	if (r.like != GARDEN && r.like != CELLAR) {
		return AIR;
	}
	bool isCellar = r.like == CELLAR;
	int n = int(floor(column / 11.0));
	float middle = isCellar ? 11.0 * float(n) + 5.0 : column, foot = middle + 0.5 + lean(r.level);
	vec4 dice = lot(isCellar ? n : int(column), j, 13);
	at = hollow(r, foot, j);
	float ground = max(at.x, floor(coverAt(r, foot, j))), room = 0.4 * (at.y - ground);
	bool hasGround = abs(foot - r.pool) > r.wide + 9.0 && !(r.isOpen && abs(foot - r.way) < r.side + 15.0);
	if (isCellar) { // mushrooms
		float beside = abs(column - middle), rises = y - ground - 3.0 - min(17.0 * dice.x * dice.x, room - 7.0);
		return hasGround && dice.y < 0.75 && (beside < 1.0 + 0.6 * dice.x && rises < 0.0 || rises >= 0.0 && beside < 5.0 && rises < 4.0 - 0.13 * beside * beside) ? FUNGUS : AIR;
	}
	return hasGround && y < ground + min(13.0 * dice.x * wave(column / 9.0, j, 14), room)
		|| abs(foot - r.middle) > 38.0 && y > at.y - min(80.0 * dice.y * max(wave(column / 8.0, j, 15) - 0.5, 0.0), room) ? PLANT : AIR;
}

bool isMolten(Room r, vec2 p) {
	bool isMouth = abs(p.x - r.pool) < MOUTH * r.wide && p.y > r.level - 0.5 * r.deep;
	return p.y < r.level + 1.0 && (isMouth || basinAt(r, p) < 0.0 && p.y < r.level + 1.0 - ROOF);
}

Cell caves(ivec2 cell) {
	vec2 p = vec2(cell) + 0.5;
	p.x += lean(p.y);
	int j = int(floor((WORLD.y - p.y) / TALL)), data = 0;
	int id = -1;
	float heat = 293.0, top = 0.0;
	bool isLining = false, isNear = false;
	for (int n = 0; n < 6; ++n) { // heat reaches into the rows and the rooms beside
		int k = j - 1 + n / 2;
		float way;
		int i = leftOf(p.x, k, way) + n % 2;
		Room r = roomOf(i, k);
		vec2 at = hollow(r, p.x, k);
		float far = basinAt(r, p);
		if (r.like == FORGE) {
			if (p.y > r.level + 1.0) {
				heat = max(heat, mix(1490.0, 293.0, smoothstep(0.0, 12.0, far)));
			}
			if (isMolten(r, p)) {
				id = LAVA;
				heat = 1490.0;
				top = r.level + 1.0;
			}
			for (int turn = 0; turn < 8 && id < 0; ++turn) {
				float angle = 0.7853982 * float(turn);
				id = isMolten(r, p + SKIN * vec2(cos(angle), sin(angle))) ? WALL : id;
			}
		} else if (r.like == FROST) {
			heat = min(heat, mix(248.0, 293.0, smoothstep(54.0, 68.0, length((p - vec2(r.middle, r.level + 16.0)) * vec2(0.7, 1.0)))));
			isNear = isNear || heat < 292.0;
		}
		isLining = isLining || far < 9.0;
		if (n % 2 != int(way >= 0.5)) {
			continue; // the column is the other room's
		}
		if (p.y > at.x && p.y < at.y) {
			id = inRoom(r, p, float(cell.x), at, k, data, top);
		} else if (gapToShaft(p, i, k) < 0.0) {
			id = AIR;
		} else if (id < 0 && r.like == FROST && heat < 252.0 && gapTo(r, p, k) < 6.0 * wave(p.x / 11.0, k, 17)) {
			id = ICE;
		}
	}
	if (id < 0) {
		id = rock(p, isLining, isNear, heat);
	}
	Cell c = fresh(id, roll(cell, 1).y);
	c.data = data;
	c.heat = int(heat);
	if (c.kind == LIQUID) { // it carries what stands on it already
		c.press = 0.5 * PULL * weightOf(c) * 2.55 * max(top - p.y, 0.0);
	}
	return c;
}

void main() {
	if (!asksForCaves()) {
		discard;
	}
	Cell cell = caves(ivec2(gl_FragCoord.xy));
	what = packWhat(cell);
	way = packWay(cell, vec2(0.5)); // nothing moves yet
}
