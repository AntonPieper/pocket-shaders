// Looking into table.frag. Whoever includes this declares `table` first.
#include "rows.glsl"

vec4 about(int id, int row) {
	return texelFetch(table, ivec2(id, row), 0);
}

int whole(float byte) {
	return int(byte * 255.0 + 0.5);
}

// Two bytes for a number of kelvins.
int two(vec2 bytes) {
	return whole(bytes.x) << 8 | whole(bytes.y);
}

int gainOf(float byte) {
	float root = (byte * 255.0 - 128.0) / 127.0;
	return int(4000.0 * root * abs(root) + 0.5 * sign(root));
}

// How a material moves by nature.
int kindOf(int id) {
	return int(about(id, BODY).x * 3.0 + 0.5);
}

const float AIR_WEIGHT = 20.0; // as in materials.glsl

bool isSolid(vec4 body) {
	return body.x > 0.9;
}

bool isPowder(vec4 body) {
	return body.x > 0.5 && body.x < 0.9;
}

bool isLiquid(vec4 body) {
	return body.x > 0.2 && body.x < 0.5;
}

bool isGas(vec4 body) {
	return body.x < 0.2;
}
