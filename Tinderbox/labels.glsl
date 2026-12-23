// The words of the toolbox and the menu, by their numbers in words.frag.
const int GROUPS = 100, VIEW = 110, SPEED = 114, GRAVITY = 118, CLEAR = 121, DEMO = 122, NEW_CAVES = 123, DIGITS = 124, MINUS = 134, CELSIUS = 135, LIGHT = 136, SWITCH_IS = 139;

ivec4[3] label(int id) {
	ivec4 no = ivec4(0);
	switch (id) {
	case GROUPS + 1: return ivec4[3](ivec4(_P, _o, _w, _d), ivec4(_e, _r, _s, 0), no);
	case GROUPS + 2: return ivec4[3](ivec4(_L, _i, _q, _u), ivec4(_i, _d, _s, 0), no);
	case GROUPS + 3: return ivec4[3](ivec4(_G, _a, _s, _e), ivec4(_s, 0, 0, 0), no);
	case GROUPS + 4: return ivec4[3](ivec4(_S, _o, _l, _i), ivec4(_d, _s, 0, 0), no);
	case GROUPS + 5: return ivec4[3](ivec4(_M, _e, _t, _a), ivec4(_l, _s, 0, 0), no);
	case GROUPS + 6: return ivec4[3](ivec4(_B, _l, _a, _s), ivec4(_t, _s, 0, 0), no);
	case GROUPS + 7: return ivec4[3](ivec4(_P, _o, _w, _e), ivec4(_r, 0, 0, 0), no);
	case GROUPS + 8: return ivec4[3](ivec4(_L, _i, _f, _e), no, no);
	case GROUPS + 9: return ivec4[3](ivec4(_T, _o, _o, _l), ivec4(_s, 0, 0, 0), no);
	case VIEW: return ivec4[3](ivec4(_V, _i, _e, _w), no, no);
	case VIEW + 1: return ivec4[3](ivec4(_N, _o, _r, _m), ivec4(_a, _l, 0, 0), no);
	case VIEW + 2: return ivec4[3](ivec4(_H, _e, _a, _t), no, no);
	case VIEW + 3: return ivec4[3](ivec4(_P, _r, _e, _s), ivec4(_s, _u, _r, _e), no);
	case SPEED: return ivec4[3](ivec4(_S, _p, _e, _e), ivec4(_d, 0, 0, 0), no);
	case SPEED + 1: return ivec4[3](ivec4(_S, _l, _o, _w), no, no);
	case SPEED + 2: return ivec4[3](ivec4(_H, _a, _l, _f), no, no);
	case SPEED + 3: return ivec4[3](ivec4(_F, _u, _l, _l), no, no);
	case GRAVITY: return ivec4[3](ivec4(_G, _r, _a, _v), ivec4(_i, _t, _y, 0), no);
	case GRAVITY + 1: return ivec4[3](ivec4(_D, _o, _w, _n), no, no);
	case GRAVITY + 2: return ivec4[3](ivec4(_T, _i, _l, _t), no, no);
	case LIGHT: return ivec4[3](ivec4(_L, _i, _g, _h), ivec4(_t, 0, 0, 0), no);
	case LIGHT + 1: return ivec4[3](ivec4(_N, _i, _g, _h), ivec4(_t, 0, 0, 0), no);
	case LIGHT + 2: return ivec4[3](ivec4(_D, _a, _y, 0), no, no);
	case CLEAR: return ivec4[3](ivec4(_C, _l, _e, _a), ivec4(_r, 0, 0, 0), no);
	case DEMO: return ivec4[3](ivec4(_D, _e, _m, _o), no, no);
	case NEW_CAVES: return ivec4[3](ivec4(_C, _a, _v, _e), ivec4(_s, 0, 0, 0), no);
	case MINUS: return ivec4[3](ivec4(_MINUS, 0, 0, 0), no, no);
	case SWITCH_IS: return ivec4[3](ivec4(_S, _w, _i, _t), ivec4(_c, _h, _COLON, 0), no);
	case SWITCH_IS + 1: return ivec4[3](ivec4(_o, _p, _e, _n), no, no);
	case SWITCH_IS + 2: return ivec4[3](ivec4(_c, _l, _o, _s), ivec4(_e, _d, 0, 0), no);
	case CELSIUS: return ivec4[3](ivec4(_DEGREE, _C, 0, 0), no, no);
	}
	return ivec4[3](ivec4(id >= DIGITS && id < DIGITS + 10 ? _0 + id - DIGITS : 0, 0, 0, 0), no, no);
}
