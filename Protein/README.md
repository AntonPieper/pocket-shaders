# Protein

A protein that folds itself. With one finger you take it along. Take it with two and tear it to a string: its light goes out. Let go, and it finds its shape again and shines. Shake the phone to boil it.

It is the green fluorescent protein of a jellyfish, 228 beads for its 228 amino acids.

## How it works

**The laws** (`chain.frag`). Nobody tells a bead where to go. It feels only the others. Neighbours in the chain are held at their distance. Beads that touch in the finished protein draw each other. All others push softly when they come too near. This is a "Gō model" (after Nobuhiro Gō, 1975): the chain is told *what* fits together, not *in which order* to get there, and it takes another way each time.

**The warmth** (`dice.glsl`). Every step each bead gets a random kick, and the water around takes some speed away (Langevin's equation). Without kicks the chain would stick in the first knot it meets. A chain that still misses many neighbours shakes harder for a moment and tries again.

**The mirror** (`winding.glsl`). Distances alone cannot tell a protein from its mirror image. So four beads in a row also have to be wound the right way round.

**The shape** (`home.frag`). Where the beads belong, as X-rays saw it: the only thing here that knows it is this protein. Put another one there, with its `BEADS` in `view.glsl` and its counts, and watch it fold.

**The picture.** `eye.frag` steps back until the chain fits the screen and lets the light burn when the core has its cage again. `hold.frag` follows your fingers. A smooth ribbon through the beads (`ribbon.glsl`) is cut into short tubes, which `depth.frag` and `order.frag` sort so that the near ones cover the far ones; `ribbon.vert` and `ribbon.frag` draw them, and `main.frag` adds the glow. `shape.frag` says how the screen is shaped.

## Numbers to change

`WARMTH` in `chain.frag` (also a slider in the app), and `REACH_HELD` there: how hard it is to tear.

## Data

Protein Data Bank, entry [1EMA](https://www.rcsb.org/structure/1EMA), one point for each amino acid. PDB data is free to use (CC0).
