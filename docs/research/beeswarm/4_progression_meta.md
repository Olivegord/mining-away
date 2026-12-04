# Bee Swarm Simulator: progression across a player's life, quests, badges, hive strategy, meta

Research date 2026-12-03. Primary source: the Fandom wiki, read as raw wikitext through `api.php?action=parse` (about 90 pages, cached in `scratchpad/bss/raw/`). Secondary sources: a community "Earlygame guide 101" Google Doc, which is the most opinionated and specific player-written source found; ofzenandcomputing's progression and hive-progression guides; Pocket Gamer; mumuplayer; itemlevel; roonby; and the Natro Macro docs, via search snippets only because the pages returned 410. Reddit could not be fetched, so the "community opinion" points below come from guides, not threads.

Marking used below:
- **[wiki]**: hard numbers from datamined or curated wiki tables.
- **[guide]**: opinion or estimates from a player guide.
- **[unverified]**: from memory or a single weak source.

Shop items, prices and materials are deliberately left out (covered elsewhere), except where a gate or quest needs them to make sense.

---

## 0. The shape of the whole game in one paragraph

Bee Swarm is a pollen-to-honey loop, plus a world gated by bee count. The zones are: Starter (Sunflower, Dandelion, Mushroom, Blue Flower, Clover), 5-bee (Strawberry, Spider, Bamboo), 10-bee (Pineapple, Stump), 15-bee (Rose, Pumpkin, Cactus, Pine Tree; also Polar Bear, Honey Bee, Robo Bear, the Sticker Stack, Badge Bearer's Guild nearby), 20-bee (Ant Field/Ant Challenge, Hive Hub), 25-bee (Mountain Top, Mountain Top Shop: Field Booster, Mondo Chick), 30-bee (past the Bear Gate: Onett, Nectar Pot, Moon area) and 35-bee (Coconut, Pepper, Spirit Bear, Wind Shrine, Coconut Crab) [wiki].

Progress is held up by four systems running in parallel:
1. **Bee count** (hive slots, capped at 50), which opens zones.
2. **Bee quality**: rarity via Royal Jelly rolls, gifted status, level/bond, mutations, beequips.
3. **Permanent stat accumulators**: badges, Science Enhancement, Polar Power, Sticker Stack, Spirit Petal crafts, amulets.
4. **Quest lines**, which hand out the scarce items (eggs, Star Treats, translators, petals) that unlock the other three.

The quests are the spine: almost every rare thing in the game comes from a quest line, and every quest line sends you to a specific field, mob or mechanic.

---

## 1. Quests in depth

### 1.1 Quest giver overview

| Giver | Unlock [wiki] | Structure | Asks for | Signature reward |
|---|---|---|---|---|
| **Black Bear** | none (first NPC, by the Red Cannon) | 75 linear quests in 5 "egg" chapters, then infinite random repeats (1 new quest/hour) | Pollen only: per field, per colour, total | Silver Egg, Gold Egg, Diamond Egg, Star Jelly, Mythic Egg |
| **Mother Bear** | none | 14 linear | Raise bees to levels, feed treats/fruits, use Royal Jelly | Star Egg (quest 10), Star Treat (quest 14) |
| **Brown Bear** | none | Infinite, random from 41 templates gated by bee count; new quest available 1 h after taking one | Pollen from 1–3 fields and/or a colour, scaling forever | Every quest: Ticket + Royal Jelly + scaling honey. Milestone items (table below) incl. Mythic Eggs, Star Treats |
| **Panda Bear** | 5 bees | 27 linear (8 Silver, 4 Gold, 15 Ant) | Defeat mobs; Ant Challenge scores 50/75/100 | Silver Egg, Gold Egg, Diamond Egg, Star Egg, Star Treat; Ant Passes |
| **Science Bear** | 10 bees | 31 linear (16 initial + 15 "Translator") | Discover N bee types (5→35), pollen, mobs, boost/ability tokens, badges, Blender crafts, goo, dispensers | +1 **Science Enhancement** per quest; Translators at quests 21, 26, 31 |
| **Dapper Bear** | 10 bees + Propeller Hat + Hiking Boots | 10 linear | Nectar hours by type, planter tokens, Puffshrooms, beequips, waxes, mutations | Beequip Case slots, waxes, vials, Diamond Egg at quest 10 |
| **Honey Bee** (NPC) | 15 bees | 1 repeatable quest, scaling | Collect 500×n Honey Tokens | x2 Conversion for 30 min; random item; Star Jelly every 10th |
| **Polar Bear** | 15 bees | 20 recipes assigned at random, infinite | Pollen from 1–4 fields + mob kills (and petals) | +1 **Polar Power** (permanent +5% bee max energy) + honey + 10 treats, sometimes tickets/materials |
| **Gifted Riley Bee** | 15 bees + 4 red types + Translator | Infinite scaling | Red pollen/fields, red ability/boost/rage tokens, strawberries, Fire Ants/Ladybugs/Scorpions | 1 Red Extract + honey each time; Star Jelly every 25; 150 quests → Heat-Treated Planter recipe, 250 → **Dark Scythe** recipe |
| **Gifted Bucko Bee** | 4 blue types + Translator | Infinite scaling | Blue pollen/fields, blue tokens, blueberries, Rhino/Mantis/Ants | 1 Blue Extract + honey each time; Star Jelly every 25; 250 quests → **Tide Popper** recipe |
| **Sticker-Seeker Quest Machine** | 15 bees + Sticker-Seeker tool (Hive Hub) | Infinite "ranks" | Find hidden Seeker stickers around zones, pollen with the Seeker, sticker actions (print, donate, discard, stack) | Stickers and loot |
| **Onett** | 30 bees (past the Bear Gate) | 5 "Star Journey" quests | Very mixed: colour pollen, goo, ability tokens, portals, boosters, Giant Ants, King Beetle, Tunnel Bear | Star Treat at the end |
| **Spirit Bear** | 35 bees | 30 linear | Huge pollen + goo + specific tokens + Wind Shrine donations + Master/Grandmaster badges + Memory Match + Jelly Bean sharing + Wealth Clock | **Spirit Petal** at quests 10, 20, 30; Glitter, Star Jelly, Moon Charms, large RJ stacks |
| **Robo Bear** | 15 bees; first repair him with 4 Drives from Science/Dapper/Panda side quests | Challenge, not a quest line | Robo Bear Challenge (Robo Pass) | Cog Amulet, loot |
| **Stick Bug** | Translator | Challenge NPC (free every 36 h or 50 tickets); quests only at events | 10-minute moving boss | Stick Bug Amulet, RJ, loot |
| **Gummy Bear** | 20 bees + Goo Hotshot badge (Lair) | Event line originally (15 Goo quests → Gummy Bee Egg); now in the Lair | Goo collection by field/colour; cannons/slingshot use | Gummy Bee Egg; Gummyballer/Gummy gear crafting in the Lair |
| **Bee Bear** | none | Seasonal (Beesmas; visits 2018 through 2025–26, latest 2025-12-25 → 2026-06-08) | 15–30 quests per visit, very mixed: petals, snowflakes, presents to NPCs, Retro Swarm rounds, catalog purchases, Polar/Brown quests | Festive Bee, Cub Buddy and skins, Gingerbread Bears (1% gifting), Atomic Treats, Night Bells |
| **Sun Bear / Bubble Bee Man / Egg Hunt** | none | Travelling | Ability tokens, bean bugs, presents | Belt Bag, Boots, masks, 250 tickets |

The wiki counts 8 permanent quest bears, 3 quest bees, Onett, and 1 machine [wiki]. Science Bear's translator line and Spirit Bear's line are the two lines the wiki calls *required* to progress [wiki].

### 1.2 What each line asks for, and the teaching order

**Black Bear (pure pollen, field tour).** The chapters hand the player the map in the order it unlocks:
- **Silver Egg (6):** Sunflower 100 → Dandelion 250 → any 500 → Red 600 → Blue 1,000 → Mushroom + Blue Flower + Clover 1,000 each. This teaches *fields exist, colours exist, there are five starter fields*.
- **Gold Egg (9):** Bamboo 4k, Red 5k, Spider 6k, a four-field starter loop, White 10k, Pineapple 13k, Any 16k, Strawberry/Bamboo/Clover 10k each, then Red 25k + Blue 25k. This walks through the 5-bee and 10-bee zones.
- **Diamond Egg (20):** 35k white up to 500k of each colour, introducing the 15-bee fields (Cactus, Pumpkin, Pine, Rose). RJ rewards start appearing. "Mountain Meandering" asks 275k in each of five 15-bee fields and pays 3 RJ.
- **Star Jelly (20):** 500k → 20M per requirement. Starts using Mountain Top and Stump; rewards are 5 tickets + field dice/fruits/extracts + 1–2 RJ per quest.
- **Mythic Egg (20):** 30M → 1B. Ends with "Myth In The Making": 1B red + 1B blue + 50M from *every one of 17 fields*, paying a Mythic Egg and 50,000 Treats.
- **Repeatables** after that (1 per hour): e.g. "Just Red: 250M red → 100M honey, ticket, 10 strawberries"; "Triple Treck: 150M each from Mountain Top/Pepper/Coconut → 200M honey, 25 RJ, Glitter, Neonberry" [wiki].

Design reading: Black Bear is the tutorial, the field tour, the "make you visit the field you would skip" engine and an egg ladder (Silver → Gold → Diamond → Star Jelly → Mythic) all at once. Requirement sizes grow roughly ×10 per chapter (100 → 1k → 100k → 1M → 100M), tracking the expected honey curve.

**Mother Bear (bee investment tutorial).** Each quest says "raise N bees to level L" plus "feed X treats", introducing one food at a time:
- Treat → Sunflower Seed → Royal Jelly ("The Gist Of Jellies" gives you 1 RJ on accept and asks you to use it) → Strawberry → Blueberry → 3 RJ → 25 seeds → Pineapple.
- "Seven To Seven" (7 bees to L7) → Star Egg; "Mother Bear's Midterm" (3 at L8, 9 at L7, 15 at L6, 1,000 treats + 30 of each fruit); "Eight to Eight"; "Sights on the Stars" (3 at L9, 5,000 treats).
- "The Family Final" (1 at L10, 5 at L9, 15 at L8, 10k treats, 250 of each fruit) → Star Treat.

It teaches that *bee level (bond) is a resource you build deliberately* and that each fruit is liked by specific bees [wiki].

**Panda Bear (combat tutorial).** Ladybug ×1 → Rhino ×2 → Spider → Werewolf → Scorpions → Mantises; then the 15-quest Ant arc (Ants, Flying, Fire, Army, Giant Ants, King Beetle, Tunnel Bear, Ant Challenge scores 50/75/100).
- Rewards: Silver Egg, Gold Egg, Diamond Egg (at Ant score 50), Star Egg (score 75 + King Beetle), Star Treat (final: 1,000 Ants, 500 Army, 100 Giant, 3 King Beetles, 1 Tunnel Bear, score 100) [wiki].
- His dialogue tutors build theory explicitly: gifted Brave and Rage give the whole swarm +1 attack, Diamond Ant / King Beetle amulets can roll attack, Rage stacks ×3 so "keep a few Rage Bees", and gifted Tabby gives +50% crit power. The quest *is* the hive-building lesson [wiki].

**Science Bear (variety and system tutorial).** Every quest requires **discovering N bee types** (5, 6, 7 … 35), which forces the player away from spamming one bee and toward collecting the bestiary. Royal Jelly is the tool for that.
- The initial 16 add specific fields + mobs.
- Later ones add red/blue boost tokens (from boost bees), Haste/Focus tokens, the Field/Red/Blue Boosters, Blender crafting, badges ("Earn 15 Badges", "10 Hotshot Badges"), Sprout tokens, Sparkles, Goo by colour, Mark tokens, Inspire tokens, Moon Charms, Stingers, Enzymes/Oil, dispensers, Vicious Bees, Tunnel Bear, Stick Bug totems and nymphs.
- Each of the 31 quests gives +1 **Science Enhancement**, defined as "+25% honey production rate" with production rate = 25(n+1)% [wiki]. In practice this is a large permanent conversion buff.
- Translators at quests 21/26/31 unlock **Riley, Bucko, Stick Bug**. Community order: Bucko > Riley > Stick Bug [guide].
- Reward honey amounts are math jokes (31,415; 57,721; 161,803; 271,828; 314,159,265).

**Polar Bear (food for energy).** There are 20 recipes, each 1–4 field pollen asks plus kills, e.g. "Spider Pot-Pie: 160k Mushroom + 3 Spiders". The quests are *small relative to mid-game income*, so they are a "do it on the way" errand.
- Every completion permanently adds **+5% bee max energy** (multiplier = 1 + 0.05n, uncapped, never decays).
- Extra drops have about a 6.67% chance each for Oil/Enzymes etc., with sticker chances of 1/100 and 1/500 [wiki].
- Guides treat skipping Polar Bear as a top mistake [guide]. Polar Power also scales the Beesmas Feast reward [wiki].

**Brown Bear (infinite field roulette).** Each quest picks 1–3 fields/colours from 41 templates gated by bee count (0/5/10/15/25/... bees). Pollen required: base = 2500·x + cnt·5000·x, plus a quartic/quadratic ramp toward a giant max as cnt approaches 1000 (x per template, 0.2–1.1) [wiki]. Every quest pays Ticket + RJ + honey; a new quest is available 1 hour after taking one. Milestone rewards [wiki]:

| Quest # | Reward |
|---|---|
| every 3rd | Jelly Bean |
| 5 / 15 / 65 | 3 / 5 / 5 Field Dice |
| 10, 30, 70 | 5 Micro-Converters |
| 25 | Silver Egg |
| 50 | Gold Egg |
| 55, 120, 190, 220 | Magic Bean |
| **75** | **Diamond Egg** |
| 90, 195 | Star Jelly |
| **100, 200** | **Mythic Egg** |
| 125, 225 | Atomic Treat (guaranteed mutation) |
| 150 / 250 | 100 / 250 Tickets |
| 275 | Gifted Gold Egg |
| 300 | Brown Cub Buddy skin |
| **750, then every 500** | **Star Treat** |

Pocket Gamer also claims a Mythic Egg at quest 400 [guide, conflicts with wiki table, unverified].

Design reading: Brown Bear is the "you have a reason to log in every hour" engine, and it randomises *which field you go to*, so you can't park forever in your best field.

**Riley / Bucko (team identity, infinite).** These are colour-themed scaling quests, e.g. "Bucko: Bamboo — collect 5,000,000·X from Bamboo"; "Riley: Rampage — 24+X Rage tokens, 10 Ladybugs, 25+5Z Fire Ants". Every completion gives 1 Red/Blue Extract. Leaderboards (Top Riley/Bucko Bee Helpers) sit next to them. Milestones: Star Jelly every 25th quest; **250 completions unlock the Dark Scythe or Tide Popper recipe**, the colour-specific endgame tools [wiki]. This is the "pick a team" loop that later feeds hive colour.

**Honey Bee.** Collect 500·n Honey Tokens; reward x2 conversion for 30 min, a random item (Ticket/Treat/RJ/Seed ≈24% each, Magic Bean rarer), Star Jelly every 10th [wiki]. Honey tokens come from Honey Bee/gifted abilities, so it rewards ability-token-heavy hives.

**Dapper Bear (planter/nectar/beequip tutorial).** Ten quests that teach the Dec 2021 systems in order:
1. Planter tokens + 1 h nectar
2. Motivating nectar + Bitterberries
3. Invigorating nectar + Soft Wax + bubbles + Puffshrooms
4. 6 h Satisfying nectar, use waxes, buy and equip 5 beequips
5. All 5 nectar types, Neonberries, *mutate a bee*, rare Puffshrooms
6. Comforting nectar, gumdrops, Tropical Drink, Conversion Links
7. Refreshing nectar, fruits from planters, rare Puffshrooms in specific fields
8. Motivating, 5,000 boost tokens, 25 field dice, mutate twice, 500 Puffshrooms
9. 1 day of nectar, 1,000 Flames, 10 Vicious Bees
10. 8 h of every nectar, extracts/oil/enzymes from planters, 10 Hard Waxes, mutate 3×, Epic Puffshroom

Rewards: Beequip Case slots (up to 12 per the guide), waxes, nectar vials, Smooth/Loaded Dice, Star Jelly, **Diamond Egg** at the end [wiki]. Because nectar accrues over hours, guides say "run its waiting parts in the background" [guide].

**Onett (Star Journey 1–5).** Each quest is a checklist across every system:
- SJ2: Red Portal ×10, Red Field Booster ×5, 100 Fire Ants, 100 Ladybugs
- SJ3: Blue Portal ×20, 200 Flying Ants, 200 Rhinos, King Beetle
- SJ4: 5,000 Token Links, 3 King Beetles, Tunnel Bear
- SJ5: 1B of each colour, 100,000 ability tokens, 1,000 Baby Love tokens, 10,000 honey tokens, 5 King Beetles, 5 Tunnel Bears → **Star Treat** [wiki]

Guides call it slow: "do field pollen parts last" so they overlap with other quests [guide].

**Spirit Bear (the endgame curriculum, 35 bees, 30 quests).** Each quest is a long multi-system checklist:
- White pollen (20M → 10B) + 2–3 field asks + goo by colour/field + specific tokens (Inspire, Sparkles, Leaves, Sprouts, Wild Windy Bee, Festive Gifts, honey/fruit tokens)
- **Wind Shrine donations** (Cloud Vials, seeds, berries, extracts, oil, glue, eggs, Tropical Drinks)
- Memory Match pairs, Wealth Clock uses, Moon Amulet Generator, Honeystorm, **Jelly Bean sharing** (social)
- **Badge tiers**: 15 Ace badges at Q5; 1, 2, 4, 6, 10, 11, 13, 14, 15 Master badges at Q6–Q16; 1–5 Grandmaster badges at Q26–Q30

Rewards: Glitter, Moon Charms, Star Jellies, up to 250 RJ per quest, billions of honey, and a **Spirit Petal at Q10 (Sway Away), Q20 (Tickle The Wind), Q30 (Spring Out Of The Mountain)**. The three petals map to **Petal Wand** (tool), **Petal Belt** (belt) or **Windy Bee** (donate the petal plus Cloud Vials at the Wind Shrine; a chance, not a guarantee; Star Treat instead if already owned) [wiki]. Guides argue about the order: Petal Wand first vs Petal Belt first, Windy Bee last because it needs "200–400 vials on average" [guide]. Because Spirit Bear needs Master and Grandmaster badges, it is **what makes field badges matter late** (a 250M-per-field Master is a long grind in a field you would not otherwise farm).

### 1.3 How quests send the player to specific fields (deliberate routing)

- Black Bear names every field in roughly unlock order, then later quests deliberately combine *your weak colour with a far field*. "Rojo-A-Go-Go" asks 300k red + a token 8 pollen from Cactus just to get you to visit it. The finale asks for every field.
- Brown Bear randomises 1–3 fields every hour.
- Polar Bear pairs a 15-bee field with a mob that lives elsewhere, so it creates a route (e.g. Rose + Scorpions; Pine + Mantises).
- Riley/Bucko keep you in your team's fields.
- Science Bear and Spirit Bear require **goo in specific fields** (which needs Gummy/goo sources) and **badges** (which need large pollen totals per field).
- Spirit Bear's badge gates are the main reason late players grind low-value starter fields to Master/Grandmaster.

### 1.4 Questline lengths (approximate totals)

| Line | Count | Notes |
|---|---|---|
| Black Bear | 75 + infinite | ~week 1 to month 2+ by honey scale (inferred, unverified) |
| Mother Bear | 14 | Gated by bee levels, not honey |
| Panda Bear | 27 | Final needs Ant score 100 + Tunnel Bear (late) |
| Science Bear | 31 | Last needs 35 bee types discovered |
| Dapper Bear | 10 | Real-time nectar hours (2 → 40 h per quest) |
| Onett | 5 | 30 bees; Star Treat |
| Spirit Bear | 30 | 35 bees; needs up to 15 Master + 5 Grandmaster badges; Wind Shrine items |
| Brown, Polar, Black repeats, Riley, Bucko, Honey Bee, Sticker-Seeker | infinite | Scaling or random |
| Quest badge | 10/50/250/1,000/5,000 quests total | Infinite lines make Grandmaster (5,000) possible |

### 1.5 Permanent buffs from quests

| Buff | Source | Value |
|---|---|---|
| Science Enhancement | Science Bear, 1 per quest (31) | +25% per stack, conversion/honey production [wiki] |
| Polar Power | Polar Bear, 1 per quest, infinite | +5% max bee energy per stack, additive, permanent [wiki] |
| Quest badges | count of all quests | x1.25 → x2.25 capacity [wiki] |
| Spirit Petal crafts | Spirit Bear | Petal Wand / Petal Belt / Windy Bee |
| Star Treats | Mother, Panda, Onett, Brown (750+) | Make *any* bee gifted, including event bees (only way except Gingerbread 1%) [wiki] |
| Translators | Science Bear | Unlock 3 more infinite givers |
| Beequip Case slots | Dapper Bear | More bees can wear beequips |
| Recipe unlocks | Riley/Bucko 150/250 quests | Heat-Treated/Hydroponic Planters, Dark Scythe/Tide Popper |

Panda Bear's "buff" is not a stat stack. His line pays eggs/Star Treat and Ant Passes; the permanent swarm buffs he describes come from gifted bees and amulets.

---

## 2. Badges

### 2.1 How badges work [wiki]

- 155 badges, 30 unobtainable (events). Non-event badges come in five ranks: **Cadet, Hotshot, Ace, Master, Grandmaster**.
- Each rank gives tickets (5/10/15/25/40) and a **permanent stat that *replaces* the lower rank's stat** (same category does not stack).
- Earning one is **announced server-wide** (public status).
- Field badges count pollen collected *in that field* (by you and your bees).
- Gates on badges:
  - Goo Hotshot → Gummy Bear's Lair
  - 15 badges of any tier → Badge Bearer's Guild
  - 1 Ace → the guild's Ace room
  - Spirit Bear quests → Master/Grandmaster counts
  - Science Bear → 15 badges / 10 Hotshots
  - Coconut and Glue dispensers pay more with better Coconut/Goo badges
  - Some badges enable "Badge Shivers" at the Wind Shrine

### 2.2 Badge table (thresholds → rank 5 reward) [wiki]

| Badge | Cadet → Grandmaster thresholds | Stat (Cadet → GM) |
|---|---|---|
| Honey | 1M / 10M / 100M / 1B / 20B honey made | x1.3 → x2.5 convert rate |
| Quest | 10 / 50 / 250 / 1,000 / 5,000 quests | x1.25 → x2.25 capacity |
| Battle | 100 / 1k / 10k / 50k / 500k battle points | +10% → +100% crit power |
| Ability | 2.5k / 25k / 100k / 1M / 5M ability tokens | +25k → +250k capacity |
| Goo | 500k / 5M / 50M / 500M / 10B goo | +2% → +10% honey per pollen (Hotshot opens Gummy Lair) |
| Playtime | 8 h / 1 d / 7 d / 30 d / 100 d | +1% → +5% bee movespeed |
| Sticker Stack | 25 / 50 / 100 / 250 / 500 stickers stacked | +5% → +25% bee gather pollen |
| Sunflower | 250k / 2.5M / 25M / 250M / 5B pollen | +10% → +50% capacity |
| Dandelion | same | +3% → +15% honey at hive |
| Mushroom | same | +3% → +15% instant red conversion |
| Blue Flower | same | +3% → +15% instant blue conversion |
| Clover | same | +10% → +50% loot luck |
| Spider | same | +10% → +30% white pollen |
| Strawberry | same | +5% → +25% red pollen |
| Bamboo | same | +5% → +25% blue pollen |
| Pineapple | same | +3% → +15% instant white conversion |
| Pumpkin | same | x1.2 → x2.0 convert rate at hive |
| Cactus | same | +1% → +5% instant conversion |
| Rose | same | +5% → +25% red field capacity |
| Pine Tree | same | +5% → +25% blue field capacity |
| Stump | same | +5% → +25% tool pollen |
| Coconut | 50M / 500M / 5B / 50B / 1T | x1.04 → x1.20 white pollen |
| Pepper | 50M … 1T | +5% → +25% flame pollen |
| Hive Hub | 10M … 100B | +2% → +10% instant gifted bee conversion |
| Mountain Top | 100M / 10B / 1T / 100T / 1Q | +1% → +5% gifted bee pollen |

Design reading: every field gets a *unique* permanent stat, so every field is worth visiting once you are ready. Starter fields keep long-term value: Master Sunflower is +40% capacity and Master Clover is +40% loot luck. Thresholds ×10 per rank (×20 for GM) across a 5-step ladder give each field a progress bar that lasts from day 1 to year 2.

### 2.3 Badge Bearer's Guild unlocks [wiki]

Entry needs 15 badges of any rank. The sprinkler shop is gated by *count of badges at a rank*:

| Sprinkler | Gate |
|---|---|
| Basic Sprinkler | 10 Cadet |
| Silver Soakers | 10 Hotshot |
| Golden Gushers | 10 Ace |
| Diamond Drenchers | 10 Master |
| Supreme Saturator | 10 Grandmaster |

The Ace room (1 Ace badge) sells the Honey Mask, Honeycomb Belt, Crimson Guard and Cobalt Guard. The guild also holds the Blender (crafting) and Mega Memory Match. Guides place "aim for 8–10 Grandmaster fields → Supreme Saturator" in the 45–47-bee stage [guide].

---

## 3. Hive building strategy

### 3.1 The randomness layers you build through

| Lever | Mechanic [wiki] | What it means for planning |
|---|---|---|
| Basic Egg / Royal Jelly | RJ on any slot: Rare ~70%, Epic 27%, Legendary 3%, Mythic 0.004% (1/25,000), gifted 0.4% (1/250), mutation 0.02% (1% if radioactive). **RJ on a Legendary can roll it down to a Rare.** Using RJ/egg on a gifted bee almost always *loses* gifted. | Rolling for a specific bee is a slot machine. Every roll risks the bee already there, so players roll on *weak* slots and protect good ones. |
| Gifted | x1.5 gather, convert and attack; a **unique Hive Bonus per gifted type** (duplicates don't stack); Inspire tokens (x2 pollen for 5 s, stacking to x51); +1 RJ per gifted bee from the Star Hall dispenser every 22 h | The meta is "one gifted of each type", because each gifted type is a permanent hive-wide stat. |
| Favourite treats | Per-treat gift chance 1/8,000 (Rare) … 1/24,000 (Mythic) | Long-run gifting of a bee you already like, without rerolling it |
| Star Treat / Star Egg / Star Jelly | Star Treat: guaranteed gifted, any bee incl. event. Star Egg: a gifted non-event bee you *don't* have. Star Jelly: random gifted at RJ odds. | Scarce "fix one slot exactly" tools. Guides: use Star Eggs only when they guarantee a gifted Mythic [guide]. |
| Gingerbread Bear | 1% gift (1.1% aged) | Beesmas-only gifting lever |
| Mutations | Bitterberry 0.1% (1% radioactive), RJ/Star Jelly 0.02% (1%), Atomic Treat guaranteed. Strength scales with bee level (L1 → L25). Radiation spreads to neighbours. RJ on a mutated bee loses the mutation. | Mutate *after* the bee is final and high level; slot adjacency matters |
| Level/bond | Max level 25; levelling a 50-bee hive 0 → 20 ≈ 1.25 quadrillion honey of treats (≈1.04 Qd with gifted Puppy) | "Hive level" (average level) is the late-game wall. Guides quote targets: 35 bees ≈ L8–9, 40 ≈ L10, 45 ≈ L11–12, 50 ≈ L15+ [guide] |
| Amulets | One of each type equipped. On each new roll you choose **Keep Old / Replace** (irreversible). Quality improves with score/kills; stats roll from groups with bias | A slow gacha of build-defining choices |
| Beequips | Equip on bees; waxes reroll/upgrade; Dapper gives case slots | Per-bee customisation; traded |
| Stickers / Sticker Stack | Each unique sticker stacked once grants a permanent Stack-buff line + 10 s of duration (15 min base, 1 h max) | Collection meta; trading in the Hive Hub |

### 3.2 Gifted hive bonuses (why "one of each gifted" is the plan) [wiki]

Highlights of the 46 types:

| Gifted bee | Bonus | Gifted bee | Bonus |
|---|---|---|---|
| Basic | x1.2 pollen | Diamond | x1.2 convert rate |
| Brave | +1 bee attack | Rage | +10% bee attack |
| Bumble | x1.1 capacity | Buoyant (Mythic) | x1.2 capacity |
| Cool / Rad / Shocked | x1.1 blue / red / white pollen | Bucko / Riley / Exhausted | +20% blue / red / white field capacity |
| Looker | +25% crit power | Commander | +3% crit chance |
| Precise (Mythic) | +3% super-crit chance | Tabby (event) | +50% crit power |
| Music | +25% bee gather pollen | Shy | +5% ability pollen |
| Honey | x1.5 honey from tokens | Gummy (event) | +5% honey per pollen |
| Baby | +25% loot luck | Vicious (event) | −15% monster respawn, Impale accuracy |
| Tadpole (Mythic) | +25% bubble duration | Vector (Mythic) | +15% mark duration |
| Spicy (Mythic) | +25% flame duration | Fuzzy (Mythic) | x1.1 bomb power |
| Puppy (event) | +20% bond from treats | Festive (event) | 1.25x convert at hive |
| Photon (event) | +5% instant conversion | Windy (event) | +15% instant white conversion, x2 cloud boosts |
| Digital (event) | +1% ability duplication | Cobalt / Crimson | +15% instant blue / red conversion |

This also explains the **Star Amulet** ladder (Star Hall): Bronze/Silver/Gold/Diamond/Supreme need **5/10/20/30/40 *gifted types discovered***. Amulet quality scales with gifted types up to 45 (50 for Supreme; only 46 exist). So "gifted hunting" is a collection goal with a hard payoff [wiki].

### 3.3 Hive colours

All three colours are endgame specialisations. Everyone builds a **mixed support hive** until the Supreme Star Amulet (SSA), and the SSA's random passive is often what picks the colour [guide].

**Mixed / early hive (to 45 bees).** One player doc's target set [guide]:
- **Red Boost:** gifted Rad, Riley, Shy (+ a duplicate Shy)
- **Blue Boost:** gifted Cool, Bucko, Frosty, Diamond
- **Focus:** gifted Looker, Commander + 4 Music
- **Haste:** gifted Hasty, Shocked, Ninja
- **Token Link:** gifted Shocked, Rage, Exhausted + 4 Music
- **Baby Love:** 4 Baby Bees (gifting optional)
- **Event bees:** buy Tabby (with the 500 tickets earned around 25 bees), then Cobalt, Festive. Gift order: Vicious, Tabby, Buoyant, Cobalt/Bear, Festive, Gummy, Puppy.
- Rule of thumb: "stay Mixed until both Star Eggs are used"; switch to blue only after ≥20 Spirit Bear quests (Belt + Wand), the Supreme Saturator, and both Star Eggs.

The mixed hive is built around *ability tokens you stand in* (Boost, Haste, Focus, Melody, Token Link, Baby Love, Inspire), so manual play position matters.

**Blue hive (the default endgame; cheapest; macro-friendly).** Core is many **Buoyant** (Mythic: balloons, blue bombs, x1.2 capacity) plus **Tadpole** (Mythic: Baby Love, frogs, bubbles; gifted frogs convert balloon pollen to tokens), **Diamond** (conversion), 4 **Music**, single gifted supports, and all event bees.
- Endgame counts quoted: Buoyant 18–24, Tadpole 7–10, Music 3–4, plus one each of Basic, Bomber, Bumble, Looker, Stubborn, Bucko, Commander, Frosty, Shocked, Diamond, Fuzzy, Bear and other event bees [guide].
- Key gear: **Diamond Mask** (needs 5 Diamond Eggs; "non-negotiable"), Bubble Mask before that, Petal Belt, Gummy Boots/Coconut Clogs, **Tide Popper** (250 Bucko quests; "30–40% less honey without it") [guide/wiki].
- Engine: the **Hive Balloon / Balloon Blessing**. Balloons carry pollen home. Converting the Hive Balloon grants Balloon Blessing stacks up to x100 (10 trillion pollen), worth **x4 capacity and x2.5 honey at hive**. Standing under balloons gives Balloon Aura (up to x1.2 pollen). The balloon decays 20%/hour up to 99.99% per 10 min if huge, so players time big conversions [wiki].
- SSA passive wanted: **Pop Star** [guide].

**Red hive (active, combat, expensive).** Precise/Vector/Spicy-style crit and flame play, Rage/Brave attack stacking, **Demon Mask**, **Dark Scythe** (250 Riley quests), Heat-Treated planters, **Scorching Star** SSA. Boosting leans on Stingers (x1.5 attack, 30 s) and "requires a fully gifted level-18 hive" before it pays [guide]. Most guides say don't go early red.

**White hive (most expensive).** Vector (marks) + Carpenter (5–7, keep marks up) + Precise, plus Windy (white boost tokens, tornado) and Melody/Haste/Token Link support; **Gummy Mask**, **Gummyballer**, **Gummy Star** SSA; "wait until 2–5T honey saved" [guide].

How a single bee changes the plan (input randomness):
- An RJ roll that lands a **Mythic** (1/25,000) dictates direction. A gifted Buoyant pushes you blue; a Precise or Vector pushes red/white.
- Star Eggs give *a gifted bee you lack*, so they are best saved until the only gifted types you lack are Mythics.
- The **SSA passive** (1/6 each, 1/50 double; or pay 500B honey for a guaranteed double) chooses the colour: "let your first good SSA decide rather than forcing a colour" [guide].
- **Windy Bee** depends on a Wind Shrine roll (a 200–400-vial average was quoted) [guide, unverified].
- Mutations are rolled per bee and scale with level, so a lucky high-percentage mutation on a Mythic makes that slot sacred.

### 3.4 Amulets: the Keep Old / Replace game [wiki]

| Amulet | Source | Typical priority [guide] |
|---|---|---|
| Ant | Ant Challenge score | Crit Chance > Crit Power > Pollen |
| King Beetle | King Beetle (Ant Field boss) | Convert Rate; keep if 65%+ Blue Flower/Bamboo pollen |
| Moon | Moon Amulet Generator (Moon Charms) | Capacity to 250k, then Honey Per Pollen, Bond From Treats, Instant Conversion |
| Shell | Stump Snail (tiers unlock at 1/5/7/15 kills) | Goo, Stump pollen, defence |
| Stick Bug | Stick Bug Challenge score | Low early |
| Cog | Robo Bear Challenge | Blue/bubble/instant conversion for blue |
| Star | Star Hall, pay honey; tier by gifted types (Supreme 10B; 500B for a guaranteed double passive) | Don't buy before SSA; SSA perfect stats per colour, e.g. blue: Blue Pollen, Base Pollen, Convert Rate, Crit Chance, Pollen |

Each new amulet shows old vs new stats side by side, and the choice can't be undone. That one screen is where the game's "build decision" moments happen. Disconnecting mid-choice gives you another chance, and since 2020 there is a second confirmation [wiki].

---

## 4. Stages of a player's life

Honey targets are guide estimates (ofzenandcomputing), not measured [guide]. The bee-count stages hold across all sources.

| Stage | Bees | What the player does | Honey bank target [guide] | Wall and what breaks it |
|---|---|---|---|---|
| **Hour 1** | 1 → ~10 | Claim a hive; Black Bear Sunflower/Dandelion quests; Mother Bear treat tutorial; buy Basic Eggs, Noob Shop tools/bags; redeem codes; join the BSS Club for dispensers | 0 → 100k | Capacity (the bag fills in seconds); fixed by early bag/tool purchases |
| **Day 1** | 10 → 15–20 | 5-bee and 10-bee zones; Panda Bear (mobs) and Science Bear (discover types → RJ rolls); first Silver/Gold Eggs; first Cadet badges | 100k–1M | Egg/slot cost; fixed by Black Bear chapters and Brown Bear hourly RJ |
| **Week 1** | 15–25 | 15-bee zone (Rose/Pumpkin/Cactus/Pine), Polar Bear, Honey Bee, Badge Guild at 15 badges; Pro Shop gear; field boosters (20 types) | 1M–50M | Reaching 25 bees (Mountain Top); slot prices climb |
| **Weeks 2–4** | 25–30 | Mountain Top Shop gear; Tabby with the 500 tickets; Mondo Chick every hour; Ant Challenge; translators → Riley/Bucko; Diamond Egg chapter | 50M–250M | Slot cost; guides say pause slots at ~150–250M per slot and buy Porcelain gear |
| **Month 1–2** | 30–35 | Onett Star Journeys; Dapper nectar line; Bubble/Honey Mask; start gifting | 250M–1B | 35-bee gate to Spirit Bear |
| **Month 2–4+** | 35–40 | Spirit Bear (30 long quests); first Spirit Petal; Coconut Crab (Vicious L12); planters; event bees | 1B–10B | Spirit Bear badge requirements (Master badges); Wind Shrine items; **hive level** |
| **Mid game** | 40–45 | Sprinklers by badge counts; Gummy/Coconut gear; Star Amulets; 40 gifted types; bug runs for glue/stingers | 10B–100B | **Supreme Star Amulet** needs 40 gifted types discovered + 10B honey; Diamond Mask needs 5 Diamond Eggs (Black, Panda, Brown 75, Dapper 10, events) |
| **Late game** | 45–50 | Colour switch; Grandmaster field badges (Supreme Saturator); Commando Chick 50 kills; Tide Popper/Dark Scythe (250 team quests) | 100B–500B+ | 250 Bucko/Riley quests; 1,500 extracts + 2.5T honey for the tool |
| **Endgame** | 50, all gifted | Perfect SSA double passive; level 20+ hive (≈1.25Qd honey of treats); mutations; Mythic Eggs; Balloon Blessing x100; leaderboards; Brown Bear 750/1,250 Star Treats | trillions/hour | Pure grind plus RNG (SSA rolls, mutations, Windy) |

Honey per hour quoted by guides:
- Early blue hive during Honey Day: 1T–10T per hour; strong blue hive: 40T–100T per hour [guide, unverified].
- One blue-hive comparison: ~22B in 90 minutes for a Diamond/Ninja early blue vs ~19B for the old Frosty setup [guide].
- Coconut Canister raised boost yield "from 2–8B to 5–13B+" [guide, unverified].

The long walls in summary: 25 bees (Mountain Top), 35 bees (Spirit Bear), Master badges for Spirit Bear, 5 Diamond Eggs, 40 gifted types (SSA), 250 team quests (Tide Popper/Dark Scythe), and hive level. Each is broken by a *different* system, so a stuck player always has a different lever to pull.

---

## 5. Meta culture

### 5.1 Macros and AFK

- **Macros are central to the high end.** Natro Macro (AutoHotkey, community-maintained) automates:
  - field gathering with movement patterns (e.g. "Squares, Lines, CornerXSnake, XSnake, Stationary"; community patterns "Bowl", "Pinedrift", "E_Lol", "SuperCat")
  - up to 3 gather fields, converting at the hive
  - planter cycles, Polar/Black Bear quests, boosts (uses Field Dice when entering an unboosted field), bug runs (mob kill loops), and hourly Discord **webhook** reports
  - private servers, rejoined every 6–24 h [guide/Natro docs]
- Guides describe macros as a grey area, possibly against the rules [guide]. The game designs around AFK: planters grow only while online (Offline Voucher extends 24 h), nectar decays in real time, and many items cannot be used in the Hive Hub. Since 2024 the **Hive Hub** puts 36 hives together for trading [wiki].
- Gear choice diverges by playstyle: "Honey Mask for manual players; Bubble Mask for macro players" [guide].

### 5.2 Nectar and planter rotation

There are 5 nectars, each from specific fields [wiki]:
- **Comforting:** Dandelion/Bamboo/Pine
- **Motivating:** Mushroom/Spider/Stump/Rose
- **Satisfying:** Sunflower/Pineapple/Pumpkin
- **Refreshing:** Blue Flower/Strawberry/Coconut
- **Invigorating:** Clover/Cactus/Mountain/Pepper

How it works [wiki]:
- Each nectar lasts up to 24 h, and its buff scales with (time left / 24 h)^0.7. Examples: Comforting is x1.1–x1.5 blue pollen and x1.1–x2 convert at hive; Refreshing is x1.2–x2 blue convert.
- Max 3 planters at once, one per field. Harvesting degrades that field (slower regrowth up to 48 h), so players **rotate fields**.
- Bees sip from planters you stand in, and specific planter + field combos drop materials, e.g. Blue Clay in Spider gives 10+ Micro-Converters; Red Clay in Clover → Spider → Cactus in sequence gives 10 Stingers.

So a planter cycle is a scheduling puzzle: which nectar does my colour need, which field is degraded, and which drop chain am I running?

### 5.3 Boost stacking for big sessions

Field boosts from Field Dice, Glitter, the boosters and boost tokens **stack and refresh to 15 min** [guide]:
- Field Booster: +300% Sunflower/Dandelion, +200% others, every 45 min
- Red/Blue Field Boosters
- Field Dice: +100% on a random field
- Smooth Dice: 2 fields +200%
- Loaded Dice: 3 fields +300%, biased to your field
- Glitter: +100% to your field, also +25% planter growth

Personal buffs layer on top [wiki]:
- **Super Smoothie:** 20 min; x1.5 capacity, x1.6 each colour, plus others
- **Purple Potion:** 15 min; x1.25 capacity + extract and glue effects
- **Tropical Drink:** 10 min; x1.25 white, +10% instant conversion, +5% crit
- **Stingers:** x1.5 attack, 30 s
- **Cloud Vial:** cloud +25% (+50% with gifted Windy)
- **Jelly Beans:** colour +25–50%, shared buffs
- Ability-token buffs: Inspire up to x51, Melody, Baby Love, Focus, Haste, Precision/Marks
- Balloon Blessing, Mondo Chick Blessing (faster kill = more stacks, ×1 to ×10)

The canonical session: free boosters first, then dice/Glitter in the same field, then Smoothie/Potion/Drink once the field boost is high, then convert to grow the Balloon Blessing. Guides warn **not to spend Loaded Dice or Super Smoothies before SSA** and to save materials rather than gift Basic Bees [guide].

### 5.4 Social and shared play

- **Mondo Chick** spawns at the top of every hour in Mountain Top; rewards are shared by everyone who hits it, and faster kills give more Blessing [wiki].
- **Jelly Beans:** when *another* player picks up your beans, both get the buff and you get the Sharing Bonus. Quests require "Share N Jelly Bean Tokens", up to 500 in Spirit Bear's last quest [wiki].
- Balloon Aura works under *any* player's balloon [wiki].
- Every badge is announced to the server. Leaderboards cover Top Brown Bear/Riley/Bucko helpers, battlers, pollen by colour and honeymakers.
- **Hive Hub (2024):** 36 hives, Public Sticker Board, trading stickers/beequips/vouchers, Sticker-Seeker quests [wiki]. Challenges (Stick Bug, Retro Swarm v1.2 with 4 players, Robo Bear) can be played together.

### 5.5 Codes, the BSS Club, update cadence

- Onett posts codes in-game, on the Roblox page, on X/Twitter and in Discord (290k+ members) [wiki/guide]. Guides say redeem everything except boost codes early and save boost codes for later [guide].
- BSS Club (18M+ members): joining unlocks the Honey, Treat, Strawberry and Blueberry dispensers and the Sticker Printer. Science Bear's quests effectively force you to join [wiki].
- **Update cadence:** a few large updates per year plus a yearly Beesmas (late December, running into spring). Recent dates on the wiki: 2024-01-12 (Hive Hub), 2024-05-23, 2024-07-17, 2024-08-01, 2024-10-13/29, 2024-12-17/25, 2025-04-30, 2025-06-30, 2025-12-25/27, 2026-01-16/29/30, 2026-04-23, 2026-06-08 [wiki].
- Onett is a solo developer and the game has run since 2018. Players treat a big update as a reason to return, and Beesmas quests restart engagement every winter.

---

## 6. The design point: what keeps the player choosing at every stage

The game never has a single bottleneck. At any moment there are 5–10 parallel "bars", each fed by a different activity, and each quest line pays out the scarce item another line needs. Everything permanent comes in small stacks (+5% energy, +25% honey, a badge tier, a gifted type), so every session adds a little and nothing resets.

### Decisions a mid-game (35–45 bee) player makes in one session

1. **Which field to stand in now.** Weigh the active field boost (Field Booster timer, dice), Brown/Polar/Black/Riley/Bucko quest fields, badge progress toward a Spirit Bear Master requirement, the nectar my colour needs, and the planter drops I want.
2. **Hourly timers.** Mondo Chick at :00, a new Brown Bear quest, a Black Bear repeat, the Field Booster (45 min), boosters, Wealth Clock, dispensers, Star Hall RJ (22 h), Stick Bug free run (36 h).
3. **Planter rotation.** Which 3 fields, which planter for which nectar/drop chain, when to harvest (growth % vs field degradation), whether to Glitter one.
4. **Boost or bank.** Spend dice/Glitter/Smoothie now in a stack, or save for SSA or a Honey Day? Spend Stingers on bosses or save them for the Dark Scythe recipe?
5. **What to do with a Royal Jelly / Star Jelly / Star Egg / Star Treat.** Which slot is weakest? Is the target bee worth risking the slot? Do I lack a *gifted type* (Star Amulet quality, a new hive bonus) or *count* (the Buoyant total)?
6. **Treat feeding.** Which bee to level (hive level vs Mother Bear's requirement vs favourite-treat gift chance)? Bitterberries for mutation or bond?
7. **Amulet rolls.** Ant Challenge, King Beetle, Stump Snail or Moon Generator, then Keep Old vs Replace based on the stats my colour needs.
8. **Beequip and wax decisions.** Which bee gets which beequip; whether to wax (risk) a good one.
9. **Spending honey.** Next hive slot vs gear piece vs treats for levels vs saving 10B for SSA rolls.
10. **Spirit Bear checklist.** Which Wind Shrine donation is the cheapest to do today, and which Master badge is closest?
11. **Combat run.** Bug run for Polar quests and drops; Vicious Bee/Coconut Crab/Stump Snail timers; Commando Chick count.
12. **Social choices.** Share Jelly Beans for the quest, join a Mondo kill, trade stickers or beequips in the Hive Hub, stack an unused sticker.
13. **Long-horizon fork.** Which Spirit Petal first (Wand/Belt/Windy)? Which team (Riley vs Bucko) to grind toward 250? When to commit to a hive colour, often triggered by an SSA passive roll?

### Pattern summary for a modelled game

1. **Many parallel ladders, each fed by a different verb**: pollen per field, combat, collection (bee types/gifted types/stickers), bond/levels, real-time nectar, social (jelly beans).
2. **Quests as routing**: they tell you *where to go next* and pay the scarce item that unlocks another ladder.
3. **Five-tier permanent badges per field** give every location lasting value.
4. **Infinite scaling questlines** (Brown/Polar/Riley/Bucko) for the endgame, with milestone jackpots (Mythic Egg at 100/200, Star Treat at 750+).
5. **Collection-scaled power** (Star Amulet quality by gifted types discovered; Science Bear by bee types discovered).
6. **Random rolls with irreversible choices** (RJ over a good bee, Keep Old/Replace, waxing) make planning matter.
7. **Hard gates by count** (bee zones 5/10/15/20/25/30/35), each opening a new NPC + field + shop.
8. **Real-time cadence** (hourly boss/quest, 22–36 h timers, nectar decay) structures sessions.

---

### Sources

- Fandom wiki via api.php (wikitext): Quests, Quest Givers, Black/Mother/Brown/Panda/Science/Polar/Dapper/Spirit Bear, Gifted Riley Bee, Gifted Bucko Bee, Honey Bee (NPC), Onett, Robo Bear, Stick Bug, Gummy Bear, Bee Bear, Bee Bear/2025, Sticker-Seeker Quest Machine, Badges, Badge Bearer's Guild, Hive, Gifted Bees, Royal Jelly, Mutation, Star Amulet, Shell Amulet, Amulets, Sticker Stack, Hive Hub, Nectar, Template:NectarTypes, Planters, Balloon, Jelly Beans, Spirit Petal, Mondo Chick, Field Booster, Field Dice, Smooth/Loaded Dice, Glitter, Super Smoothie, Purple Potion, Tropical Drink, Stinger, Cloud Vial, Tide Popper, Dark Scythe, Gummyballer, Diamond/Gummy/Demon Mask, Petal Belt, Coconut Canister, Retro Swarm Challenge, BSS Club, Codes, Updates, Bees, Fields, Pepper Patch, Coconut Field, Stump Field, Ant Field (about 70 pages read)
- Community "Earlygame guide 101" (Google Doc): https://docs.google.com/document/u/0/d/1MSUCkabnBP2NJ0VE_Au-wfJoSGeRddEmveW5jW2e7gw/mobilebasic
- https://www.ofzenandcomputing.com/bee-swarm-simulator-progression-guide
- https://www.ofzenandcomputing.com/bee-swarm-simulator-hive-progression-guide/
- https://www.pocketgamer.com/bee-swarm-simulator/bee-swarm-simulator-guide/
- https://www.mumuplayer.com/blog/roblox-bee-swarm-simulator-hive-build-guide.html
- https://itemlevel.net/roblox-bee-swarm-simulator-early-blue-hive-meta-2026/
- https://roonby.com/2026/01/16/all-bee-swarm-simulator-hive-progression-guide-2026-early-to-late-game/
- Natro Macro docs (search snippets): https://www.mintlify.com/NatroTeam/NatroMacroDev/features/gathering , /features/boosting , /features/planters
- Not reachable: Reddit (blocked), ggwtb.com (403), Natro pages (410).
