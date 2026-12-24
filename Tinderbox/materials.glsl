// Every material, and all that makes one different from another by itself.
// What two of them do to each other stands in rules.glsl.
//
// To add one: give it a number, and a case below. The numbers 1 to 89 are
// the toolbox, in this order; those after them only come about.
#include "letters.glsl"
#include "cell.glsl"

const int AIR = 0;
const int SAND = 1, GRAVEL = 2, SALT = 3, SODA = 4, QUICKLIME = 5, CEMENT = 6;
const int SOIL = 7, SULFUR = 8, SALTPETER = 9, RUST = 10, CARBIDE = 11, PHOSPHORUS = 12;
const int SAWDUST = 13, COAL = 14, CHARCOAL = 15, SNOW = 16, DRY_ICE = 17;
const int WATER = 18, SALTWATER = 19, OIL = 20, PETROL = 21, ALCOHOL = 22, ACID = 23;
const int LYE = 24, PEROXIDE = 25, MERCURY = 26, LAVA = 27, NITROGEN = 28;
const int STEAM = 29, SMOKE = 30, CO2 = 31, METHANE = 32, ACETYLENE = 33, HYDROGEN = 34;
const int OXYGEN = 35, CHLORINE = 36, NEON = 37;
const int STONE = 38, LIMESTONE = 39, BRICK = 40, CLAY = 41, CONCRETE = 42, GLASS = 43;
const int WOOD = 44, WAX = 45, PLASTIC = 46, ICE = 47, ROCKWOOL = 48, DIAMOND = 49;
const int IRON = 50, STEEL = 51, COPPER = 52, ALUMINIUM = 53, LEAD = 54, GOLD = 55;
const int TUNGSTEN = 56, MAGNESIUM = 57, SODIUM = 58;
const int GUNPOWDER = 59, THERMITE = 60, GUNCOTTON = 61, TNT = 62, PLASTIQUE = 63, NITRO = 64;
const int FIREWORK = 65, FUSE = 66, DETONATOR = 67;
const int BATTERY = 68, SWITCH = 69, LAMP = 70, HEATER = 71, COOLER = 72, THERMISTOR = 73;
const int SILICON_P = 74, SILICON_N = 75;
const int SEED = 76, PLANT = 77, ALGAE = 78, YEAST = 79, FUNGUS = 80, SUGAR = 81;
const int FLAME = 82, SPARK = 83, WARM = 84, CHILL = 85, BLOW = 86, SPRING = 87;
const int DRAIN = 88, WALL = 89;
const int SUGAR_WATER = 90, SLAKED_LIME = 91, WET_CEMENT = 92, OBSIDIAN = 93, SHARDS = 94, SLAG = 95;
const int ASH = 96, ACRID_SMOKE = 97, BLAST = 98, EDGE = 99;

const float NEVER = 65535.0, HOTTEST = 4080.0; // kelvins

struct Change { // into something else
	float at; // above or below this heat
	float chance; // up to 1: of one step. Above 1: the kelvins it takes, as boiling does
	int to, rare, oneIn; // one in so many becomes the rare thing
};

struct Material {
	ivec4 name[3];
	vec3 colour;
	int kind;
	float density; // the heavier sinks: air has 20, water 100; a gas as at 20
	// degrees, and nearer to air than in life, so that gases mix
	float runny; // how likely it moves in a step
	float conduct, capacity; // heat: how fast it passes, how much it takes (MJ/m3K)
	float start; // how hot it is when it is new
	Change hot, cold;
	float gain, most; // the heat the hot change makes, and how hot it can get by that
	float melts, melting, boils, boiling; // it stays itself: at, and the kelvins it takes
	float ignites, chance, flame; // burns with air: from, how fast, how hot
	int cells, gas, residue; // so much air for one of it; what becomes of the air, and of it
	bool needsOxygen; // air is not enough
	float strength; // breaks it, a share of the strongest pressure; 0 for never
	int shards; // into this
	float flash; // and gets so much hotter: a gas that burns goes off at once when it is squeezed
	float wire, warms; // carries a charge from this heat on, and gets so much hotter by one
	float push; // the pressure it makes
	bool mixes; // with water and all else that does
	float dim; // how much light a cell swallows: 0 is clear, 1 a wall
	int like; // has the rules of this one where it has none of its own
};

// Heat is in kelvin: ice melts at 273, wood burns at 573, iron melts at 1811.
// A chance is for one of the 120 steps of react.glsl in a second, or for one
// meeting of two neighbours, 30 in a second.
Material m;

