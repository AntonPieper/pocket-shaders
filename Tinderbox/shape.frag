#version 300 es
precision highp float;

// Only its size is read: a quarter of the screen's, so that passes of a fixed size
// know the shape of the screen. It reads nothing, so it is drawn once.
#pragma se target scale=0.25

out vec4 pixel;

void main() {
	pixel = vec4(0.0);
}
