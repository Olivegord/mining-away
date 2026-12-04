# Bee Swarm Simulator: mobs, bosses, challenges, timed world events, and what pulls players around the map

Research date: 2026-12-03. Source: Bee Swarm Simulator Fandom wiki, read as raw wikitext through the MediaWiki API (about 60 pages: Mobs, Mob infoboxes for every field mob and boss, Rogue Vicious Bee, Wild Windy Bee, Wind Shrine, Stick Bug Challenge, Ant Challenge and all ant pages, Robo Bear Challenge, Robo Party, Retro Swarm Challenge, Memory Match, Day/Night Cycle, Night Bell, Fireflies, Bean Bug, Aphid, Leaves, Puffshroom, Sprout, Special Sprout Summoner, Bloom, Mythic Meteor Shower, Honeystorm, Snow Storm, Snow Machine, Wealth Clock, Dispensers, Field Booster, Field Boost, Field Wind, Planter, Stinger, Vicious Bee Egg Claim, Loot Luck, Energy, Hive, System Page (Defense), Polar Bear / Brown Bear quest tables, Quest Givers, Bee Bear, Bee Bear's Catalog, Snowflake, Gingerbread Bear, Stockings, Honeyday Candles, Samovar, Naughty List, Onett's Lid Art, Gummy Beacon, Beesmas Feast, Beesmas Tree, Present, Festive Bean, Snowbear, Chicks, Commando Chick, Mondo Chick, Onett, Bubble Bee Man, Sun Bear, FAQ).

Conventions: numbers are the wiki's (base values before player Defense / Loot Luck / Honey From Tokens). "Unverified" marks anything the wiki does not state plainly or that I inferred.

---

## 0. The core mechanics every fight rests on

| Mechanic | How it works (wiki) | Why it matters |
| --- | --- | --- |
| Bees fight, the player dodges | The player never attacks directly (except tools hitting some things, coconuts, Star Saw). Bees attack whatever mob is near the player. If the player goes too far, bees stop attacking and follow the player back. | The player's job in combat is **positioning**: stay inside bee range, outside the mob's hit. Every fight is a spacing game. |
| Level accuracy | A bee below a mob's level has a chance to miss; the further below, the more misses. Equal or higher level never misses. (Retro Swarm: -50% accuracy per level below.) | Mob level is a hard **gate on bee level (bond)**. King Beetle (7), Tunnel Bear (9), Coconut Crab (12) are each "come back when your bees are level N". |
| Energy | Each gather/attack costs 1 energy; at 0 the bee flies home and sleeps 30 s. | Long fights drain bees; energy (Polar Power from Polar Bear quests) is a fight stat. |
| Aim-then-lunge | Ladybug, Rhino Beetle, Spider, Mantis, Werewolf, King Beetle all pause to aim, then lunge at where the player *was*. Move after they lock and they miss. Jumping also confuses them (they lunge at the jump point). | The universal dodge. Terrain helps: hide behind bamboo, cactus, pumpkins, the obby block; mobs bounce off it. |
| Frozen Field Defenders glitch | Continuous jumping freezes field defenders (they stop attacking) — but bees must already be aggroed. | Shows how readable/cheesable field mobs are; the game tolerates it. |
| Loot rings | Since 2019-02-01 a defeated mob drops a **ring of tokens** around where it died (King Beetle: around the lair centre; Tunnel Bear: a straight line). Tokens must be walked over (or grabbed by Token Link / Tornado / Cub Buddy / frogs). | Killing is followed by a short **collect run** — a physical payoff moment. Tokens near a still-dangerous boss are a risk/reward choice. |
| Personal vs public loot | Field mobs a player spawned drop tokens only that player can collect. "Public" mobs (Aphids, Mondo Chick, Sprouts, Bean Bugs) drop for everyone. | Two social modes: private chores and shared scrambles. |
| Loot Luck | Chance of an item = 1 − (1 − base)^luck; roughly every +100% Loot Luck is one extra roll on every drop. Belts +25…+102%, Gifted Baby Bee +25%, Baby Love +50%, Clover badge up to +50%. Does not affect amulets, chicks, hatching. Also rolls what non-honey token a field "honey token" becomes. | A gear stat that makes *every* kill and *every* field token better — combat and gathering share one luck stat. |
| Monster Respawn Time | Gifted Vicious Bee hive bonus: −15% respawn on all timed mobs (Stump Snail 96 h → 81.6 h). Mondo Chick is exempt. | A stat that directly speeds the rotation loop. |
| Battle Points / Bond | Each kill gives Battle Points (badges) and Bond (bee XP) to every bee in the hive (Ladybug 5 bond, Spider 40, Werewolf 75/750, King Beetle 500, Tunnel Bear 1,000, Stump Snail 2,000, Coconut Crab 2,500). | Kills are a levelling source parallel to treats. |
| Defense | Player Defense reduces damage by a %; max 60% without the Coconut Canister shield (Demon/Diamond Mask +35%, Crimson+Cobalt Guards +10% each, Shell Amulet +5%). Coconut Canister's Emergency Coconut Shield gives 100% Defense + x1.25 bee attack for 10 s when you take a hit. | Gear answers danger. |

### Player health and being knocked out (section 5 of the brief)

- The wiki has no dedicated player-health page (Health, Player, Defense pages do not exist). Mob damage figures (15 for a Ladybug, 1,000 for Tunnel Bear, 10,000 for Cave Monster) imply a player HP pool of about **100** (unverified; consistent with "Tunnel Bear one-shot", "Coconut Crab contact 180 may instantly kill with low defense", "Naughty List coal deals lethal damage").
- What dying costs, from the pages that mention it:
  - **All bees fly back to the hive and sleep** (30 s; Shocked Bee 15 s). Since a patch they **do not recover energy** from this (to stop people resetting for full energy). Summoned/temporary bees are not sent home.
  - The player respawns at the hive (Hive page: bees go to the hive "when the player dies"; respawn location at the hive is implied, not stated — unverified).
  - **Pollen in the bag**: the Tunnel Bear and King Beetle strategy sections tell players to "empty your bag" because "there's a chance they might die and lose their pollen". No mechanics page confirms it; treat as **probably true but unverified**.
  - Lost on death: Bear Morph, the placed **sprinkler** is removed ("until the player dies or leaves the game"), the **Ant Challenge ends** on death, a **King Beetle's health resets** (but Commando Chick and Stump Snail keep their damage), Tunnel Bear despawns/you lose that attempt, Coconut Crab resets when you leave the field. Splinter Trap can bug and persist.
  - Not lost: honey, items, eggs, bees, progress, quest progress. No XP loss, no item drop, no corpse run.
- Harshness verdict: **mild**. Death costs time (30 s of sleeping bees plus the walk back), possibly a bag of pollen, and the current boss attempt. The real cost of danger in BSS is **"you can't do this yet"** (a gate), not "you lose what you had". The Naughty List even *rewards* being killed (Lump of Coal beequip + Beesmas Repentance buff) — Onett treats death as a joke prop.

---

