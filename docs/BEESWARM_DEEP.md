# Bee Swarm, properly: how it plays, why its upgrades excite, and what this game takes

Owner, Dec 3: "issue is the upgrades are kind of bording. PLEASE do much deeper research of beeswarm. there is SO much more to that game. you are insulting in how little you understand of the game".

Status: **research and proposal; nothing in §4–§6 is built.** This replaces the shop-list view of [BEESWARM_SHOP_MAP](BEESWARM_SHOP_MAP.md). The evidence is five research files in [research/beeswarm/](research/beeswarm/), each claim tagged by source: about 380 Fandom wiki pages read as raw wikitext through the API, including `Module:Ability Tokens/data` (the wiki's copy of the game's own token table, Dec 2024), Onett's 2018 interview, the wiki's update history 2018–2026, player guides and the Natro Macro docs. Reddit refused automated reads, so player opinion comes from guides and wiki blogs.

| File | Covers |
| --- | --- |
| [1_bees_abilities](research/beeswarm/1_bees_abilities.md) | All 46 bees, every ability token, buff stacking maths, levels, gifted, mutations, how bees behave |
| [2_fields_gathering](research/beeswarm/2_fields_gathering.md) | The flower grid, every field, tool patterns, crits, converting, field boosts and events |
| [3_mobs_events](research/beeswarm/3_mobs_events.md) | Mobs and respawn timers, bosses, challenges, the server clock, death, what ports to a cozy game |
| [4_progression_meta](research/beeswarm/4_progression_meta.md) | Every quest giver, badges, hive-building strategy, stages, macros, boost sessions |
| [5_why_fun](research/beeswarm/5_why_fun.md) | Onett's own account, why upgrades excite, the update history, critiques, 15 principles |

## 1. How Bee Swarm actually plays

**The field is a grid of flowers, and everything is a shape stamped on it.** Each tile has a colour (white, red, blue) and a size (×1 to ×5). Collecting drains the tiles you hit; they visibly shrink and regrow. The tool, every bee, bombs, bubbles, flames, meteors and balloon shadows are all *shapes* that hit the grid. Stat multipliers make each hit pay more but never drain a field faster, so a field never runs dry from being strong.

**Bees make tokens; you run to them.** A bee tries an ability every time it pauses after flying. A success drops a **token on the ground that only its owner sees and must walk over within 4–24 s**: Haste (speed, stacks to 10), Focus (crit), Boost, Bombs (a burst of collecting around a point), Token Link (hoovers every other token), Marks (a pole and a circle; you get the buff only while standing inside), Melody, Beamstorm (beams from the sky), Baby Love, Tornado, a frog, targets you must stand on. Everyday tokens come every 18–25 s per bee, big ones every 40–110 s, server-announced ones every 6–12 min. A bee spins with sparkles just before. **With 30+ bees the field is a constant shower of things to chase.** A player: pollen "doesn't feel like grinding because of the Ability Tokens".

**Buffs stack, and play is keeping them up.** Stacks within one buff add (Boost ×1.2 a stack, ×3 at ten); different buffs multiply each other. Many last 4–5 s (Bomb Combo, bubbles, flames, an Inspire stack), so the player is always choosing the next token. Late-game income comes from buff uptime, not base stats.

**Bees combine.** Tornado eats your Haste stacks and grows with them; Melody makes every Focus stack worth more; fire bees build Flame Heat that Precise and Spicy spend; Gold balloons turn bubbles gold; Digital Bee copies tokens. **A new bee is a new object on the field, or a new rule acting on objects other bees already make.**

**Tools are shapes with a beat.** From a 2-tile line (Scooper) to a 49-tile ring. From the 11th tool on, each adds a **counted beat**: every 10th swing of the Porcelain Dipper calls a pillar of light (its price went from 100M to 150M when that pillar was added: the ability was the value); every 3rd Petal Wand swing throws a shuriken that converts any bee it hits; the Tide Popper stores popped bubbles to 500 and releases a Tidal Surge; the Dark Scythe turns your flames dark; the Gummyballer grows a ball of goo you launch. **Counter, charge, release, and a visible object.**

**Masks are a stat block plus a passive that fires after a count** of something you already do (every 15th red token, five pillars of fire; every 25th bomb, 25 bubbles). The top masks keep a lower mask's passive *only if you own it*, so old buys stay valuable. The Diamond and Demon masks sit at the end of obbies: you go somewhere to get one.

