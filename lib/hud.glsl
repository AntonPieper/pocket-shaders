// A HUD drawn by the shader: words, numbers, a button and a stick.
// Text stands in a grid of character cells over the screen, row 0 at the top.
//
//   (include "../lib/hud.glsl" with the usual include line)
//   const int SCORE_WORD[5] = int[](_S, _C, _O, _R, _E);
//   ...
//   ivec2 cell = hudCell(gl_FragCoord.xy, resolution);
//   int ch = HUD_STR(cell, ivec2(1, 1), SCORE_WORD);       // a word at column 1, row 1
//   ch = max(ch, hudNumber(cell, ivec2(7, 1), score, 5));  // a number of 5 places beside it
//   vec2 ink = hudText(ch, gl_FragCoord.xy, resolution);   // x: the glyph, y: its shadow
//   color = mix(mix(color, vec3(0.0), ink.y * 0.6), vec3(1.0), ink.x);
//
// Controls are placed from a corner of the screen in units of its short
// side, the same in the state pass and in the pass that draws them:
//   vec2 at = hudPlace(screen, vec2(1.0, 0.0), vec2(0.2));  // 0.2 in from the bottom right
// In the state pass (state.glsl) each control has a slot:
//   v = hudButton(v, at, 0.1 * hudUnit(screen), pointers, pointerCount, resolution, screen, timeDelta);
// and the drawing pass reads that slot to draw it with hudButtonLook();
// hudStick() and hudStickLook() do the same for a stick.
// Button slot: x held, y pressed this frame, z let go this frame, w seconds held.
// Stick slot: xy where it points, -1..1 each, z held, w seconds held.
//
// HUD_COLS cells (26) fit across the short side; define it before the
// include to change it. Characters are ASCII 32 to 95; `^` is a heart.
// The names _A.._Z, _0.._9 and a few signs below spell words.
// To centre or right-align a text, move the pixel with hudLeft() and write
// at column 0:
//   vec2 q = p - vec2(hudLeft(resolution.x * 0.5, 0.5, 7, 1.0, resolution), 0.0);
// To stay clear of system bars, a cutout and the app's own bars and sheets,
// declare `uniform vec4 coveredEdges;` and treat what it leaves free as the screen:
//   vec4 safe = hudCovered(coveredEdges, resolution, screen); // the screen's pixels
//   vec2 free = hudFree(screen, safe);                   // its size
//   vec2 at = safe.xy + hudPlace(free, corner, inwards); // a place in it
// and for text give hudCell, hudText and hudLeft `free` as the screen, and a
// pixel moved by -safe.xy. An app without `coveredEdges` gives 0: it is the screen.
// In Full screen the top left still belongs to the app, which keeps a line there.
//
// MIT licence. Needs #version 300 es and highp int.

#ifndef LIB_HUD_GLSL
#define LIB_HUD_GLSL

#include "state.glsl"

#ifndef HUD_COLS
#define HUD_COLS 26.0
#endif

#define _SPACE 32
#define _BANG 33
#define _COLON 58
#define _DASH 45
#define _DOT 46
#define _SLASH 47
#define _HEART 94
#define _0 48
#define _1 49
#define _2 50
#define _3 51
#define _4 52
#define _5 53
#define _6 54
#define _7 55
#define _8 56
#define _9 57
#define _A 65
#define _B 66
#define _C 67
#define _D 68
#define _E 69
#define _F 70
#define _G 71
#define _H 72
#define _I 73
#define _J 74
#define _K 75
#define _L 76
#define _M 77
#define _N 78
#define _O 79
#define _P 80
#define _Q 81
#define _R 82
#define _S 83
#define _T 84
#define _U 85
#define _V 86
#define _W 87
#define _X 88
#define _Y 89
#define _Z 90

