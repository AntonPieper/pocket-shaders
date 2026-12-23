// What a new cell is, for all that make cells: matter.frag and caves.frag.
// Whoever includes this has cell.glsl, materials.glsl and table.glsl first.

const float PULL = 0.1; // the weight, in cells a frame, faster every frame

// The hotter a gas, the lighter. The vapour of a metal is a gas too. In whole
// numbers, so that all who compare two cells find the same.
float weightOf(Cell c) {
	vec4 body = about(c.id, BODY);
	return c.kind == GAS ? float((isGas(body) ? whole(body.y) : 20) * 293 * 64 / max(c.heat, 60)) / 16320.0 : max(body.y, body.w);
}

// The number of a fresh charge; it counts down, and only near 0 the wire
// takes the next. It is fresh for four steps, one for each neighbour, and
// stays longer than that, so a charge runs on and never back.
int charge(int id) {
	return id == LAMP ? 60 : 12;
}

// A new cell of a material, as hot as it is by nature. A spring keeps in its
// shade and data what it gives. A switch is new when closed.
Cell fresh(int id, float luck) {
	return Cell(id, kindOf(id), two(about(id, START).xy), 0, id == SPRING || id == SWITCH ? 0 : int(luck * 16.0), vec2(0.0), 0.0);
}
