#version 300 es
precision highp float;
precision highp int;

// The world, a pixel for a cell: CELLS of layout.glsl, whatever the screen,
// so that a turn keeps every cell. Six runs a frame, two rounds of: move,
// move, react. A slower phone is helped by a smaller size here, in
// world.frag and as CELLS (a quarter of it in air.frag, light.frag and
// haze.frag), then by fewer steps: change steps= and RUNS together.
#pragma se target size=180x400 fps=60 steps=6

#pragma se input "matter.frag" frame=previous
uniform sampler2D cells;
#pragma se input "air.frag"
uniform sampler2D air;
#pragma se input "table.frag"
uniform sampler2D table;
#pragma se input "controls.frag"
uniform sampler2D controls;

uniform int frame; // runs since the start
uniform vec3 gravity; // m/s^2 along the phone's axes, points up; 0 without the sensor

out vec4 pixel;

const int RUNS = 6; // the steps= above, a multiple of 3

#include "cell.glsl"
#include "air.glsl"
#include "materials.glsl"
#include "table.glsl"
#include "layout.glsl"
#include "controls.glsl"

// A cell; around the world there is a wall.
Cell cellAt(ivec2 at) {
	if (any(lessThan(at, ivec2(0))) || any(greaterThanEqual(at, ivec2(CELLS)))) {
		return Cell(EDGE, 293, 0, 0);
	}
	return unpack(texelFetch(cells, at, 0));
}

// A new cell of a material, as hot as it is by nature.
Cell fresh(int id, float luck) {
	return Cell(id, int(about(id, START).x * HOT), int(luck * 16.0), 0);
}

#include "move.glsl"
#include "react.glsl"
#include "draw.glsl"
#include "scene.glsl"

void main() {
	ivec2 at = ivec2(gl_FragCoord.xy);
	Controls c = readControls();
	int run = frame % RUNS;
	if (frame == 0 || run == 0 && c.command == BEGIN) {
		pixel = pack(scene(at, c.floor));
		return;
	}
	if (run == 0 && c.command == EMPTY) {
		pixel = pack(fresh(isFloor(at, c.floor) ? STONE : AIR, 0.0));
		return;
	}
	int wait = c.speed == 2 ? 1 : c.speed == 1 ? 2 : 6; // frames for one
	bool goes = c.paused ? c.command == ONE_STEP : frame / RUNS % wait == 0;
	Cell cell;
	if (!goes) {
		cell = cellAt(at);
	} else if (run % 3 == 2) {
		cell = react(at);
	} else {
		cell = move(at, c.tilts);
	}
	if (run == 0) {
		cell = draw(at, cell, c);
	}
	pixel = pack(cell);
}