**Hive building is layered luck you plan around.** Royal Jelly rerolls a bee (it can roll down); gifted (1 in 250) gives ×1.5 and a **hive-wide bonus unique to that type**, so the plan is one gifted of each type; Star Treats fix one slot; mutations; amulets are a Keep Old / Replace choice. The hive's colour (red, blue, white) is chosen late, often by a lucky roll, and the endgame tools and masks are colour twins (Tide Popper blue, Dark Scythe red, Gummyballer white).

**Converting is physical.** You stand on your hive pad while bees fly to you, take pollen and fly back. Bigger bags convert faster. Late game is about not walking home (instant conversion, coconuts, Micro-Converters), and the hive balloon is what still pulls you back (Balloon Blessing: ×4 capacity, ×2.5 honey).

**The server runs a clock.** Mondo Chick at :00 (reward ×10 if killed in 5 s, falling to ×1); puffshrooms at :15 and :45; night every 10–30 min with fireflies and the Vicious Bee hiding as a spike; sprouts as sky beams the whole server drains; Honeystorm; meteors; Windy Bee fleeing field to field. Field mobs respawn on 5/20/30/60-minute timers, each kill dropping a ring of tokens, with rarer loot on the slower mobs. Repeat quests ("defeat 12 Scorpions") turn timers into a route. Death is mild: your bees go home and nap.

