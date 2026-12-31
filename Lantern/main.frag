#version 300 es
// Lantern: keep your lantern under the falling moths and out of the hail.
// The stick (bottom left) moves it; FLARE (bottom right) burns the hail
// around it and takes four seconds to come back. Three hearts; then press
// FLARE to play again. Controls and score keep clear of bars and sheets.
//
// The game is two passes and two libraries. state.frag is 16 pixels whose
// values are the game (lib/state.glsl); this pass draws the night from them
// and the HUD on top (lib/hud.glsl). Nothing of it lasts over a restart, a
// turn of the phone or a new build: then it begins at the title again.
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
precision highp int;
#endif

#pragma se input "state.frag"
uniform sampler2D state;

#include "slots.glsl"

uniform vec2 resolution;
uniform float time;

out vec4 fragColor;

vec4 sceneObject(int i) { return stLoad(state, FIRST_OBJECT + i); }
vec4 scenePlayer() { return stLoad(state, PLAYER); }
float sceneBlink() { return stLoad(state, MODE).w; }

#include "look.glsl"

const int SCORE_WORD[5] = int[](_S, _C, _O, _R, _E);
const int BEST_WORD[4] = int[](_B, _E, _S, _T);
const int NAME[7] = int[](_L, _A, _N, _T, _E, _R, _N);
const int OVER_WORDS[9] = int[](_G, _A, _M, _E, _SPACE, _O, _V, _E, _R);
const int CATCH[11] = int[](_C, _A, _T, _C, _H, _SPACE, _M, _O, _T, _H, _S);
const int AVOID[16] = int[](_F, _L, _A, _R, _E, _SPACE, _B, _U, _R, _N, _S, _SPACE, _H, _A, _I, _L);
const int PRESS[11] = int[](_P, _R, _E, _S, _S, _SPACE, _F, _L, _A, _R, _E);
const int FLARE_WORD[5] = int[](_F, _L, _A, _R, _E);

// Text over a colour: white with a dark shadow.
vec3 ink(vec3 c, vec2 t, vec3 colour) {
	return mix(mix(c, vec3(0.0), t.y * 0.7), colour, t.x);
}

void main() {
	vec2 p = gl_FragCoord.xy;
	float unit = hudUnit(resolution);
	vec2 world = resolution / unit;
	vec3 c = lookScene(p / unit, world, 1.0 / unit, time);

	vec4 mode = stLoad(state, MODE);
	vec4 score = stLoad(state, SCORE);
	vec4 player = stLoad(state, PLAYER);

	// The controls, from their slots; they and the text keep clear of what
	// lies over the picture.
	vec4 safe = hudCovered(coveredEdges, resolution, resolution);
	vec2 free = hudFree(resolution, safe);
	vec4 stick = hudStickLook(p, stickAt(resolution, safe), stickRadius(resolution),
		stLoad(state, STICK), vec3(0.8, 0.85, 1.0));
	vec2 at = buttonAt(resolution, safe);
	float ready = 1.0 - player.w / FLARE_WAIT;
	vec4 button = hudButtonLook(p, at, buttonRadius(resolution),
		stLoad(state, BUTTON), mode.x == PLAYING ? ready : 1.0, vec3(1.0, 0.75, 0.35));
	c = c * (1.0 - stick.a) + stick.rgb;
	c = c * (1.0 - button.a) + button.rgb;

	// Small text: lives, score and best at the right, one cell in from the
	// edge (the app keeps the top left in Full screen), and the button's name.
	ivec2 grid = hudGrid(resolution);
	float edge = resolution.x - safe.z - hudCellSize(resolution).x;
	int lives = int(score.y);
	vec2 q = p - vec2(hudLeft(edge, 1.0, lives, 1.0, resolution), -safe.w);
	ivec2 cell = hudCell(q, resolution);
	int heart = cell.y == 2 && cell.x >= 0 && cell.x < lives ? _HEART : 0;
	c = ink(c, hudText(heart, q, resolution), vec3(1.0, 0.3, 0.35));

	q = p - vec2(hudLeft(edge, 1.0, 10, 1.0, resolution), -safe.w);
	cell = hudCell(q, resolution);
	int ch = HUD_STR(cell, ivec2(0, 3), SCORE_WORD);
	ch = max(ch, hudNumber(cell, ivec2(6, 3), score.x, 4));
	ch = max(ch, HUD_STR(cell, ivec2(0, 4), BEST_WORD));
	ch = max(ch, hudNumber(cell, ivec2(6, 4), score.z, 4));
	c = ink(c, hudText(ch, q, resolution), vec3(1.0));

	// Under its button by pixels: row 0 of q begins just below the ring.
	float under = floor(at.y - buttonRadius(resolution) - hudDot(resolution));
	q = p - vec2(hudLeft(at.x, 0.5, 5, 1.0, resolution), under - resolution.y);
	ch = HUD_STR(hudCell(q, resolution), ivec2(0, 0), FLARE_WORD);
	c = ink(c, hudText(ch, q, resolution), vec3(1.0));

	// The lines in the middle, each centred on its own.
	int mid = grid.y / 2;
	float centre = safe.x + free.x * 0.5;
	if (mode.x == TITLE) {
		q = p - vec2(hudLeft(centre, 0.5, 11, 1.0, resolution), 0.0);
		ch = HUD_STR(hudCell(q, resolution), ivec2(0, mid + 1), CATCH);
		c = ink(c, hudText(ch, q, resolution), vec3(1.0));
		q = p - vec2(hudLeft(centre, 0.5, 16, 1.0, resolution), 0.0);
		ch = HUD_STR(hudCell(q, resolution), ivec2(0, mid + 2), AVOID);
		c = ink(c, hudText(ch, q, resolution), vec3(1.0));
	}
	if (mode.x != PLAYING && fract(time * 0.8) < 0.7) {
		q = p - vec2(hudLeft(centre, 0.5, 11, 1.0, resolution), 0.0);
		ch = HUD_STR(hudCell(q, resolution), ivec2(0, mid + 4), PRESS);
		c = ink(c, hudText(ch, q, resolution), vec3(1.0));
	}

	// Big text: the name, or the end, as large as fits with a cell to spare
	// on each side, at most three times the size.
	if (mode.x != PLAYING) {
		int length = mode.x == TITLE ? 7 : 9;
		int k = clamp(grid.x / (length + 2), 1, 3);
		float left = hudLeft(centre, 0.5, length, float(k), resolution);
		q = hudZoom(p - vec2(left, 0.0), resolution, float(k));
		ivec2 big = hudCell(q, resolution);
		ivec2 first = ivec2(0, mid / k - 1);
		int b = mode.x == TITLE ? HUD_STR(big, first, NAME) : HUD_STR(big, first, OVER_WORDS);
		c = ink(c, hudText(b, q, resolution), vec3(1.0, 0.85, 0.5));
	}
	fragColor = vec4(c, 1.0);
}
