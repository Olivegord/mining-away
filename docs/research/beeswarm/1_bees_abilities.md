# Bee Swarm Simulator — bees, abilities, tokens, buffs (mechanical deep dive)

Research date: 2026-12-03. Source: the Bee Swarm Simulator Fandom wiki, read through the MediaWiki API
(`action=parse&prop=wikitext`). The most important source is **`Module:Ability Tokens/data`**, which the wiki says is
"copied directly from the game" (datamined, Dec 19 2024): it holds the real per-token UseCooldown, TryCooldown,
Success rate, token lifetime, buff duration, stack type and stat mods. Bee stats come from **`Template:Bee Stats Table`**
and each bee's own page. Mutation numbers come from **`Module:Mutation Stats/data`** (also datamined).

Pages read (≈90): Ability Tokens (+ redirects Haste, Focus, Melody, Token Link, Boost, Bomb, Buzz Bomb, Inspire, Baby Love,
Rage, Beamstorm, Tornado, Triangulate, Mark Surge, Pulse, Impale, Scratch, Tabby Love, Glob, Fetch, Puppy Love, Rain Cloud,
Summon Frog, Inflate Balloons, Surprise Party, Target Practice, Fuzz Bombs, Inferno, Bear Morph, Honey Gift),
Module:Ability Tokens/data, Template:Bee Stats Table, Bees, every bee page (Basic … Windy, 46 types + First Edition,
Rogue Vicious, Wild Windy), Buffs & Debuffs, System Page, Stats, Bond, Energy, Gifted Bee, Mutation, Module:Mutation Stats/data,
Radiation, Bitterberry, Atomic Treat, Star Treat, Royal Jelly, Hive, Hive Slot, Critical Hits, Bubble, Flame, Balloon,
Passive Abilities (incl. Guiding/Pop/Scorching/Gummy Star, Star Shower, Star Saw), Instant Conversion, Pollen, Capacity,
Honey Per Pollen, Field Boost, Bubble/Fire/Honey/Diamond/Demon/Gummy Mask, Updates (changelog), Polar Bear, etc.

Marking: **[datamined]** = from the game-data module; **[wiki]** = stated on a wiki page; **[inferred]** = my derivation
from wiki numbers; **[unverified]** = from general knowledge of the game, not confirmed on a page I read.

---

## 0. The one-paragraph model of the game

The player stands in a field of flowers. Up to 50 bees (25 slots + 25 bought) fly around the player, each one repeatedly
hovering on a flower to take pollen into the **player's bag**. Every time a bee pauses after moving it *tries* to make one of
its **ability tokens**; a token is a spinning coin that appears on the field next to the bee, visible and collectable only by
its owner, and **only the player walking over it activates it**. Tokens fade after a few seconds. Activating a token either
(a) does something to the field right now (a bomb collects pollen in a radius, a beam storm, a tornado, a triangle, a frog),
(b) puts a **mark** on the ground that boosts you while you stand inside it, or (c) gives you a **timed, stacking buff**
(Haste, Focus, Boost, Inspire, Melody…). Buffs multiply each other, so a high-level player is running a constant loop of
"walk to the next coin before it vanishes, keep 10 stacks of everything up, stand in the marks, ride the big moments".
When the bag is full the player walks to the hive and the bees fly back and forth converting pollen into honey.
New bees are exciting mainly because **they put a new kind of object on the field** that changes where you walk.

---

## 1. Bee list

### 1.1 Base stat rules (Stats, Bond, Energy pages)

| Stat | Meaning | Formula / scaling |
|---|---|---|
| Energy | Number of actions (gather one flower, one attack, sip nectar) before the bee flies home to sleep. Tokens cost **no** energy. | `Base * (1 + 0.05*(lvl-1)) * PolarPower + EnergyMutation`. Sleep = 30 s to refill (Shocked 15 s). Exhausted and Photon never sleep (internally 999,999,999,999 energy). [wiki] |
| Speed (Bee Movespeed) | Flight speed **and** the speed of every action (gather, attack, convert, sip). | `Base * (1+0.03*(lvl-1)) * (1 + Ninja bonus + Playtime badge)`. Bees fly at ~1.5x speed when far from their owner, 0.5x when going home to sleep. [wiki] |
| Attack | Damage per hit to mobs. | `(Base + additive Bee Attack) * Attack multiplier * 1.5 if gifted`. Does **not** scale with level; level only affects hit chance: `P(hit) = 1/2^(mobLevel − beeLevel)` when the mob is higher. [wiki] |
| Gather Amount / Gather Speed | "Collects 10 pollen in 4 s" = pollen taken from one flower per gather action, and how long it takes. | Per level: **+5%** (source code quoted on the Bond page: `Gather = 0.05`). The older Stats page says +10% — conflict; trust the code quote. Colour match: **red/blue bees get +50% gather on matching flowers**; colourless bees get nothing extra, even on white. Gifted x1.5. [wiki] |
| Convert Amount / Convert Speed | "Makes 80 honey in 4 s" = pollen turned into honey per conversion action. | `(Base + Convert Amount stat) * (1+0.10*(lvl-1)) * Convert Rate * gifted 1.5`. [wiki] |
| Level (bond) | Bees level 1–25 from bond. | Bond needed is steep: lvl 2 = 10, lvl 5 = 750, lvl 10 = 450k, lvl 15 = 15M, lvl 20 = 15B, lvl 25 = 9 Qn. Treats give 10–1000 bond (favourite treat x2). Also gained by gathering (liked field = more, disliked = minimal, shown by happy/sad emoticon over the bee), killing mobs, Puppy Love. [wiki: Bond] |

### 1.2 Full bee table (Template:Bee Stats Table, bee pages) [wiki]

Colour: R = red, B = blue, C = colourless. Gather = pollen per action / seconds; Convert = honey per action / seconds.

