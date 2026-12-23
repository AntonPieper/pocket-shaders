// How a tap goes through a switch, a cell to every side each step, as a wave
// that never turns back: who has passed it on rests for a step. Who includes
// this has cellAt and switch.glsl first.

Cell spread(ivec2 at, Cell c) {
	int phase = c.shade >> 1;
	if (phase != SETTLED) {
		c.shade = (c.shade & 1) | (phase == PASSING ? PASSED : SETTLED) << 1;
		return c;
	}
	for (int i = 0; i < 9; ++i) {
		Cell b = cellAt(at + ivec2(i % 3, i / 3) - 1);
		if (b.id == SWITCH && b.shade >> 1 == PASSING) {
			if ((b.shade & 1) != (c.shade & 1)) {
				return operated(c);
			}
			c.shade |= PASSING << 1; // as it should be, but what lies beyond may not
			return c;
		}
	}
	return c;
}