**Quests are the spine, and each bear teaches one thing in a voice.** Black Bear tours every field in unlock order and climbs an egg ladder; Mother Bear teaches treats ("They have emotions too!"); Science Bear needs N bee *types* (collect, don't spam); Polar Bear's endless random recipes each give **+5% energy for good**; Brown Bear is infinite with milestone eggs; Spirit Bear's long checklists pay petals for the top gear. Every quest pays what another ladder needs.

**Badges keep old fields worth visiting.** Each field has five badge ranks (250k to 5B pollen, about ×10 apart), and each field gives a *different* permanent stat (Sunflower +50% capacity, Pumpkin ×2 hive convert, Stump +25% tool pollen). They gate the sprinklers and the Guild.

**No rebirth in eight years.** New ladders run beside old ones: bee count, levels, gifted collection, masks, quests, badges, beequips, planters, stickers. A stuck player always has another lever. Each update added one new noun to the field (goo, sprouts, marks, flames, balloons, puffshrooms, blooms), and later tools feed on those nouns. The failure on record: the Gifted update's amulet needed 30 gifted bees for "slightly better buffs". The success: the Vicious/Seedling update, with frequent sprouts and night and a cool, reachable bee. **Near, recurring and cool beats far, flat and slightly better.**

## 2. Why Bee Swarm's upgrades are exciting and ours are not

| What excites in Bee Swarm | What our upgrades are |
| --- | --- |
| A new **shape** on the field (a tool's pattern, a mark's circle) | Sharp Drills +20%, Appraiser +10%, Backpack +100 |
| A new **object** that appears and must be chased (tokens, bubbles, flames, targets) | Nothing new appears when you buy anything |
| A **count that builds and goes off** (10th swing, 500 stacks, 25th bomb) | Nothing counts |
| **Combos**: new things feed on old things | Every upgrade is independent |
| A **place or journey** (obby, quest line, bee gate) | A grid in a kiosk |
| A **ceremony** for rare gains (gifted banner, server message) | A square fills in |
| **Build identity** (red/blue/white hive) | Everyone buys the same list |
| Helpers with **one distinct verb and a personality line** | Every mining drone is the same Blue miner |

Bee Swarm has flat upgrades too: bags, belts, the Moon Amulet. Nobody celebrates them. In players' own stage charts the markers are the Porcelain Dipper, the first endgame mask, the Petal Wand, "1000 Tabby Love", the double passive. **Our whole Gear Shop is the part of Bee Swarm nobody remembers.** The Dec 3 endless ladder made that part longer, which is right for a money sink, but it cannot be the headline.

What we already have that is Bee Swarm-like, unconnected: six items that break rock in their own shape (Sticky crater, Quake ring, Tesla hops, Gravity bowl, Ramiel trench, Orbital shaft); geodes and the pull; twelve ore modifiers; weather fronts; biomes with their own ground (salt, wood, glass); drones that nap; the ragdoll knock-down (a hard hit, no death); ore spires standing in every biome; the Foreman's orders.

## 3. The translation table

| Bee Swarm | This game |
| --- | --- |
| Flower grid (colour × size × how full) | The dig grid (biome ground × layer × toughness); cells break and are gone, chunks regrow on their own clock |
| Pollen → honey at the hive | Rock and gems → money at the counter (FINAL_LOOP §4.4: at your plot) |
| Bees | Drones |
| Bee types and colours | Shells, and the biome kinds (stone, salt, wood, glass) |
| Ability tokens | **Drone tokens: things drones drop on the dig that you walk over** (§4.1) |
| Tool patterns and beats | **Pickaxe and vacuum patterns with an Nth-blow beat** (§4.2) |
| Masks with counted passives | **Hard hats** (§4.3) |
| Gifted, hive-wide bonus | A rare shell finish with a crew-wide bonus (owner's call, §6) |
| Field boosts ×1–×4 | Weather fronts that boost a biome, shown and stacking (§4.5) |
| Mobs, respawn timers, loot rings | Rock critters that knock you over and drop a ring of loot (§4.6) |
| Mondo, puffshrooms, sprouts, night | Server appointments (§4.5) |
| Bears with voices | The Foreman plus three characters, one per system (§4.7) |
| Field badges | Biome badges, a different permanent stat per biome (§4.7) |
| Robo Bear Challenge (draft, shop, rounds) | The retired cards and packs code as a challenge mine (§6) |

## 4. Proposals: upgrades that change what happens on the dig

Everything here keeps the rules: cozy, nobody dies (a hard hit only ragdolls), drones are grey cubes whose personality is behaviour, simple and physical, no Robux, no sockets, no geodes giving timed crew boosts (all turned down before, ITEM_LOOP §7).

### 4.1 Drone tokens: the dig becomes a board (the heart of it)

**Superseded (owner, Dec 9):** "those ability tokens are replaced by the printer system. where the thing you find in the ground can be used to print items over long periods. the research drone performs this same function, convientient but slower". Do not build drone tokens; the research station and research shells are this game's answer.

Every drone digs and carries (FINAL_LOOP §4.2); **its shell decides what it drops**. While working, a drone now and then pauses, spins with a glint, and drops a small token on the rock beside you, yours only, gone in about 5 s unless you walk over it.

| Shell | Token | What it does when you walk over it |
| --- | --- | --- |
| Miner (starter) | **Spark** | Your pickaxe swings faster for 8 s; stacks to 10 (Haste) |
| Laser | **Fault line** | A glowing line cracks across the rock; the next blow on it breaks the whole line |
| Puller | **Magnet** | Every loose stone and gem on screen flies to your vacuum (Token Link) |
| Vacuum | **Gust** | A short whirlwind sweeps rubble around you into the bag |
| Charger | **Charge ring** | A circle on the ground: while you stand in it, each blow breaks bigger (Mark); overlapping rings stack to 3 |
| Research | **Copy** | Copies the last token you took |

Why this answers "boring": buying a shell now puts a new thing on the field; more drones means a busier field; combos fall out (Spark stacks make a Gust bigger; standing in a Charge ring while a Fault line cracks breaks the whole line at ring size). The rates come from Bee Swarm's data: everyday tokens every 18–25 s per drone, so at 10 drones about one every 2 s; big ones every 40–110 s. A drone spins before it drops, the cue players learn to watch.

### 4.2 Tools are shapes with a beat
Replace the four vacuum sliders and the Javelin with named tiers bought at the ring stands for money + that ring's gems (BEESWARM_SHOP_MAP §3). **Each tier is a new shape plus a counted release:**

| Tier | Blow shape | Every Nth blow |
| --- | --- | --- |
| Starter Pick | one cell | — |
| Amber Pick (wood) | a short line | every 8th: splinters, the line's neighbours crack |
| Ruby Pick | a cross | every 10th: a red shockwave ring (the Quake's look, small) |
| Salt Pick | one cell, deep | every 5th: the cells round it crystallise and break at the next touch |
| Violet Pick | a wide arc | every 12th: a gravity tug pulls the rubble of the last 12 blows to you |
| Glass Cutter | chains to the next cell of the same layer | every 20th: a shard spray breaks every crack on screen |

Vacuums the same way: a cone, then a ring, then a tornado that builds over 30 s of sucking and drops a gem rain. The biome picks (salt, wood, glass) are this game's red/blue/white: x1.5 on their own ground, so a build means something.

### 4.3 Hard hats: a passive that fires on a count
A head slot. Each hat has a stat and **a passive after a count of something you already do**: the Miner's Lamp (every 25th gem vacuumed, a gem rain round you), the Fuse Cap (every 15th token, a free Sticky Bomb at your feet), the Prism Helm (every 30th modifier rolled in a pull, one extra clover). The top hat keeps a lower one's passive only if you own it. The top two sit somewhere you must go: the bottom of the deepest Diamond pit, the top of the tallest ore spire.

### 4.4 Drones grow, visibly (owner's call)
Bee levels make abilities bigger, not only stats. Here: a drone fed rock and gems levels up and **its token gets bigger** (Spark stacks last longer, the Charge ring widens, the Gust lasts longer). Drone levels from luck were turned down; these come from feeding, which the research drones already do.

### 4.5 Appointments on the server clock
- **:00 The Mole.** A big burrowing visitor surfaces in a random biome, announced to the server. Everyone mines its shell; the faster it falls, the bigger everyone's loot (Mondo's ×10 → ×1).
- **:15 and :45 Geode blooms.** A cluster of geodes pushes up in one biome (puffshrooms); pull one and the next bloom is a tier richer if it lands where none has been.
- **Ore spires come alive.** The spires already standing in every biome: one an hour starts to glow and becomes mineable for the whole server, with a meter (sprouts).
- **Fronts as field boosts.** Weather already pays more; show it: the biome sparkles, a countdown, "Salt flats ×2 for 15:00", stacking to ×4 with the Foreman's boosts.
- **Night.** Every 20–30 minutes a short night: glowing veins show in the rock, fireflies, and the Night Mole (Vicious Bee) hides as a glint you must find.

### 4.6 Rock critters, cozy
Small rock creatures in each biome on 5/20/60-minute respawns. Your drones chase them; they charge you and a hit knocks you over (the ragdoll that already exists, no death). Each one popped drops a ring of loot and tokens you walk through; the slow ones drop the rare things (gems for the pick tiers, item formulas). A repeat order like "pop 12 Salt Crabs" turns the timers into a route.

### 4.7 Characters, badges and stacks that last
- **Three more voices beside the Foreman**, each teaching one system and sending you to specific biomes: the Surveyor (badges and biomes), the Tinkerer (shells, tokens, combos), the Night Shift (critters and night).
- **Repeat orders that leave a permanent stack** (Polar Bear): each one +3% to one thing, no cap.
- **Biome badges**: dig 1k / 10k / 100k / 1M / 10M rock in a biome; each biome's badge gives a different permanent stat (Amber: bag; Ruby: crits; Salt: rare-gem chance; Glass: item copy speed). The first rings stay worth visiting for good.

## 5. What this means for what is built

- **The Gear Shop's stat ladders stay** as the quiet money sink (Bee Swarm's bags), behind the headline purchases: shells (§4.1), pick and vacuum tiers (§4.2), hats (§4.3).
- **FINAL_LOOP decision 1 gets a Bee Swarm answer:** every drone digs and carries; the shell decides its token, not its job. Vacuum, Seller and Charger stop being a chain that gridlocks.
- **Items stay** as the big, rare tools on your hotbar; tokens are the small, constant ones. A token can even drop an item (the Fuse Cap).

## 6. Decisions for the owner

1. **Drone tokens (§4.1)**: shells drop things on the dig you walk over. The core change; everything else builds on it.
2. **Tool shapes with beats (§4.2)** replacing the vacuum sliders and the Javelin.
3. **Rock critters that knock you over (§4.6)**: is a ragdoll hit cozy enough?
4. **Drones level from feeding (§4.4).**
5. **A rare shell finish** (1 in 250, ×1.5 and a crew-wide bonus, the gifted bee): luck on drones, which earlier answers leaned against.
6. **A challenge mine** reusing the retired cards and packs code: draft drones, pick trade-off cards between 5-minute rounds (Robo Bear Challenge).

**Smallest first build:** three tokens (Spark, Magnet, Charge ring) from the existing drones, walk-over pickup, a glint before the drop, a sound that rises with stacks. Enough to feel whether the dig comes alive.