| Bee | Rarity | Col | Energy | Speed | Atk | Gather | Convert | Tokens (abilities) | Passive | Gifted hive bonus |
|---|---|---|---|---|---|---|---|---|---|---|
| Basic | Common | C | 20 | 14 | 1 | 10/4s | 80/4s | none (gifted gets Inspire) | – | x1.2 Pollen |
| Bomber | Rare | C | 20 | 15.4 | 2 | 10/4s | 120/4s | Buzz Bomb | – | x1.1 Bomb Pollen |
| Brave | Rare | C | 30 | 16.8 | 5 | 10/4s | 200/4s | none | – | +1 Bee Attack |
| Bumble | Rare | B | 50 | 10.5 | 1 | 18/4s | 80/4s | Blue Bomb | – | x1.1 Capacity |
| Cool | Rare | B | 20 | 14 | 2 | 10/3s | 120/4s | Blue Boost | – | x1.1 Blue Pollen |
| Hasty | Rare | C | 20 | 19.6 | 1 | 10/3s | 80/3s | Haste | – | +15% Player Movespeed |
| Looker | Rare | C | 20 | 14 | 1 | 13/4s | 160/4s | Focus | +5% crit | +25% Critical Power |
| Rad | Rare | R | 20 | 14 | 1 | 13/4s | 80/3s | Red Boost | – | x1.1 Red Pollen |
| Rascal | Rare | R | 20 | 16.1 | 3 | 10/4s | 80/4s | Red Bomb | – | x1.25 Red Bomb Pollen |
| Stubborn | Rare | C | 20 | 11.9 | 2 | 10/4s | 80/3s | Pollen Mark | – | +15% Ability Token Lifespan |
| Bubble | Epic | B | 20 | 16.1 | 3 | 10/4s | 160/4s | Blue Bomb | Gathering Bubbles (35%/50% gifted per gather) | x1.25 Bubble Pollen |
| Bucko | Epic | B | 30 | 15.4 | 5 | 17/4s | 80/3s | Blue Boost | – | +20% Blue Field Capacity |
| Commander | Epic | C | 30 | 14 | 4 | 15/4s | 80/4s | Buzz Bomb, Focus | +5% crit | +3% Critical Chance |
| Demo | Epic | C | 20 | 16.8 | 3 | 10/4s | 200(330 on page)/4s | Buzz Bomb+ | – | x1.25 Buzz Bomb Pollen |
| Exhausted | Epic | C | ∞ | 10.5 | 1 | 10/4.6s | 240/4s | Buzz Bomb, Token Link | never sleeps | +20% White Field Capacity |
| Fire | Epic | R | 25 | 11.2 | 4 | 10/4s | 80/4s | Red Bomb+ | Gathering Flames (35%/50%) | x1.25 Flame Pollen |
| Frosty | Epic | B | 25 | 11.2 | 1 | 10/4s | 80/4s | Blue Bomb+, Blue Boost | – | x1.25 Blue Bomb Pollen |
| Honey | Epic | C | 20 | 14 | 1 | 10/4s | 360/2s | Honey Gift, Honey Mark | – | x1.5 Honey From Tokens |
| Rage | Epic | R | 20 | 15.4 | 4 | 10/4s | 80/4s | Rage, Token Link | – | +10% Bee Attack |
| Riley | Epic | R | 25 | 15.4 | 5 | 10/2s | 140/4s | Red Boost | – | +20% Red Field Capacity |
| Shocked | Epic | C | 20 | 19.6 | 2 | 10/4s | 80/2s | Haste, Token Link | -50% sleep time | x1.1 White Pollen |
| Baby | Legendary | C | 15 | 10.5 | 0 | 10/5s | 80/5s | Baby Love | can't attack | +25% Loot Luck |
| Carpenter | Legendary | C | 25 | 11.2 | 4 | 10/3s | 120/4s | Pollen Mark, Honey Mark+ | – | x1.25 Tool Pollen |
| Demon | Legendary | R | 20 | 10.5 | 8 | 35/4s | 60/4s | Red Bomb, Red Bomb+ | Gathering Flames+ (65%/85%); +10% IC (20% gifted) | +20% Instant Bomb Conversion |
| Diamond | Legendary | B | 20 | 14 | 1 | 10/4s | 1000/4s | Honey Gift+, Blue Boost | Shimmering Honey (+25% +2.5%/lvl honey at hive, x2 gifted) | x1.2 Convert Rate |
| Lion | Legendary | C | 60 | 19.6 | 9 | 20/4s | 160/2s | Buzz Bomb+ | – | +5% Gifted Bee Pollen |
| Music | Legendary | C | 20 | 16.1 | 1 | 16/4s | 240/4s | Focus, Token Link, Melody | – | +25% Bee Gather Pollen |
| Ninja | Legendary | B | 20 | 21 | 4 | 10/2s | 80/3s | Blue Bomb+, Haste | +10% crit | +5% Bee Movespeed |
| Shy | Legendary | R | 40 | 18.2 | 2 | 10/2s | 320/4s | Red Bomb, Red Boost | Nectar Lover (planters) | +5% Bee Ability Pollen |
| Buoyant | Mythic | B | 60 | 14 | 3 | 15/5s | 150/3s | Blue Bomb, Inflate Balloons, ★Surprise Party | Balloon Enthusiast (x3 convert from balloons; attack up to x3 with Balloon Blessing) | x1.2 Capacity |
| Fuzzy | Mythic | C | 50 | 11.9 | 3 | 100/6s | 40/6s | Buzz Bomb+, Fuzz Bombs, ★Pollen Haze | Fuzzy Coat (pollinates up to 5 / 9 flowers when gathering) | x1.1 Bomb Power |
| Precise | Mythic | R | 40 | 11.2 | 8 | 20/4s | 130/4s | Target Practice (★Precise Mark when gifted) | Sniper (long-range x2 dmg shots, +1/+2 accuracy levels); +5% crit, +3% super-crit | +3% Super-Crit Chance |
| Spicy | Mythic | R | 20 | 14 | 5 | 14/4s | 200(300)/2s | Rage, Inferno, ★Flame Fuel | Steam Engine (up to +100% speed/gather speed from Flame Heat) | +25% Flame Duration |
| Tadpole | Mythic | B | 10 | 11.2 | 1 | 10/6s | 120/4s | Blue Boost, Summon Frog, ★Baby Love | Gathering Bubbles+ (65%/85%) | +25% Bubble Duration |
| Vector | Mythic | C | 45.6 | 16.24 | 5 | 18/4s | 144/2.72s | Pollen Mark+, Triangulate, ★Mark Surge | – | +15% Mark Duration |
| Bear | Event | C | 35 | 14 | 5 | 15/2s | 200/2s | Bear Morph | – | +10% Pollen, enhanced Bear Morph |
| Cobalt | Event | B | 35 | 18.2 | 6 | 10/4s | 120(140)/3s | Blue Pulse, Blue Bomb Sync | 10% IC, 5% crit | +15% Instant Blue Conversion |
| Crimson | Event | R | 35 | 18.2 | 6 | 10/4s | 120(140)/3s | Red Pulse, Red Bomb Sync | 10% IC, 5% crit | +15% Instant Red Conversion |
| Digital | Event | C | 20 | 11.9 | 1 | 10/4s | 80/4s | Glitch, Mind Hack, ★Map Corruption (+ ☺ tokens) | Drive Expansion (grows with Drives: up to +15 atk, +125 gather, +1000 convert, +25% ability rate) | +1% Ability Duplication Chance |
| Festive | Event | R | 20 | 16.1 | 1 | 40/4s | 150/1s | Honey Mark, Red Bomb+, Festive Gift, Festive Mark (with Festive Wreath) | – | x1.25 Convert Rate at Hive, enhanced Festive Gift |
| Gummy | Event | C | 50 | 14 | 3 | 10/4s | 700/4s | Glob, Gumdrop Barrage | – | +5% Honey Per Pollen, enhanced Glob |
| Photon | Event | C | ∞ | 21 | 3 | 20/2s | 240/2s | Haste, Beamstorm | never sleeps; +20% IC | +5% Instant Conversion, enhanced Beamstorm |
| Puppy | Event | C | 40 | 16.1 | 2 | 25/4s | 280/4s | Puppy Love, Fetch (Reindeer Fetch + Focus with Reindeer Antlers) | – | +20% Bond From Treats |
| Tabby | Event | C | 28 | 16.1 | 4 | 10→110/4s | 160→1760/3s | Scratch, Tabby Love | stats grow permanently with Tabby Love | +50% Critical Power, enhanced Scratch & Tabby Blessing |
| Vicious | Event | B | 50 | 17.5 | 8 | 10/4s | 80/4s | Blue Bomb+, Impale | – | −15% monster respawn time, +1 Impale accuracy |
| Windy | Event | C | 20 | 19.6 | 3 | 10/3s | 180/2s | White Boost, Rain Cloud, Tornado | – | +15% Instant White Conversion, x2 Boosts From Clouds |

(★ = gifted-only ability.) Totals per the Bees page: 46 discoverable types; the "most abilities" bees are Fuzzy, Spicy,
Tadpole and Buoyant with 4. Basic and Brave (ungifted, no beequip) are the **only bees with no token at all**. A Marshmallow
Bee is a consumable item, not a hive bee. Summoned temporary bees (Spicy's Inferno Fire Bees, Onett's Lid Art, Honeyday
Candles, Gummy Beacon, Honey Wreath) occupy no slot, have unlimited energy and convert at a random slot.

