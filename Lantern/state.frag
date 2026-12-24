#version 300 es
// The state of Lantern: 16 slots of four floats, one pixel each (rules.glsl).
#pragma se pass size=16x1
#pragma se output format=rgba16f
#pragma se input self frame=previous
uniform sampler2D last;
// Read for its size alone: the screen's, which this small pass has not.
#pragma se input "main.frag" frame=previous
uniform sampler2D screenPicture;

#include "rules.glsl"
