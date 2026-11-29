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

## Nov 28 (later): what makes the pull satisfying, and what was missing

Owner: "research and make game more satisfying and fun and fix issues more". Read against the same frames plus the game's own code and the owner's Studio logs:

- **The reel was silent.** Fisch's reel clicks as the catch comes in; here the 10-30 s of holding played nothing until a break. Now a ratchet click for every 3% of real progress (about 13 a second held clean, faster with drones on the rope, climbing in pitch toward the break), a catch as the geode comes back into your grip, a low swish as it slips out, a creak each time the strain bites harder, and gamepad (or phone) rumble: a hum while you hold it, a buzz on a break, on the strain and on the landing.
- **Skill was rewarded only in secret.** A clean round already rolled with luck x2, but nothing said so when you earned it. Fish It's cast shouts "PERFECT!"; now a gold PERFECT pops over the bar at a clean break.
- **The catch had no moment.** Fish It holds the fish over your head with "1 in N" in its rarity colour and its weight; Throw Food stacks name, size and value. Now your pulled ore lands with a catch card for 4.5 s: its ore's name lit in its colour, its tiles, its odds in the tier colour, its weight and its price; then the small label.
- **Nothing to collect.** Fish It and Throw Food mark a first catch NEW and keep an index. The twelve modifiers are now remembered per profile (`modsSeen`); the first time you roll one the carousel tag says NEW (green) with a chime.
