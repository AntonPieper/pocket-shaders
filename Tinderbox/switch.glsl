// The switch: a tap opens or closes the whole connected piece, and an open
// one passes no charge. It keeps in its shade whether it is open (the lowest
// bit) and where it is in the wave that carries a tap through the piece.
// Who includes this has a Cell and materials.glsl first.
#ifndef SWITCH_GLSL
#define SWITCH_GLSL

const int SETTLED = 0, PASSING = 1, PASSED = 2;

bool isCut(Cell c) {
	return c.id == SWITCH && (c.shade & 1) == 1;
}

// The cell that was tapped: the other state, to be passed on.
Cell operated(Cell c) {
	int shade = (c.shade & 1) ^ 1;
	c.shade = shade | PASSING << 1;
	c.data = shade == 1 ? 0 : c.data; // no charge stays in an open one
	return c;
}

#endif
