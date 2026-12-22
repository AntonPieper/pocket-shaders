#version 300 es
// The state of Lantern: 16 slots of four floats, one pixel each (rules.glsl).
#pragma se target size=16x1 format=rgba16f
#pragma se input "state.frag" frame=previous
uniform sampler2D last;
// Read for its size alone: the screen's, which this small pass has not.
#pragma se input "main.frag" frame=previous
uniform sampler2D screenPicture;

#include "rules.glsl"
