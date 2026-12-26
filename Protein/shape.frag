#version 300 es
precision highp float;

/// The screen's shape: how far it reaches from the middle, its short side
/// being 1. A small pass that asks only for its own size, so it is drawn once,
/// and again when the screen turns.
#pragma se pass scale=0.1
uniform vec2 resolution;
#pragma se output format=rg16f
out vec4 shape;

void main() {
	shape = vec4(resolution / min(resolution.x, resolution.y), 0.0, 1.0);
}
