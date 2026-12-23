// What two materials do to each other when they lie side by side. Fire is
// not here: what burns, says so in materials.glsl.
//
// rule(A, B, from, chance, A becomes, B becomes): A has to be so hot. Three
// more may stand behind it: seldomA(X, n) and seldomB(X, n), one in n
// becomes X instead, and warms(A, B, most), the kelvins each gets hotter.

struct Rule {
	bool isKnown;
	float from, chance, most;
	ivec2 to, rare, oneIn; // x for A, y for B
	vec2 warms;
};

Rule r;
ivec2 pair; // the two one asks for
bool isIt; // is the last rule theirs?

void rule(int a, int b, float from, float chance, int toA, int toB) {
	isIt = pair == ivec2(a, b);
	if (isIt) {
		r = Rule(true, from, chance, HOTTEST, ivec2(toA, toB), ivec2(toA, toB), ivec2(1), vec2(0.0));
	}
}

void seldomA(int to, int oneIn) {
	if (isIt) { r.rare.x = to; r.oneIn.x = oneIn; }
}

void seldomB(int to, int oneIn) {
	if (isIt) { r.rare.y = to; r.oneIn.y = oneIn; }
}

void warms(float a, float b, float most) {
	if (isIt) { r.warms = vec2(a, b); r.most = most; }
}

void warms(float a, float b) { warms(a, b, HOTTEST); }

