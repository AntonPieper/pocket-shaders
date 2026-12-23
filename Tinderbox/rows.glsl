// How a material lies in table.frag, a row for each four numbers, and how
// table.frag and pairs.frag put a chance and a gain of heat into a byte.
#ifndef ROWS_GLSL
#define ROWS_GLSL

const int LOOK = 0; // colour, glow
const int BODY = 1; // kind / 3, density / 255, runny, density / 255 of a gas that became a liquid
const int HEAT = 2; // root of conduct, capacity, wire / 16, warms + 128
const int START = 3; // start, dim, mixes
const int BREAK = 4; // strength, shards, flash as gainOf reads it, root of push
const int LIMITS = 5; // the hot change is above, the cold one below
const int STATES = 6; // melts, boils
const int TAKES = 7; // melting / 16, boiling / 16, most / 16, gain as gainOf reads it
const int WHEN_HOT = 8; // chance as in chanceOf, to, rare, one in
const int WHEN_COLD = 9; // the same

// Small ones have fine steps.
float gainByte(float kelvins) {
	return (128.0 + sign(kelvins) * floor(127.0 * sqrt(abs(kelvins) / 4000.0) + 0.5)) / 255.0;
}

float chanceByte(float chance) {
	return ceil(255.0 * sqrt(min(chance, 1.0))) / 255.0;
}

#endif
