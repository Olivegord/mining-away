# Bee Swarm Simulator: fields, flowers, gathering, converting, tools, field events

Source: Bee Swarm Simulator Fandom wiki, read as raw wikitext through the MediaWiki API (about 110 pages: Flowers, Pollen, Honey, Fields, all 19 field pages, all tool pages from Scooper to Gummyballer plus Scissors, Critical Chance/Power/Super-Crit, Movement Collection, Instant Conversion, Capacity, Bags, Hive, Bees, Basic Bee, Windy Bee, Balloon, Bubble, Flames, Goo, Gumdrops, Sprinkler, Cloud, Pollination, Leaves, Sparkles, Field Boost, Field Booster, Glitter, Field/Smooth/Loaded Dice, Field Winds, Nectar plus Template:NectarTypes, Planter, Puffshroom, Sprout, Magic Bean, Honeystorm, Mythic Meteor Shower, Day/Night Cycle, Fireflies, Wild Windy Bee, Coconut, Honeysuckle, Micro-Converter, Instant Converter, Whirligig, Snowflake, Honey Per Pollen, Badges, Ability Tokens, Quests). Raw text is in `scratchpad/bss/txt/`.

How sure each claim is:
- **[wiki]**: stated on the wiki.
- **[derived]**: my arithmetic from wiki numbers.
- **[unverified]**: from memory or general player knowledge; the wiki does not give it. Check in game.

---

## 0. The core model in one paragraph

A field is a grid of flower **tiles**, one tile per stud-grid cell (a 20×33 field has 660 flowers). Each tile has a **colour** (white, red or blue) and a **size tier**:

| Tier | Multiplier | Base pollen it holds |
|---|---|---|
| single | ×1 | 30 |
| double | ×2 | 45 |
| triple | ×3 | 60 |
| large | ×4 | 75 |
| star | ×5 | 90 |

[wiki]