// Two words a glyph, ASCII 32..95: the upper four rows, then the lower
// three, five bits a row, the leftmost dot in the lowest bit.
const highp int HUD_FONT[128] = int[](
	0, 0, 135300, 4100, 330, 0, 338922, 11242,
	0, 0, 139891, 26402, 0, 0, 132, 0,
	67720, 8322, 270466, 2184, 1030816, 686, 1020032, 132,
	0, 2188, 458752, 0, 0, 6336, 139792, 1058,
	714286, 14899, 136388, 31876, 279086, 31812, 475663, 15888,
	305544, 8479, 539711, 14896, 492620, 14897, 139807, 2114,
	476718, 14897, 1001006, 6416, 6336, 198, 6336, 2182,
	34952, 8322, 31744, 31, 532610, 2184, 410158, 4100,
	718382, 30781, 574788, 17983, 509487, 15921, 33854, 30753,
	574759, 7473, 492607, 31777, 492607, 1057, 951358, 14897,
	1033777, 17969, 135327, 31876, 270620, 6440, 103729, 17701,
	33825, 31777, 710513, 17969, 841329, 17969, 575022, 14897,
	509487, 1057, 575022, 22837, 509487, 17701, 459838, 15888,
	135327, 4228, 575025, 14897, 575025, 4426, 706097, 18293,
	141873, 17962, 141873, 4228, 139807, 31778, 67662, 14402,
	0, 0, 270606, 14600, 1047872, 142, 0, 31744);

// The short side of the screen in pixels: the unit of places and sizes.
float hudUnit(vec2 screen) {
	return min(screen.x, screen.y);
}

// `uniform vec4 coveredEdges` (left, bottom, right, top) of a pass of `resolution`
// pixels, in the screen's pixels.
vec4 hudCovered(vec4 covered, vec2 resolution, vec2 screen) {
	return covered * (screen / resolution).xyxy;
}

// The size of what nothing lies over, safe in the screen's pixels.
vec2 hudFree(vec2 screen, vec4 safe) {
	return max(screen - safe.xy - safe.zw, vec2(1.0));
}

// The side of a dot in pixels, whole.
float hudDot(vec2 screen) {
	return max(1.0, floor(hudUnit(screen) / (HUD_COLS * 6.0)));
}

// The size of a character cell in pixels.
vec2 hudCellSize(vec2 screen) {
	return hudDot(screen) * vec2(6.0, 9.0);
}

// How many cells fit across and down.
ivec2 hudGrid(vec2 screen) {
	return ivec2(screen / hudCellSize(screen));
}

// The cell a pixel lies in: column from the left, row from the top.
ivec2 hudCell(vec2 p, vec2 screen) {
	vec2 c = hudCellSize(screen);
	return ivec2(floor(p.x / c.x), floor((screen.y - p.y) / c.y));
}

// The pixel p as text `k` times the size sees it: give the result to
// hudCell and hudText in place of p. Rows still count from the top, in
// cells k times as large.
vec2 hudZoom(vec2 p, vec2 screen, float k) {
	return vec2(p.x / k, screen.y - (screen.y - p.y) / k);
}

// The pixel column where a text of `length` characters, k times the size,
// begins so that `share` of its width lies left of x: 0.5 centres it on x,
// 1.0 ends it there. The width is of the ink: no gap after the last glyph.
// Whole pixels, not whole cells.
float hudLeft(float x, float share, int length, float k, vec2 screen) {
	return floor(x - share * k * hudDot(screen) * float(6 * length - 1));
}

// Whether the dot (x, y) of a glyph is set; y counts from the top.
float hudBit(int ascii, int x, int y) {
	if (ascii < 32 || ascii > 95 || x < 0 || x > 4 || y < 0 || y > 6) {
		return 0.0;
	}
	int i = (ascii - 32) * 2;
	int word = y < 4 ? HUD_FONT[i] : HUD_FONT[i + 1];
	int bit = (y < 4 ? y : y - 4) * 5 + x;
	return float((word >> bit) & 1);
}

// The ink of a character in the cell of pixel p: x the glyph, y a shadow
// one dot to the lower right, for text on any background. 0 draws nothing.
vec2 hudText(int ascii, vec2 p, vec2 screen) {
	if (ascii <= 32) {
		return vec2(0.0);
	}
	float d = hudDot(screen);
	vec2 c = d * vec2(6.0, 9.0);
	// dots from the cell's top left: the glyph sits at x 0..4, y 1..7
	ivec2 q = ivec2(floor(vec2(mod(p.x, c.x), mod(screen.y - p.y, c.y)) / d));
	return vec2(hudBit(ascii, q.x, q.y - 1), hudBit(ascii, q.x - 1, q.y - 2));
}

// The character of a word at a cell, 0 elsewhere. `at` is its first cell.
#define HUD_STR(cell, at, s) ((cell).y == (at).y && (cell).x >= (at).x && \
	(cell).x < (at).x + (s).length() ? (s)[(cell).x - (at).x] : 0)

