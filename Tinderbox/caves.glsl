// The world one starts in: caves, others for each seed.
//
// A cell knows from its place and the seed alone what it is, so any part of
// a world of any size can be made on its own. The caves lie in rows, one
// below the other, a room in each piece of a row. hollow() says for a column
// of a row where its floor and its ceiling are. So nothing hangs in the air,
// a pool knows how high its rim is, and what is loose knows how steep it lies.
//
// Every room has one way on: to the right, or up. So all are connected, and
// no way leads round a piece of rock and cuts it out.

const float ACROSS = 140.0, TALL = 128.0; // from room to room, in cells
const float ASIDE = 44.0; // so near to the side of the world no way starts
const float SHELL = 6.0, THICK = 10.0; // rock around what is shut in, and around a gas: a pressure reaches 8 cells into a wall
const float STRATUM = 214.0; // so deep below, other things are found
const int GARDEN = 0, FROST = 1, MINE = 2, VAULT = 3, FORGE = 4, CELLAR = 5; // what a room is like

int seed;

// Four dice for a thing in the caves. Each use has a number of its own.
vec4 lot(int i, int j, int use) {
	return roll(ivec2(i, j), seed + use);
}

// From 0 to 1, and smooth: no steeper than 1.5 from one i to the next.
float wave(float x, int j, int use) {
	int i = int(floor(x));
	return mix(lot(i, j, use).x, lot(i + 1, j, use).x, smoothstep(0.0, 1.0, x - float(i)));
}

float wave(vec2 p, int use) {
	int j = int(floor(p.y));
	return mix(wave(p.x, j, use), wave(p.x, j + 1, use), smoothstep(0.0, 1.0, p.y - float(j)));
}

// Nothing is straight, but what is level stays level: all is pushed aside by
// a bit that depends on the height alone.
float lean(float y) {
	return 12.0 * wave(y / 42.0, 0, 16) - 6.0;
}

// Rows are counted from the top.
float bottomOf(int j) {
	return CELLS.y - float(j + 1) * TALL;
}

// The middle of a room. The rows are shifted by turns, so the room below
// never lies right below.
float middleOf(int i, int j) {
	vec4 dice = lot(0, j, 1);
	float shift = j % 2 == 0 ? 0.04 * dice.x : 0.17 + 0.04 * dice.x;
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
	return middleOf(i + 1, j) > CELLS.x - ASIDE;
}

bool goesRight(int i, int j) {
	return j == 0 || middleOf(i, j) < ASIDE || isLast(i, j) || lot(i, j, 4).x < 0.5;
}

bool goesUp(int i, int j) {
	float x = middleOf(i, j);
	return j > 0 && x >= ASIDE && x <= CELLS.x - ASIDE && (isLast(i, j) || lot(i, j, 4).x >= 0.5);
}

struct Room {
	int like;
	float middle, way, side; // the column of its middle; of the way down, or of what lies there instead; half the width of that way
	bool isOpen, hasLamp; // the way down is there; a lamp hangs from the ceiling
	float pool, wide, deep, rim, level; // a basin: its middle, half its width, its depth; its lower rim; the highest row of its liquid
	int fills, heap; // with this, AIR for nothing; and what is heaped up beside it
};

// The floor of a row without its basins, never steep.
float ground(int i, int j) {
	return bottomOf(j) + 24.0 + 14.0 * lot(i, j, 5).x + 28.0 * wave(middleOf(i, j) / 190.0, 0, 18); // all rows go up and down together
}

// The rooms left and right of a column, and how far it is from one to the other.
int leftOf(float x, int j, out float way) {
	int i = int(floor(x / ACROSS + 0.5));
	while (middleOf(i, j) > x) {
		--i;
	}
	float a = middleOf(i, j);
	way = (x - a) / (middleOf(i + 1, j) - a);
	return i;
}

// The floor and the height of the room above it, without basins; the floor
// without what lies on it and without the walls: what is loose lies that high.
vec3 plain(float x, int j) {
	float way;
	int i = leftOf(x, j, way);
	float low = mix(ground(i, j), ground(i + 1, j), smoothstep(0.0, 1.0, way));
	float high = 42.0 + 24.0 * lot(way < 0.5 ? i : i + 1, j, 5).y;
	float dice = lot(i, j, 4).y;
	float neck = goesRight(i, j) ? 20.0 + 36.0 * dice * dice : -24.0;
	float tall = mix(neck, high, smoothstep(0.08, 0.6, abs(2.0 * way - 1.0)));
	return vec3(low + 4.0 * wave(x / 30.0, j, 6) + 0.28 * (high - tall), tall, low);
}

