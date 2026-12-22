#version 300 es
// Lantern: keep your lantern under the falling moths and out of the hail.
// The stick (bottom left) moves it; FLARE (bottom right) burns the hail
// around it and takes four seconds to come back. Three hearts; then press
// FLARE to play again. Play it in the app's Full screen, where no bar
// covers the score.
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

	// The controls, from their slots.
	vec4 stick = hudStickLook(p, stickAt(resolution), stickRadius(resolution),
		stLoad(state, STICK), vec3(0.8, 0.85, 1.0));
	vec2 at = buttonAt(resolution);
	float ready = 1.0 - player.w / FLARE_WAIT;
	vec4 button = hudButtonLook(p, at, buttonRadius(resolution),
		stLoad(state, BUTTON), mode.x == PLAYING ? ready : 1.0, vec3(1.0, 0.75, 0.35));
	c = c * (1.0 - stick.a) + stick.rgb;
	c = c * (1.0 - button.a) + button.rgb;

	// Small text: score, best, lives, the button's name.
	ivec2 grid = hudGrid(resolution);
	ivec2 cell = hudCell(p, resolution);
	int ch = HUD_STR(cell, ivec2(1, 2), SCORE_WORD);
	ch = max(ch, hudNumber(cell, ivec2(7, 2), score.x, 5));
	ch = max(ch, HUD_STR(cell, ivec2(1, 3), BEST_WORD));
	ch = max(ch, hudNumber(cell, ivec2(7, 3), score.z, 5));
	bool heart = cell.y == 2 && cell.x >= grid.x - 1 - int(score.y) && cell.x < grid.x - 1;
	ch = max(ch, heart ? _HEART : 0);
	ivec2 below = hudCell(at - vec2(0.0, buttonRadius(resolution) * 1.15), resolution);
	ch = max(ch, HUD_STR(cell, below - ivec2(2, 0), FLARE_WORD));
	int mid = grid.y / 2;
	if (mode.x == TITLE) {
		ch = max(ch, HUD_STR(cell, ivec2(hudCentre(11, resolution), mid + 1), CATCH));
		ch = max(ch, HUD_STR(cell, ivec2(hudCentre(16, resolution), mid + 2), AVOID));
	}
	if (mode.x != PLAYING && fract(time * 0.8) < 0.7) {
		ch = max(ch, HUD_STR(cell, ivec2(hudCentre(11, resolution), mid + 4), PRESS));
	}
	vec3 colour = heart ? vec3(1.0, 0.3, 0.35) : vec3(1.0);
	c = ink(c, hudText(ch, p, resolution), colour);

	// Big text: the name, or the end, as large as fits with a cell to spare
	// on each side, at most three times the size.
	if (mode.x != PLAYING) {
		int length = mode.x == TITLE ? 7 : 9;
		int k = clamp(grid.x / (length + 2), 1, 3);
		vec2 q = hudZoom(p, resolution, float(k));
		ivec2 big = hudCell(q, resolution);
		ivec2 at = ivec2((grid.x / k - length) / 2, mid / k - 1);
		int b = mode.x == TITLE ? HUD_STR(big, at, NAME) : HUD_STR(big, at, OVER_WORDS);
		c = ink(c, hudText(b, q, resolution), vec3(1.0, 0.85, 0.5));
	}
	fragColor = vec4(c, 1.0);
}