Every collector (the tool swing, a bee's gather, a bomb, a bubble, a flame, a coconut, a balloon shadow, a meteor) **hits a set of tiles**. It takes `base amount × tile multiplier × colour multiplier × the player's stat multipliers` from each tile it hits, and the tile is **depleted**: it visibly shrinks or sinks, then regrows over time. A depleted tile yields less until it regrows. So *where* you stand, *which* tiles your pattern hits, and *how fresh* they are matters as much as the size of your numbers.

The bag (capacity) fills. You walk to the hive, stand on the pad, and your bees ferry the pollen into honey at a convert rate. Then you walk back out.

Everything else in the game layers multipliers, shortcuts or spatial events onto that loop:
- boosts, winds, marks, crits
- instant conversion, coconuts, micro-converters, balloons
- sprouts, puffshrooms, sparkles, leaves, clouds, meteors, honeystorms

---

## 1. Flowers

### 1.1 Colour
- **Three colours: white, red, blue.** [wiki] Yellow flower decals exist in files but never shipped.
- **Bees have colours too.** A red bee on red flowers, or a blue bee on blue flowers, gets **+50% pollen** from that flower. [wiki] Colourless bees get no bonus.
- **Tools have colour multipliers:**
  - Scythe ×2 red
  - Bubble Wand ×2 blue
  - Porcelain Dipper ×1.5 white
  - Tide Popper ×2.5 blue, ×1.2 white
  - Spark Staff ×1.2 all
  - Petal Wand ×2 all
  - Gummyballer ×2.5 all
  [wiki]
- **The player has separate White, Red and Blue Pollen stats.** They come from badges, masks, nectar, boost tokens, port-o-hives and similar. Example: Spider badge up to +30% White, Strawberry up to +25% Red, Bamboo up to +25% Blue. [wiki]
- **Colour drives quests**, e.g. "collect X red pollen", and many bee abilities: Red Bomb only takes red flowers, Blue Bomb only blue. [wiki]
- **Lore taste:** Black Bear says blue is minty, red is spicy and white is neutral. [wiki] Flowers seen from a flat angle "turn" to their colour. [wiki]

### 1.2 Size tier and pollen per flower
| Size | Multiplier per harvest | Total base pollen before depleted | Natural? |
|---|---|---|---|
| Single | ×1 | 30 | yes |
| Double | ×2 | 45 | yes |
| Triple | ×3 | 60 | yes |
| Large | ×4 | 75 | only by pollination |
| Star | ×5 | 90 | only by pollination; glows at night |

[wiki]

- **Ant Field** flowers hold 50 plus 10 per tier, up to 90. [wiki]
- **Fields are randomised per server.** "The flowers also vary each time a player joins a server based on how the field is generated." [wiki] Each field has fixed colour and size *ratios* (table in §2), but which tile is which is rolled per server. Learning a field's layout pays off only within one server session.
- **Bigger flowers regrow faster.** "Larger flowers grow at a higher rate than smaller ones." [wiki]
- **How depletion works.** The wiki says the "total pollen" (30–90) is "how much pollen the player can get before the flower's pollen is depleted and the flower has to regrow." Late-game players collect millions per swing, so the depletion budget must be counted in **base units, before stat multipliers**. [derived/inference]
  - A swing removes the tool's `collectbase` from the tile's budget. You are paid `collectbase × tier × colour × multipliers`.
  - A Scooper (base 2) needs about 15 hits to empty a single flower (30) and 30 hits for a star (90, at 2 per hit). Clippers (base 9) empty a single in about 4 hits. Spark Staff and Scissors take a flower's *entire* remaining pollen in one hit.
  - So **multipliers never make you strip a field faster**. Only base amount, pattern area and swing speed do. This is why boosted fields don't "run out" faster than unboosted ones.
- **Regrowth rate:** the wiki gives **no numeric natural regrowth rate**. [unverified] A fully drained tile seems to take on the order of tens of seconds to refill, faster for bigger tiers.
- **What speeds regrowth:**
  - **Sprinklers** add a fixed amount to every tile in a radius at intervals (table below).
  - **Clouds** rain over 49 flowers and act as moving sprinklers.
  - **Bubbles**, when popped, make nearby flowers "grow back to full".
  - **Pollen Haze** (Gifted Fuzzy Bee) makes flowers grow faster for 30 s.
  - **Pollinators** permanently or temporarily raise tiers.
  [wiki]

**Sprinkler table [wiki]:**
| | Basic | Silver Soakers | Golden Gushers | Diamond Drenchers | Supreme Saturator |
|---|---|---|---|---|---|
| Count at once | 1 | 2 | 3 | 4 | 1 |
| Radius (flowers) | 7 | 7 | 8 | 8 | 16 |
| Power (pollen added to each flower) | 7 | 7 | 8 | 9 | 10 |
| Rate | 5 s | 4.5 s | 4.5 s | 4 s | 1 s |
| Build time | 6 s | 5 s | 5 s | 4 s | 3 s |
| Unlock | 10 Cadet badges | 10 Hotshot | 10 Ace | 10 Master | 10 Grandmaster |
| Honey cost | 1.11M | 22.2M | 333M | 4.44B | 55.5B |

- You can't place your own sprinklers within 8 flowers of each other, but you can place them next to *other players'*. [wiki]
- Placing more than your count removes the oldest. Sprinklers stay until moved, death or leaving. [wiki]
- So the late game has a **"set up camp"** step: you plant 1–4 sprinklers in your field and gather *inside their rings*. Where you stand is defined by your own infrastructure. [derived]

### 1.3 Pollination (temporary tier-ups)
- **Pollination raises a flower one tier.** This is the only way to get Large and Star flowers. Lower-tier flowers are more likely to be picked. [wiki]
- **It decays.** A pollinated flower stays upgraded for 1 minute, stacking to 5 minutes. Each minute without re-pollination drops one tier back toward its natural size. [wiki]
- **Sources [wiki]:**
  - Fuzzy Bee's Fuzz Bombs, on pop
  - Fuzzy Coat passive: chance to pollinate 5 surrounding flowers while gathering, 9 if gifted
  - Pollen Haze: up to 30 flowers per second for 30 s; bomb tokens auto-collect and can pollinate
  - Diamond Mask's Diamond Drain: 10 blue flowers, +3 per blue bee
  - Guiding Star: 15 flowers, +1 per gifted bee type, every 15 s
  - Beequips: Poinsettia 11–20% chance per gather, Lei 20–50%, Rose Headband 10–20%
- **It is shared and visible.** Other players' Fuzzy Bees pollinate fields everyone can use. The Spark Staff, which takes whole flowers, becomes very strong "in fields pollinated by other players' Fuzzy Bees". [wiki] Pollinated flowers burst flower particles. [wiki]

### 1.4 What makes a tile special (things living on tiles)
- **Leaves:** a tile emits green leaf particles. Collect pollen on it, it rustles, and it pops one item. Drops are field-themed: blueberries in blue fields, treats in Dandelion, glue rarely, glitter extremely rarely, stickers, or an **aphid** mob. The aphid chance rises the longer a field has been inactive. Mountain Top leaves are rare and always aphid, sticker or rare berries and Smoothie. [wiki]
- **Sparkles:**
  - Patches of 13 sparkling tiles. Collect enough pollen there and a token drops: honey, field treats, Moon Charm, rarely Ticket, Royal Jelly, Neonberry, Star Jelly or Glitter. It lasts 10 s, and anyone can collect it. [wiki]
  - Made by the giant **faces** on the big Sunflower, Pineapple and Pumpkin. These come alive and blow 3–5 bubbles of sparkles, each location about every 45 min. The Blue HQ's giant Bubble Wand does the same on Dandelion, Mushroom, Blue Flower and Clover. Night fireflies leave 1×1 sparkles. [wiki]
- **Goo** (purple or teal puddles) is covered in §5.
- **Marks** are glowing circles on the field from bee tokens. See §3.6.
- **Sprinkler rings, cloud shadows, balloon shadows** (5-tile radius) and **flame tiles** are all spatial overlays on the tile grid.

### 1.5 Why fields look different
- Each field has its own **colour ratio** (Spider is 100% white; Mountain Top is red/blue only, with no white) and **size ratio** (starter fields are 85–90% single; 35-bee fields are 100% triple). [wiki]
- The scenery is themed per field: giant sunflowers, mushrooms, bamboo, pineapples, a tree stump with a snail circling it, cacti, pumpkins, pine trees, roses, a mountain top with an egg nest, peppers, coconut palms.
- The visible flower decal changes with tier: single, double and triple heads, a large bloom, a star. The tile shows its depletion by **sinking or shrinking as its pollen is taken**. [unverified as to exact rendering] Players read "fresh" versus "mown" ground at a glance. A tool pattern leaves a visible *footprint* of short flowers behind the player. This is one of the most important feedback channels in the game.

---

## 2. Fields

### 2.1 Master table [wiki]
Colour and size columns are the generator weights from each field's `FieldTable`. "Bee gate" is the number of bees needed to enter.

| Field | Gate | Size (flowers) | Colour W/R/B | Size S/D/T | Mob | Field Booster boost | Nectar | Badge reward (Cadet → Grandmaster) |
|---|---|---|---|---|---|---|---|---|
| Sunflower | 0 | 20×33 = 660 | .70/.15/.15 | .9/.1/0 | none | +300% | Satisfying | +10→50% Capacity |
| Dandelion | 0 | 36×18 = 648 | .85/.05/.10 | .85/.15/0 | none | +300% | Comforting | +3→15% Honey at Hive |
| Mushroom | 0 | 32×23 = 736 | .30/.70/0 | .9/.1/0 | Ladybug L1 | +300% (Red Booster) | Motivating | +3→15% Instant Red Conv |
| Blue Flower | 0 | 43×17 = 731 | .30/0/.70 | .9/.1/0 | Rhino Beetle L1 | +300% (Blue Booster) | Refreshing | +3→15% Instant Blue Conv |
| Clover | 0 | 29×26 = 754 | ⅓/⅓/⅓ | .5/.5/0 | Ladybug + Rhino | +200% | Invigorating | +10→50% Loot Luck |
| Strawberry | 5 | 22×26 = 572 | .25/.75/0 | .2/.75/.05 | 2 Ladybugs L2/L3 | +100% (Red) | Refreshing | +5→25% Red Pollen |
| Spider | 5 | 28×26 = 728 | 1/0/0 | .1/.8/.1 | Spider | +200% | Motivating | +10→30% White Pollen |
| Bamboo | 5 | 39×18 = 702 | .25/0/.75 | .2/.75/.05 | 2 Rhinos L2/L3 | +100% (Blue) | Comforting | +5→25% Blue Pollen |
| Pineapple Patch | 10 | 33×23 = 759 (largest) | .90/.05/.05 | .2/.5/.3 | Mantis L4 + Rhino L5 | +200% | Satisfying | +3→15% Instant White Conv |
| Stump | 10 | 563 | .20/.075/.85 (weights) | 0/0/1 | Stump Snail | +100% (Blue; only while the snail is on respawn) | Motivating | +5→25% Tool Pollen |
| Cactus | 15 | 33×18 = 594 | .05/⅓/⅓ | 0/.5/.5 | Werewolf | +100% | Invigorating | +1→5% Instant Conversion |
| Pumpkin Patch | 15 | 33×17 = 561 | .6/.2/.2 | 0/.3/.7 | Werewolf | +200% | Satisfying | ×1.2→×2.0 Convert Rate at Hive |
| Pine Tree Forest | 15 | 31×23 = 713 | .15/0/.85 | .05/.45/.5 | 2 Mantises + Werewolf | +100% (Blue) | Comforting | +5→25% Blue Field Capacity |
| Rose | 15 | 31×20 = 620 | .15/.85/0 | .05/.45/.5 | 2 Scorpions L5/L6 | +100% (Red) | Motivating | +5→25% Red Field Capacity |
| Ant Field | 20 (Ant Challenge only) | 32×12 = 384 | mixed | 1/0/0 | waves of ants | cannot be boosted | (none in practice) | none |
| Hub Field | 20 (Hive Hub) | 697 | ⅓/⅓/⅓ | .25/.5/.25 | none | no booster | Comforting | +2→10% Instant Gifted Bee Conv |
| Mountain Top | 25 | 24×28 = 672 | 0/½/½ | 0/0/1 | Mondo Chick (hourly) | none (items or codes only) | Invigorating | +1→5% Gifted Bee Pollen (GM needs 1 quadrillion pollen) |
| Pepper Patch | 35 | 27×21 = 567 | .15/.85/0 | 0/0/1 | none | +100% (Red, needs 35 bees) | Invigorating | +5→25% Flame Pollen (Cadet 50M, GM 1T) |
| Coconut | 35 | 30×21 = 630 | .85/.08/.04 | 0/0/1 | Coconut Crab | Coconut Dispenser only | Refreshing | ×1.04→×1.20 White Pollen (Cadet 50M, GM 1T) |

**Badge thresholds:**
- Normal fields: Cadet 250k pollen, Hotshot 2.5M, Ace 25M, Master 250M, Grandmaster 5B. [wiki]
- Higher fields have higher thresholds (Hub 10M→100B, Mountain Top 100M→1Q).
- Each tier gives tickets and **a permanent stat tied to that field's identity**. Higher tiers overwrite lower ones. [wiki] This is the main reason a player spends hundreds of hours in *every* field rather than only the best one: **each field's lifetime pollen counter is its own progression bar with its own permanent reward.**

### 2.2 Field drops (items from gathering) [wiki]
Fields spawn **tokens while you gather**: honey tokens, field treats, boost tokens and rare materials. Exact odds are on the wiki only for the four starter fields:

| Field | Drops while gathering (per drop roll) |
|---|---|
| Sunflower | Sunflower Seed 1/5 · Oil 1/6,000 · Magic Bean 1/40,000 (also ticket, red/blue boost) |
| Dandelion | Treat 1/5 · Glue 1/10,000 · Magic Bean 1/17,000 · Glitter 1/20,000 |
| Mushroom | Strawberry 1/12 · Treat 1/20 · Bitterberry 1/2,500 · Red Extract 1/7,500 · Royal Jelly 1/20,000 · Magic Bean 1/50,000 (also ticket, red boost, honey) |
| Blue Flower | Blueberry 1/8 · Blue Extract 1/7,500 · Neonberry 1/9,000 · Magic Bean 1/50,000 (also honey, ticket, blue boost) |

**Other fields (lists only, no odds):**
- Strawberry: honey, strawberry, red boost, red extract, bitterberry, ticket, royal jelly
- Spider: bitterberry, treat, honey, ticket, enzyme, magic bean
- Bamboo: blueberry etc.
- Pineapple: honey, **pineapple**, bitterberry, neonberry, enzyme, ticket, magic bean, glue, glitter
- Stump: honey, boosts, treat, **gumdrop**, glue, magic bean, ticket, blue extract
- Cactus: honey, treat, strawberry, blueberry, ticket, magic bean, bitterberry, **stinger**
- Pumpkin: honey, treat, ticket, magic bean, glue
- Pine Tree: honey, blueberry, ticket, blue extract, magic bean, neonberry
- Rose: honey, strawberry, red boost, red extract, bitterberry, magic bean
- Mountain Top: boosts, honey, magic bean, ticket, bitterberry, neonberry. It is the only field that drops no treats.
- Pepper: strawberry, bitterberry, royal jelly, red extract, ticket, magic bean
- Coconut: honey, treats, **coconuts**, **tropical drinks**, ticket, magic bean
- Hub: blueberry, honey, pineapple, strawberry, sunflower seed, treat, magic bean

- The wiki does not say what the "per drop roll" is: per token spawn event, not per swing. [unverified]
- Boost tokens dropped by flowers look like bee boost tokens but don't sparkle gold, last longer, and don't count for ability-token quests. [wiki]
- **Design point:** each field is the **farm for a specific bee treat or crafting material**, so "which field?" is partly "what do I need to craft or feed next?" Strawberries feed red bees (double bond, and a gifting chance), blueberries feed blue bees, sunflower seeds feed Basic Bees and pineapples feed others. Sprouts multiply this: a sprout in a red field gives 4× strawberries, blue 6× blueberries, Sunflower 7× seeds, Pineapple 7× pineapples. [wiki]
- **Hidden one-off tokens on the map.** Examples: a 5-pineapple token behind a pineapple, a 3-ticket token on top of the giant pineapple, a glue token behind another, a 10-coconut token under a palm. These reward exploring the scenery around fields. [wiki]

### 2.3 How players choose a field (the decision set)
1. **Gate access.** Bee count unlocks zones: 0, 5, 10, 15, 25 (Lion gate, Mountain Top), 35 (Windy gate, Pepper and Coconut). The total progression is "more bees → better fields". Later fields are 100% triple flowers: 3× pollen per hit versus starter singles. [wiki]
2. **Hive colour.** A red hive farms red fields (+50% bee bonus, Scythe ×2, red bombs only hit red); blue likewise; a white or mixed hive goes to Pineapple, Coconut, Spider or Sunflower.
3. **Active boosts.** A 15-minute field boost (§2.4) pulls you to that field. Field winds (30 min) do the same.
4. **Quests.** Black Bear's quests are all "collect N pollen from field X". Brown Bear gives random field/colour quests. Many quests name a field or colour. [wiki]
5. **Badges.** Each field's lifetime counter gives a field-specific permanent stat.
6. **Materials.** Which treat or material you need (table above).
7. **Nectar.** Planters must be put in a field of the nectar type you want. Each field grants one of five nectars.
8. **Mob timers.** Mobs guard fields and respawn. Killing them drops loot. Bees prioritise mobs (Stump Snail: bees attack it instead of gathering).
9. **Bee preferences.** Bees "like" and "dislike" fields (Basic likes Sunflower, Clover and Mountain Top; Looker dislikes Sunflower). The wiki lists them per field and bee, but the mechanical effect isn't given there. [unverified: bond/mood flavour]
10. **Server events.** Sprouts, puffshrooms, Windy Bee clouds, meteors and fireflies appear in specific fields and pull everyone there (§6).
11. **Your own setup.** Sprinklers, planters and marks are already in a field, so you stay.

### 2.4 Field boosts, stacking, winds [wiki]
**Field Boost:**
- A stacking buff: **+100% pollen from that field per stack, cap +400% (×4... i.e. up to 5× total pollen)**. It lasts **15 min regardless of source**, and every stack refreshes it.
- The cap history shows Onett tuning this lever constantly: ×10, then ×5, then ×3, then ×4.
- A boosted field **gives off white sparkles**, so other players can see it.
- Applies to "pollen gained, from all sources" in that field: tool, bees, bombs and so on.

**Sources:**
- **Field Booster** (white/mixed, behind the 25-bee gate, needs 20 bee types, 45-min cooldown). Picks a random white or mixed field. Boost size is **inversely proportional to how good the field is**: Sunflower and Dandelion +300%; Spider, Clover, Pineapple and Pumpkin +200%; Cactus +100%. This is a deliberate catch-up mechanism that keeps the beginner fields relevant to veterans.
- **Red Field Booster:** Mushroom +300%, Strawberry/Rose/Pepper +100%.
- **Blue Field Booster:** Blue Flower +300%, Bamboo/Pine/Stump +100%.
- **Glitter:** +100% to the field you're standing in, 15 min. Cooldown 15 min 5 s, so you can't double-stack it alone. Also +25% growth to a planter in that field.
- **Field Dice:** +100% to a random accessible field. **Smooth Dice:** +200% to 2 random fields. **Loaded Dice:** +300% to 3 random fields, biased toward your current field: 25% chance the first pick is yours, +25% per consecutive use, up to 100%; the bias resets if you leave the field. A new dice roll *replaces* the previous dice boost.
- **Coconut Dispenser:** boosts the Coconut Field only.
- Presents to bears at Beesmas, and codes.

**Field Winds** (from donating to the Wind Shrine, or codes):
- A separate stacking buff per field. Each stack gives +field pollen (+25% for starter fields, +20% mid, +15% Bamboo/Strawberry/Pine/Rose/Cactus, +10% Stump/Mountain/Pepper/Coconut) and **instant conversion for that field**: base 20% plus 5% per stack (the Field Winds page says base 25% plus 3%; pages disagree).
- Cap ×13–15. Lasts 30 min and refreshes on each application.
- Donated items bias which field: pineapples tend to give Pineapple winds, blueberries Blue Flower, and so on.
- Receiving winds also spawns a 5-min rain cloud.

**Shell Amulet, Moon Amulet:** a permanent extra % on specific fields' boosts.

**Design point:** the boost is *field-scoped and time-limited*, which turns "where should I be for the next 15 minutes" into a real decision. Combined with travel time and bag size it creates the "squeeze one more bag in before it expires" tension. Instant Converters exist for exactly this; their 15-min cooldown deliberately matches the boost length. [wiki]

---

## 3. Gathering mechanics

### 3.1 The tool swing
- **Hold to auto-swing** (hold mouse, or hold the screen on mobile). [wiki] The player never clicks per swing at scale; the skill is **positioning and movement**.
- Each swing takes `collectbase × tier multiplier × colour multiplier` from **every tile in its pattern**, then applies the player's multipliers (Tool Pollen, colour pollen, field boost, marks, crit).
- **Glue:** ×1.25 Tool Pollen for 10 min. **Purple Potion:** ×1.3 Tool Pollen, ×1.5 red/blue, ×1.25 capacity and convert for 15 min. [wiki]

### 3.2 All tools: pattern, numbers, behaviour [wiki]
| Tool | Cost | Pattern (tiles) | Base/tile | Swing | Base pollen/s | Colour | Special behaviour |
|---|---|---|---|---|---|---|---|
| Scooper | free | Line of 2 in front | 2 | 0.8 s | 5 | – | – |
| Rake | 800 | Line of 3 | 2 | 0.7 s | 8.57 | – | – |
| Clippers | 2,200 | Single tile | 9 | 0.6 s | 15 | – | Also cuts vines (parkour secret) |
| Magnet | 5,500 | Square of 9 around you | 2 | 0.8 s | 22.5 | – | First tool Onett made |
| Vacuum | 14,000 | 13 surrounding (diamond) | 2 | 0.8 s | 32.5 | – | – |
| Super-Scooper | 40,000 | Line of 5 | 4 | 0.5 s | 40 | – | – |
| Pulsar | 125,000 | 29 surrounding | 2 | 1.0 s | 58 | – | – |
| Electro-Magnet | 300,000 | Square of 9 | 4 | 0.5 s | 72 | – | – |
| Scissors | 850,000 | Single tile | takes **all** of the flower | 0.5 s | 60/90/120/150/180 by tier | – | Best on big flowers, wasted on mown ground |
| Honey Dipper | 1.5M | 49 surrounding | 2 | 0.9 s | 108.9 | – | – |
| Scythe | 3.5M (Red HQ) | Line of 7 | 7 | 0.47 s (fastest) | 139 (208.5 on red) | ×2 red | **Every 20th swing spawns a flame**: the only tool that damages mobs |
| Bubble Wand | 3.5M (Blue HQ) | Ring of 16 | 6 | 0.8 s | 160 (240 on blue) | ×2 blue | **Every 10th swing spawns a bubble** somewhere on the field |
| Sticker-Seeker | ? | ? | ? | 1.0 s | ? | – | Newest tool; finds stickers (not fetched) |
| Golden Rake | 20M (Mountain Top) | 4 lines × 4 tiles = 16 | 7 | 0.75 s | 149 (239 incl. supercharge) | – | **Every 5th scoop is supercharged: 4 lines × 12 tiles**, a long sweeping rake. Turning at the moment of the supercharge rakes sideways |
| Spark Staff | 60M | The **3 fullest flowers** within range 81 | all of each, ×1.2 | 0.5 s | 216 (single) up to 648 (star) | ×1.2 all | Only tool that works in mid-air; makes a zap sound every use; auto-targets the best tiles |
| Porcelain Dipper | 150M | 49 surrounding | 3 | 0.7 s | 245 (315 white) | ×1.5 white | **Every 10th swing: a giant dipper rises and a pillar of light collects "lots" from 29 tiles** (5×5 around you plus 4 tiles 3 out in each direction). Glows during Honeystorm |
| Petal Wand | 1.5B + Spirit Petal + 10 Star Jelly + 25 Glitter + 75 Enzymes | "Flower" shape, 37 tiles | 6, ×2 all | 0.7 s | 634 | ×2 all | **Every 3rd swing fires a Petal Shuriken** that flies through your bees. Each bee touched **instantly converts 10,000 + 6% of its convert amount, +6% per field-boost stack**. Pitch rises with each consecutive bee hit. Pops bubbles and fuzz bombs, damages blooms |
| Tide Popper | 2.5T + 1,500 Blue Extract + … (needs 250 Bucko quests) | Spike, 22 tiles | 5 (red 5, white 6, blue 12.5) | 1.0 s | – | ×2.5 blue, ×1.2 white | **Every 3rd swing a wave** collects pollen, pops bubbles and converts bees it hits. Each popped bubble gives **Tide Power** (2 for golden bubbles), which raises swing speed and wave size. At 495 stacks every swing is a big wave; at **500 stacks it becomes Tidal Surge**: 10 s of ×2.5 decaying to ×1.5 swing speed, every swing a tidal wave, extended by popping bubbles. Surge gives **Tide Blessing** (stacks up to 4 h, up to ×1.2 blue pollen, token honey, hive convert, bee and tool pollen). Waves that hit your **balloons** convert up to 8% of convert total into honey tokens ×2.5 |
| Dark Scythe | 2.5T + 1,500 Red Extract + … (needs 250 Riley quests) | Crescent, 30–36 tiles depending on facing | 13 | 0.5 s | 871 | – | Sweeping a **flame** turns it into a **Dark Flame**, resetting its life and re-applying Flame Fuel. Each Dark Flame gives a **Dark Heat** stack: +10% Instant Red Ability Conversion and ×1.05 Super-Crit Power, +0.05 per additional dark flame, cap ×6 SC power and 109%. Dark flames collect from 13 tiles, deal +50% damage and grow Scorching Stars 33% more. The trail pops bubbles. Design: "tend a violent field of violet fire" |
| Gummyballer | 10T + 1,500 Glue + 2,000 Gumdrops + … | Ball, 29 tiles | 9, ×2.5 all | 1.0 s | 652.5 | ×2.5 all | **The only tool that removes goo.** Absorbing goo gives Gummyball stacks (fresher goo gives more; 12 s, max 1,000). The ball on the tool visibly grows. At 1,000 stacks, **or when you swing in mid-air (jump)**, it **launches a Gummyball** that bounces off the field borders. The ball leaves a goo trail, collects pollen, grabs tokens and pops bubbles. Gummyball Combo: +2 per wall hit, +1 per ability token, +3 per honey token, +8 per mark, +30 per precise mark; up to ×11 goo and ×1.1 white. **Players align the ball perpendicular to a narrow field's border so it ping-pongs through their marks**; the wall-hit sound rises in pitch and speed |

**Observations on tool design [derived]:**
- **Every tool is a shape stamped on the tile grid.** Progression goes line → square → ring → big circle → special shapes (flower, crescent, spike). Shape matters because flowers deplete: a line rewards **walking forward through fresh ground**, a big circle rewards **standing still** in a regrowing spot, and "3 fullest" (Spark Staff) or single-tile tools reward **finding the tallest flowers**.
- **The expensive tools add a periodic "beat":** every 3rd, 5th, 10th or 20th swing does something big (flame, bubble, light pillar, supercharged rake, shuriken, wave). That gives the hold-to-swing loop a rhythm and a payoff you anticipate.
- **The endgame tools each own one sub-system and build a stacking meter inside it:** Tide Popper with bubbles and balloons, Dark Scythe with flames, Gummyballer with goo, marks and tokens. You **build stacks by playing in the right style**, then they **pay off in an active burst** (Tidal Surge, Gummyball launch). These are mini-games layered on gathering.
- **Coloured tools commit you to a field colour.** Scythe means red fields, Bubble Wand blue. The mid-game pair (3.5M each) and the endgame pair (2.5T each) mirror each other across red and blue, with a white counterpart (Porcelain, then Gummyballer).

### 3.3 Bees gathering
- **Bees fly to flowers near the player** and gather on their own. Example: Basic Bee collects 10 pollen per 4 s (2.5/s at ×1), speed 14, energy 20. Windy Bee collects 10 per 3 s. [wiki]
- **Bees are most of your pollen.** 25–50 bees gathering simultaneously far outweigh the tool after the early game. [derived] Higher bee level means more collected and converted, and more energy. When energy runs out a bee sleeps in the hive. [wiki]
- **Bees spawn ability tokens while gathering.** A bee pauses after moving and "attempts" each ability: there is a use cooldown, an attempt cooldown and a success rate. [wiki] Examples:
  - Boost: 4.5 s, 4.5 s, 33% (about 1 per 13.5 s per bee); token lasts 4 s
  - Haste: about 1 per 13.5 s; lasts 4 s
  - Melody: 1 per 75 s; lasts 8 s
  - Baby Love: 1 per 100 s
  - Inspire: 1 per 555 s; lasts 8 s
- **You must walk onto tokens to collect them.** They are client-side (you only see your own), and bee tokens sparkle gold. **This makes the player constantly weave around the field picking up tokens.** That is the main source of movement while gathering. [wiki]
- **A bee spins and emits white sparkles before producing a token, and green sparkles before a critical gather.** [wiki] These are tells you can read.

### 3.4 Gather-time tokens and buffs that change collection [wiki unless noted]
- **Bombs** (Buzz, Red, Blue; normal 13 tiles, "+" 29 tiles):
  - Buzz takes 7 from any colour; Red and Blue take 10 from their colour only. +10% per bee level.
  - Bomb Combo buff raises Bomb Power.
  - Red/Blue Bomb Sync lets them hit white too.
  - With Pollen Haze active they auto-collect and pollinate.
- **Boost tokens:** Red/Blue/White Boost raise that colour's pollen. Windy's White Boost is ×1.2 white per stack, up to 10 stacks, 15 s. [wiki for White Boost; Red/Blue analogous: unverified exact numbers]
- **Haste:** movement speed per stack; consumed by Windy's Tornado. [values unverified: about +10% per stack, 10 stacks]
- **Focus:** +3% crit chance per token, cap +30%.
- **Melody:** +100% crit power.
- **Precise Mark:** +7% crit and +7% super-crit chance per token, cap 21%.
- **Baby Love:** more pollen and loot luck.
- **Inspire** (gifted bees only): more pollen. Its sound pitches up with stacks.
- **Marks:**
  - Pollen Mark: more pollen inside its circle. Honey Mark: instant conversion inside its circle.
  - Mark lasts 7 s + 0.2 s per level, radius 14 studs. Mark+ lasts 8 s + 0.25 s per level, radius 18 studs.
  - **Overlapping marks link**: standing in one activates all linked marks.
  - **The player is pulled to stand inside circles placed at random on the field.** [wiki]
- **Token Link:** collects all your other ability tokens on the field, plus 25 + 10×level honey each.
- **Target Practice** (Precise Bee): three targets projected across the field. Walking over them activates them for Focus and Precise Mark. **Literally a "run this path" mini-objective.** [wiki]
- **Bubbles:** 4 s on the tile, then pop. A pop collects 4 red, 6 white or 8 blue from 29 tiles (+15% per gifted blue bee type, +5% per bee level) and **regrows nearby flowers to full**. Pop sound pitch rises with quick successive pops. Other players can pop your bubbles, and the pollen still goes to you. Golden bubbles (from gold balloons) give ×1.5 and a 25% chance of a honey token. [wiki]
- **Flames:** last 4 s. Each second they collect 5 red, 3 white or 2 blue from 9 tiles, damage mobs, and give **Flame Heat**: ×1.2 rising to ×2 Red Pollen and +5% rising to +25% bee attack as you stand among flames (max 20 s). Fire Bee 35% chance per gather (50% gifted); Demon Bee 65% (85%). [wiki]
- **Goo:** see §5.

### 3.5 Critical hits and super-crits [wiki]
- **Critical hit:** a ×2 base multiplier on that collection, raised by Critical Power. Chance comes from Focus (to +30%), guards, beequips, amulets and buffs; power from Melody (+100%), guards (Cobalt +100%), Battle badges (+100%) and others.
- **Shown as a shaking, colour-changing pollen number.** Bees glint green before a crit.
- **Super-Crit:** a further roll *when you crit*. It **doubles the pollen again and instantly converts it**, and shows as a purple number. Chance from Precise Mark (+21%), Pink Shades, gifted Precise, Smoothie. Power from Dark Heat (up to ×6) and others.
- **Effect:** every swing number is a little lottery; big purple numbers are the jackpot.

### 3.6 Player stat stack (how it composes)
Pollen per hit ≈ base × tier × colour-tool multiplier × (1 + colour pollen %) × Tool Pollen × field boost (up to ×5) × field winds × marks/Inspire/Baby Love/Cloud/Balloon Aura (×1.02/stack to ×1.2) × crit (×2+, super-crit ×2 more and auto-converted). [derived: the wiki lists all these as multipliers; exact additive versus multiplicative grouping is not documented]

### 3.7 Movement Collection [wiki]
- Walking over flowers collects pollen and goo.
- Boots: Basic +2, Hiking +6, Beekeeper's +10, Coconut Clogs +14, Gummy +16. Moon Amulet up to +3. **Max 19.**
- Not shown in the stat page.
- **Design point:** it rewards the token-chasing movement you're already doing, so moving is never "wasted" gathering time.

### 3.8 Capacity (the bag) [wiki]
- **Bags:**
  - Pouch 200
  - Jar 750 (650 honey)
  - Backpack 3,500 (5.5k)
  - Canister 10k (+30% convert)
  - Mega-Jug 25k (+40%)
  - Compressor 50k (+55%)
  - Elite Barrel 125k (+70%)
  - Port-O-Hive 250k (+100% convert, +5% IC)
  - Red/Blue Port-O-Hive 400k (+150%, +10% colour IC and colour pollen)
  - Porcelain 600k (+250%)
  - Coconut Canister 1M (×1.25 capacity, +400% convert, …)
- **Belts** +5k to +350k (up to +75% capacity); **guards** +5k to +250k; **badges** (Sunflower to +50%, Quest to ×2.25); Balloon Blessing up to ×4.
- **The bag doubles as a convert-rate item.** Bigger bags carry +% convert rate, so upgrading the bag speeds the hive end of the loop too.
- **Full bag:** a red notification, "Pollen container full. Go to your hive to make honey." Gathering stops counting (except instant-converted portions).

### 3.9 Instant conversion (turning the bag into a sieve) [wiki]
- **What it does:** a % of pollen converts to honey the moment it is collected. "This effectively makes the player's bag bigger."
- **8 kinds:** colour, field (winds), regular, goo, flame, bomb, unique, tool/bee-gather.
- **Applied sequentially.** Each type converts its % of what's *left*: 50% four times gives 93.75%. "Unique" sources are each applied independently.
- **Regular IC sources:** Enzymes +10%, Tropical Drink +10%, Super Smoothie +20% (replaces those), Cactus badge +5%, Port-O-Hive bags, amulets, Festive Blessing +100%. Max about 157%.
- **Colour IC:** badges (Mushroom/Blue Flower up to 15%), gifted Crimson/Cobalt, Demon and Diamond masks.
- **Super-crits always convert.**
- **Design point:** **late game is about never walking home.** Stacking IC, plus Honeysuckle (auto-converts some when the bag is full, 30 s cooldown) and Micro-Converters, keeps you in the field. The hive walk is an early and mid-game rhythm that gets softened, not removed. You still go home for the hive balloon and Balloon Blessing.

---

## 4. Converting

### 4.1 At the hive [wiki + derived]
- **The hive** is 25 slots, expandable to 50 by buying slots. A server has 6 hives. [wiki]
- **To convert:** walk to your hive and stand on the pad in front of it ("Make Honey" prompt). **Bees fly from their slots to you, take pollen, fly back to their slot and turn it into honey.** You watch your swarm stream back and forth and the bag meter drain.
- **The conversion stops if you step off the pad** (slightly leaving is fine), or if you jump with over 20 jump power. "Moving closer to the hive will cause bees to convert honey faster as they will not need to fly as far." [wiki] **Conversion is physical:** bee flight time is part of the rate.
- **Per-bee convert rate:** e.g. Basic Bee "makes 80 honey in 4 seconds" (20/s); Windy Bee 180 per 2 s. Rates rise with bee level. [wiki]
- **Multipliers:**
  - Convert Rate: bags +30–400%; Honey badges ×1.3 → ×2.5; Comforting/Motivating/Invigorating nectar; Enzymes
  - Convert Rate at Hive: Pumpkin badges ×1.2 → ×2.0; Coconut Canister ×1.5; nectars
  - Honey at Hive: Dandelion badges +15%; Satisfying nectar; Balloon Blessing up to ×2.5
  - Honey Per Pollen: starts at 100%; Moon Amulet +2–8%; Gummy +5%; Goo badges +10%; each nectar ×1.01–1.05
  - "There is currently no convert rate cap." [wiki]
- **Whirligig:** teleports you and your bees home and briefly boosts convert rate. 3-min cooldown, cap 100. [wiki]

### 4.2 Shortcut converters [wiki]
| Converter | How it works | Limits |
|---|---|---|
| Instant Converter (3 machines: start, 10-bee, 25-bee) | Converts the whole bag instantly; Honey Per Pollen applies | 1 Ticket, 15-min cooldown (= boost length) |
| Micro-Converter (item) | Whole bag instantly, anywhere; ignores convert rate, uses HPP | 5 s cooldown, carry cap 15; drops from mobs, quests |
| Coconut (item) | A big green circle appears on the field; **catch the falling coconut**. It converts up to 100% of your *total hive convert amount* from the bag into a **ring of 10 honey tokens** (×Honey from Tokens). It also collects pollen and damages mobs | 10 s cooldown, cap 500; auto toggle. Coconut Field, Crab, dispenser |
| Honeysuckle | Auto-fires when the bag is full; bees instantly convert *some* pollen | 30 s cooldown; not hotbar-able |
| Petal Wand shuriken, Tide Popper wave | Converts as it passes through bees | Tool-bound |
| Flame Fuel (Gifted Spicy) | Flames instantly convert 50k + 10% of hive convert total (+5% per field-boost stack) | – |
| Planter harvest | Pollen beyond capacity is instantly converted | – |

### 4.3 Balloons and Balloon Blessing [wiki]
- **Field balloons:**
  - Pink/red/white/black come from mob drops and quests; blue and gold come from Buoyant Bee.
  - They float over the field and cast a **5-tile shadow**. Pollen collected from shadowed flowers goes into the balloon (to whichever balloon holds the least).
  - Capacity: pink ×1 your capacity, red ×5, white ×10, black ×25, blue ×1/6.
  - Each returns to the hive when full or when its timer ends (3–5 min; blue 20 s + 2 s per level).
  - Pink ×2 boost, black ×4.
  - Standing under any balloon gives **Balloon Aura**: ×1.02 pollen and +2% token honey per balloon, cap ×1.2.
- **Hive Balloon:**
  - Balloons arriving at the hive merge into one big hive balloon that **waits to be converted**. When you next convert, the bees do your bag first, then the balloon.
  - Fully converting it grants **Balloon Blessing**, scaled by the balloon's size. Max ×100 stacks needs 10 trillion pollen in the balloon and gives **×4 capacity and ×2.5 honey at hive**. A smaller balloon only refreshes the timer.
  - **Shrinkage:** the balloon deflates over time relative to your capacity. Slowest is 20%/hour; fastest is 99.99% in 10 min if it holds over 100× your capacity.
  - **Design point:** it is a "bank" that builds while you gather, asks you to come home to cash in, and punishes leaving it too long.
- **Gold balloons** turn bubbles they pass over into golden bubbles.
- **Surprise Party:** all balloons spray random ability tokens for a few seconds.
- **Tide Popper waves, Gifted Frogs and Windy's Tornado** can convert pollen *inside* balloons into honey tokens on the field.

### 4.4 The bag → walk → convert rhythm, with rough timings
All rows [derived from wiki rates; walk times unverified estimates].

| Stage | Setup | Gather rate (approx.) | Time to fill bag | Convert | Notes |
|---|---|---|---|---|---|
| Minute 1 | Scooper, Pouch (200), 1–2 Basic bees, Sunflower (singles) | tool 5/s + bees about 2.5–5/s = **about 7–10/s** | **about 20–30 s** | 2 bees × 20/s = 40/s, so **about 5 s** plus bee flights | Walk to hive is very short; starter fields border the hives. **Many trips per minute; every trip buys something** (Jar 650, Rake 800) |
| Early (5–10 bees) | Rake/Magnet, Jar or Backpack (3.5k), Strawberry/Spider/Bamboo (doubles) | about 50–100/s | **about 40–70 s** | 10 bees × about 20/s, so **about 15–20 s** | First gate field; double flowers double everything |
| Mid (15–25 bees) | Vacuum → Electro-Magnet/Honey Dipper, Canister→Elite Barrel (10k–125k) | hundreds to thousands per second | **about 1–2 min** | Convert gets bag bonuses +30–70%; **about 20–60 s** | Field boosts start to matter; walk from the 15-bee zone is longer (about 15–25 s) [unverified] |
| Late (25–35 bees) | Scythe/Bubble Wand → Porcelain/Petal Wand, Port-O-Hive (250k–600k), sprinklers, IC 30–60% | 10k–100k+/s | **1–3 min**; IC stretches it | Whirligig or walk; Instant Converter during boosts | Bag is stretched by IC; trips planned around boost timers |
| Endgame (40–50 bees) | Dark Scythe/Tide Popper/Gummyballer, Coconut Canister (1M × multipliers), IC 100%+, Honeysuckle, coconuts | millions per second | bag effectively doesn't fill | Hive trips mainly to **cash the hive balloon for Balloon Blessing**, and for planters and nectar | Loop shifts from "walk home" to "stay and build stacks" |

**Ratio to note [derived]:** in the early game, filling the bag (about 20–60 s), walking (about 5–20 s each way) and converting (about 5–20 s) are of **similar magnitude**. The hive trip is a real, rhythmic break, not a chore that dwarfs gathering. Each upgrade then shifts the ratio: bigger bag means longer gathering, and the bag's convert bonus plus more bees keeps the conversion from growing as fast.

---

## 5. Goo, gumdrops, nectar, planters (field-scoped economies)

- **Goo** [wiki]:
  - Puddles on tiles. Collecting pollen from gooed tiles gives **bonus honey = p·√(f/200)**, where p is pollen from the puddle and f its size in flowers. Bigger puddles are worth disproportionately more: 500k pollen from an 80-flower puddle gives about 316k bonus.
  - Goo is not used up by collecting, only by fading or the Gummyballer.
  - Gumdrops (item, auto every 2 s) drop blobs that splat goo, giving +40% bonus honey.
  - Sources: Gummy Bee Glob and Gumdrop Barrage; Gummy Mask's Gummy Morph (gooes the whole field).
  - The Gummy Bear cannon periodically bombards fields with gumdrops, announced to the server.
  - Goo is pink or teal per tile (cosmetic).
- **Nectar (from planters)** [wiki]:
  - Five types, each tied to fields:
    - **Comforting** (Dandelion, Bamboo, Pine): colourless bee convert, blue pollen, hive convert
    - **Motivating** (Mushroom, Spider, Stump, Rose): convert, pollen, ability rate
    - **Satisfying** (Sunflower, Pineapple, Pumpkin): red convert, white pollen, honey at hive
    - **Refreshing** (Blue Flower, Strawberry, Coconut): blue convert, red pollen, unique IC 5–20%
    - **Invigorating** (Clover, Cactus, Mountain, Pepper): convert, red pollen, bee attack
  - Each also gives ×1.01–1.05 Honey Per Pollen.
  - Lasts up to 24 h. Strength = min + (max − min)·(t/86400)^0.7, so keeping a nectar topped up is a daily habit.
- **Planters** [wiki]:
  - Up to 3 active, one per field. They grow while you play, faster with glitter (+25%), clouds (+8% each, max 20%) and bees sipping when you stand in that field.
  - Harvest gives nectar, items and pollen; pollen past capacity is instantly converted.
  - Harvesting **degrades the field** for planters (up to 48 h), which pushes you to rotate fields.
  - At 95% growth a planter may "smoke" and spawn a Puffshroom on harvest.
  - Field-specific bonus drops: Pine Tree gives extra whirligigs and blue extract; Coconut, Pine and Pepper give coconuts.

---

## 6. Field events (what makes the map feel alive) [wiki]

| Event | Trigger, timing | Where | What you do | Reward and pull |
|---|---|---|---|---|
| **Sprout** | Random; Magic Bean (20 tickets); Special Sprout Summoner (all 8 legendaries, 16 h); Moon Sprout 60% chance each night | Centre of a field; yellow beacon to the sky; **server-wide message** "🌱A Rare Sprout has appeared…" | Gather pollen in that field to count down its pollen meter; the sprout **visibly grows taller**; clouds also grow it | At 0 it sends out a **shockwave and scatters tokens across the field**. Requirements: Common 50k–2.5M, Rare 250k–12.5M, Epic 2.5M–125M, Legendary 10M–500M, Supreme 15M–750M (scales with field). Honey, treats, tickets, RJ, star jelly, materials; field-themed multipliers (4–7× strawberries, blueberries, seeds, pineapples). Despawns after 5 min without interaction. Rarities: Common, Rare, Epic, Legendary, Supreme, Moon, Gummy, Sticker, Festive. **Players converge and gather side by side; a shared communal goal** |
| **Puffshroom** | Guaranteed at **:15 and :45 every hour** in a random field; also from smoking planters | A mushroom with a pollen meter and a 5-min timer | Gather pollen around it to fill its meter ("damage") | Loot **per player, scaled by your contribution**; daily diminishing returns. On death it releases 0–4 spores that spawn new puffshrooms in other fields. **Levels rise when spores reach fields their ancestors haven't touched** (up to 8 generations) and unlock Rare (L5), Epic (L8), Legendary (L10), Mythic (L12). **A chain you chase across the map** |
| **Honeystorm** | Pad near Brown Bear (4 legendary types), 4 h cooldown; or random. Server message plus voice clip | All fields; golden fog | Run around grabbing honey and ticket tokens raining down | 20 s. **Bigger flowers mean more honey per token.** Tokens despawn fast. Stacks extend the duration |
| **Mythic Meteor Shower** | 3 mythic types, 22 h cooldown; Onett sometimes triggers it globally | 3 random fields, swapping 3 times over 3 min; purple fog; white boxes fall | Stand in a meteor's purple drop circle to catch it | A **line of tokens across the field**; smaller meteors give rarer loot (up to eggs, star treat). The summoner's meteors collect and convert pollen; boosts apply. Daily diminishing returns |
| **Night** | Day about 10–30 min, night **2 min 35 s** (the length of the night track) | Whole map; sky black; star flowers glow | Fireflies land in a ring in one of 6 fields; walk near each so it flies off, leaving sparkles | Clearing all 8 gives Moon Charms, rarely glitter, star jelly, Night Bell. Rogue Vicious Bee more likely; Moon Sprout 60% |
| **Sparkles from faces** | Giant sunflower, pineapple and pumpkin faces, Blue HQ wand: about every 45 min each | Those fields | Gather the 13-tile sparkle patches | Honey and treat tokens, rare goodies |
| **Wild Windy Bee** | Every 2 day/night cycles, or Wind Shrine donations | A cloud with a white trail drifting over Dandelion, Pineapple, Pumpkin, Mountain or Coconut | Find it and jump into the cloud; fight; **it flees to another field each defeat with better loot each time**; 5-min timer; server message | Rain cloud buffs, dice, materials |
| **Clouds** | Cloud vial (3 min), wind shrine (5 min), Windy Bee (1 min + 10 s per level), Wild Windy | Drift aimlessly; rain on 49 tiles | Stand under one | **Cloud Boost: +25% pollen and +10% unique IC** (×2 with gifted Windy), regrows flowers, grows sprouts. Max 6 per field |
| **Mondo Chick** | Spawns at :00 each hour on Mountain Top | – | Fight | Micro-converters and more |
| **Gummy Bear cannon** | Cycles fields | – | – | Gumdrops land and turn to goo; announced |
| **Stick Bug Challenge, Ant Challenge** | Started by a player | Jumps between fields; Ant Field waves | – | Challenge-specific |
| **Field boosts** | See §2.4 | **White sparkles over a boosted field** | – | Visible to everyone |

**Design point [derived]:** the server has a dense schedule of things you can see from far away:
- server chat announcements
- sky beacons (sprouts)
- fog colour (gold for honeystorm, purple for meteors, black for night)
- drifting clouds
- sparkling boosted fields
- spore puffs

Most are **"go to this field and gather there"**. They don't replace gathering; they **relocate it and attach a goal to it** (fill the sprout meter, fill the puffshroom meter). The core verb stays the same, but *where* and *why* change every few minutes. Rewards are mostly **tokens scattered on the ground**, so collection is physical: you run and sweep.

---

## 7. Why standing in a field stays good after hundreds of hours

The concrete moment-to-moment sources of variety and decision:

1. **Fresh versus mown ground.** Flowers visibly shrink as you take them and regrow over time. Your tool's *shape* decides how to move: a line walks forward, a circle stands still, single or fullest-target tools hunt the tallest flowers. Reading the field is a constant small decision.
2. **Tier variety in the tiles.** Single, double and triple flowers are scattered per server; pollination temporarily paints large and star flowers that glow. Standing on a cluster of big flowers is better; Spark Staff and Scissors are all about that.
3. **Colour patchwork.** Red, blue and white tiles plus coloured bees and tools mean mixed fields have better and worse spots for *your* hive.
4. **Token weaving.** Every few seconds bees drop tokens (boosts, haste, bombs, focus, melody, links, marks) that last 4–8 s. You constantly pick a path through them. Tells (bee spins and sparkles) say one is coming.
5. **Circles on the ground.** Marks (pollen and honey), linked marks, target-practice targets, sprinkler rings, balloon shadows, cloud shadows, meteor circles, flame patches, bubble clusters, goo puddles. All say "stand *here*", and they move.
6. **Periodic tool beats.** Every 3rd, 5th, 10th or 20th swing does something big. Endgame tools build visible stacking meters (Tide Power to 500, Gummyball to 1,000, Dark Heat) toward an active payoff: surge, launch, fire field.
7. **Number lottery.** Crit numbers shake; super-crits are purple and auto-convert. Sounds pitch up with consecutive pops, shuriken hits and gummy wall bounces. Combos *sound* like combos.
8. **The bag as a timer.** The meter filling sets the rhythm. Instant conversion, Honeysuckle, micro-converters and coconuts are *choices* about when and whether to break it.
9. **Coconut catching.** You trigger it, then *move under* the falling coconut to catch it; it turns your bag into a ring of tokens you then sweep up.
10. **Boost clock.** 15-minute field boosts and 30-minute winds, visible as sparkles. They decide where you are; the Instant Converter's matching 15-minute cooldown lets you squeeze in one more bag.
11. **Field identity.** Each field has a fixed colour and size mix, scenery, a mob, a nectar, a treat or material drop table, and **its own badge ladder with a unique permanent stat**. There is always a reason to visit a "worse" field: a quest, a badge, a material, a nectar, an event.
12. **Server clock events.** Puffshrooms at :15 and :45, Mondo at :00, night every 10–30 min for 2:35, sprouts, honeystorms, meteors, Windy Bee, face sparkles every about 45 min. Each relocates you and gives gathering a shared goal and a scatter of loot.
13. **Communal and shared space.** Sprouts and puffshrooms are communal meters. Other players' pollination, bubbles and boosted fields benefit you. Server messages announce rare spawns and badges.
14. **Cashing in.** The walk home and the bees streaming to your slots is a calm breather with a satisfying number rush. The hive balloon accumulates and pays out a big blessing if you come home in time.
15. **Setting up camp.** Sprinklers (within 8 flowers of your own, not of others'), planters, glitter, dice, cloud vials and gumdrops are investments you place in a field before a session. The field becomes *yours* for a while.

**Overall [derived]:** the depth is not in many systems at the HUD level. It is in **one tile grid** (colour × size × fill level) that **many different collectors hit in different shapes**, plus **things placed on the grid** (tokens, marks, puddles, bubbles, flames, shadows, sprouts) that **tell you where to stand next**. Nearly every upgrade either changes the *shape* you collect, adds a new thing that appears *on the field*, or changes *when* you must walk home.

---

## Gaps and unverified points
- **Natural flower regrowth rate** is not documented on the wiki (only "bigger flowers grow faster").
- **Exact rendering** of depletion (sink versus shrink) is not documented on the wiki; players describe flowers getting shorter.
- **Depletion in base units** (stat multipliers don't speed depletion) is inferred from the 30–90 totals versus late-game numbers.
- **Haste, Red/Blue Boost, Inspire and Baby Love buff values** are not on the fetched pages (the wiki has only token spawn timings for these).
- **Walk times** between fields and the hive are estimates.
- **What liking or disliking a field does** for a bee is not stated on the fetched pages.
- **Field Winds instant-conversion values** differ between the field pages (base 20% + 5%/stack) and the Field Winds page (base 25% + 3%/stack).
- **Drop odds** exist only for the four starter fields; the "per roll" unit is unclear.
- **The Motivating nectar row** on the wiki template lists Blue Pollen; it may be a wiki error.