Bee colour counts: Red bees: Rad, Rascal, Fire, Rage, Riley, Demon, Shy, Precise, Spicy, Crimson, Festive.
Blue: Bumble, Cool, Bubble, Bucko, Frosty, Diamond, Ninja, Buoyant, Tadpole, Cobalt, Vicious. Everything else colourless.

### 1.3 Rarity, hatching and obtaining (Bees, Royal Jelly, Gifted Bee) [wiki]

- Royal Jelly re-rolls a bee: ~70% Rare, 27% Epic, 3% Legendary, 0.004% Mythic (1/25,000), never Common/Event; independent of
  the bee you used it on (a Legendary can become a Rare). Gifted 1/250, mutated 1/5000 (1/100 if radioactive). Re-rolling a
  gifted or mutated bee almost certainly loses that status.
- Eggs: Basic, Silver, Gold, Diamond, Star (always gifted, non-event, prefers types you lack), Mythic, specific-bee eggs, event eggs.
- Gifted from favourite treat: 1/8000 Rare, 1/10,000 Epic, 1/12,000 Common/Legendary, 1/24,000 Mythic. Star Treat = guaranteed
  (only way, with Gingerbread Bear 1%, for most Event bees). Star Jelly = random gifted bee.
- Bees per hive: 25 base, slots 26–50 bought at exponentially rising honey cost (3M for the 26th … 2.17T for the 50th; 3.42T total).
- Legendary bees unlock Honeystorm/Special Sprout pads, Mythics the Meteor Shower pad; gates around the map require N bees.

---

## 2. Abilities and tokens in depth

### 2.1 How a bee "uses" an ability [datamined + wiki: Ability Tokens]

1. **Trigger moment.** "When a bee pauses after making movement (either to gather a flower, to attack, or to simply turn), it
   will attempt to spawn its ability tokens." It is *not* a per-pollen proc; it is per pause. Faster bees pause more often →
   more attempts. Bee Movespeed therefore raises token rate.
2. **Context.** Each token has contexts: **Gather** (bee is collecting), **Battle** (bee is attacking mobs), **Idle**. A token
   only rolls in its context — Rage, Impale and Mind Hack are combat tokens; bombs/boosts/marks are gather tokens; Baby Love
   rolls in all three.
3. **Three variables per token**: `UseCooldown` (after this token spawns, wait this long before it can be tried again),
   `TryCooldown` (min gap between attempts), `Success` (probability an attempt succeeds).
4. **Pool.** On each pause the bee walks through all its tokens; every token whose two cooldowns are over rolls `Success`.
   Successful ones go into a **pool**. The bee spawns **one random token from the pool**; the others *stay in the pool* for the
   next pause. So a bee never spawns two tokens at once, but a backlog builds up.
5. **Average period** = `UseCooldown + TryCooldown / Success`.
6. **Bee Ability Rate** divides both cooldowns and multiplies Success (200% rate → cooldowns halved, success doubled), so it
   speeds tokens up by *more* than its stated number.
7. **Tell:** "A bee spins and emits white sparkles before a bee produces a token" (green sparkles = about to crit). The token
   appears at the bee's position on the field — i.e. among the flowers near the player. [wiki: Bees trivia]
8. **Ownership:** tokens are client-side. You can't see or take other players' tokens; tokens from your bees sparkle gold,
   tokens from flowers (honey/boost tokens that fields spawn themselves) do not.
9. **Collection:** the player must touch the token (walk over it). Exceptions that collect for you: **Token Link** (collects
   every other ability token you have on the field), Triangulate's triangle, Tornado, Puppy's Fetch ball, Frog tongues,
   Star Saw, Target Practice completion, Pollen Haze (auto-collects bombs). Duped tokens (Digital Bee) float in the air and
   activate when you stand beneath them for 1 s.
10. **Lifetime:** each token's `Collectible.Dur` is its seconds on the field before fading (cross-checked: Smile token Dur=4
    and the wiki says it fades in ~4 s). Ability Token Lifespan stat extends it (Gifted Stubborn +15%, beequips, Cog Amulet;
    max 145%). Duped tokens last 2x (+5%/Digital level).
11. Energy: spawning tokens costs **no** energy. A sleeping bee makes no tokens.

### 2.2 Token data table [datamined: Module:Ability Tokens/data]

Avg = `Use + Try/Success` seconds for one bee at 100% ability rate (excludes the time the bee spends not pausing).