## 1. Field mobs ("regular mobs") — the respawn-timer rotation

Field mobs defend a field and attack a player who enters. Each player effectively has **their own instance** of each field mob and its own respawn timer (tokens are personal; another player's King Beetle may be in the same lair). Timer shows as a floating countdown where the mob was.

| Mob | Fields (level) | HP | Dmg | Respawn | Guaranteed | Notable drops (Loot Luck raises chance) |
| --- | --- | --- | --- | --- | --- | --- |
| **Ladybug** | Mushroom (1), Clover (2), Strawberry x2 (2, 3) | 12 / 20 / 28 | 15 | 5 min (4:15 w/ Gifted Vicious) | 1 Battle Pt, ~75 honey in 4 tokens, 5 bond | Ticket 2% (1/5/10), Strawberry, Gumdrops, Treat, Royal Jelly (uncommon), Robo Pass, Magic Bean, Red Extract, Field Dice, Honeysuckle, Bitterberry, Neonberry (very rare), Ant Pass (very rare), Rascal Bee Egg (exceptionally rare), Pink Balloon; Beesmas: Elf Cap, Gingerbread Bear |
| **Rhino Beetle** | Blue Flower (1), Clover (2), Bamboo x2 (2, 3), Pineapple (5) | 10 / 16 / 22 / 34 | 18 | 5 min | 1 BP, ~75 honey; Beesmas Snowflake | Ticket 2%, Blueberry, Gumdrops, Treat, Royal Jelly, Blue Extract, Robo Pass, Whirligig, Magic Bean, Micro-Converter, Neonberry, Bumble Bee Egg (exceptionally rare); Beesmas Single Mitten, Bubble Light |
| **Spider** | Spider Field (4) | 100 | 20 | 30 min | 10 BP, 1,000 honey, 40 bond | Ticket **25%** (1–25), Bitterberry, Gumdrops, Royal Jelly, Treat, Pineapple, Field Dice, Glue, Enzymes, Magic Bean, Robo Pass, **Stinger** (very rare), Star Jelly, Spider sticker, Diamond/Gold Egg (unfathomably rare), White/Black Balloon |
| **Mantis** | Pineapple (4), Pine Tree x2 (5, 6) | 115 / 140 / 165 | 20 | 20 min | 5 BP, 250 honey | Ticket 20%, Blueberry, Pineapple, Treat, Gumdrops, **Moon Charm**, Robo Pass, Royal Jelly, Micro-Converter, Smooth Dice, Neonberry, Whirligig, Oil, Glitter, Silver Egg (extremely rare), Diamond Egg, Gifted Gold Egg |
| **Scorpion** | Rose x2 (5, 6) | 170 / 200 | 25 | 20 min | 5 BP, ~1,000 honey | Ticket 2/15, Gumdrops, Royal Jelly, Treat, Strawberry, Pineapple, **Stinger**, Red Extract, Field Dice, Bitterberry, Glitter, Enzymes, Robo Pass, Gold Egg, Gifted Silver Egg |
| **Werewolf** | One wolf for Cactus + Pumpkin + Pine Tree (7), spawns at Werewolf's Cave mouth | 250 | 35 | 60 min | 25–50 BP, ~5,000 (infobox) / 50,000 (drops table) honey, 75–750 bond | Ticket **50%** (1–25), Gumdrops, Treat, Sunflower Seed, Pineapple, Royal Jelly, Micro-Converter, Glue, Oil, Robo Pass, Star Jelly, Loaded Dice, **Night Bell** (exceptionally rare), Diamond Egg, Gifted Silver Egg |
| **Cave Monster** | Inside Werewolf's Cave (11), guards a Gold Egg token at the cave's end | 400 | **10,000** (one-shot) | 30 min | 1 BP, no honey | Honey Bee Egg (only source). Invisible in the dark (shown only during Honeystorm / Meteor Shower / Snow Storm), whispers as you approach. Purpose: a **dash-for-the-egg gauntlet**, not a fight. |

Player behaviour per mob (wiki strategy sections):
- Ladybug/Rhino: aim → lunge; step aside after it locks. Hide behind bamboo stalks.
- Spider: stand on the first Bamboo Obby block (spider lunges into it), or glide over it.
- Mantis: huge jump range; stay at the edge of its range, circle wide so it undershoots.
- Werewolf: put a cactus/pumpkin between you; it bounces off. Or run around a pine tree.
- Every field mob: jump at the right moment; the mob lunges at the jump point.

Design reading:
- **Timers are graded 5 / 20 / 30 / 60 minutes**, matched to danger and loot quality. Ticket chance scales with timer (2% → 20–25% → 50%). The long-timer mob is worth a detour; the 5-minute ones are "clear as you pass".
- The mob is the **field's gatekeeper**: you cannot farm Rose Field peacefully until the scorpions are down, so killing is part of arriving at a field.
- **Quests convert timers into travel.** Polar Bear has 20 random, endlessly repeatable quests, most of which say things like "Collect 300,000 Rose pollen, Defeat 12 Scorpions" or "Defeat 30 Ladybugs", "Defeat 2 Werewolves" (Werewolf respawns hourly — that quest *takes two hours*). Each grants permanent Polar Power (+5% max bee energy per stack). Brown Bear repeatables: "Defeat 25 Rhino Beetles", "Defeat 10 Ladybugs". Onett's Star Journey: 100 Ladybugs, 200 Rhino Beetles, 1 King Beetle, 5 Werewolves... Because one field holds 1–2 of a mob, a quota of 12 Scorpions forces visits every 20 minutes across a session. **The respawn timer plus the kill quota is the rotation engine.**

---

## 2. Bosses and mini-bosses

### 2a. Personal bosses (each player fights their own, long cooldowns)

| Boss | Where / how reached | Lvl | HP | Damage | Cooldown | Fight mechanics | Rewards |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **King Beetle** | King Beetle's Lair, behind a see-through wall between Blue Flower and Clover fields | 7 | 2,500 | 40 per hit; touching his yellow "aura" hurts | 24 h (20.4 h with Gifted Vicious) | Same aim-and-lunge pattern, bigger; he side-steps to cut you off. Strategy: run the lair's edge, stop, let him lock, jump away. **Dying resets his HP.** Wiki rule of thumb: 20–25 bees, all level 7. | First kill: 150 BP, 500 bond, 1,000,000 honey, 100 Treats, 1–5 RJ, 5 Tickets. After: same + Moon Charms (5–100), Gumdrops, RJ. **King Beetle Amulet 1/7 chance** (not affected by Loot Luck). Possible: Ant/Robo Pass, extracts, Glue/Oil/Glitter/Enzymes, Purple Potion, Night Bell, Silver/Gold/Diamond/Star Egg, hive skins. |
| **Tunnel Bear** | White Tunnel, dropped into through the Instant Converter's chimney near Science Bear | 9 | 10,000 | **1,000 (instant kill)** on touch; hitbox wider than body | 48 h (40.8 h) | Bear drops through the roof near the entrance (can crush you), then walks slowly and steadily at you down a tunnel that **narrows**. **2:30 timer** above his head; he can walk the whole tunnel in less than that. You walk backwards in front of him, just inside bee range. Turning around him only works near the entrance. Tokens drop in a line and auto-collect. Teleport pad mid-tunnel to exit. | First kill: 200 BP, 1,000 bond, 5,000,000 honey and a **Gifted Silver/Gold/Diamond or Star Egg**. After: 5 RJ, 10 Tickets, 20 Moon Charms guaranteed, plus big possible pool (Treats up to 50,000, eggs, Night Bell, Purple Potion, hive skin, Bear Bee Voucher). |
| **Stump Snail** | Stump Field (circles the rim) | 6 | **30,000,000** | 30 on contact with its head only; never attacks on purpose | 96 h (81.6 h) | A **damage sponge**: health *saves* across sessions, so it is a multi-day project you chip at while AFK (Cub Buddy grabs tokens). Fight-boost items (Stinger, Oil, Tropical Drink) speed it. Players use it to pre-charge Rage/Focus tokens. | Shell Amulet (at least bronze), 30,000,000 honey, Glue 1–100, Star Jelly 1–10; possible Tickets 50–250, RJ 10–1,000, Treats up to 10,000, eggs incl. Mythic Egg, hive skin. |
| **Coconut Crab** | Coconut Field (35-bee zone), emerges from Coconut Cave | 12 | 250,000 | Claw 40 (7 jabs ×3 = 21), Coconut 150 (8 falling, first aimed at you), Contact 180 | 36 h (30.6 h) | Alternates: lines up with you and jabs (walk/glide past it as it locks), then retreats to the back wall and jumps 8 times dropping coconuts (keep moving, corners). **2-hour timer**; **leaving the field (even jumping too high) resets its HP**. Reward quality scales with **kill time**. Defeating it **unlocks Coconut Cave** (Coconut Dispenser, secret tokens). | Coconuts, Micro-Converter, Tropical Drink, Bitterberry, Star Jelly guaranteed; possible Glitter/Oil/Glue/Magic Bean, Robo Pass, Neonberry, Night Bell, Atomic Treat, eggs incl. Mythic, hive skin, Star Treat. Drops scattered across the field, visible only to the killer. |
| **Commando Chick** | Commando Chick's Hideout behind vines next to Brown Bear and the Wealth Clock (needs Clippers/Scissors/Scythe to cut the vines once) | 3 → 25 | 150 → 10,000,000 | 20 collision, 50 grenade | 30 min (25.5) | Runs around; periodically hides in its **egg** (blocks most bee attacks) and throws grenades (1 at >2/3 HP, 2 below, 3 below 1/3, 4 below 1%). HP **saves**. **Levels up with your personal capture count**: 2 kills → lvl 4 (2,000 HP), 13 → lvl 8 (50k), 36 → lvl 12 (300k), 72 → lvl 16 (1M), 119 → lvl 20 (10M), 196 → lvl 25. Anyone can damage it. | Honey scales with level (2,400 → 18B). **Fixed milestone rewards by capture count**: 5th Glue, 10th Gold Egg, 15th Star Jelly, 20th Blue Extract, 25th Ticket, 30th/40th Stinger (+Ant Pass), 50th Mythic Egg, 100th Star Treat, 200th Commander Bee Egg. Loot Luck does not apply. |

Notes:
- **Gated by bee level and by the cooldown**, not by keys. The first-kill reward is the prize (Tunnel Bear's gifted egg; King Beetle's amulet chance; Coconut Crab unlocking a cave).
- Commando Chick is a **personal endless ladder**: every capture makes the next harder and the milestone list says exactly what the next capture is worth. A 30-minute timer makes it a habitual stop.
- "Stuff that saves HP" (Snail, Commando) vs "must finish in one go" (King Beetle, Tunnel Bear, Crab) is a deliberate split: patience projects vs skill attempts.

### 2b. Server-wide / roaming bosses (everyone on the server can join)

| Event | Trigger & frequency | Where | Mechanics | Rewards & split |
| --- | --- | --- | --- | --- |
| **Mondo Chick** | **Every hour on the hour** (UTC-aligned, unaffected by respawn stats). Countdown printed on the side of the Mountain Top Shop. Server message "Mondo Chick has spawned!". | Mountain Top Field (needs Lion Bee Gate) | Lvl 8, 300,000 HP, 75 dmg, big hitbox, random direction changes. **Loses 333 HP/s on its own** (reaches ~300 HP at 15 min). Hides in egg: blocks attacks until 7,500 damage or 23 s. Escapes after 15 min ("The Mondo Chick got away!"). A Rogue Vicious Bee on Mountain Top will damage it. | Everyone who damaged it gets tokens (public). **Speed tiers**: Mondo Chick Blessing x10 under 5 s … x5 under 1 min, x4 to 2:30, x3 to 5:00, x2 to 10:00, x1 to 15:00, plus personal fastest-time record in chat. Drops: honey, Treats, Bitterberry (more if faster), Neonberry, Field Dice, Micro-Converter, Magic Bean, Star Jelly, Mythic Egg (extremely rare), Star Treat, hive skin. |
| **Rogue Vicious Bee** | Random spawn every **10–30 min**, **much likelier at night**; guaranteed with a **Night Bell**. Spike sound + jingle when it spawns. ~1 in 30–40 is **Gifted**. | Clover (1–3), Spider (2–4), Cactus (4–7), Rose (5–7), Mountain Top (6–8), Pepper (9–12) | It **hides**: a small grey spike (gold if gifted) sticks up somewhere in a field; you must **find** it; touching it starts the fight. Server-wide: "⚠ Vicious Bee is attacking {User} in the {Field}! ⚠". Pattern: 3 (gifted 4) **tracking spikes** at each player — keep moving; then **random spikes while spinning** — stand still, move only if a red circle appears under you. Red circles telegraph; hitbox is smaller than the circle and only at the base (you can jump over). Spikes 40 (50 gifted), and they damage other mobs too. Moves after each volley. Leaves if nobody is in range ("Vicious Bee left..."). HP 1,000 (lvl 1) → 68,000 (lvl 12); gifted ×2. | **Everyone who dealt any damage** gets stingers, even if they left or died: lvl 1–3: 1 (gifted 6); 4–6: 2 (9); 7–9: 3 (12); 10–12: 4 (15). Honey by damage share. +5 Stingers daily bonus on the first kill (22 h cooldown). **250 Stingers buys the Vicious Bee egg (once)** at the WANTED pad, with a server announcement. Beesmas: Icicles beequip. |
| **Wild Windy Bee** | Natural spawn about every **2 in-game day/night cycles**; or summoned by donating to the **Wind Shrine** (1-hour shrine cooldown); some Spirit Bear quests spawn 1–3. Shrine chimes swinging = a Windy Bee is out. | Starts in Dandelion, Pineapple, Pumpkin, Mountain Top or Coconut (Beesmas adds more); then hops along a fixed field graph | Hidden **inside a cloud** with a white trail — you must spot and touch the cloud. Server: "☁ {User} found Windy Bee in the {field}!". Attacks: 3 tornadoes that wipe pollen and hurt by proximity, then a telegraphed **wind gust** that flings players (no damage, but they can't fight). **Each time its HP hits 0 it levels up** (HP = 250·L² + 250) and **flies to an adjacent field**; leaves a cloud (+25% pollen, flower regrowth). 5-minute total timer, then "Windy Bee is fleeing...". | **Personal loot ring per player, proportional to damage share.** Cloud Vials (needed for the Windy Bee egg at the shrine), RJ, Sunflower Seeds, Tickets (up to 20/day), Field Dice, Oil, Magic Bean, Glitter, Star Jelly, Tropical Drink, Night Bell, stickers. **Daily diminishing returns**: "defeating it too many times in a day will greatly weaken drops". |
| **Stick Bug (Stick Bug Challenge)** | Talk to Stick Bug (needs a Translator; perched on the tallest mushroom in Mushroom Field). **Free every 36 h** or **50 Tickets** any time; also Beesmas present, quests, Onett. Server: "⚠ {User} has started the Stick Bug Challenge!". 10 minutes. | Starts in Sunflower; on each defeat moves along a fixed graph (Sunflower → Clover/Strawberry → Bamboo/Cactus/Pumpkin → Pineapple → Mountain Top …). "Stick Bug's headed to the {Field}!" | Fixed attack sequence: Splinter Trap, Spinners (blades at field corners, telegraphed), Flailing Sticks (red ring), Summon Stick Nymphs (adds), **Defense Totem** (lvl 6+: built in a *neighbouring* field, +25% defense each up to 75%; destroyed by **collecting pollen in that field** — someone has to go), Hide (goes 2-D into the flowers; **you uncover him by gathering pollen** where his shadow is), Stick Flail. **Splinter Trap** on contributors: −25% speed/jump, 3 dmg/s until you collect pollen. Each field cleared = +1 level, more HP (1,250 at lvl 1 → 2.3M at lvl 25), faster attacks. | **Score = damage × level²**, per player, shown in a side panel. Loot circle on each field. End-of-challenge amulet by score: Bronze ≥1M (lvl 5), Silver ≥8M (lvl 8), Gold ≥20M (lvl 11), Diamond ≥50M (lvl 13). Star Jelly at ≥10M score. Rare: Kazoo, Thumbtack, Camo Bandana (beequips), Stick Cub skin, Offline Voucher. Totems drop their own loot. |
| **Snowbear** (Beesmas, removed) | Summoner pad, 90-min cooldown, after Panda Bear's Beesmas quest | Spider Field | 60 seconds to kill; levels up per defeat (250 HP lvl 1 → 100k lvl 10, +5k/level after). Contact 36, snowball 60 + Frozen (no movement 2.5 s). Others' bees can hit your Snowbear; summoner gets more. | Beesmas loot. |

Patterns:
- **Hidden-then-announced**: Vicious Bee (spike in a field), Windy Bee (bee inside a cloud). Someone has to *go look*. The first finder triggers a server-wide shout naming them and the field — everyone else can run over and get a share.
- **Roaming boss on a field graph**: Stick Bug and Windy Bee each drag the server across the map along fixed adjacency, leaving loot in each field and getting stronger. A boss fight becomes a **tour**.
- **Contribution scoring**: loot by damage share (Vicious honey, Windy loot ring, Stick Bug score). Stingers from Vicious only require *any* damage — a deliberately generous rule so newcomers who tag along get something.
- **Speed tiers** (Mondo Chick blessing, Coconut Crab drops) make an "easy" fight still a skill test, and show a personal best.
- **Self-decaying HP** (Mondo 333/s; Stick Nymphs, Festive Nymphs lose HP over time) means weak players still eventually win — just less.

---

## 3. Challenges (opt-in, instanced or semi-instanced runs)

### Ant Challenge
- **Access**: 20 bees to pass the Ant Gate. **1 Ant Pass per run**: free one every **2 h** from the Free Ant Pass Dispenser (cap 10 held), more for Tickets at the Ant Pass Dispenser, plus drops (Ladybug, King Beetle, Tunnel Bear, Rage Aphid, Robo Party).
- **Run**: 5 minutes. Bag pollen is converted on entry; you have 100% instant conversion inside. Ants arrive in **waves**; you **advance the wave by filling a meter on the anthill with pollen** (4,000, then +2,000 more each wave). So gathering summons harder enemies: the player chooses the pace. Ant levels 1–16 by wave.
- **Enemies**: Regular Ant (straight lines, 25 HP lvl 1, ignores you), Army Ant (pounces, defensive, 50 HP), Flying Ant (fast, long pounce, low HP), Giant Ant (every 5th wave, 500–9,100 HP, 60 dmg, tanky), Fire Ant (later; leaves burning trails 30 dmg that stack up on the field). From **wave 8, lawnmowers** charge down lanes, telegraphed by flashing red doors; faster and more frequent over time; 50 dmg.
- **Ends** on death, leaving, or time-out.
- **Rewards**: score = ants defeated. Ant Amulet tier by score (Bronze 0–24, Silver 25–49, Gold 50–99, Diamond 100–149, Supreme 150+); you choose to keep the old amulet or take the new roll. Plus RJ, honey, and one item from a list (treats, Neonberry, Jelly Beans, Robo Pass, beequips like Bandage/Bottle Cap/Candy Ring, x2 Convert Speed Voucher).
- **Quest hook**: Panda Bear's 15 ant quests (Diamond Egg after 5, Star Egg after 10), Onett, Riley/Bucko Bee quests ("defeat Fire Ants").
- Danger-dependence: **high** (dodging is the whole game). But the structure — *gathering pushes the wave forward, and you set the tempo* — doesn't need damage.

### Robo Bear Challenge (the roguelike)
- **Access**: 15 bees for Robo Bear; **1 Robo Pass per run** (free one every 22 h at the 30-bee-zone dispenser, Ticket dispenser, frequent mob drop).
- **Structure per round**: get 2 quests (one free quest reroll per run) → pick one → **draft bees**: choose 3 of your hive (later rounds +2 each), rerollable for Cogs; all other bees are **shut down** → **shop**: 3 upgrade offers, rerollable, lockable, paid in **Cogs** (start with 10) → 5 minutes to complete the quest (e.g. collect X colour pollen + defeat N Mechsquitoes) under a Challenge debuff (capacity, tool pollen down). Finish fast for a speed bonus (under 3:45). Cogs earned per round, reroll cost = base (4 → 12 by round) × (1 + count/2).
- **Enemies spawn across the whole map** during a round: Mechsquito (shoots toxin: slows you and cuts pollen), Mega Mechsquito (6-shot barrage, lvl 13+), Cogmower (roams, mows flowers, 50 contact dmg), Cogturret (shoots rolling cogs along 4 directions, then sinks invulnerable), **Golden Cogmower** (only 3 per run, the only one that drops loot).
- **Upgrades** (~70, Common/Rare/Epic/Legendary/…, rarity weight shifts toward rare by round): many are **trade-offs with a red downside** — Sharpen x1.2 attack / x0.9 capacity; Overfit: Red x1.25 red pollen / x0.9 capacity; Crypto +3 cogs/round / x0.8 pollen; GPU x1.25 pollen / −4 cogs; Expansion x1.25 capacity (cap 100 → x26); Multithread (ability tokens during battle); beeBay (+1 bee option); F5 (+1 quest reroll). **Economy upgrades vs power upgrades** is the core choice, like a deckbuilder.
- **Milestones**: round 5 Bronze Cog Amulet, 10 Silver, 15 Gold (unlocks Glitched Drive crafting), 20 Diamond (unlocks buying Digital Bee), 25 Supreme + Robo Cub skin. Ends on time-out, quit, leaving, or hatching/transforming a bee; all Cogs vanish.
- **End rewards**: honey, 1–2 **Drives** (Red/White/Blue; Glitched from round 10+, guaranteed at 20 on a 22 h cooldown) — Drives feed the Robo Bear's permanent upgrade system — plus 3 items scaling with round (dice, waxes, potions, eggs up to Gifted Mythic).
- Danger-dependence: **medium**. The mobs are pressure, but the identity is **quest + draft + shop + escalating rounds**. Strip the damage and it still works (the mobs could be "things that eat your flowers / slow you").

### Retro Swarm Challenge (2025-26)
- Separate place via portal; lobby cubes of up to 4 players; co-op **tower-defence**: Slimes (roll straight to the hives, mow flowers) and Zombies (chase nearby players, else go for hives). 10 leaks = game over; 30 rounds; new round every 2 minutes.
- Start with **no honey and all bees locked**: earn **Bricks** (from kills, leaves, **Brick Blooms** which pop from pollen gathered near them and pay the whole server), spend at a shop on unlocking bees (pick 1 of 3 from your hive), renting/levelling rental bees, weapons (Classic Sword → Firebrand → Rocket Launcher → Illumina; Trowel builds walls) and buff food. Honey converts to Bricks at exponentially rising price.
- Score = 100k × rounds + 10 × bricks + damage share. Rewards Tickets, dice, waxes, vouchers.
- Danger-dependence: low for the player (enemies target hives); the threat is to a shared objective — **a cozy-compatible model**.

### Memory Match (minigames on a cooldown)
| Machine | Where | Cost | Cooldown | Board / chances | Main prizes |
| --- | --- | --- | --- | --- | --- |
| Memory Match | In front of Pro Shop | Honey | 2 h | 4x4, 3 chances +1 per Hotshot badge (Clover, Sunflower, Pumpkin) | RJ (two pairs, ~80%), Tickets, fruit, Moon Charm, Magic Bean, rare Glitter |
| Mega Memory Match | Badge Bearer's Guild | Honey | 4 h | 4x4, +1 per Ace badge | RJ, Tickets, Micro-Converter, Field Dice, Glue, Coconut, rare Star Jelly |
| Night Memory Match | On top of the Bear Gate near Bubble Bee Man — **reachable only at night** via moon platforms (needs Moon Amulet) | Honey | 8 h | 4x4, +1 per Master badge | Moon Charms, Magic Bean, Glitter, Stinger, rare **Night Bell**, Star Treat (≈1 in 1.5M) |
| Extreme Memory Match | Near Pepper Patch | Honey | 8 h | 4x5, 5 chances +1 per Grandmaster badge | Star Jelly, RJ, Tickets, extracts, Tropical Drink, Cloud Vial, rare eggs |
| Winter Memory Match (Beesmas) | Near Pine Tree Forest | Snowflakes | 4 h | 4x5 | Gingerbread Bears, waxes, eggs |
| Spirit Bear quest match | Given by quests | free | — | 4x4 | RJ, Glitter |
- Board: 8 (or 10) pairs drawn from a weighted pool **without replacement**; a "chance" is a flip of two cards; a match also costs a chance. Badges (field mastery) buy extra flips — **gathering mastery feeds a memory puzzle**. "Winner!" / "Better luck next time!" in chat.
- No danger at all. Pure skill + luck on a timer, sited at landmarks so checking them is a route.

### Robo Party (Beesmas 2022+, removed between events)
- Robo Party Cake unlocked by Robo Bear's quest; **every 3 h** a player can start a **server-wide 3-minute party**: Party robots spawn and *stay* in fields across the map; the server must clear them all. Success: everyone gets **Robo Party Blessing**, starter gets items and **rank goes up**; failure lowers the rank. Higher ranks spawn more, higher-level robots (Cogturrets from rank 5, Mega Mechsquitoes from 15). First-time rank rewards: Tickets = rank, Stinger, Balloon, plus a fixed item (Ticket Planter at 10/20, Drives from 19).
- A personal ladder whose rungs are **public events** — your progress needs other players' help.

---

## 4. World timers and events

### 4a. The clock (what happens when)

| Cadence | Thing | Scope | What it does |
| --- | --- | --- | --- |
| Continuous | Leaves in fields | Personal tokens | Gather the tile under a leaf → field-typed item (blueberry in blue fields). **~1/107 a leaf spawns an Aphid**, more likely in fields **nobody has visited lately**. Mountain Top leaves are rare but always aphid/good loot. |
| ~10–30 min | Rogue Vicious Bee | Server | Hidden spike; see above. Much likelier at night. |
| ~30 min | **Bean Bugs** | Public | Passive bugs appear in a field in groups, hop around spitting **Jelly Bean** tokens (stat buffs) for anyone, then hop to other fields. Can be summoned at the Wind Shrine (donate eggs). |
| :00 every hour | **Mondo Chick** | Server | Shared hourly boss; see above. |
| :15 and :45 every hour | **Puffshrooms** | Spawn is world, loot is personal | Mushrooms appear in random fields; **you "fight" them by gathering pollen near them** until a meter fills (5-minute timer). Popping releases 0–4 spores that fly to other fields and make child Puffshrooms; children **level up if they reach fields their ancestors (last 8 generations) haven't visited**, which raises rarity odds (Rare 5+, Epic 8+, Legendary 10+, Mythic 12+). Loot depends on rarity, level and **your contribution**; daily diminishing loot. Rare+ give a 3-hour **Puffshroom Blessing** (pollen, capacity, honey-from-tokens, up to 100 stacks; doubled on new fields). Players coordinate "bounce" strategies, one player per field. Also spawned by planters (Ticket/Sticker planter 100%, others 10–33%) — the planter "smokes" at 95% growth as a tell. |
| Every 2 in-game days | Wild Windy Bee natural spawn | Server | Cloud in a field; see above. |
| Each night (~2 min 35 s) | **Night** | Server | Day used to run ~10–30 min (avg ~20; current length unverified), then a ~2:35 night with its own music ("mountaincall"). Night brings: **Fireflies** (a group of 8 lands in a circle in one of six fields; walk near each to make it fly up, leaving sparkles; scaring all eight drops a prize: Moon Charms, Glitter, Star Jelly, Night Bell, Star Treat 1/1,000,000, star-sign stickers; three rounds per field, then they move); **higher Rogue Vicious Bee chance**; **Moon Sprout 60% chance** per night and planted sprouts are 60% Moon Sprouts; **moon platforms** become solid (with Moon Amulet) to reach Bubble Bee Man, the Night Memory Match and the Diamond Mask; darkness hides the Cave Monsters. Anyone with a **Night Bell** can force night ("{User} has summoned nighttime..."), guaranteeing a Vicious Bee and a Moon Sprout. |
| Random / summoned | **Sprouts** | Server, public tokens | A beacon of light marks a sprout in a field with a pollen counter; everyone gathering there counts it down; it grows; at 0 it bursts and **scatters tokens over the field** (Ticket, RJ, Treats, crafting materials; Rare→Silver Egg, Epic→Gold Egg, Legendary/Supreme→Diamond Egg; Moon/Gummy/Festive variants). Field-flavoured loot (red field 4× strawberries, Pineapple 7× pineapples). Despawns after 5 min untouched. Server message on spawn. Sources: random, **Magic Bean** (anyone can plant one), **Special Sprout Summoner** (all 8 Legendary types discovered, every 16 h), Festive Bean (2 h). |
| Every 3 h | **Sticker Sprout** in the Hive Hub | Server (public servers) | Announced in advance ("about to spawn..."). Needs 1 billion pollen from the crowd; scatters stickers, waxes, eggs. Wiki tip: stay in one spot, far loot is taken by others — a **communal scramble**. |
| Random / summoned (4 h cd) | **Honeystorm** | Server | 20 s; golden fog, honey tokens (and some tickets) rain on every field. Summoned at the pad near Brown Bear (4 Legendary types discovered); also random. Server message + voice line. Bigger flowers = more honey per token. |
| Summoned (22 h cd) | **Mythic Meteor Shower** | Server | 3 min; meteors hit 3 random fields (rotating ~every minute); stand in a meteor's purple circle to release a line of reward tokens leading to the next meteor; smaller meteors = rarer items. Summoner needs 3 Mythic types; summoner's meteors also convert pollen *for the summoner* — others catching a meteor double that. Also lights up the dark cave. |
| Random / summoned (Beesmas) | **Snow Storm** | Server | 20 s of Snowflake tokens on every field (event currency). Snow Machine (Bucko Bee's Beesmas quest) every 2 h. |
| Hourly (play-time) | **Wealth Clock** | Personal | Stand on it once per hour of play: +1% honey per pollen (stacks to +5%) and 1, 2, 3, 4, then 5 Tickets per use. **Resets if you leave the game** (15-min grace). A pure "stay online" reward. |
| 45 min / 4 h / 22 h etc. | **Boosters and dispensers** | Personal | Field Booster (20 bee types, 45 min): +100–300% pollen to a *random* mixed field for 15 min — tells you where to go. Red/Blue Field Boosters likewise. Coconut Dispenser (after Crab, 4 h). Free Ant Pass (2 h), Free Robo Pass (22 h), Free Royal Jelly / Glue (22 h), Club dispensers (honey/treat/berry, 1 h, give Haste). Field Boosts stack x4 for 15 min (dice, glitter, boosters). Field Winds from the Wind Shrine stack x15 for 30 min. |
| 1 h | **Wind Shrine** donations | Personal (+ server effects) | Donate items → Favor → field winds, honey, Bean Bugs, a Wild Windy Bee, eventually Windy Bee egg. |
| 2 / 4 / 8 h | Memory Matches | Personal | See above. |
| 24–96 h | Personal bosses | Personal | King Beetle 24 h, Coconut Crab 36 h, Tunnel Bear 48 h, Stump Snail 96 h, Stick Bug free run 36 h. |
| 3 h (Beesmas) | Robo Party | Server | See above. |
| Planter growth (hours) | Planters | Personal | Up to 3 planted in fields; grow while you play; bees sip them in that field; harvest gives nectar (buffs), loot, maybe a Puffshroom. Reasons to *revisit* specific fields. |
| Daily | Leaderboards | Personal | Daily top lists (Mondo, Stick Bug fighters, firefly chasers, field collectors) pay 25–100 Tickets to the top 100. Daily first Vicious Bee +5 stingers. |
| Developer | **Onett's interventions** | Global | Onett (the developer) occasionally summons global meteor showers, night, special sprouts, Stick Bug challenges, Robo Parties, snow storms, Windy Bees — often under an alias — so the world feels inhabited. |

### 4b. Seasonal events — what they add structurally (Beesmas as the model)

Beesmas runs roughly late December to March (also a 2024 summer edition). Structurally it is **a second layer of NPC content bolted onto every existing place**:

1. **A visiting quest-giver with a long questline** (Bee Bear; other events: Sun Bear, Gummy Bear, Bubble Bee Man, Egg Hunt Info). His quests teach the event's systems (presents, decorations, beequips, planters, drives, stickers) and pay out a capstone (Festive Bee, Cub Buddy, a cub skin).
2. **Every permanent NPC gets one Beesmas quest**, and completing it **unlocks that NPC's "decoration" — a timed machine at their location**:
   - Brown Bear → **Stockings** (1 h): 1 beequip + 2 items.
   - Polar Bear → **Beesmas Feast** (90 min): bond to all bees + treats, scaled by Polar Power.
   - Riley Bee → **Honeyday Candles** (4 h): 3 temporary level-10 red bees for 30 min + waxes.
   - Bucko Bee → **Snow Machine** (2 h): server-wide Snow Storm.
   - Dapper Bear → **Samovar** (6 h): nectar + items, and each use makes the brew stronger.
   - Onett → **Lid Art** (8 h): 3 temporary bees, items, a Guiding Star.
   - Gummy Bear → **Gummy Beacon** (8 h): Gummy Siege, 5 fields goo-bombed with gumdrops, 3 temporary Gummy Bees.
   - Panda Bear → Snowbear summoner (90 min); Robo Bear → Robo Party Cake (3 h); Spirit Bear → Winter Memory Match (4 h); Stick Bug → Festive Nymphs in his challenge; Bubble Bee Man → **Naughty List** (8 h): a lump of coal falls on *every* player in the server; dodge it or "die" and receive a Lump of Coal beequip + Repentance buff.
   - Mother Bear → Gingerbread House (gives Gingerbread Bears; page missing — unverified detail).
   Result: during Beesmas the map has **a dozen extra cooldown stations**, each at a different NPC, each with a different timer — a dense checklist route.
3. **Presents**: one per NPC; giving one triggers a unique scene and rewards (Stick Bug sets up a reel-to-reel and starts his challenge). Gift exchange also grants an **Ornament** on the **Beesmas Tree** by the hives; each NPC's ornament is a slot on the tree with a boost. Collection display + buff.
4. **Event currencies**: **Snowflakes** (only during the event; also a 9-second buff when used) and **Gingerbread Bears** (also a treat with 1% gift chance; carried over to next year as Aged Gingerbread). Spent at **Bee Bear's Catalog**, a side-tab shop with a countdown to the event's end; every item purchasable **once**.
5. **Event drops added to existing loot tables**: every mob and boss adds Snowflakes/Gingerbread/festive beequips. Old content is refreshed rather than replaced.
6. **Event variants of systems**: Festive Sprout (Festive Bean), Festive Nymphs, Winter Memory Match, Snow Storm (Honeystorm reskin), Gift Boxes hidden around the map.

Server-wide vs personal, summarised:
- **Server-wide shared**: Mondo Chick, Rogue Vicious Bee, Wild Windy Bee, Stick Bug Challenge, Sprouts (public tokens), Sticker Sprout, Honeystorm, Mythic Meteor Shower, Snow Storm, night (and Night Bell), Robo Party, Gummy Siege goo, Naughty List coal, Bean Bugs, Aphids, Windy Bee clouds, other players' Windy Bee rain clouds ("{User}'s Windy Bee summoned a Cloud in this field").
- **Personal**: field mobs, King Beetle, Tunnel Bear, Stump Snail, Coconut Crab, Commando Chick (shared damage, personal level), Puffshroom loot, Ant Challenge, Robo Bear Challenge, Memory Matches, Wealth Clock, dispensers, boosters, planters, Beesmas decorations (though some, like the Snow Machine, have server effects).
- A recurring trick: a **personal action with a server-wide side effect** (Night Bell → everyone's night; Snow Machine → everyone's storm; Honeystorm pad; Meteor Shower; planting a Magic Bean → everyone's sprout; starting Stick Bug). The one who triggers it is named in chat — status for the giver, a gift for everyone else.

---

## 5. Death / knockout (see section 0 for detail)

Short version: dying sends your bees home to sleep for 30 s without restoring energy, respawns you at the hive (implied), drops your sprinkler, ends your Ant Challenge, resets a King Beetle or Coconut Crab attempt (if you leave the field), and **reportedly** loses the pollen in your bag (wiki advice only; unverified). Nothing permanent is lost. Danger's real job in BSS is **gating** ("your bees are too low for Tunnel Bear") and **tension during attempts**, not punishment.

---

## 6. Design reading: the rhythm of a BSS session, and how a cozy no-death game keeps it

### 6a. "Something is happening somewhere right now" — the full list

Ordered roughly from most to least frequent:

1. **Leaves / sparkles / field tokens** in the field you're in (seconds).
2. **Bees running out of energy** → walk back toward the hive (tens of seconds).
3. **Backpack full** → walk to hive to convert (a minute or two).
4. **Field mob respawned** (5 min Ladybug/Rhino; 20 min Mantis/Scorpion; 30 min Spider; 60 min Werewolf), and a **kill quota** in a repeatable quest that needs it.
5. **Rogue Vicious Bee** spawned somewhere (10–30 min), announced when found.
6. **Bean Bugs** in some field (~30 min).
7. **Puffshrooms** at :15 and :45, then spreading by spores to new fields.
8. **Mondo Chick** at :00 on Mountain Top.
9. **Night** (every ~20 min of day): fireflies, moon platforms, Vicious Bee, Moon Sprout.
10. **Sprout** beacon visible from anywhere on the map (random, or someone planted a bean).
11. **Another player's announced event**: Honeystorm (20 s), Meteor Shower (3 min), Stick Bug (10 min tour), Windy Bee found, Night Bell, Snow Storm, Robo Party.
12. **Personal cooldowns ripening**: Wealth Clock (1 h), Field Booster (45 min), Wind Shrine (1 h), Ant Pass (2 h), Memory Matches (2/4/8 h), Commando Chick (30 min), planters (hours), Beesmas decorations (1–8 h).
13. **Daily/multi-day**: King Beetle, Coconut Crab, Tunnel Bear, Stump Snail, free Stick Bug, free Robo Pass, daily Vicious stinger bonus, daily leaderboards.
14. **Sticker Sprout** in the Hive Hub every 3 h.

What this produces: a session is **gathering, interrupted on a schedule** — every few minutes a reason to leave the current field (and the map is laid out so each reason is in a different place). The interruptions are mostly **announced in chat with a field name**, visible from afar (beacon of light, cloud, fog), or printed on a world clock (Mondo countdown on the Mountain Top Shop). The player constantly decides "keep gathering here, or go to that?".

### 6b. Which BSS mechanics depend on danger, and which don't

| Mechanic | Needs danger? | What actually carries it | Cozy translation (no death) |
| --- | --- | --- | --- |
| Field mob respawn rotation + kill quotas | **Partly**. The mob guards the field and fights back. | Timers + quotas force travel; loot ring payoff. | Field "visitors" that don't hurt: a critter that steals or scatters ore, a jammed vein, a wandering creature to catch/calm/herd. Keep **graded timers (5/20/30/60 min)** and **quest quotas** ("calm 12 sand crabs"); keep the token ring. |
| Aim-then-lunge dodging | Yes (as a threat) | Readable telegraph → move. | Telegraph → move still works as a *catch/avoid-spill* skill: something pounces at where you were and knocks loose cargo or ragdolls you (owner's "hard hit only ragdolls"). The cost is time/spilled pickups, not life. |
| Personal bosses (King Beetle, Tunnel Bear, Crab) | Yes for tension, but the **gate is bee level** and the **prize is the first kill**. | Cooldown + level gate + big first reward + unlocks (Coconut Cave). | "Big jobs": a giant boulder/geode with lots of HP that your drones must crack within a time limit, gated by drone level/hardness; first clear unlocks an area/dispenser. Speed tiers instead of death. |
| HP-saving sponges (Stump Snail, Commando Chick) | **No** (snail never attacks on purpose). | Persistent progress over days; capture ladder with fixed milestones. | Perfect fit: a world-sized hard deposit your fleet chips at over days; a personal ladder object that gets harder each clear with a printed milestone list (5th clear: X, 10th: Y). |
| Mondo Chick hourly | Lightly (75 dmg). Its real hooks are **the clock, the crowd, and speed tiers**; it also self-damages. | :00 schedule, public loot, x1–x10 by speed, personal best. | Hourly shared "mother lode" / big geode / meteor that lands at :00 in a known spot; everyone's drones pile in; reward multiplier by how fast the server cracks it; it "escapes" (crumbles to dust) after 15 min. No damage needed. |
| Rogue Vicious Bee | Yes (spikes) — but the **hide-and-seek** and **"any damage = stingers"** parts don't. | Hidden in a field, found by looking, announced, contributors share. Currency (stingers) adds up to a once-only big purchase (Vicious Bee). | A shy creature/rare vein hiding in some biome (a glint, a tail sticking out); whoever finds it triggers an announcement; everyone who helps gets a token currency; 250 tokens buys a unique drone. Night makes it more common. |
| Wild Windy Bee | Mild (tornado chip damage, wind fling = no damage). | Hidden in a cloud; **flees field to field along a graph, levelling up**, leaving loot and a bonus cloud each time; damage share; daily diminishing returns. | A chase: a "wind spirit" or runaway ore cart that hops between biomes; each catch levels it and leaves a bonus; the server follows it. Gust that flings players (no damage) is already cozy. |
| Stick Bug Challenge | Some (splinters, flails) — but its core is a **10-min server tour** with **pollen-based mechanics**: uncover the hidden boss by gathering, destroy totems in *other* fields by gathering. | Score = contribution × level²; amulet tiers; boss gets stronger each field. | Very adaptable: a 10-minute "festival" where a giant something moves biome to biome; to progress, the server must mine certain patches (uncover it, break its "shields" in neighbouring biomes — split the team). Score ladder + amulet tiers. Splinter trap → "tangled, slower until you dig". |
| Ant Challenge | **High** (dodging is the game). | Pollen meter advances waves: **you set the tempo**; score → amulet tier with keep-or-replace. | Keep the tempo idea: a timed pit where mining fills a meter that brings in harder rock/faster carts/lane sweepers; contact knocks you over and costs time; score → amulet choice. |
| Robo Bear Challenge | Medium (mobs are pressure). | **Quest choice → bee draft → shop with trade-off upgrades → timed round → milestones**. A roguelike made of the base game. | Directly portable: pick 3 drones, shop "Sharpen: x1.2 dig / x0.9 bag", timed quest rounds, round 5/10/15/20/25 amulets. Pressure from things that eat your progress or slow you, not from HP. |
| Retro Swarm | Low for player (threat is to hives). | Co-op defence of a shared objective; start from nothing; in-run currency. | Protect a shared thing (a train, a beacon, a garden) from slow wanderers that mow it; everyone's drones help. |
| Memory Match | **None** | Cooldown minigame, badge mastery adds flips, sited at landmarks. | Directly portable (card flip, or a cozier puzzle). |
| Sprouts / Puffshrooms / Blooms | **None** | "Gather here to pop it": a beacon, a pollen counter, a shower of tokens; Puffshroom **spores spread to unvisited fields and level up** (exploration rewarded); contribution-based loot; planters as personal spawners. | Directly portable to mining: a glowing sprout-crystal that the server mines down; a fungus/ore bloom whose spores drift to other biomes and grow rarer the further they go. |
| Fireflies, Bean Bugs, frogs | **None** | Passive creatures that move between fields and drop things when approached. | Directly portable: night fireflies over a dig site, critters that spit gems. |
| Honeystorm / Meteor Shower / Snow Storm | **None** | Short server-wide loot rain; summoned by a player who earned the right (bee-type collection) → their name in chat. | Directly portable: ore rain, meteor strikes in 3 biomes rotating each minute, a summon pad unlocked by collection milestones. |
| Night | **None** (Vicious spawn rate is the only danger link) | A short, distinct phase with exclusive things (fireflies, platforms to secret NPC/minigame, moon sprout); a consumable to force it. | Directly portable and on-brand ("calm readable light at every hour" — night can be a short cozy phase with lanterns, fireflies, a night-only path). |
| Wealth Clock, dispensers, boosters, shrine | **None** | Personal cooldown stations scattered on the map; random-field boosters tell you where to go next. | Directly portable. |
| Beesmas decorations | **None** (Naughty List uses "death" as a joke) | Each NPC's quest unlocks a timed machine at their spot; event currency + once-only catalog; ornaments as a collection. | Directly portable; the whole seasonal layer is danger-free. |
| Naughty List coal | Fake danger | Everyone on the server must dodge a falling lump at once; being hit is *rewarded*. | A good model for cozy "danger": slapstick knock-overs that give a silly prize. |

### 6c. Takeaways for a cozy, no-death mining game

1. **The pull is scheduling, not danger.** Almost everything that moves BSS players is a timer (respawn, cooldown, :00/:15/:45 clock, night cycle) plus an announcement or a visible beacon. Danger mainly adds a *level gate* and *tension during an attempt*. Both survive without death: gates can be drone level/hardness; tension can come from time limits, speed tiers, and knock-overs that spill loot.
2. **Give every recurring thing a different place on the map.** BSS sites each mob, boss, minigame, dispenser and booster at a different landmark, so checking timers *is* traversal. Graded timers (5, 20, 30, 60 min; 2, 4, 8 h; 24–96 h) produce a natural layered route.
3. **Quests are the glue.** Repeatable quests with kill/visit quotas (Polar Bear: "Defeat 12 Scorpions", "2 Werewolves") turn respawn timers into a session plan. A cozy game can use "calm/catch/clear N of X in biome Y".
4. **Mix personal and shared, and announce the shared ones with a name and a place.** The finder/summoner is credited server-wide; everyone else gets a reason to run there. Contribution-based loot ("any help = some reward") keeps it friendly.
5. **Roaming events that tour the map** (Stick Bug, Windy Bee, Puffshroom spores, meteor rotation, Bean Bugs) make the whole server move together and reward knowing the map's adjacency.
6. **Ladders with printed next rewards** (Commando Chick milestones, Robo rounds 5/10/15/20/25, Stick Bug amulet thresholds, Ant amulet tiers, Robo Party ranks) make each repeat meaningful.
7. **Speed and contribution tiers instead of win/lose** (Mondo x1–x10, Coconut Crab drop quality, Stick Bug score, Puffshroom contribution) let everyone succeed while still rewarding skill and investment.
8. **Seasonal content = one new machine per existing NPC** plus a currency and a once-only catalog — a cheap way to refresh the whole map's route without new mechanics.

### Mechanics that are danger-dependent (to replace or soften)
Field mobs fighting back, aim-and-lunge dodging, Tunnel Bear one-shot, King Beetle, Coconut Crab claws/coconuts, Vicious spikes, Ant Challenge ants and lawnmowers, Robo Challenge Mechsquito toxin and cogs, Stick Bug flails/spinners/splinters, Cave Monster gauntlet, Snowbear snowballs.

### Mechanics that are danger-free (portable as-is)
Respawn timers as rotation, kill/visit quotas, loot rings, Loot Luck, Mondo-style hourly shared target (minus damage), Stump Snail persistent sponge, Commando-style personal capture ladder (minus grenades), sprouts, Puffshrooms with spreading spores, blooms, fireflies, Bean Bugs, leaves/aphid "quiet field" bonus, honeystorms, meteor showers, snow storms, night cycle and Night Bell, Wealth Clock, dispensers, boosters, Wind Shrine, Memory Match, planters, Robo-style draft/shop roguelike, Retro-style shared-objective defence, Beesmas decorations, presents, ornaments, event catalog, server announcements naming the player.

---

## Unverified / gaps
- Player max HP (~100 implied) and whether pollen is lost on death (wiki advice says yes; no mechanics page).
- Respawn location after death (hive implied).
- Current day length (wiki says "previously 10–30 min"; night is 2:35).
- Werewolf honey: infobox 5,000 vs drop table 50,000.
- Regular (non-Mythic) "Meteor Shower" page redirects to Mythic Meteor Shower; I found no separate natural meteor event.
- Mother Bear's Gingerbread House page missing.
- Commando Chick levels/HP table is wiki-datamined (Dec 2024); Robo Bear cost formulas are datamined (Feb 2026).
