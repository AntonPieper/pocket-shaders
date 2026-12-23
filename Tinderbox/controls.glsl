// What the user has set, and where the fingers are: read from
// controls.frag. Whoever includes this declares `controls` first.
const int DRAWS = 0, ERASES = 1, INSPECTS = 2; // tools
const int NORMAL = 0, SEES_HEAT = 1, SEES_PRESSURE = 2; // views
const int ONE_STEP = 1, EMPTY = 2, BEGIN = 3, CAVES = 4; // commands, for a single frame
const int RESTS = 0, WAITS = 1, STROKES = 2, LEAVES = 3, MOVES = 4, SWITCHES = 5; // what the hand does in the room

struct Controls {
	int material, lines, tool; // lines: of the row of materials
	float size; // radius of the brush in units of the screen
	bool paused;
	int look, speed; // speed: 0 slow, 1 half, 2 full
	bool tilts;
	bool menu;
	int held; // the part of the screen that is held, NOTHING for none
	int command;
	int fingers;
	bool day; // the light: day or night
	bool folded, isWhole; // the toolbox is folded; the whole world is seen
	int turn; // how the display is turned: 0 upright, 1 left, -1 right
	vec2 pull; // where down is in the world, as long as the sine of the tilt
	int hand, waited; // RESTS ..., and for how many frames it waits
	bool over; // the finger is on the toolbox
	View view;
};

ivec4 stateAt(int i) {
	return ivec4(texelFetch(controls, ivec2(i, 0), 0) * 255.0 + 0.5);
}

// Two numbers from -0.5 to 1.5 in a pixel.
ivec4 stateOf(vec2 p) {
	ivec2 n = ivec2(clamp(p * 0.5 + 0.25, 0.0, 1.0) * 65535.0 + 0.5);
	return ivec4(n.x >> 8, n.x & 255, n.y >> 8, n.y & 255);
}

// A number as the four bytes it is.
ivec4 bytesOf(float x) {
	uint n = floatBitsToUint(x);
	return ivec4(n >> 24, n >> 16 & 255u, n >> 8 & 255u, n & 255u);
}

float numberAt(int i) {
	uvec4 s = uvec4(stateAt(i));
	return uintBitsToFloat(s.x << 24 | s.y << 16 | s.z << 8 | s.w);
}

// How far the row of materials is moved, in units.
float rowAt() {
	return numberAt(12);
}

// The material at a place of the row.
int materialAt(int place) {
	return place < RECENT ? stateAt(15 + place / 4)[place % 4] : place + 1 - RECENT;
}

vec2 pairAt(int i) {
	ivec4 s = stateAt(i);
	return vec2(s.xz * 256 + s.yw) / 65535.0 * 2.0 - 0.5;
}

Controls readControls() {
	ivec4 a = stateAt(0), b = stateAt(1), c = stateAt(2), d = stateAt(4);
	return Controls(a.x, a.y, a.z, float(a.w), b.x > 0, b.y, b.z, b.w > 0, c.x > 0, c.y, c.z, c.w,
		(d.x & 16) > 0, (d.x & 1) > 0, (d.x & 2) > 0, (d.x >> 2 & 3) - 1, pairAt(11) * 2.0 - 1.0, d.y, d.z, d.w > 0, View(pairAt(5) * CELLS, pairAt(6).x * NEAREST));
}

// Where the finger is now, and where it was a frame before, in cells.
vec4 strokeOf() {
	return vec4(pairAt(7), pairAt(8)) * CELLS.xyxy;
}

// Does a finger draw in the world?
bool draws(Controls c) {
	return (c.hand == STROKES || c.hand == LEAVES) && !c.over && c.tool == DRAWS;
}

// How far the brush reaches, in cells. It keeps its size on the screen,
// under the finger: who comes closer draws finer.
float reachOf(Controls c) {
	return c.size / c.view.scale;
}