| Token | Use cd | Try cd | Success | **Avg period** | Context | Token lifetime | Effect (game description) |
|---|---|---|---|---|---|---|---|
| Haste | 4.5 | 4.5 | 1/3 | **18 s** | gather+battle | 4 s | +10% player movespeed, 20 s, stacks to 10 (x2) |
| Focus | 4.5 | 4.5 | 1/3 | **18 s** | gather, battle | 4 s | +3% crit chance, 20 s, stacks to 10 (+30%); crits = +100% pollen/dmg |
| Red/Blue/White Boost | 4.5 | 4.5 | 1/3 | **18 s** | gather | 4 s | +20% pollen of that colour, 15 s, stacks to 10 (x3) |
| Token Link | 5 | 5 | 1/3 | **20 s** | gather, battle | 4 s | collects all other ability tokens, +25 honey (+10/lvl) each |
| Buzz/Red/Blue Bomb (and +) | 8 | 4 | 1/4 | **24 s** | gather | 4 s | pollen from 13 (or 29) flowers; Bomb Combo |
| Glob (Gummy) | 6 | 3 | 1/3 | **15 s** | gather | 4 s | goo on 49 (81 gifted) flowers |
| Gumdrop Barrage | 9 | 4 | 1/4 | **25 s** | gather | 4 s | gumdrops over field, goo |
| Impale (Vicious) | 30 | 1 | 1.0 | **31 s** | battle | 24 s | spikes = level; honey token per enemy hit |
| Scratch (Tabby) | 12 | 6 | 1/4 | **36 s** | gather | – | 3 claw lines × 4 flowers, 7 (+1/lvl) pollen |
| Red/Blue Pulse | 12 | 6 | 1/4 | **36 s** | gather | 12 s | pulse hops across your red/blue bees |
| Pollen Mark / + , Honey Mark / + | 20 | 5 | 1/4 | **40 s** | gather | 8 s | mark on ground, see 2.4 |
| Mark Surge (★Vector) | 24 | 6 | 1/4 | **48 s** | gather | 4 s | all marks collect + extend |
| Target Practice (Precise) | 24 | 6 | 1/4 | **48 s** | battle+gather | 8 s | 3 targets, see 2.5 |
| Beamstorm (Photon) | 20 | 10 | 1/3 | **50 s** | gather | 12 s | 25 (+2/lvl) beams |
| Triangulate (Vector) | 20 | 10 | 1/3 | **50 s** | gather | 4 s | triangle player-bee-token |
| Fuzz Bombs (Fuzzy) | 20 | 10 | 1/3 | **50 s** | gather | 4 s | 2 (+1/5 lvls) wandering bombs |
| Rage | 50 | 3 | 1/2 | **56 s** | battle | 24 s | +1 bee attack, 45 s, stacks to 4 |
| Inferno (Spicy) | 30 | 5 | 1/6 | **60 s** | gather, battle | 4 s | ring of 6 flames + 2 temp Fire Bees |
| Inflate Balloons (Buoyant) | 28 | 8 | 1/4 | **60 s** | gather | 4 s | blue balloon |
| Bear Morph | 45 | 15 | 1/2 | **75 s** | – | 15 s | turn into a bear, x2 pollen |
| Bomb Sync (Cobalt/Crimson) | 30 | 15 | 1/3 | **75 s** | gather | 24 s | bombs hit white flowers, 30 s |
| Rain Cloud (Windy) | 45 | 20 | 1/2 | **85 s** | gather | 24 s | cloud on a *different* field |
| Melody (Music) | 45 | 15 | 1/3 | **90 s** | gather, battle | 8 s | +100% crit power, 30 s, refresh (no stacks) |
| Flame Fuel (★Spicy) | 45 | 15 | 1/3 | **90 s** | gather, battle | 8 s | flames +50% duration, instant-convert |
| Summon Frog (Tadpole) | 50 | 10 | 1/4 | **90 s** | gather, battle | 8 s | frog for 20 s (+2/lvl) |
| Glitch (Digital) | 60 | 10 | 1/3 | **90 s** | gather, battle | 12 s | corrupt field 20 s (+1/lvl) |
| Mind Hack (Digital) | 90 | 2 | 1/3 | **96 s** | battle | 16 s | stun 3 (+1/3 lvls) enemies |
| Baby Love | 60 | 5 | 1/9 | **105 s** | gather, idle, battle | 8 s | x2 pollen + 50% loot luck, 30 s |
| Tornado (Windy) | 80 | 10 | 1/3 | **110 s** | gather, battle | 24 s | spends Haste stacks |
| Puppy Love | 80 | 10 | 1/5 | **130 s** | gather, idle | 8 s | bond + bee speed/gather buff |
| Fetch (Puppy) | 140 | 5 | 1/2 | **150 s** | gather | 8 s | kick-ball minigame |
| Pollen Haze (★Fuzzy) | 75 | 15 | 1/6 | **165 s** | gather | 8 s | haze 30 s |
| Honey Gift / + | 120 | 60 | 1/4 | **360 s** | – | 10 s | 100 / 250 × lvl² honey |
| Tabby Love | 120 | 60 | 1/5 | **420 s** | gather, battle | 16 s | permanent +1% Tabby stats |
| Surprise Party (★Buoyant) | 360 | 15 | 1/8 | **480 s** | gather | 24 s | gold balloons for the whole server |
| Map Corruption (★Digital) | 360 | 15 | 1/8 | **480 s** | gather | 24 s | server-wide corruption, 3 min |
| Festive Mark (Wreath) | 300 | 30 | 1/6 | **480 s** | gather | 16 s | shared mark that drops gifts |
| Snowglobe Shake (beequip) | 300 | 30 | 1/6 | **480 s** | – | 8 s | Cool Breeze for whole server |
| **Inspire (any gifted bee)** | 60 | 5 | **0.01** | **560 s** | gather | 8 s | +100% pollen for 5 s, stacks to 50 |
| Festive Gift (Festive) | 480 | 30 | 1/8 | **720 s** | gather | 24 s | gifts for everyone on the server |

Design reading: there are three cadences. **~15–25 s "bread" tokens** (Haste, Focus, Boosts, Bombs, Token Link, Glob) that
are always on the field; **~40–110 s "events"** (marks, Beamstorm, Triangulate, Target Practice, Frog, Tornado, Bear Morph,
Melody, Baby Love) that you plan around; **5–12 min "server moments"** with a global chat announcement (Surprise Party,
Festive Gift, Map Corruption, Rain Cloud message). Combat tokens (Rage 24 s, Impale 24 s, Tornado 24 s) live much longer than
gather tokens (4 s) because you are busy dodging.

### 2.3 Every major token/buff — what spawns, size, duration, stacking, what it multiplies

Buff numbers from **Buffs & Debuffs** [wiki] and the data module [datamined].

**Haste** (Hasty, Shocked, Ninja, Photon; dispensers; coconuts). x1.1 player movespeed per stack, 10 stacks = x2, 20 s,
each new token refreshes the timer. Does not speed bees, gliders or parachutes. **Consumed by Tornado** (more stacks = bigger
tornado). Haste+ (Royal Jelly dispenser): flat x2 for 1 min. Robo challenge "Proxy" turns Haste into dodge.

**Focus** (Looker, Commander, Music; Target Practice). +3% crit chance per stack (additive), 10 stacks = +30%, 20 s.
Crits = x(Critical Power) pollen, base 200%. Crimson Guard's Focus Pulser fires a red pulse every 30th Focus.

