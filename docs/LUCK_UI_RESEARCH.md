# Luck and pulling UI: what the chart games do

Owner, Nov 28: "research ui. ui ui ui. currently the pulling ui is really bad. it looks bland, ugly, and uses most space on containers and ugly ui. research fisch, fish it, steal an egg, throw food for animals and how they do their luck based and pulling stuff. notice how colorful everything is. if you find other findings, apply it to other ui while keeping the vibe of the game. the oen thing i am noticing is there are too many redundant colors and containers. it needs to be more vibrant, and less slop"

Looked at real in-game frames (gameplay videos and guide screenshots), not fan descriptions:

- **Fisch** reel (gamertweak guide screenshot; mayrushart "Noob to Master" video): a translucent dark bar with a white slider and the fish icon riding it, arrow chevrons at its ends, and a thin progress line under it. Nothing around it. The catch is a line of small floating text near the bottom ("You just caught a Dumbo Octopus at 1.6kg!"), plus a streak line in orange.
- **Fish It** (Vaynard Gaming, Christmas cave video): the reel is ONE wide saturated green bar with a white chunk carrying a fish silhouette, faint tick marks, and one instruction above it ("Click Fast! (005)") with no panel. Empty it is a pale translucent bar; the green is the progress filling it. A catch floats over your head: the fish itself, big, then "1 in 100" in the rarity's colour (green, pale blue...), then the name and weight in white, all outlined text on the world. "You got: <name>" floats at the top with the name in lime. A rare catch is a world event: a light beam from the sky, green bursts, the screen washed.
- **Throw Food For Animals** (BachaBlox "My Luck is UNSTOPPABLE"): the reveal is a stack of outlined words with no box: a small tag in its own colour ("RAINBOW" in a rainbow gradient, "GOLD", "LUCKY!", "INSANE LUCK!"), the name huge in caps with a white-to-sky gradient, the size ("MONSTROUS") in a purple gradient, the value in green with the multiplier in yellow. Before it, the name is blank dashes that fill in letter by letter; the whole screen is tinted the roll's colour with a vignette. The egg shop shows each pet's odds as a percent above its slot.
- **Steal an Egg** (SkellyPlays "I Became the BEST Player"): money is a big outlined green number beside an icon; offline earnings float as white words with the amount in green; status lines float in gold ("The mutation failed..."); Shop and Index are single-colour squares (green, blue) with an icon and one word; the right column is square buttons each one saturated colour.

## The rules taken from them

1. **No box behind a moment.** Words sit on the world, heavy, with a dark outline. A container is only for something you press or a cell that holds something.
2. **The bar is the game.** One bar: the play field and the progress in the same strip (Fish It's green fill). A second meter only as a thin line under it (Fisch).
3. **Each line its own colour, and the colour means one thing.** Green go/progress, gold cash and luck, red strain; rarity tiers coloured the same everywhere (white, green, blue, purple, gold, pink, rainbow).
4. **Small tag, huge name, odds under it.** Caps, a gradient lit from the top on the big word.
5. **Anticipation in the reveal.** The name types in; a rare roll tints the whole screen in its colour.
6. **Show the prize.** The rolled thing itself is the centre (Fish It's fish over your head), not a description of it.

## Applied (Nov 28)

- The pull: a PULL key and word with no block; the reel is one bar (translucent track, green fill, white grip zone, the geode as a diamond), strain as a red line under it, "Hold E" above it until you grip, the ore's rolled tiles above it, "+ DRONE" pops as your crew joins; the carousel floats with faded edges and no window, lands with the tile popping, the name typing in as a huge outlined word lit in its colour, "1 in N" under it in its tier colour, a gold "LUCKY x2" tag, and a screen tint in the roll's colour for rare ones.
- Shared: vivid modifier colours, rarity tier colours (`OreMods.tier`), floating outlined words and vivid mesh surfaces (`Flat.label`, `Flat.outline`, `Flat.shine`, `Flat.vivid`).
- Elsewhere: every key prompt (proximity prompts, the geode Rope chip) is a vivid key square and an outlined word, no dusk block; the HUD card lost its dusk card and gold strip (cash is a big outlined gold number, the bag's five cells are the only blocks, its words outlined), and the guidance line floats in gold; the ore's label over a rolled gem is its tiles and an outlined "1 in N" in its tier colour.