void name(ivec4 a) { m.name[0] = a; }
void name(ivec4 a, ivec4 b) { m.name[0] = a; m.name[1] = b; }
void name(ivec4 a, ivec4 b, ivec4 c) { m.name[0] = a; m.name[1] = b; m.name[2] = c; }
void look(int rgb) { m.colour = vec3(rgb >> 16, rgb >> 8 & 255, rgb & 255) / 255.0; }
void body(int kind, float density, float runny) {
	m.kind = kind; m.density = density; m.runny = runny;
	m.dim = kind == GAS ? 0.02 : kind == LIQUID ? 0.035 : 1.0;
}
void heat(float conduct, float capacity) { m.conduct = conduct; m.capacity = capacity; }
void above(float at, float chance, int to, int rare, int oneIn) { m.hot = Change(at, chance, to, rare, oneIn); }
void above(float at, float chance, int to) { above(at, chance, to, to, 1); }
void below(float at, float chance, int to, int rare, int oneIn) { m.cold = Change(at, chance, to, rare, oneIn); }
void below(float at, float chance, int to) { below(at, chance, to, to, 1); }
void gains(float heat, float most) { m.gain = heat; m.most = most; }
void gains(float heat) { m.gain = heat; }
void melts(float at, float takes) { m.melts = at; m.melting = takes; }
void boils(float at, float takes) { m.boils = at; m.boiling = takes; }
void burns(float at, float chance, float flame, int cells, int gas, int residue) {
	m.ignites = at; m.chance = chance; m.flame = flame;
	m.cells = cells; m.gas = gas; m.residue = residue;
}
void breaks(float strength, int shards, float flash) { m.strength = strength; m.shards = shards; m.flash = flash; }
void breaks(float strength, int shards) { breaks(strength, shards, 0.0); }
void wire(float from, float warms) { m.wire = from; m.warms = warms; }

