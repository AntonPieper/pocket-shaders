#version 300 es
precision highp float;
precision highp int;

/// Which piece of the ribbon is drawn as the how-many-th: the farthest first,
/// so that near ones cover far ones, as a painter does it. Each piece counts
/// how many lie behind it: that number is its place in the queue, and there
/// the vertex shader sets a dot with the piece's own number.
#pragma se pass size=1135x1
#pragma se output format=r16f
out vec4 piece;
flat in float number;

void main() { piece = vec4(number); } // no two land on one place, so adding is setting