void rules() {
	rule(SALT, WATER, 0.0, 0.1, SALT, SALTWATER); seldomA(SALTWATER, 3); warms(-2.0, -2.0); // dissolves
	rule(SUGAR, WATER, 0.0, 0.1, SUGAR, SUGAR_WATER); seldomA(SUGAR_WATER, 3); warms(-1.0, -1.0); // dissolves
	rule(SUGAR_WATER, YEAST, 285.0, 0.006, ALCOHOL, YEAST); seldomA(CO2, 2); warms(2.0, 2.0, 320.0); // brews
	rule(ASH, SOIL, 0.0, 0.002, SOIL, SOIL); // the ground takes it up
	rule(ASH, WATER, 0.0, 0.001, SOIL, LYE); // lye is made so
	rule(QUICKLIME, WATER, 0.0, 0.3, SLAKED_LIME, SLAKED_LIME); seldomB(STEAM, 2); warms(400.0, 250.0, 800.0); // hisses: 64 kJ/mol, a third of it kept
	rule(QUICKLIME, ACID, 0.0, 0.3, SALTWATER, SALTWATER); warms(200.0, 150.0, 800.0); // both undone
	rule(SLAKED_LIME, ACID, 0.0, 0.3, SALTWATER, SALTWATER); warms(60.0, 60.0, 373.0); // both undone
	rule(SLAKED_LIME, CO2, 0.0, 0.02, LIMESTONE, NITROGEN); seldomB(STEAM, 2); warms(60.0, 60.0); // sets to stone again
	rule(LIMESTONE, ACID, 0.0, 0.15, LIMESTONE, CO2); seldomA(SALTWATER, 2); warms(8.0, 0.0); // fizzes
	rule(CONCRETE, ACID, 0.0, 0.02, CONCRETE, WATER); seldomA(SALTWATER, 3); warms(5.0, 5.0); // is eaten slowly
	rule(SODA, ACID, 0.0, 0.3, SALTWATER, CO2); warms(-15.0, 0.0); // foams, gets cold
	rule(ASH, ACID, 0.0, 0.1, SALTWATER, CO2); warms(10.0, 0.0); // foams: potash
	rule(LYE, ACID, 0.0, 0.3, SALTWATER, WATER); warms(60.0, 60.0, 373.0); // both undone
	rule(LYE, CO2, 0.0, 0.03, SODA, NITROGEN); warms(30.0, 0.0); // washes CO2 out
	rule(SODIUM, WATER, 0.0, 0.2, LYE, HYDROGEN); warms(500.0, 900.0, 1200.0); // 184 kJ/mol: lights its own hydrogen
	rule(CARBIDE, ACID, 0.0, 0.15, SALTWATER, ACETYLENE); warms(90.0, 60.0, 700.0); // as in water, faster
	rule(CARBIDE, WATER, 0.0, 0.08, SLAKED_LIME, ACETYLENE); warms(90.0, 60.0, 700.0); // the miner's lamp
	rule(QUICKLIME, CHARCOAL, 2300.0, 0.02, CARBIDE, CO2); warms(-500.0, 0.0); // the arc furnace
	rule(QUICKLIME, CLAY, 1723.0, 0.02, CEMENT, CEMENT); warms(-50.0, -50.0); // clinker
	rule(RUST, CHARCOAL, 1000.0, 0.01, IRON, CHARCOAL); seldomB(CO2, 2); warms(-150.0, -50.0); // the smelter
	rule(RUST, ALUMINIUM, 1200.0, 0.3, IRON, SLAG); warms(1900.0, 1900.0, 3135.0); // thermite made on the spot
	rule(RUST, MAGNESIUM, 908.0, 0.3, IRON, SLAG); warms(1900.0, 1900.0, 3135.0); // the same with magnesium
	rule(RUST, ACID, 0.0, 0.1, SALTWATER, WATER); warms(10.0, 10.0); // clean again
	rule(IRON, SALTWATER, 0.0, 0.0006, RUST, SALTWATER); warms(2.0, 0.0); // rusts, a minute or two
	rule(IRON, WATER, 0.0, 0.0001, RUST, WATER); warms(2.0, 0.0); // rusts, five times slower than in salt
	rule(IRON, LYE, 0.0, 0.0, IRON, LYE); // nothing: lye guards it
	rule(IRON, STEAM, 850.0, 0.01, RUST, HYDROGEN); warms(20.0, 0.0); // how hydrogen was made once
	rule(IRON, CHLORINE, 500.0, 0.2, ACRID_SMOKE, ACRID_SMOKE); warms(600.0, 600.0, 1800.0); // burns in it, brown fumes
	rule(STEEL, CHLORINE, 500.0, 0.2, ACRID_SMOKE, ACRID_SMOKE); warms(600.0, 600.0, 1800.0); // burns in it, brown fumes
	rule(ALUMINIUM, CHLORINE, 400.0, 0.3, ACRID_SMOKE, ACRID_SMOKE); warms(900.0, 900.0, 2000.0); // burns in it, white fumes
	rule(MAGNESIUM, CHLORINE, 750.0, 0.3, ACRID_SMOKE, ACRID_SMOKE); warms(900.0, 900.0, 2000.0); // the same
	rule(COPPER, CHLORINE, 600.0, 0.2, ACRID_SMOKE, ACRID_SMOKE); warms(300.0, 300.0, 1400.0); // glows in it, brown fumes
	rule(IRON, CHARCOAL, 1811.0, 0.03, STEEL, CHARCOAL); seldomB(SMOKE, 12); // takes up carbon
	rule(IRON, ACID, 0.0, 0.05, IRON, HYDROGEN); seldomA(SALTWATER, 3); warms(12.0, 0.0); // dissolves
	rule(STEEL, ACID, 0.0, 0.04, STEEL, HYDROGEN); seldomA(SALTWATER, 3); warms(12.0, 0.0); // dissolves
	rule(ALUMINIUM, ACID, 0.0, 0.03, ALUMINIUM, HYDROGEN); seldomA(SALTWATER, 3); warms(30.0, 0.0); // dissolves
	rule(MAGNESIUM, ACID, 0.0, 0.2, MAGNESIUM, HYDROGEN); seldomA(SALTWATER, 3); warms(60.0, 0.0); // dissolves, fast
	rule(LEAD, ACID, 350.0, 0.002, LEAD, HYDROGEN); seldomA(SALTWATER, 3); warms(5.0, 0.0); // only warm acid, slowly
	rule(SODIUM, ACID, 0.0, 0.4, SALTWATER, HYDROGEN); warms(600.0, 1000.0, 1400.0); // worse than water
	rule(SLAG, ACID, 0.0, 0.002, SLAG, WATER); seldomA(SALTWATER, 3); // slowly
	rule(SWITCH, ACID, 0.0, 0.01, SWITCH, HYDROGEN); seldomA(PLASTIC, 3); // eats the spring, leaves the box
	rule(HEATER, ACID, 0.0, 0.01, HEATER, HYDROGEN); seldomA(SLAG, 3); // eats the wire, leaves the ceramic
	rule(COOLER, ACID, 0.0, 0.01, COOLER, HYDROGEN); seldomA(SLAG, 3); // eats the solder, leaves the ceramic
	rule(ALUMINIUM, LYE, 0.0, 0.03, ALUMINIUM, HYDROGEN); seldomA(SALTWATER, 3); warms(40.0, 0.0); // drain cleaner
	rule(SILICON_P, LYE, 0.0, 0.01, SILICON_P, HYDROGEN); seldomA(SALTWATER, 3); warms(20.0, 0.0); // how chips are etched
	rule(ALUMINIUM, MERCURY, 0.0, 0.004, SLAG, MERCURY); warms(20.0, 0.0); // the skin that guards it is gone
	rule(MAGNESIUM, CO2, 908.0, 0.15, SLAG, SMOKE); warms(900.0, 1500.0, 3000.0); // burns on; soot
	rule(MAGNESIUM, DRY_ICE, 908.0, 0.15, SLAG, CHARCOAL); warms(900.0, 300.0, 3000.0); // the lecture trick
	rule(MAGNESIUM, WATER, 908.0, 0.2, SLAG, HYDROGEN); warms(900.0, 1500.0, 3000.0); // never water on it
	rule(MAGNESIUM, STEAM, 908.0, 0.2, SLAG, HYDROGEN); warms(900.0, 1500.0, 3000.0); // nor steam
	rule(ALUMINIUM, STEAM, 1000.0, 0.1, SLAG, HYDROGEN); warms(900.0, 1500.0, 3000.0); // why no water comes near a foundry
	rule(SALTPETER, CHARCOAL, 610.0, 0.3, CO2, NITROGEN); warms(1500.0, 1500.0, 2300.0); // burns without air
	rule(SALTPETER, SULFUR, 510.0, 0.2, NITROGEN, ACRID_SMOKE); warms(900.0, 900.0, 1900.0); // burns without air
	rule(SALTPETER, SUGAR, 460.0, 0.1, CO2, STEAM); warms(1100.0, 1100.0, 1700.0); // burns without air
	rule(SALTPETER, WOOD, 573.0, 0.1, CO2, STEAM); warms(1100.0, 1100.0, 1900.0); // burns without air
	rule(SALTPETER, SAWDUST, 540.0, 0.2, CO2, STEAM); warms(1100.0, 1100.0, 1900.0); // burns without air
	rule(PEROXIDE, RUST, 0.0, 0.1, STEAM, RUST); seldomA(OXYGEN, 3); warms(350.0, 20.0, 900.0); // rust only helps
	rule(PEROXIDE, YEAST, 0.0, 0.1, STEAM, YEAST); seldomA(OXYGEN, 3); warms(350.0, 5.0, 900.0); // foams over; the heat kills the yeast
	rule(PEROXIDE, IRON, 0.0, 0.01, STEAM, IRON); seldomA(OXYGEN, 3); warms(350.0, 5.0, 900.0); // iron helps a little
	rule(PEROXIDE, GOLD, 0.0, 0.05, STEAM, GOLD); seldomA(OXYGEN, 3); warms(350.0, 5.0, 900.0); // so do noble metals
	rule(TNT, BLAST, 0.0, 0.7, BLAST, BLAST); warms(2500.0, 0.0, 3000.0); // the shock runs through it
	rule(PLASTIQUE, BLAST, 0.0, 0.7, BLAST, BLAST); warms(2500.0, 0.0, 3000.0);
	rule(NITRO, BLAST, 0.0, 0.9, BLAST, BLAST); warms(2800.0, 0.0, 3200.0);
	rule(DETONATOR, BLAST, 0.0, 0.9, BLAST, BLAST); warms(2500.0, 0.0, 3000.0);
	rule(HYDROGEN, CHLORINE, 500.0, 0.6, ACRID_SMOKE, ACRID_SMOKE); warms(1800.0, 1800.0, 2500.0); // a bang
	rule(SODIUM, CHLORINE, 0.0, 0.1, SALT, NITROGEN); warms(900.0, 900.0, 1500.0); // table salt from two poisons
	rule(PHOSPHORUS, CHLORINE, 0.0, 0.1, ACRID_SMOKE, ACRID_SMOKE); warms(900.0, 900.0, 1500.0); // lights by itself
	rule(ACETYLENE, CHLORINE, 0.0, 0.1, ACRID_SMOKE, SMOKE); warms(1200.0, 1200.0, 2200.0); // lights by itself, soot
	rule(CHLORINE, PLANT, 0.0, 0.03, NITROGEN, SAWDUST); // bleached dry
	rule(CHLORINE, ALGAE, 0.0, 0.03, NITROGEN, WATER); // kills
	rule(CHLORINE, WATER, 0.0, 0.004, NITROGEN, WATER); seldomB(ACID, 4); // turns sour
	rule(CHLORINE, LYE, 0.0, 0.05, NITROGEN, SALTWATER); warms(20.0, 20.0); // is caught
	rule(ACRID_SMOKE, WATER, 0.0, 0.05, NITROGEN, WATER); seldomB(ACID, 6); warms(20.0, 10.0); // acid rain
	rule(ACRID_SMOKE, LYE, 0.0, 0.1, NITROGEN, SALTWATER); warms(20.0, 10.0); // is caught
	rule(ACRID_SMOKE, PLANT, 0.0, 0.002, NITROGEN, SAWDUST); // withers
	rule(SMOKE, WATER, 0.0, 0.01, NITROGEN, WATER); // is washed out
	rule(CEMENT, WATER, 0.0, 0.05, WET_CEMENT, WET_CEMENT); warms(4.0, 4.0); // mixes
	rule(WET_CEMENT, SAND, 0.0, 0.001, CONCRETE, CONCRETE); warms(4.0, 4.0); // takes it in and sets
	rule(WET_CEMENT, GRAVEL, 0.0, 0.001, CONCRETE, CONCRETE); warms(4.0, 4.0); // takes it in and sets
	rule(WET_CEMENT, CONCRETE, 373.0, 0.1, CONCRETE, CONCRETE); // heat dries it, from where it has set
	rule(ASH, SAND, 1120.0, 0.05, GLASS, GLASS); warms(-30.0, -30.0); // forest glass: ash lets sand melt 860 K earlier
	rule(SAND, CHARCOAL, 2100.0, 0.01, SILICON_N, CO2); warms(-500.0, 0.0); // the arc furnace again
	rule(STEAM, CHARCOAL, 1100.0, 0.02, HYDROGEN, CHARCOAL); seldomB(CO2, 2); warms(-300.0, -80.0); // water gas
	rule(METHANE, STEAM, 1150.0, 0.02, HYDROGEN, HYDROGEN); seldomB(CO2, 4); warms(-300.0, -300.0); // reforming
	rule(SALT, SALTWATER, 0.0, 0.0, SALT, SALTWATER); // nothing: it is full
	rule(SALT, SUGAR_WATER, 0.0, 0.0, SALT, SUGAR_WATER); // nothing: it is full
	rule(SUGAR, SALTWATER, 0.0, 0.0, SUGAR, SALTWATER); // nothing: it is full
	rule(SUGAR, SUGAR_WATER, 0.0, 0.0, SUGAR, SUGAR_WATER); // nothing: it is full
	rule(LAVA, WATER, 0.0, 1.0, OBSIDIAN, STEAM); warms(-400.0, 100.0); // quenched
	rule(LAVA, ACID, 0.0, 1.0, OBSIDIAN, STEAM); seldomB(ACRID_SMOKE, 3); warms(-400.0, 100.0); // quenched
	rule(WOOD, ACID, 0.0, 0.01, CHARCOAL, STEAM); warms(20.0, 60.0); // strong acid takes the water out
	rule(SUGAR, ACID, 0.0, 0.05, CHARCOAL, STEAM); warms(150.0, 150.0, 450.0); // the black snake
	rule(PLANT, ACID, 0.0, 0.03, SAWDUST, WATER); // withers
	rule(PLANT, LYE, 0.0, 0.03, SAWDUST, LYE); // withers
	rule(PLANT, SALTWATER, 0.0, 0.002, SAWDUST, SALTWATER); // nothing grows in salt
	rule(SALT, SNOW, 252.0, 0.05, SALT, AIR); seldomA(SALTWATER, 9); seldomB(SALTWATER, 3); warms(-2.0, -80.0); // salted roads: snow is two thirds air
	rule(SALT, ICE, 252.0, 0.02, SALT, SALTWATER); seldomA(SALTWATER, 3); warms(-2.0, -80.0); // salted roads
	rule(DRY_ICE, WATER, 0.0, 0.1, CO2, WATER); warms(0.0, -60.0); // bubbles
	rule(PLANT, CO2, 275.0, 0.01, PLANT, OXYGEN); // breathes, by light
	rule(SEED, CO2, 0.0, 0.0, SEED, CO2); // nothing: only what is green breathes it
	rule(YEAST, CO2, 0.0, 0.0, YEAST, CO2);
	rule(FUNGUS, CO2, 0.0, 0.0, FUNGUS, CO2);
	rule(YEAST, SALTWATER, 0.0, 0.0, YEAST, SALTWATER); // nothing: it bears salt
	rule(ALGAE, CO2, 275.0, 0.02, ALGAE, OXYGEN); seldomB(ALGAE, 8); // breathes and grows, by light
	rule(SEED, SOIL, 275.0, 0.002, PLANT, SOIL); // sprouts
	rule(SEED, WATER, 275.0, 0.004, PLANT, WATER); // sprouts
	rule(SEED, LYE, 0.0, 0.03, SAWDUST, LYE); // dies
	rule(FUNGUS, WOOD, 275.0, 0.0006, FUNGUS, FUNGUS); seldomA(SOIL, 2); // rots it
	rule(FUNGUS, SAWDUST, 275.0, 0.002, FUNGUS, FUNGUS); seldomA(SOIL, 2); // rots it
	rule(FUNGUS, SALT, 0.0, 0.01, SOIL, SALT); // dries out
	rule(SEED, SALTWATER, 0.0, 0.002, SAWDUST, SALTWATER); // nothing grows in salt: not as in water
	rule(SEED, SALT, 0.0, 0.002, SAWDUST, SALT); // nothing grows in salt

	// A charge splits these: two of the same, side by side.
	rule(SALTWATER, SALTWATER, 0.0, 0.004, HYDROGEN, CHLORINE); seldomB(LYE, 2);
	rule(LYE, LYE, 0.0, 0.004, HYDROGEN, LYE); seldomB(OXYGEN, 2); // the water in it
	rule(ACID, ACID, 0.0, 0.004, HYDROGEN, ACID); seldomB(OXYGEN, 2); // the water in it
	rule(SALT, SALT, 0.0, 0.02, SODIUM, CHLORINE); // molten: solid salt carries nothing
}