**Melody** (Music; balloons in Surprise Party). +100% Critical Power, 30 s, *refresh only* (doesn't stack). Doubles the value
of every Focus stack — the classic Focus + Melody pairing on one bee (Music Bee has both + Token Link).

**Boost** (Red: Rad, Riley, Shy; Blue: Frosty, Cool, Bucko, Diamond, Tadpole; White: Windy; also fields drop boost tokens
without sparkles; Target Practice misses; Festive Mark every 4th gift). x1.2 of that pollen colour per stack, 10 = x3, 15 s.
Originally +20%, nerfed to 15% once, back to 20% in current data. Boost tokens are the **trigger currency** for many passives:
Pop Star and Scorching Star every 30th Boost, Star Shower every 40th Boost-or-Mark, Guiding Star every 250th, Petal Storm every 30th.

**Bombs** — 6 variants. Buzz Bomb collects 7 pollen from *all* flowers; Red/Blue Bomb collect 10 from only that colour.
"Bomb" hits **13** flowers around the token, "Bomb+" **29**. +10% per bee level (level 20 = 200%). Every bomb collected gives
**Bomb Combo**: x1.25 Bomb Power per stack, 10 stacks = x3.5, only 5 s — so bombs reward collecting them **in quick
succession** (and Token Link popping 8 bombs at once is the dream). Bomb Power differs from Bomb Pollen because flowers have a
cap of pollen before they must regrow. Bomb Sync turns coloured bombs into all-flower bombs. Festive Mark gives 100% instant
bomb conversion. Bubble Mask's Bubble Bombs passive fires 25 bubbles every 25th bomb.

**Token Link** (Exhausted, Rage, Shocked, Music). Activating it collects **every other ability token you have on the field**,
oldest first, and pays +25 honey (+10/lvl) per token. Also grabs Honey Gift tokens, Impale honey, Fetch treats, Festive gifts,
mob drops. Two links at once both pay. This is the "release valve" token: picking it up makes a burst of a dozen buff sounds.

**Inspire** (every gifted bee; Star Shower stars). +100% pollen per stack, **5 s**, up to 50 stacks (x51). Success rate 1%
→ one gifted bee makes ~1 per 9 min, so it only becomes a thing with many gifted bees. Short duration means stacks decay fast;
the pitch of the pickup sound rises with stack count. (The "x2 then x6" phrasing in the brief is not on the wiki — Inspire is
linear 1 + n, so 5 stacks = x6.) [inferred from x2 → x51]

**Baby Love** (Baby, gifted Tadpole). Flat x2 pollen and +50% loot luck, 30 s, no stacks; rolls in every context.

**Rage** (Rage, Spicy). +1 bee attack per stack (additive to attack, i.e. +100% for a 1-attack bee), 45 s, 4 stacks, only in
battle. Pickup scream rises in pitch with stacks.

**Marks** (Pollen Mark: Stubborn, Carpenter; Pollen Mark+: Vector; Honey Mark: Honey, Festive; Honey Mark+: Carpenter).
Collecting the token plants a pole at a **random spot on the field**, with a visible circular radius. Mark = 7 s (+0.2 s/lvl),
14 stud radius; Mark+ = 8 s (+0.25 s/lvl), 18 stud radius. You get the buff only **while standing inside**. Overlapping marks
**link**; standing in one linked mark activates all of them; up to 3 stacks.
- Pollen Mark: x1.5 pollen per stack → x2.5 at 3.
- Honey Mark: x1.25 Convert Rate and **2 Conversion Links** per stack (x1.75, 6 links at 3) — bees convert pollen from your bag
  *in the field*, like at the hive; links keep finishing after you step out.
- Precise Mark (gifted Precise, only if you hit only the far purple target): 12 s (+0.5/lvl), 18 studs, +7% crit and +7%
  super-crit per stack (+21%/+21% at 3).
- Festive Mark (Festive + Festive Wreath): 12 s (+0.5/lvl), ~22 radius, **shared with other players**, +10% honey per pollen,
  x1.4 bomb pollen, 100% instant bomb conversion, +5 conversion links, and it sprinkles gifts inside its radius.
- Vector's gifted bonus +15% mark duration; Honey Mask's Coin Scatter every 20th mark token. Stacking 10 marks = Saturn Sticker.
Marks are the single biggest "where do I stand" driver: they turn the field into a map of good and bad spots.

**Bubbles** (Bubble Bee 35%/50%, Tadpole 65%/85% per gather; frogs; Bubble Mask; Pop Star). A bubble sits on the flower the
bee gathered for **4 s**; popping it (walk through, or tornado, fetch ball, fuzz bomb, coconut, other players) collects
4 red / 6 white / 8 blue pollen from 29 flowers (+15% per gifted blue bee *type*, +5%/bee level) **and regrows those
flowers to full**. The pitch rises for quick successive pops. Gold bubbles (gold balloon passes over, gifted frog): +100% per
field boost stack, 100% instant conversion, 10% chance of a honey token. Others popping your bubbles gives *you* the pollen.

**Flames** (Fire 35%/50%, Demon 65%/85% per gather; Spicy's Inferno ring of 6; Fire/Demon Mask Ignite/X-Flame). Last 4 s,
each second collect 5R/3W/2B pollen from 9 flowers (+10%/bee level), deal 10 + 25% base attack damage to mobs, and give
**Flame Heat** to a nearby player: x1.2 → x2 red pollen and +5% → +25% bee attack, up to 20 s, grows faster with more flames
around you. Flame Heat feeds Spicy (Steam Engine up to +100% speed), Precise (Target Practice consumes it for x4 shots / x10
bag conversion) and Scorching Star. Dark Flames (Dark Scythe) hit 13 flowers, +50% damage. Flames are the red counterpart
of bubbles: bubbles are "pop by walking", flames are "stand near".

**Balloons** (Buoyant). Inflate Balloons: +5% pollen to balloons already on your field, then a **Blue Balloon** floats around
for 20 s (+2/lvl) with a 5-tile shadow; pollen your bees/tool collect under it goes **into the balloon** (+10%, +20% if blue)
instead of your bag; full or timed-out balloons float home and merge into the **Hive Balloon**, whose conversion grants
Balloon Blessing (up to x4 capacity, x2.5 honey at hive; 10 trillion pollen for 100 stacks; decays 20%/h or faster).
Standing under balloons: **Balloon Aura** x1.02 pollen and +2% honey-from-tokens per balloon, 10 stacks. Gold Balloon
(gifted, 5% +0.5%/lvl, doubled on boosted field): x2 capacity, x1.25 pollen, turns bubbles gold.
**Surprise Party** (gifted, ~8 min): a gold balloon per player on the server (+1 per 5 lvls), and **all balloons rain random
ability tokens for a few seconds** (Blue/White Boost, Blue/Buzz Bomb, Pollen/Honey Mark, Haste, Token Link, Melody), with a
server-wide "🎉 Surprise balloons from X" and a party popper. 8 min personal cooldown → otherwise Inflate.

**Fuzz Bombs** (Fuzzy). 2 (+1 per 5 lvls) fuzzy balls zig-zag across the field for 8 s; touching one (player, tornado, petal
shuriken) collects pollen from 29 flowers scaled by Buzz Bomb multipliers and level, **pollinates** nearby flowers (upgrades
flower size) and gives Bomb Combo. **Pollen Haze** (gifted): yellow haze 30 s, pollinates up to 30 random flowers/s, faster
regrowth, **auto-collects bomb tokens**; 3-min field cooldown → otherwise Fuzz Bombs. Fuzzy Coat passive pollinates up to
5 (9) flowers per gather. Pollination upgrades flowers single → double → triple → large → star (pollen multiplier 1–5 x).

**Beamstorm** (Photon). 25 (+2/lvl) beams fire into a 15×15 flower area around the token over a few seconds; each beam takes
**all** pollen from the flower it hits at x2. Gifted: white beams, all pollen **instantly converted**, white pollen x3.

**Triangulate** (Vector). Draws a triangle between **the token, the bee and the player**; the bee then flies in a straight
line without stopping (stretching the triangle) and after 3 s everything inside is collected: 10 (+2/lvl) pollen from every
flower inside plus **every ability token inside**. Marks inside: +50% pollen; a Pollen Mark inside → x2 white pollen; a Honey
or Festive Mark → 50% instant conversion; a Precise Mark → always crits. Not drawn if your bag is full.
**Mark Surge** (gifted): every active mark collects 7 pollen (+10%/lvl) from all flowers in its radius, +1 s (+0.1/lvl)
duration; honey/festive marks convert instantly, precise marks always crit; max 5 surges per mark.

**Target Practice** (Precise). The bee flies up and projects **3 targets** on the field, nearest to farthest from the bee.
Running over a target arms it. After a few seconds the bee **shoots** each armed target: 29 flowers, pollen = 2 × the bee's
attack (+10%/lvl), a Focus token spawns there; with Flame Heat x4 pollen and up to 50% IC. Unarmed targets spawn Red Boosts.
All 3 armed → collects all ability tokens and +1 **Precision** (+2% super-crit, 60 s, 10 stacks = +20%). If **you are standing
on a target when it is shot**, it collects all tokens and burns your Flame Heat to convert your bag (50% of Convert Total +
10x bee convert, up to x10 with heat, x3 with field boosts), half dropped as 5 honey tokens. Gifted: the farthest target is
purple; arming only it makes a **Precise Mark**. Collected outside a field: 20% Precision / 80% Focus.
(A literal shooting-gallery minigame layered on the field.)

**Tornado** (Windy). Spends **all your Haste stacks** (x) to summon a tornado that roams the field collecting pollen and
tokens, popping bubbles and fuzz bombs, hitting balloons and damaging mobs in a ~5-tile radius (~49 flowers) each second.
Formulas (y = bee level): `mult = 1 + 0.1*((y-1)/19)^2`; `duration = 10 + 0.4x + x^1.4/3.2 (+2 if x ≥ 1)`, lasts
`round(duration*mult)` s; pollen per flower per s `floor(3.5 + y/3) * mult`; speed `7 + 1.8x` studs/s; damage per s
`10 + y^1.5 + (20 + 1.75 y^1.5 − (10+y^1.5)) * (x/3)^2`. Collected off-field it still spends Haste. (Interaction: Haste bees
are fuel; a bigger stack → faster, longer tornado.)
**Rain Cloud** (Windy): a cloud on a *different* field for 60 s (+10/lvl): flowers regrow, +25% pollen and 10% unique IC
to anyone near (x2 with gifted Windy); other players get a chat line. **White Boost** is Windy's bread token.

**Pulse** (Cobalt / Crimson). A pulse hops from bee to bee across your **blue (or red) bees**, collecting from 9 flowers around
each, stronger with every hop, +10%/lvl; owning both bees fires both. Gifted: each hop also instantly converts 25% of that bee's
convert amount (+25% per field boost). **The more same-colour bees you own, the longer the chain** — a colour-count synergy.
**Bomb Sync**: 30 s, +10% pollen and +10% instant conversion of that colour, and that colour's bombs also hit white flowers;
both active → every bomb hits every flower.

**Impale** (Vicious, battle). Spikes = bee level. Targets every enemy within 75 studs, one spike each, 0.2 s apart, repeating
until spikes run out. Damage `2*atk + 5% of target HP`, excess over 1000 square-rooted, divided down for repeat hits
(`0.05 + 0.95/cnt`), crits nerfed to 75%. Each enemy hit drops a honey token (50 + 50/lvl, lasts 10 s, Token Link-able).

**Scratch / Tabby Love** (Tabby). Scratch: three claw marks rip across the field, 3 lines × 4 flowers, 7 (+1/lvl) pollen,
always crits if gifted. Tabby Love: **permanent** +1% Tabby gather/convert/Scratch per token, up to 1000 stacks (x11 — Tabby
goes from 10 to 110 pollen per gather). At 1000 it instead grants Tabby Blessing (+1% crit, +25% crit power, 20 s +2/lvl;
gifted adds +1% super-crit). A rare token (~7 min) that is a **long-term progress bar living on one bee**.

**Puppy Love / Fetch** (Puppy). Puppy Love: +60 (+20/lvl) bond to up to 10 nearby bees, and +10% bee movespeed, +50% bee
gather amount for 10 s (+1/lvl). Fetch: a ball appears in front of you; kick it (touch it) within 5 s, Puppy chases and kicks
it back, repeat. The ball collects pollen (+100% +15%/lvl), tokens, bubbles and fuzz bombs on its path; every 3rd Puppy kick is
a combo that drops a treat token, doubling up to 256 treats (9 combos, max 511 per Fetch). Puppy does nothing else while
playing. Reindeer Antlers → Reindeer Fetch: each combo +x1.01 capacity (to x1.1), chance of a Gingerbread Bear.

**Summon Frog** (Tadpole). A frog for 20 s (+2/lvl) at the token: it hops, makes bubbles every few hops and after eating a
token, **tongues tokens in for you**, and attacks mobs at 5x the bee's attack. Gifted Tadpole: 10% (+2%/lvl) Gifted Frog with
longer tongue, gold bubbles, and it can tongue balloons into honey tokens.

**Inferno / Flame Fuel** (Spicy). Ring of 6 flames around the token and 2 temporary **Fire Bees** (level −2, 15 s +1/lvl;
gifted Spicy: 10% +1%/lvl each that they're gifted). Flame Fuel (gifted): 15 s, new flames last x1.5 and each instantly
converts 50,000 + 10% of hive convert total (+5% per field boost).

**Glitch / Mind Hack / Map Corruption / ☺** (Digital). Glitch corrupts the field 20 s (+1/lvl): collected tokens get an
8–20% chance to be **duplicated**; dupes float above the field (2x lifetime) and trigger when you stand under them 1 s; duped
abilities get x1.1–x3 pollen and 20–90% IC. ☺ tokens appear only as dupes in corrupted fields: they activate all dupes,
hack a mob, and stamp a "☺ & * ~ ?" shaped patch of flowers that yields x2 for 10 s. Mind Hack stuns 3+ mobs (+25% damage
taken). Map Corruption (gifted) corrupts a random field for the whole server for 3 min. Drives fed to Digital make all of it
stronger (a per-bee upgrade sink: 500 of each colour).

**Glob / Gumdrop Barrage** (Gummy). Goo on 49 (81) flowers / gumdrops across the field. Goo gives bonus honey scaling with
puddle size; Gummy Mask's Gummy Morph triggers every 10 Gummy tokens.

**Bear Morph** (Bear). 30 s, turns you into Black/Brown/Panda/Polar bear (visible on the token): x2 pollen, base movespeed
set to 24, jump 65. Gifted: 20% Mother Bear (x2.5 pollen, x1.5 bee gather) or Science Bear (+1 conversion link). Different
bears are different buffs, so you can hold several at once and **they multiply**; same bear just refreshes.

**Honey Gift / Honey Gift+** (Honey / Diamond). A honey token worth 100 × lvl² (250 × lvl² for +) — level 20 Diamond = 100k
honey. Scales with Honey From Tokens (gifted Honey Bee x1.5).

**Festive Gift** (Festive, ~12 min). Every player on the server gets a ring of gift tokens around them (8 s lifetime): red
boost, Festive Blessing (+100% instant conversion, x2 convert rate), treats, fruit, honey, royal jelly, rare tickets/extracts/
beans; gifted adds Beesmas Cheer (x2 bee speed, x1.5 pollen) and rarer items. Server chat line.

**Snowglobe Shake / Cool Breeze** (beequip): server-wide x1.25 capacity and small boosts, 20 s per token, stacks to 15 min.

**Super-Crit** (stat, not a token): a crit can upgrade to a super-crit (purple "!"): pollen x2 on top of crit power (x Super-
Crit Power), **100% instantly converted**; damage +~33%. Sources: Precision, Precise Mark, gifted Precise, Tabby Blessing+,
Super Smoothie, beequips.

**Supreme Star Amulet passives** (named in the brief): Pop Star (every 30th Boost: x2 → x4.5 blue pollen as you pop bubbles,
10% IC, Bubble Bloat up to x6 blue field capacity/convert at hive for up to 2.5 h), Scorching Star (every 30th Boost: x2 → x5
red pollen & convert rate, +5 → +30 conversion links as you stand near flames; on expiry converts your whole bag), Gummy Star
(2% per gumdrop: grows with goo, pops into honey + gumdrop tokens), Guiding Star (every 250th Boost: a star over one of your
5 least-farmed fields for 10 min, x2.5 pollen/capacity/convert for you, x1.25 for others), Star Shower (every 40th Boost or
Mark: 10 shooting stars; catching one = +1 Inspire and instant-convert 1M + 200% convert total), Star Saw (every 3rd Stinger).
These are "token counters" that turn ordinary bread tokens into big moments — a meta-loop on top of tokens.

---

## 3. Buff stacking maths

### 3.1 The notation rule [wiki: System Page, Capacity, Honey Per Pollen, Updates]

- **"+X%"** bonuses are summed into one percentage stat (e.g. Pollen 100% + 25% Honey Mask + 25% Demon Mask = 150%).
- **"xN"** bonuses multiply that stat (and each other). The changelog shows Onett deliberately moving bonuses between the two
  ("Changed Carpenter Bee's gifted hive bonus to be multiplicative. Now x1.25, was +25%").
- Within one stacking buff, **stacks add linearly** inside the buff, then the buff multiplies: Boost x1.2 → x3 at 10 stacks
  (1 + 0.2n, not 1.2^10 = 6.2); Haste x1.1 → x2; Inspire x2 → x51 (1 + n); Pollen Mark x1.5 → x2.5 (1 + 0.5n); Honey Mark
  x1.25 → x1.75; Bomb Combo x1.25 → x3.5; Balloon Aura x1.02 → x1.2. [inferred from the per-stack and max values]
- Different buffs multiply each other. Bear Morph types multiply each other explicitly. [wiki]
- Crit chance / super-crit chance are additive percentages (Focus +3% each; cap ~88–100% depending on sources).
- Instant conversion variants apply **sequentially** to the remainder (colour IC, then field IC, then regular, then goo);
  Unique IC applies independently (two 50% unique = 75%). IC is effectively capacity: 50% IC = +100% effective bag.
- Mutation % applies after all other modifiers; mutation flat numbers add to base before multipliers.
- Honey per Pollen variants multiply each other (110% HPP × 150% Honey at Hive = 165%).

### 3.2 A worked "everything up" example [inferred]

Blue pollen at a blue field with: 10 Blue Boost (x3), 3 linked Pollen Marks (x2.5), Baby Love (x2), Bear Morph (x2),
Inspire x10 (x11), Balloon Aura x10 (x1.2), Field Boost 4 stacks (+400% field pollen = x5), Pop Star at full (x4.5 blue),
Super Smoothie (x1.6 blue). Multiplying: 3 × 2.5 × 2 × 2 × 11 × 1.2 × 5 × 4.5 × 1.6 ≈ **71,000x** a naked gather — and every
crit (30%+ chance from Focus) is x2–x8 more, every super-crit x2 more and instantly converted. That is why token uptime,
not bee base stats, decides a late player's income, and why the field looks the way it does.

### 3.3 Specific buff numbers (Buffs & Debuffs) [wiki]

| Buff | Per stack | Max | Duration |
|---|---|---|---|
| Boost (R/B/W) | x1.2 colour pollen | x3 (10) | 15 s |
| Bomb Combo | x1.25 Bomb Power | x3.5 (10) | 5 s |
| Haste | x1.1 player speed | x2 (10) | 20 s |
| Focus | +3% crit chance | +30% (10) | 20 s |
| Melody | +100% crit power | – | 30 s |
| Rage | +1 bee attack | +4 (4) | 45 s |
| Baby Love | x2 pollen, +50% loot luck | – | 30 s |
| Inspire | x2 pollen | x51 (50) | 5 s |
| Pollen Mark | x1.5 pollen | x2.5 (3) | while inside |
| Honey Mark | x1.25 convert rate, 2 conversion links | x1.75, 6 links (3) | while inside |
| Precise Mark | +7% crit, +7% super-crit | +21% / +21% (3) | while inside |
| Precision | +2% super-crit | +20% (10) | 60 s |
| Bear Morph | x2 pollen, speed 24, jump 65 | (Mother x2.5 & x1.5 bee gather) | 30 s |
| Bomb Sync | +10% colour pollen & IC, bombs hit white | – | 30 s |
| Puppy Love | +10% bee speed, +50% bee gather amount | – | 10 s +1/lvl |
| Tabby Love | +1% Tabby gather/convert/Scratch | +1000% (1000) | permanent |
| Balloon Aura | x1.02 pollen, +2% honey from tokens | x1.2 (10 balloons) | while under |
| Flame Heat | x1.2–x2 red pollen, +5–25% bee attack | x2 | up to 20 s |
| Field Boost (items) | +100% field pollen | +400% (4) | 15 min |
| Super Smoothie | x1.5 cap, x1.6 R/B/W pollen, x1.4 bee gather & tool, x2 convert, +12–20% IC, +7% crit, x1.25 speeds, +1% super-crit | – | 20 min |

---

## 4. Levels, bond, mutations, gifted, hive bonuses, slot placement

### 4.1 What a level changes [wiki: Bond, Stats, Ability Tokens]
- Bee stats: +5% gather, +10% convert, +5% energy, +3% movespeed per level (code-quoted).
- Accuracy vs mobs (only the hit chance, not damage).
- **Almost every ability scales with level**, which is the main reason levels matter: bombs +10%/lvl (x2 at 20); marks
  +0.2–0.25 s/lvl; Beamstorm +2 beams; Triangulate +2 pollen; Token Link +10 honey per linked token; Honey Gift ×lvl²;
  Impale spikes = level; Tornado pollen/damage; Fuzz Bombs +1 per 5 lvls; Surprise Party +1 balloon per 5 lvls; Frog +2 s;
  Inferno bees = lvl − 2; Rain Cloud +10 s; Puppy Love +20 bond and +1 s; Glitch +1 s; Mind Hack +1 target per 3 lvls;
  Scratch +1; gifted-chance rolls (+1–2% per level for Gifted Fire Bees/Frogs, +0.5% Gold Balloon); bubbles/flames
  +5%/+10% per level; Tabby Blessing +2 s.
- **Mutation strength ceiling** rises with level (see below). Max level 25.

### 4.2 Mutations [datamined: Module:Mutation Stats/data; wiki: Mutation, Radiation, Bitterberry, Atomic Treat]
- Odds per attempt: **Bitterberry** 1/1000 (1/100 if radioactive); Royal/Star Jelly 1/5000 (1/100 radioactive); special treats
  1/25,000 when radioactive; **Atomic Treat** guaranteed.
- **Radioactive**: 11 min glow; from Neonberry, randomly from mutated bees, and **it can spread to neighbouring hive slots**
  (the one place hive position matters that I found).
- Mutation types and relative weights (BaseChance): Convert x (1.0), Convert + (0.5), Attack x (1.0), Attack + (0.25),
  Gather x (1.0), Gather + (0.5), Energy x (1.0), Instant Conversion (0.25), Movespeed + (0.1), Crit Chance (0.1),
  Ability Rate x (0.1). Sum 5.8 → e.g. Ability Rate is 1.7%.
- Ranges (level 1 → level 25 upper bound): Convert x1.10–1.15 → 1.30; Convert +20–40 → +80; Attack x1.05–1.10 → 1.20;
  Attack +1 → +2; Gather x1.10–1.20 → 1.30; Gather +2–6 → +10; Energy x1.10–1.30 → 1.40; IC 8–14% → 20%; Movespeed +2–4 → +6;
  Crit +1% → +3%; Ability Rate x1.01–1.02 → 1.05. Value rolled with a bias toward the lower bound.
- Visual: the level number on the slot/wings changes colour by mutation stat. Mutating unequips beequips.

### 4.3 Gifted [wiki: Gifted Bee]
x1.5 gather, convert and attack; the **Inspire** token; its ★ gifted ability if it has one; new colours, a star on the body,
gold hexagon on the slot; one extra Royal Jelly per gifted bee at the Star Hall; and its **hive bonus** (table §1.2).
**Duplicates don't stack the hive bonus**; different bees with similar bonuses do. Many abilities count **gifted bee types**
(bubbles +15% per gifted blue type, Diamond Drain +50% per gifted blue type, Star Shower +50% per gifted type, Guiding Star +1
flower per gifted type, Gummy Star 1.5% per gifted colourless type) — so "one gifted of each" is a collection goal.

### 4.4 Colour-count bonuses [wiki: masks, Flame, Bubble, Passive Abilities]
There is no generic "N blue bees = bonus" table; colour counts enter through specific mechanics:
flames +2% per red bee (+4% per gifted red) when player-spawned; Diamond Drain +10% per blue bee and +3 pollinated flowers per
blue bee; Pulse chain length = number of bees of that colour; red/blue bees +50% gather on matching flowers; Red/Blue/Colourless
Attack stats. Masks pull you toward a colour: Bubble/Diamond Mask (blue: Bubble Bombs every 25th bomb, Diamond Drain every
30th blue token), Fire/Demon Mask (red: Ignite every 15th red token, X-Flame every 25th battle token), Honey/Gummy Mask
(colourless: Coin Scatter every 20th mark, Gummy Morph). Hence the community "blue hive / red hive / white hive" builds.

### 4.5 Hive slot placement / Hive Builder
No wiki page states slot position affects stats; summoned bees convert at a random slot. Position matters only for radiation
spreading to neighbours [wiki] and cosmetics (stickers, skins). "Hive Builder" is not a wiki page — it is a community planning
tool [unverified]. Slot background colour shows rarity; face colour shows bee colour.

---

## 5. How bees physically behave

- **Follow the player.** Bees hover around the player; if the player gets too far they fly straight to the player, ignoring
  flowers and mobs, at ~1.5x speed. [wiki]
- **Gather.** On a field, each bee flies to a flower near the player, hovers for its gather time, and the pollen goes into
  **the player's bag** (with a floating number in the flower's colour; yellow numbers = instantly converted). Each gather costs
  1 energy. The flower's pollen level drops visibly (flowers shrink) and regrows over time; flower size multiplies pollen 1–5x.
  Bees keep gathering only while the bag has room. [wiki + unverified detail on target choice: bees pick flowers within a
  radius of the player]
- **Pause → token attempt** (§2.1); white sparkle spin precedes a token; green sparkle precedes a crit.
- **Likes/dislikes**: each bee has liked and disliked fields; emoticon over its head; changes bond gain only. [wiki]
- **Convert.** At the hive pad the player presses Make Honey; bees take pollen from the player and convert it at their slot,
  flying between player and hive ("conversion links"); standing closer = shorter flights = faster. Leaving the pad or jumping
  high stops it. Honey Marks / Science Morph / Scorching Star add conversion links in the field. Bees convert the bag first,
  then the Hive Balloon. [wiki]
- **Energy and sleep.** Out of energy → "X is out of energy! It's going to sleep" message, bee flies home at half speed,
  sleeps 30 s (Zs from the slot), then returns. Player death/reset sends all bees home ~15–30 s but does **not** refill energy.
  Exhausted and Photon never sleep. Polar Power quests +5% max energy per stack. [wiki]
- **Combat.** Bees attack mobs that target the player (1 energy per attack); hit chance depends on level gap; combat context
  enables Battle tokens (Rage, Impale, Mind Hack, Target Practice, Haste, Focus, Token Link…). Baby Bee can't attack; Precise
  shoots from range. [wiki]
- **Nectar.** Bees sip from planters (Shy twice as often). [wiki]

---

## 6. Design point — why a new bee is exciting

The pattern across the roster: a new bee rarely matters for its stats line; it matters because it **adds a new object or
rule to the shared space around the player** and **interacts with tokens other bees already make**.

| Bee | The new thing on the field | The interaction that makes it click |
|---|---|---|
| Hasty / Shocked / Ninja / Photon | Haste coins | You get faster → you reach more coins before they fade; Haste is **fuel** for Windy's Tornado |
| Looker / Commander | Focus coins | Crits start popping (green numbers); Melody doubles them |
| Music | Focus + Melody + Token Link on one bee | The Link pickup activates a burst of buffs at once |
| Rascal / Bumble / Bomber… | Bomb coins | 5-s Bomb Combo rewards chaining bombs; Token Link chains them for you |
| Stubborn / Carpenter / Vector | Marks (poles with visible circles) | Changes *where you stand*; linking marks; Vector's triangle and Surge use marks |
| Honey / Festive | Honey Marks | Convert in the field — a new reason to stand somewhere |
| Bubble / Tadpole | Bubbles on flowers | Pop by walking; refills flowers; frogs and tornadoes and fetch balls pop them too |
| Fire / Demon / Spicy | Flames | Stand near for Flame Heat; Spicy summons extra Fire Bees; Precise spends the heat |
| Baby | Baby Love | Flat x2 and loot luck — a simple jackpot |
| Buoyant | Balloons that float and swallow pollen; gold balloons; Surprise Party raining tokens for the server | Stand under them; they carry pollen home; they turn bubbles gold |
| Fuzzy | Fuzz bombs that run away; Pollen Haze | Chase targets; flowers visibly grow bigger (pollination) |
| Precise | A 3-target shooting gallery | Run the targets, or stand on one to be "shot" for a bag conversion |
| Vector | A triangle drawn between you, the bee and the coin | Your position shapes the area collected; marks inside power it |
| Photon | Beams raining from the sky | A visual storm that strips flowers bare |
| Windy | A tornado that eats your Haste; a rain cloud in another field | Two bees combine (Haste bees feed it); cross-field reason to travel |
| Cobalt / Crimson | A pulse that hops across your same-colour bees | Rewards a colour-committed hive |
| Digital | Corrupted field, duplicated floating coins, ☺ stamps | Every other token can now come twice |
| Puppy | A ball you kick back and forth with the bee | An actual minigame with a combo counter and treat payout |
| Tabby | Claw scratches; permanent love stacks | A long progress bar on one bee (10 → 110 pollen) |
| Vicious | Spikes from the ground on every mob | Combat pays honey tokens |
| Bear | You turn into a bear | Visible self-transformation; multiple morphs multiply |
| Gummy | Goo puddles | Paints the field; feeds Gummy Morph |
| Festive | Gifts for everyone on the server | Social, announced moment |

Common threads that make this satisfying:
1. **A visible object with a short fuse** (4–24 s coins, 4-s bubbles/flames, 5-s Inspire, 5-s Bomb Combo) → constant small
   decisions about which to grab first.
2. **Layered cadences**: bread tokens every ~18 s per bee, events every ~1 min, server moments every ~8 min.
3. **Bees feeding each other**: Haste → Tornado, Focus × Melody, bombs × Token Link × Bomb Combo, marks × Triangulate ×
   Mark Surge, flames → Flame Heat → Target Practice, bubbles × gold balloons, Digital duplicates everything, Boost and Mark
   counts trigger star passives.
4. **Multiplicative buffs** so the 20th bee can still double income.
5. **Audio rising in pitch with stacks** (Inspire, Rage, bubble pops, Bubble Bombs) and announced server moments.
6. **Levels make every ability bigger**, not just the stat line.

### 6.1 What a high-level player's field looks like [inferred]
50 bees, each with 1–4 tokens of ~18–60 s period → roughly 2–4 new coins per second; at 4–8 s lifetime (up to x1.45 with
lifespan) that is ~10–30 coins on the field at once, plus 3+ linked mark poles with glowing rings, a dozen bubbles and
flames, 1–3 balloons drifting, a tornado sweeping, Beamstorm beams falling, fuzz bombs running, a frog hopping, Precise's
targets, Vector triangles flashing — and a buff bar of 15–25 icons with stack counts at the top of the screen. The player is
in constant motion along a route that passes through marks and coin clusters.

---

## 7. Gaps and caveats
- Exact flower-choice AI (radius around the player) and token spawn position (at the bee vs near the player) are not stated
  in the pages I read; the spawn-at-bee reading follows the "bee pauses then spawns" wording. [unverified]
- Token lifetime interpretation of `Collectible.Dur` is cross-checked on one token (Smile = 4 s ≈ wiki "roughly 4 s").
- Per-level gather bonus conflict: 5% (code quote on Bond) vs 10% (Stats page).
- Bee Stats Table convert numbers for Demo (200 vs 330 on bee page), Spicy (200 vs 300), Cobalt/Crimson (120 vs 140) differ
  between template and bee page — the bee pages look more recent.
- The "Inspire x2 then x6" phrase from the brief has no wiki source; Inspire is linear (1 + stacks).
- Datamined values are dated Dec 2024; later balance changes may exist.
