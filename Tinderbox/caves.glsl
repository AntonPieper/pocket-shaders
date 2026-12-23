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
//
// The rooms are worked out once, in a small picture of their own, the plan
// (plan.frag). caves.frag makes the cells and looks into it. Both are drawn
// only in the frame that asks for new caves (asked.glsl). This is what they
// share.

const float ACROSS = 140.0, TALL = 128.0; // from room to room, in cells
const float ASIDE = 44.0; // so near to the side of the world no way starts
const float SHELL = 6.0, THICK = 10.0; // rock around what is shut in, and around a gas: a pressure reaches 8 cells into a wall
const float STRATUM = 214.0; // so deep below, other things are found
const int GARDEN = 0, FROST = 1, MINE = 2, VAULT = 3, FORGE = 4, CELLAR = 5; // what a room is like

const vec2 WORLD = CELLS; // all of the caves: its rims and its top
const ivec2 FIRST_ROOM = ivec2(-3); // the room and row the plan begins with: left of and above this piece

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
	return WORLD.y - float(j + 1) * TALL;
}

// Of the rooms. plan.frag throws the dice for them, caves.frag looks into the
// plan.
float middleOf(int i, int j); // the column of a room's middle
float ground(int i, int j); // the floor of a row without its basins, never steep
float highOf(int i, int j); // how high a room is
float neckOf(int i, int j); // the die for how narrow its way to the right is
bool goesRight(int i, int j);
bool goesUp(int i, int j);
float shaftOf(int i, int j); // where the way up out of row j starts, whether there is one or not
float widthOf(int i, int j); // and half its width

// The rooms left and right of a column, and how far it is from one to the other.
int leftOf(float x, int j, out float way) {
	int i = int(floor(x / ACROSS + 0.5));
	i -= int(middleOf(i, j) > x); // two at most; no loop, which a plan that ends could not stop
	i -= int(middleOf(i, j) > x);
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
	float high = highOf(way < 0.5 ? i : i + 1, j);
	float dice = neckOf(i, j);
	float neck = goesRight(i, j) ? 20.0 + 36.0 * dice * dice : -24.0;
	float tall = mix(neck, high, smoothstep(0.08, 0.6, abs(2.0 * way - 1.0)));
	return vec3(low + 4.0 * wave(x / 30.0, j, 6) + 0.28 * (high - tall), tall, low);
}

int pick(ivec4 of, float dice) {
	return of[int(dice * 3.999)];
}

int stratumOf(float y, float dice) {
	return clamp(int((WORLD.y - y) / STRATUM + 0.5 * dice - 0.25), 0, 2);
}

// The plan keeps a number of 32 bits in a pixel.
vec4 kept(uint n) {
	return vec4(n & 255u, n >> 8 & 255u, n >> 16 & 255u, n >> 24) / 255.0;
}

uint bitsIn(vec4 pixel) {
	uvec4 b = uvec4(pixel * 255.0 + 0.5);
	return b.r | b.g << 8 | b.b << 16 | b.a << 24;
}

// What the plan keeps of a room, a pixel each, in the line of that room.
const int MIDDLE = 0, NATURE = 1, WAY = 2, SIDE = 3, POOL = 4, WIDE = 5, DEEP = 6, LOW_RIM = 7, LEVEL = 8, GROUND = 9, HIGH = 10, NECK = 11;

// The rooms of a row of the plan; a room is a line of the picture.
int roomsAcross() {
	return int(CELLS.x / ACROSS) + 7;
}

struct Room {
	int like;
	float middle, way, side; // the column of its middle; of the way down, or of what lies there instead; half the width of that way
	bool isOpen, hasLamp; // the way down is there; a lamp hangs from the ceiling
	float pool, wide, deep, rim, level; // a basin: its middle, half its width, its depth; its lower rim; the highest row of its liquid
	int fills, heap; // with this, AIR for nothing; and what is heaped up beside it
};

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