// The character of a whole number in `places` cells from `at`, right
// aligned, with no leading zeros; 0 outside them. Up to 9 places.
const int HUD_TENS[10] = int[](1, 10, 100, 1000, 10000, 100000, 1000000,
	10000000, 100000000, 1000000000);
int hudNumber(ivec2 cell, ivec2 at, float value, int places) {
	int place = at.x + places - 1 - cell.x; // 0 is the ones
	if (cell.y != at.y || place < 0 || place >= places) {
		return 0;
	}
	int n = int(abs(value) + 0.5);
	if (place > 0 && n < HUD_TENS[place]) {
		return 0;
	}
	return 48 + (n / HUD_TENS[place]) % 10;
}

// A place on the screen in pixels: `corner` (0,0) is the bottom left,
// (1,1) the top right; `inwards` is how far in, in units of the short side.
vec2 hudPlace(vec2 screen, vec2 corner, vec2 inwards) {
	return mix(vec2(0.0), screen, corner) +
		(1.0 - 2.0 * corner) * inwards * hudUnit(screen);
}

// A button in the state pass: its slot of the last frame, made new from the
// fingers. Held while any finger is within its radius (pixels).
vec4 hudButton(vec4 last, vec2 centre, float radius, vec3 pointers[10],
		int count, vec2 resolution, vec2 screen, float dt) {
	bool down = false;
	for (int i = 0; i < 10; ++i) {
		if (i >= count) break;
		down = down || distance(stFinger(pointers[i], resolution, screen), centre) < radius;
	}
	return stEdge(last, down, dt);
}

// A stick in the state pass. It takes the finger nearest its centre that is
// within 1.6 radii; it points from the centre to the finger, at most 1 long.
vec4 hudStick(vec4 last, vec2 centre, float radius, vec3 pointers[10],
		int count, vec2 resolution, vec2 screen, float dt) {
	float best = 1.6 * radius;
	vec2 at = centre;
	for (int i = 0; i < 10; ++i) {
		if (i >= count) break;
		vec2 f = stFinger(pointers[i], resolution, screen);
		float d = distance(f, centre);
		if (d < best) {
			best = d;
			at = f;
		}
	}
	bool down = best < 1.6 * radius;
	vec2 v = (at - centre) / radius;
	v /= max(1.0, length(v));
	vec4 e = stEdge(last, down, dt);
	return vec4(v, e.x, e.w);
}

// Coverage of a disc and of a ring, smooth over one pixel.
float hudDisc(vec2 p, vec2 c, float r) {
	return clamp(r - distance(p, c) + 0.5, 0.0, 1.0);
}
float hudRing(vec2 p, vec2 c, float r, float w) {
	return clamp(w * 0.5 - abs(distance(p, c) - r) + 0.5, 0.0, 1.0);
}

// A button as premultiplied colour: a ring, filled while held; `ready`
// 0..1 fills it from below as it recharges.
vec4 hudButtonLook(vec2 p, vec2 centre, float radius, vec4 button, float ready, vec3 tint) {
	if (distance(p, centre) > radius + 2.0) {
		return vec4(0.0);
	}
	float w = max(2.0, radius * 0.08);
	float body = hudDisc(p, centre, radius);
	float level = step(p.y, centre.y - radius + 2.0 * radius * ready);
	float a = body * mix(0.18, 0.4, level) + button.x * body * 0.3;
	vec4 c = vec4(tint * a, a);
	float ring = hudRing(p, centre, radius - w * 0.5, w) * (0.5 + 0.5 * ready);
	return c * (1.0 - ring) + vec4(tint, 1.0) * ring;
}

// A stick as premultiplied colour: its ring, and a knob where it points.
vec4 hudStickLook(vec2 p, vec2 centre, float radius, vec4 stick, vec3 tint) {
	if (distance(p, centre) > radius * 1.5) {
		return vec4(0.0);
	}
	float w = max(2.0, radius * 0.06);
	float ring = hudRing(p, centre, radius, w) * 0.7;
	float base = hudDisc(p, centre, radius) * 0.12;
	float knob = hudDisc(p, centre + stick.xy * radius, radius * 0.42) * (0.55 + 0.35 * stick.z);
	vec4 c = vec4(tint * base, base);
	c = c * (1.0 - ring) + vec4(tint, 1.0) * ring;
	return c * (1.0 - knob) + vec4(tint, 1.0) * knob;
}

#endif