int pick(ivec4 of, float dice) {
	return of[int(dice * 3.999)];
}

int stratumOf(float y, float dice) {
	return clamp(int((CELLS.y - y) / STRATUM + 0.5 * dice - 0.25), 0, 2);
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
	bool isCalm = true;
	bvec3 isJoined = bvec3(goesRight(i - 1, j), goesUp(i, j + 1), goesRight(i, j));
	for (int k = 0; k < 3; ++k) {
		ivec2 other = ivec2(i, j) + ivec2(k - 1, k == 1);
		isCalm = isCalm && !(isJoined[k] && likeOf(other.x, other.y, stratumOf(other.x, other.y)) == FORGE);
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
	r.hasLamp = r.like == MINE || r.like != FROST && r.like != FORGE && dice.z < 0.4;
	r.heap = r.like == GARDEN ? pick(ivec4(SAND, SOIL, GRAVEL, SOIL), dice.y) : r.like == FROST ? SNOW : r.like == CELLAR ? SOIL
		: r.like == FORGE ? pick(ivec4(OBSIDIAN, GRAVEL, OBSIDIAN, SAND), dice.y)
		: pick(isCalm ? ivec4(SULFUR, COAL, SALTPETER, SAND) : ivec4(SAND, GRAVEL, SALT, RUST), dice.y);
	return r;
}

// Lava lies in a chamber under the floor and shows in its mouth. Bare rock
// takes its heat, and all of it is stone within a minute: so it has a skin
// that lets no heat through.
const float MOUTH = 0.36, ROOF = 5.0, SKIN = 2.0; // half as wide, of the basin; cells

float fall(Room r, float x) { // of the floor, into the basin
	if (r.like == FORGE) {
		return abs(x - r.pool) < MOUTH * r.wide ? 0.5 * r.deep : 0.0;
	}
	return r.deep * (1.0 - smoothstep(0.35, 1.0, abs(x - r.pool) / r.wide));
}

// The floor and the ceiling of a row at a column; without a room there the
// ceiling is the lower one.
vec2 hollow(Room r, float x, int j) {
	vec3 at = plain(x, j);
	float ceiling = at.x + at.y + 5.0 * wave(x / 17.0, j, 9) - 2.5;
	int spike = int(floor(x / 17.0));
	vec4 dice = lot(spike, j, 10);
	float middle = 17.0 * (float(spike) + 0.35 + 0.3 * dice.x), far = abs(x - middle);
	ceiling -= abs(middle - r.middle) < 36.0 ? 0.0 : max(0.4 * at.y * dice.y * dice.y * dice.y - (2.5 + 2.0 * dice.z) * far, 0.0); // stalactites
	return vec2(at.x - fall(r, x), ceiling);
}

// How far it is up or down from p to a cave of row j; below 0 it is inside.
float gapTo(Room r, vec2 p, int j) {
	vec2 at = hollow(r, p.x, j);
	return max(at.x - p.y, p.y - at.y);
}

// And how far to the side from the way up out of row j.
float gapToShaft(vec2 p, int i, int j) {
	if (!goesUp(i, j)) {
		return 99.0;
	}
	float x = shaftOf(i, j) + 8.0 * wave(p.y / 21.0, i + 64 * j, 11) - 4.0;
	float low = plain(p.x, j).x + 12.0, high = plain(p.x, j - 1).x + 4.0;
	return max(abs(p.x - x) - widthOf(i, j) - 3.0 * wave(p.y / 9.0, i + 64 * j, 12) + 1.5, max(low - p.y, p.y - high));
}

int nearest(float x, int j) {
	float way;
	int i = leftOf(x, j, way);
	return way < 0.5 ? i : i + 1;
}

// How much rock there is around p at least, to a cave or the rim of the world.
float rockAt(vec2 p) {
	int j = int(floor((CELLS.y - p.y) / TALL));
	float gap = min(min(p.x, CELLS.x - p.x), p.y);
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

Cell caves(ivec2 cell, int seed_) {
	seed = seed_;
	vec2 p = vec2(cell) + 0.5;
	p.x += lean(p.y);
	int j = int(floor((CELLS.y - p.y) / TALL)), data = 0;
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