Material material(int id) {
	ivec4 no = ivec4(0);
	// Field by field: PowerVR compiles no constructor of a struct that holds an array.
	m.name[0] = no; m.name[1] = no; m.name[2] = no; m.colour = vec3(0.0); m.kind = SOLID; m.density = 149.0;
	m.runny = 1.0; m.conduct = 0.0; m.capacity = 1.0; m.start = 293.0;
	m.hot = Change(NEVER, 0.0, id, id, 1); m.cold = Change(0.0, 0.0, id, id, 1); m.gain = 0.0; m.most = HOTTEST;
	m.melts = 0.0; m.melting = 0.0; m.boils = 0.0; m.boiling = 0.0; m.ignites = 0.0; m.chance = 0.0; m.flame = 0.0;
	m.cells = 1; m.gas = id; m.residue = id; m.needsOxygen = false; m.strength = 0.0; m.shards = id; m.flash = 0.0;
	m.wire = NEVER; m.warms = 0.0; m.push = 0.0; m.mixes = false; m.dim = 1.0; m.like = id;
	switch (id) {
	case AIR: name(ivec4(_A, _i, _r, 0)); look(0x0c181d); body(GAS, 20.0, 1.0); m.dim = 0.0; heat(0.011, 0.25); break;

	// Powders
	case SAND: name(ivec4(_S, _a, _n, _d)); look(0xe2b866); body(POWDER, 144.0, 0.9); heat(0.028, 2.0); above(1986.0, 1.0, GLASS); break;
	case GRAVEL: name(ivec4(_G, _r, _a, _v), ivec4(_e, _l, 0, 0)); look(0x84888a); body(POWDER, 145.0, 0.8); heat(0.034, 2.1); above(1500.0, 800.0, LAVA); break;
	case SALT: name(ivec4(_S, _a, _l, _t)); look(0xe9e4dc); body(POWDER, 135.0, 0.9); heat(0.034, 1.9); melts(1074.0, 550.0); wire(1074.0, 0.0); boils(1686.0, 3400.0); break;
	case SODA: name(ivec4(_S, _o, _d, _a)); look(0xf4f1ea); body(POWDER, 135.0, 0.9); heat(0.032, 2.0); above(420.0, 0.05, ASH, CO2, 2); gains(-150.0); break;
	case QUICKLIME: name(ivec4(_Q, _u, _i, _c), ivec4(_k, _l, _i, _m), ivec4(_e, 0, 0, 0)); look(0xefe9d2); body(POWDER, 154.0, 0.9); heat(0.042, 2.6); melts(2886.0, 1300.0); break;
	case CEMENT: name(ivec4(_C, _e, _m, _e), ivec4(_n, _t, 0, 0)); look(0xa3a39b); body(POWDER, 151.0, 0.9); m.mixes = true; heat(0.028, 2.3); above(2000.0, 800.0, LAVA); m.like = QUICKLIME; break;
	case SOIL: name(ivec4(_S, _o, _i, _l)); look(0x5b4231); body(POWDER, 118.0, 0.5); heat(0.037, 2.0); above(1500.0, 800.0, LAVA); break;
	case SULFUR: name(ivec4(_S, _u, _l, _f), ivec4(_u, _r, 0, 0)); look(0xe6d23c); body(POWDER, 133.0, 0.9); heat(0.010, 1.5); melts(388.0, 75.0); boils(718.0, 400.0); burns(505.0, 0.3, 1500.0, 80, ACRID_SMOKE, ACRID_SMOKE); break;
	case SALTPETER: name(ivec4(_S, _a, _l, _t), ivec4(_p, _e, _t, _e), ivec4(_r, 0, 0, 0)); look(0xe6eef0); body(POWDER, 134.0, 0.9); heat(0.034, 2.0); melts(607.0, 100.0); above(900.0, 0.01, OXYGEN, ASH, 2); gains(-100.0); break;
	case RUST: name(ivec4(_R, _u, _s, _t)); look(0xa04a26); body(POWDER, 175.0, 0.8); heat(0.037, 3.4); above(1812.0, 300.0, SLAG); break;
	case CARBIDE: name(ivec4(_C, _a, _r, _b), ivec4(_i, _d, _e, 0)); look(0x6b6660); body(POWDER, 136.0, 0.8); heat(0.046, 2.1); melts(2433.0, 500.0); break;
	case PHOSPHORUS: name(ivec4(_P, _h, _o, _s), ivec4(_p, _h, _o, _r), ivec4(_u, _s, 0, 0)); look(0xf1e6b0); body(POWDER, 127.0, 0.7); heat(0.010, 1.4); melts(317.0, 30.0); boils(554.0, 400.0); burns(307.0, 1.0, 1900.0, 112, ACRID_SMOKE, ACRID_SMOKE); break;
	case SAWDUST: name(ivec4(_S, _a, _w, _d), ivec4(_u, _s, _t, 0)); look(0xc69a63); body(POWDER, 77.0, 0.7); heat(0.007, 0.9); above(600.0, 0.002, CHARCOAL, METHANE, 2); burns(540.0, 0.75, 1300.0, 32, SMOKE, SMOKE); m.like = WOOD; break;
	case COAL: name(ivec4(_C, _o, _a, _l)); look(0x3b3a41); body(POWDER, 114.0, 0.6); heat(0.010, 1.6); above(900.0, 0.01, CHARCOAL, METHANE, 2); burns(700.0, 0.18, 1600.0, 240, SMOKE, SMOKE); m.like = CHARCOAL; break;
	case CHARCOAL: name(ivec4(_C, _h, _a, _r), ivec4(_c, _o, _a, _l)); look(0x2a292c); body(POWDER, 69.0, 0.6); heat(0.007, 0.8); burns(653.0, 0.3, 1550.0, 160, CO2, CO2); breaks(1.0, DIAMOND); break;
	case SNOW: name(ivec4(_S, _n, _o, _w)); look(0xdcecf4); body(POWDER, 51.0, 0.35); heat(0.021, 0.6); m.start = 256.0; above(275.0, 180.0, AIR, WATER, 3); break;
	case DRY_ICE: name(ivec4(_D, _r, _y, _SPACE), ivec4(_i, _c, _e, 0)); look(0xd5e4ee); body(POWDER, 120.0, 0.8); heat(0.028, 1.3); m.start = 195.0; above(195.0, 670.0, CO2); break;

	// Liquids
	case WATER: name(ivec4(_W, _a, _t, _e), ivec4(_r, 0, 0, 0)); look(0x2f7fc4); body(LIQUID, 100.0, 1.0); m.mixes = true; heat(0.037, 4.2); above(373.0, 540.0, STEAM); below(271.0, 80.0, ICE); break;
	case SALTWATER: name(ivec4(_S, _a, _l, _t), ivec4(_w, _a, _t, _e), ivec4(_r, 0, 0, 0)); look(0x4c93b5); body(LIQUID, 108.0, 1.0); m.mixes = true; heat(0.037, 4.0); above(380.0, 540.0, STEAM, SALT, 4); below(252.0, 32.0, ICE, SALT, 4); wire(0.0, 0.0); m.like = WATER; break;
	case OIL: name(ivec4(_O, _i, _l, 0)); look(0x8a5a2b); body(LIQUID, 95.0, 0.6); heat(0.008, 1.7); boils(620.0, 300.0); above(720.0, 0.02, PETROL, PETROL, 2); gains(-60.0); burns(530.0, 0.45, 1500.0, 112, SMOKE, SMOKE); melts(255.0, 100.0); break;
	case PETROL: name(ivec4(_P, _e, _t, _r), ivec4(_o, _l, 0, 0)); look(0xd9b36a); body(LIQUID, 87.0, 1.0); heat(0.008, 1.6); boils(340.0, 160.0); burns(533.0, 1.0, 1700.0, 96, SMOKE, SMOKE); melts(200.0, 100.0); break;
	case ALCOHOL: name(ivec4(_A, _l, _c, _o), ivec4(_h, _o, _l, 0)); look(0xc9d8e6); body(LIQUID, 89.0, 1.0); heat(0.009, 1.9); boils(351.0, 345.0); burns(638.0, 1.0, 1600.0, 80, CO2, CO2); melts(159.0, 45.0); break;
	case ACID: name(ivec4(_A, _c, _i, _d)); look(0x9ed62f); body(LIQUID, 110.0, 1.0); m.mixes = true; heat(0.034, 3.6); above(383.0, 540.0, STEAM, ACRID_SMOKE, 3); wire(0.0, 0.0); melts(214.0, 75.0); break;
	case LYE: name(ivec4(_L, _y, _e, 0)); look(0xa9b7d8); body(LIQUID, 112.0, 1.0); m.mixes = true; heat(0.037, 4.0); above(393.0, 540.0, STEAM, SODA, 4); wire(0.0, 0.0); melts(250.0, 70.0); m.like = WATER; break;
	case PEROXIDE: name(ivec4(_P, _e, _r, _o), ivec4(_x, _i, _d, _e)); look(0xb8dfe6); body(LIQUID, 105.0, 1.0); m.mixes = true; heat(0.034, 4.0); above(423.0, 0.1, STEAM, OXYGEN, 3); gains(350.0, 900.0); melts(247.0, 70.0); m.like = WATER; break;
	case MERCURY: name(ivec4(_M, _e, _r, _c), ivec4(_u, _r, _y, 0)); look(0xb4bcc6); body(LIQUID, 217.0, 1.0); m.dim = 1.0; heat(0.106, 1.9); melts(234.0, 80.0); boils(630.0, 2000.0); wire(0.0, 0.0); break;
	case LAVA: name(ivec4(_L, _a, _v, _a)); look(0xe5531f); body(LIQUID, 145.0, 0.25); m.dim = 1.0; heat(0.054, 3.0); m.start = 1450.0; below(1250.0, 272.0, STONE); wire(1200.0, 0.0); break;
	case NITROGEN: name(ivec4(_N, _i, _t, _r), ivec4(_o, _g, _e, _n)); look(0xcfe0f2); body(LIQUID, 90.0, 1.0); heat(0.021, 1.7); m.start = 77.0; boils(77.0, 98.0); break;

	// Gases
	case STEAM: name(ivec4(_S, _t, _e, _a), ivec4(_m, 0, 0, 0)); look(0xa9c6d4); body(GAS, 19.0, 0.8); heat(0.01, 0.25); m.start = 420.0; m.push = 0.0006; below(365.0, 540.0, WATER); break;
	case SMOKE: name(ivec4(_S, _m, _o, _k), ivec4(_e, 0, 0, 0)); look(0x6d6a72); body(GAS, 19.0, 0.8); m.dim = 0.06; heat(0.011, 0.25); m.start = 400.0; burns(900.0, 0.1, 1300.0, 2, CO2, CO2); break;
	case CO2: name(ivec4(_C, _O, _0 + 2, 0)); look(0x7f8a94); body(GAS, 22.0, 0.8); heat(0.009, 0.25); below(190.0, 670.0, DRY_ICE); break;
	case METHANE: name(ivec4(_M, _e, _t, _h), ivec4(_a, _n, _e, 0)); look(0x9c86c9); body(GAS, 20.0, 0.9); heat(0.012, 0.25); burns(810.0, 0.6, 2230.0, 2, CO2, CO2); breaks(0.06, CO2, 1900.0); boils(112.0, 146.0); break;
	case ACETYLENE: name(ivec4(_A, _c, _e, _t), ivec4(_y, _l, _e, _n), ivec4(_e, 0, 0, 0)); look(0xc9a0d0); body(GAS, 20.0, 0.9); heat(0.01, 0.25); burns(573.0, 0.8, 2770.0, 3, CO2, CO2); breaks(0.35, BLAST); boils(189.0, 300.0); break;
	case HYDROGEN: name(ivec4(_H, _y, _d, _r), ivec4(_o, _g, _e, _n)); look(0xd58fa8); body(GAS, 19.0, 1.0); heat(0.023, 0.25); burns(808.0, 1.0, 2520.0, 1, STEAM, STEAM); breaks(0.06, STEAM, 2200.0); break;
	case OXYGEN: name(ivec4(_O, _x, _y, _g), ivec4(_e, _n, 0, 0)); look(0x9fc4ff); body(GAS, 20.0, 0.9); heat(0.011, 0.25); boils(90.0, 120.0); break;
	case CHLORINE: name(ivec4(_C, _h, _l, _o), ivec4(_r, _i, _n, _e)); look(0xb9cf4a); body(GAS, 25.0, 0.7); heat(0.007, 0.25); boils(239.0, 250.0); break;
	case NEON: name(ivec4(_N, _e, _o, _n)); look(0xb0675e); body(GAS, 19.0, 0.9); heat(0.014, 0.25); wire(0.0, 0.0); break;

	// Solids
	case STONE: name(ivec4(_S, _t, _o, _n), ivec4(_e, 0, 0, 0)); look(0x6f7a80); body(SOLID, 145.0, 1.0); heat(0.066, 2.2); above(1500.0, 800.0, LAVA); breaks(0.35, GRAVEL); break;
	case LIMESTONE: name(ivec4(_L, _i, _m, _e), ivec4(_s, _t, _o, _n), ivec4(_e, 0, 0, 0)); look(0xc9c3b0); body(SOLID, 145.0, 1.0); heat(0.062, 2.3); above(1173.0, 0.01, QUICKLIME, CO2, 2); gains(-250.0); breaks(0.3, GRAVEL); break;
	case BRICK: name(ivec4(_B, _r, _i, _c), ivec4(_k, 0, 0, 0)); look(0xa5523c); body(SOLID, 129.0, 1.0); heat(0.039, 1.6); above(1950.0, 800.0, LAVA); breaks(0.3, GRAVEL); break;
	case CLAY: name(ivec4(_C, _l, _a, _y)); look(0x9a7f6d); body(SOLID, 126.0, 1.0); heat(0.047, 2.2); above(1200.0, 0.01, BRICK); breaks(0.5, SOIL); break;
	case CONCRETE: name(ivec4(_C, _o, _n, _c), ivec4(_r, _e, _t, _e)); look(0x9b9d9a); body(SOLID, 139.0, 1.0); heat(0.056, 2.1); above(1500.0, 800.0, LAVA); breaks(0.45, GRAVEL); break;
	case GLASS: name(ivec4(_G, _l, _a, _s), ivec4(_s, 0, 0, 0)); look(0x8fc3c0); body(SOLID, 141.0, 0.2); m.dim = 0.02; heat(0.046, 2.1); melts(1000.0, 0.0); breaks(0.12, SHARDS); wire(900.0, 0.0); break;
	case WOOD: name(ivec4(_W, _o, _o, _d)); look(0x9b6a3f); body(SOLID, 77.0, 1.0); heat(0.006, 1.1); above(600.0, 0.001, CHARCOAL, METHANE, 2); burns(573.0, 0.3, 1300.0, 128, SMOKE, CHARCOAL); breaks(0.2, SAWDUST); break;
	case WAX: name(ivec4(_W, _a, _x, 0)); look(0xefe3bf); body(SOLID, 95.0, 0.6); heat(0.010, 2.0); melts(330.0, 80.0); boils(700.0, 300.0); burns(518.0, 0.45, 1370.0, 128, SMOKE, SMOKE); break;
	case PLASTIC: name(ivec4(_P, _l, _a, _s), ivec4(_t, _i, _c, 0)); look(0x58a6a0); body(SOLID, 98.0, 0.3); heat(0.013, 2.0); melts(400.0, 90.0); above(700.0, 0.02, OIL, METHANE, 2); gains(-60.0); burns(620.0, 0.45, 1400.0, 128, SMOKE, SMOKE); break;
	case ICE: name(ivec4(_I, _c, _e, 0)); look(0xa6d8ee); body(SOLID, 96.0, 1.0); m.dim = 0.05; heat(0.062, 2.0); m.start = 250.0; above(275.0, 176.0, WATER); breaks(0.12, SNOW); break;
	case ROCKWOOL: name(ivec4(_R, _o, _c, _k), ivec4(_w, _o, _o, _l)); look(0xb9a45c); body(SOLID, 51.0, 1.0); heat(0.013, 0.25); above(1450.0, 300.0, AIR, LAVA, 16); breaks(0.1, GRAVEL); break;
	case DIAMOND: name(ivec4(_D, _i, _a, _m), ivec4(_o, _n, _d, 0)); look(0xd9f2f7); body(SOLID, 157.0, 1.0); heat(0.5, 1.8); above(2000.0, 0.02, CHARCOAL); burns(1050.0, 0.15, 1700.0, 255, CO2, CO2); m.needsOxygen = true; break;

	// Metals
	case IRON: name(ivec4(_I, _r, _o, _n)); look(0x8b8784); body(SOLID, 193.0, 0.6); heat(0.263, 3.5); melts(1811.0, 380.0); boils(3134.0, 4000.0); burns(1150.0, 0.75, 3000.0, 48, NITROGEN, RUST); m.needsOxygen = true; wire(0.0, 1.0); break;
	case STEEL: name(ivec4(_S, _t, _e, _e), ivec4(_l, 0, 0, 0)); look(0xa2aab0); body(SOLID, 193.0, 0.6); heat(0.06, 3.6); melts(1720.0, 380.0); boils(3134.0, 4000.0); burns(1150.0, 0.75, 3000.0, 24, NITROGEN, RUST); m.needsOxygen = true; wire(0.0, 1.0); break;
	case COPPER: name(ivec4(_C, _o, _p, _p), ivec4(_e, _r, 0, 0)); look(0xc87941); body(SOLID, 199.0, 0.7); heat(0.5, 3.4); melts(1358.0, 530.0); boils(2835.0, 4000.0); wire(0.0, 0.0); break;
	case ALUMINIUM: name(ivec4(_A, _l, _u, _m), ivec4(_i, _n, _i, _u), ivec4(_m, 0, 0, 0)); look(0xc5ccd1); body(SOLID, 145.0, 0.8); heat(0.406, 2.4); melts(933.0, 440.0); boils(2743.0, 4000.0); burns(2327.0, 0.5, 3500.0, 64, NITROGEN, SLAG); wire(0.0, 0.0); break;
	case LEAD: name(ivec4(_L, _e, _a, _d)); look(0x6c7078); body(SOLID, 209.0, 0.8); heat(0.189, 1.5); melts(601.0, 180.0); boils(2022.0, 4000.0); wire(0.0, 12.0); break;
	case GOLD: name(ivec4(_G, _o, _l, _d)); look(0xe8b93a); body(SOLID, 233.0, 0.7); heat(0.456, 2.5); melts(1337.0, 500.0); boils(3243.0, 4000.0); wire(0.0, 0.0); break;
	case TUNGSTEN: name(ivec4(_T, _u, _n, _g), ivec4(_s, _t, _e, _n)); look(0x6e6a75); body(SOLID, 233.0, 0.4); heat(0.358, 2.6); melts(3695.0, 2000.0); burns(1100.0, 0.15, 2600.0, 240, SMOKE, SMOKE); wire(0.0, 60.0); break;
	// Magnesium boils at 1363 K, but what boiled away could not light thermite any more: left out.
	case MAGNESIUM: name(ivec4(_M, _a, _g, _n), ivec4(_e, _s, _i, _u), ivec4(_m, 0, 0, 0)); look(0xb9bdb6); body(SOLID, 125.0, 0.8); heat(0.03, 1.8); melts(923.0, 340.0); burns(908.0, 1.0, 3000.0, 64, NITROGEN, SLAG); wire(0.0, 0.0); break;
	case SODIUM: name(ivec4(_S, _o, _d, _i), ivec4(_u, _m, 0, 0)); look(0xcfcabb); body(SOLID, 99.0, 0.9); heat(0.33, 1.2); melts(371.0, 92.0); boils(1156.0, 2000.0); burns(473.0, 0.75, 1300.0, 48, NITROGEN, ASH); wire(0.0, 0.0); break;

	// Blasts
	case GUNPOWDER: name(ivec4(_G, _u, _n, _p), ivec4(_o, _w, _d, _e), ivec4(_r, 0, 0, 0)); look(0x77716c); body(POWDER, 124.0, 0.9); heat(0.07, 1.6); above(570.0, 0.03, BLAST, SMOKE, 2); gains(1300.0, 2300.0); break;
	case THERMITE: name(ivec4(_T, _h, _e, _r), ivec4(_m, _i, _t, _e)); look(0xa3563c); body(POWDER, 165.0, 0.9); heat(0.087, 3.3); above(1250.0, 0.05, IRON, SLAG, 2); gains(2400.0, 3135.0); break;
	case GUNCOTTON: name(ivec4(_G, _u, _n, _c), ivec4(_o, _t, _t, _o), ivec4(_n, 0, 0, 0)); look(0xf0ede6); body(SOLID, 121.0, 1.0); heat(0.05, 1.6); above(443.0, 0.15, STEAM, CO2, 2); gains(2200.0, 2600.0); break;
	case TNT: name(ivec4(_T, _N, _T, 0)); look(0xc4413a); body(SOLID, 123.0, 1.0); heat(0.028, 1.9); above(513.0, 0.5, BLAST); gains(2500.0, 3000.0); breaks(0.25, BLAST); break;
	case PLASTIQUE: name(ivec4(_P, _l, _a, _s), ivec4(_t, _i, _q, _u), ivec4(_e, 0, 0, 0)); look(0xd9cfae); body(SOLID, 121.0, 1.0); heat(0.011, 1.9); above(507.0, 0.02, CO2, STEAM, 2); gains(1100.0, 1600.0); breaks(0.5, BLAST); break;
	case NITRO: name(ivec4(_N, _i, _t, _r), ivec4(_o, 0, 0, 0)); look(0xd6d27a); body(LIQUID, 121.0, 0.8); heat(0.024, 2.4); above(491.0, 1.0, BLAST); gains(2800.0, 3200.0); breaks(0.05, BLAST); melts(286.0, 90.0); break;
	case FIREWORK: name(ivec4(_F, _i, _r, _e), ivec4(_w, _o, _r, _k)); look(0x7a4fc2); body(SOLID, 121.0, 1.0); heat(0.05, 1.6); above(600.0, 0.1, BLAST, FLAME, 2); gains(1500.0, 2300.0); break;
	case FUSE: name(ivec4(_F, _u, _s, _e)); look(0xb99b78); body(SOLID, 95.0, 1.0); heat(0.014, 1.0); above(480.0, 0.02, FLAME, ASH, 8); gains(900.0, 1300.0); break;
	case DETONATOR: name(ivec4(_D, _e, _t, _o), ivec4(_n, _a, _t, _o), ivec4(_r, 0, 0, 0)); look(0xd98a2b); body(SOLID, 131.0, 1.0); heat(0.034, 2.0); above(450.0, 1.0, BLAST); gains(2500.0, 3000.0); breaks(0.15, BLAST); wire(0.0, 300.0); break;

	// Power. A device is what it is made of, and what melted or burst works no more.
	// A steel can with zinc and lye (en.wikipedia.org/wiki/Alkaline_battery): the lye boils and bursts it. No source
	// was found for the 430 K.
	case BATTERY: name(ivec4(_B, _a, _t, _t), ivec4(_e, _r, _y, 0)); look(0x5d9c59); body(SOLID, 149.0, 1.0); heat(0.046, 3.4); above(430.0, 0.02, LYE, STEEL, 2); breaks(0.4, LYE); wire(0.0, 0.0); m.like = STEEL; break;
	// Copper contacts and a steel spring in nylon, which melts at 537 K.
	case SWITCH: name(ivec4(_S, _w, _i, _t), ivec4(_c, _h, 0, 0)); look(0x4f7f8a); body(SOLID, 149.0, 1.0); heat(0.046, 2.0); above(537.0, 0.03, PLASTIC, COPPER, 3); breaks(0.3, PLASTIC); wire(0.0, 0.0); break;
	// A tungsten thread in glass: the glass softens, and air burns the thread.
	case LAMP: name(ivec4(_L, _a, _m, _p)); look(0xcdb98a); body(SOLID, 141.0, 1.0); heat(0.046, 2.0); above(1000.0, 0.03, GLASS, TUNGSTEN, 8); breaks(0.12, SHARDS); wire(0.0, 0.0); break;
	// Nichrome wire, which melts at 1673 K, in magnesia.
	case HEATER: name(ivec4(_H, _e, _a, _t), ivec4(_e, _r, 0, 0)); look(0x8d4a3e); body(SOLID, 149.0, 1.0); heat(0.263, 2.0); above(1673.0, 800.0, STEEL, SLAG, 2); breaks(0.6, SLAG); wire(0.0, 60.0); break;
	// Bismuth telluride between plates of alumina (a Peltier element); its solder melts at 456 K.
	case COOLER: name(ivec4(_C, _o, _o, _l), ivec4(_e, _r, 0, 0)); look(0x47709c); body(SOLID, 149.0, 1.0); heat(0.263, 2.0); above(456.0, 0.02, SLAG, LEAD, 3); breaks(0.3, SLAG); wire(0.0, -60.0); m.like = HEATER; break;
	// Sintered oxides of manganese, iron and nickel.
	case THERMISTOR: name(ivec4(_T, _h, _e, _r), ivec4(_m, _i, _s, _t), ivec4(_o, _r, 0, 0)); look(0x7d6b9a); body(SOLID, 149.0, 1.0); heat(0.087, 2.0); above(1812.0, 300.0, SLAG); breaks(0.3, SLAG); wire(400.0, 0.0); m.like = RUST; break;
	case SILICON_P: name(ivec4(_S, _i, _l, _i), ivec4(_c, _o, _n, _SPACE), ivec4(_P, 0, 0, 0)); look(0x5a6f9e); body(SOLID, 138.0, 1.0); heat(0.337, 1.7); melts(1687.0, 2000.0); boils(3538.0, 4000.0); wire(0.0, 0.0); break;
	case SILICON_N: name(ivec4(_S, _i, _l, _i), ivec4(_c, _o, _n, _SPACE), ivec4(_N, 0, 0, 0)); look(0x8a5f86); body(SOLID, 138.0, 1.0); heat(0.337, 1.7); melts(1687.0, 2000.0); boils(3538.0, 4000.0); wire(0.0, 0.0); m.like = SILICON_P; break;

	// Life
	case SEED: name(ivec4(_S, _e, _e, _d)); look(0xc7a86b); body(POWDER, 102.0, 0.9); heat(0.008, 1.5); above(600.0, 0.002, CHARCOAL, METHANE, 2); burns(540.0, 0.45, 1300.0, 48, SMOKE, SMOKE); m.like = PLANT; break;
	// Hardy wood freezes to death only at about 233 K, the limit of supercooled water.
	case PLANT: name(ivec4(_P, _l, _a, _n), ivec4(_t, 0, 0, 0)); look(0x4f9e4b); body(SOLID, 84.0, 1.0); heat(0.013, 3.0); above(600.0, 0.002, CHARCOAL, STEAM, 2); below(233.0, 0.002, SAWDUST); burns(560.0, 0.3, 1300.0, 80, SMOKE, SMOKE); breaks(0.12, SAWDUST); break;
	case ALGAE: name(ivec4(_A, _l, _g, _a), ivec4(_e, 0, 0, 0)); look(0x3c8a5a); body(LIQUID, 101.0, 0.3); m.mixes = true; heat(0.037, 4.0); above(330.0, 0.02, WATER, SOIL, 5); below(271.0, 64.0, ICE, SOIL, 5); break;
	case YEAST: name(ivec4(_Y, _e, _a, _s), ivec4(_t, 0, 0, 0)); look(0xd8c69a); body(POWDER, 104.0, 0.6); m.mixes = true; heat(0.032, 3.0); above(330.0, 0.02, SOIL); m.like = PLANT; break;
	case FUNGUS: name(ivec4(_F, _u, _n, _g), ivec4(_u, _s, 0, 0)); look(0xb98fa6); body(SOLID, 90.0, 1.0); heat(0.028, 3.0); above(330.0, 0.02, SOIL); breaks(0.1, SOIL); m.like = PLANT; break;
	case SUGAR: name(ivec4(_S, _u, _g, _a), ivec4(_r, 0, 0, 0)); look(0xf3ead9); body(POWDER, 121.0, 0.9); heat(0.010, 2.0); melts(459.0, 60.0); above(500.0, 0.02, CHARCOAL, STEAM, 2); burns(623.0, 0.3, 1400.0, 80, SMOKE, CHARCOAL); break;

	// Tools
	case FLAME: name(ivec4(_F, _l, _a, _m), ivec4(_e, 0, 0, 0)); look(0xff8a2b); body(GAS, 21.0, 1.0); m.dim = 0.08; heat(0.018, 0.25); m.start = 1370.0; above(0.0, 0.055, SMOKE); break;
	case SPARK: name(ivec4(_S, _p, _a, _r), ivec4(_k, 0, 0, 0)); look(0xffe27a); body(GAS, 20.0, 1.0); m.dim = 0.08; heat(0.018, 0.25); m.start = 3500.0; above(0.0, 0.1, AIR); break;
	case WARM: name(ivec4(_W, _a, _r, _m)); look(0xf0793a); break;
	case CHILL: name(ivec4(_C, _h, _i, _l), ivec4(_l, 0, 0, 0)); look(0x58b4e6); break;
	case BLOW: name(ivec4(_B, _l, _o, _w)); look(0xa8c4c8); break;
	// These three nothing harms: they are for play.
	case SPRING: name(ivec4(_S, _p, _r, _i), ivec4(_n, _g, 0, 0)); look(0xd9cfc0); break;
	case DRAIN: name(ivec4(_D, _r, _a, _i), ivec4(_n, 0, 0, 0)); look(0x2a2430); break;
	case WALL: name(ivec4(_W, _a, _l, _l)); look(0x4a4f57); break;

	// What only comes about
	case SUGAR_WATER: name(ivec4(_S, _u, _g, _a), ivec4(_r, _SPACE, _w, _a), ivec4(_t, _e, _r, 0)); look(0x9fb7c4); body(LIQUID, 106.0, 0.9); m.mixes = true; heat(0.037, 3.9); above(378.0, 540.0, STEAM, SUGAR, 4); below(268.0, 48.0, ICE, SUGAR, 4); m.like = WATER; break;
	case SLAKED_LIME: name(ivec4(_S, _l, _a, _k), ivec4(_e, _d, _SPACE, _l), ivec4(_i, _m, _e, 0)); look(0xe6e6de); body(POWDER, 136.0, 0.7); m.mixes = true; heat(0.034, 2.0); above(853.0, 0.02, QUICKLIME, STEAM, 2); gains(-540.0); break;
	case WET_CEMENT: name(ivec4(_W, _e, _t, _SPACE), ivec4(_c, _e, _m, _e), ivec4(_n, _t, 0, 0)); look(0x7f8480); body(LIQUID, 131.0, 0.2); m.mixes = true; heat(0.046, 3.0); above(275.0, 0.0003, CONCRETE); gains(5.0, 340.0); break;
	case OBSIDIAN: name(ivec4(_O, _b, _s, _i), ivec4(_d, _i, _a, _n)); look(0x2c2733); body(POWDER, 139.0, 0.3); heat(0.052, 2.2); m.start = 900.0; above(1300.0, 600.0, LAVA); breaks(0.15, SHARDS); m.like = STONE; break;
	case SHARDS: name(ivec4(_S, _h, _a, _r), ivec4(_d, _s, 0, 0)); look(0xa9d0cc); body(POWDER, 141.0, 0.9); heat(0.034, 2.1); above(1000.0, 1.0, GLASS); m.like = GLASS; break;
	case SLAG: name(ivec4(_S, _l, _a, _g)); look(0x8d8478); body(POWDER, 161.0, 0.4); heat(0.087, 3.5); melts(2345.0, 1000.0); wire(2300.0, 0.0); break;
	case ASH: name(ivec4(_A, _s, _h, 0)); look(0x9c958f); body(POWDER, 108.0, 0.4); heat(0.021, 1.2); above(1550.0, 800.0, LAVA); break;
	case ACRID_SMOKE: name(ivec4(_A, _c, _r, _i), ivec4(_d, _SPACE, _s, _m), ivec4(_o, _k, _e, 0)); look(0xb8b48a); body(GAS, 24.0, 0.7); heat(0.007, 0.25); m.start = 400.0; boils(263.0, 290.0); break;
	case BLAST: name(ivec4(_B, _l, _a, _s), ivec4(_t, 0, 0, 0)); look(0xfff0c0); body(GAS, 20.0, 1.0); m.dim = 0.08; heat(0.018, 0.25); m.start = 3000.0; m.push = 1.0; above(0.0, 0.05, CO2, SMOKE, 2); break;
	case EDGE: look(0x000000); break;
	}
	return m;
}
