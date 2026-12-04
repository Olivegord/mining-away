Source: Bee Swarm Simulator Fandom wiki, read through its MediaWiki API (`action=parse&prop=wikitext`, `list=categorymembers`) on 2026-12-03. About 180 pages were read. Anything not confirmed on a wiki page is marked [unverified].

# Bee Swarm Simulator: everything you can play, spend on or earn from besides the shop counters

What this covers: minigames, challenges, bosses that pay out, server events, dispensers and free timers, machines that use up items, obstacle courses and map tokens, quest givers, currencies other than honey, badges, codes and the seasonal events. Shop stock is covered in a separate file. Machines and stations that cost honey are covered here anyway.

The big pattern: nearly every system gives out the same few dozen items: Royal Jelly, Tickets, Treats/fruit, Gumdrops, Moon Charms, Glitter, Oil, Enzymes, Extracts, dice, waxes, eggs, stickers. Those items feed back into other systems (the Blender, the Wind Shrine, the Sticker Stack, the Sticker Printer, egg claims, passes). One timer always opens onto another.

---

## 1. Challenges and minigames

### 1.1 Ant Challenge
| | |
|---|---|
| Where | Past the Ant Gate (needs 20 bees). |
| Entry cost | 1 **Ant Pass** per run. The Free Ant Pass Dispenser gives 1 every **2 h**. The Ant Pass Dispenser sells them for **10 Tickets** each, with no cooldown. You can hold at most 10 passes. Panda Bear's quests and several bosses also give passes. |
| Play | 5 minutes on a closed field. Pollen fills a meter on the anthill, and each full meter sends the next wave of ants (Regular, Fire, Flying, Army, Giant), each wave higher level. The first threshold is 4,000 pollen and each one after rises by at least 2,000. From wave 8, lawnmowers sweep the lanes (50 base damage), getting faster and more frequent. Bag pollen converts instantly when you enter, and conversion is 100% instant inside. The run ends when you die, leave or time runs out. |
| Score | Ants defeated (points). |
| Rewards | Royal Jelly, Honey, Sunflower Seeds, Strawberries, Blueberries, Pineapples, Neonberry, Jelly Beans, Robo Pass. Rare: Bandage, Bottle Cap, Candy Ring, Camphor Lip Balm (beequips), Poinsettia (Beesmas only), Left Facing Ant and Ant Field Stamp stickers, x2 Convert Speed Voucher ("nearly impossible"). Quality and quantity scale with score. |
| Amulet | **Ant Amulet** (always boosts Convert Rate): Bronze 0-24 points, Silver 25-49, Gold 50-99, Diamond 100-149, Supreme 150+. Amulet quality rises linearly with score up to 400. You choose "Keep Old" or "Replace". |
| Leaderboards | Daily and All-Time Top Ant Exterminators; Daily Top Ant Field Collectors (removed). |

### 1.2 Robo Bear Challenge (with Cogs, the upgrades and Drives)
| | |
|---|---|
| Unlock | First repair Robo Bear (behind the Rose Field, 15 bees). That questline needs Drives from Science Bear, Panda Bear and Dapper Bear (see 7). |
| Entry cost | 1 **Robo Pass**. The Free Robo Pass Dispenser (30 Bee Zone) gives 1 every **22 h**. The Robo Pass Dispenser sells them for **50 Tickets** each, with no cooldown. You can hold at most 10. Passes also drop from the Ant Challenge, King Beetle, Tunnel Bear, Coconut Crab, Werewolf, Puffshrooms and Robo Parties. |
| Structure | Up to **25 rounds**, each a 5-minute quest. At the start you get 10 free **Cogs** and 1 free quest reroll. You pick 1 of 2 quests, then draft bees: 3 in round 1, then +2 per round. All other bees are switched off, along with their gifted and beequip hive bonuses. The Robo Bear Challenge debuff cuts capacity, tool pollen, movement collection and coconut pollen. Planters can't be harvested and Beesmas decorations can't be used. Challenge-only mobs: Mechsquito, Mega Mechsquito, Cogmower, Cogturret, Golden Cogmower (drops 14-20 Cogs; rarely the Wavy Yellow Hive Skin). |
| Cogs | Earned per finished round: the quest's listed cogs, a speed bonus for finishing inside 3:45, and cogs from upgrades. Spent on bee rerolls, upgrade rerolls, upgrades and Drives. **All Cogs are wiped when the challenge ends.** Reroll cost: `base = 4 + 8*(round-1)/24`, and `cost = floor(base + base*rerolls/2 + 0.5)`. |
| Upgrades | 3 shown per round, which can be rerolled or locked. There are 65 in four rarities, with rarer ones weighted more heavily in later rounds. Most trade one stat for another. **Common (9):** Botnet, Credit, Defragment, Homepage, Iterate, Overfit Blue/Red/White, Sharpen. **Rare (20):** APM, Blue Screen, Crypto, Commit, Dynamo, Equalize, Expansion, GPU, Multithread, Nullify, Outsource, RAM, Router, Saturate, SSD Blue/Red/White, Subscribe, Virus, VPN. **Epic (28):** Bandwidth, Base-15, beeBay, Client-Side, Demarcate, F5, Fission, FOV, Furnace, HDD, Inject, Invert, Malware, NFT, Normalize, Pop-Up, Proxy, Refractor, Respec Blue/Red/White, RGB, Synchronize, Torrent, Trojan, Network, White Noise, Virtual Pet. **Legendary (8):** Bluetooth, Bruteforce, Codec, Corrupt, Fluid Simulation, Optimize, Overclock, Pseudo-RNG. Examples: *Crypto* gives +3 Cogs per round but x0.8 pollen and x0.8 capacity; *Normalize* gives x2 pollen and x2 attack but 0% crit; *F5* gives +1 quest reroll for -3 Cogs per round. |
| Milestone rounds | R5: defeat 25 Mechsquitos and collect 1.6M pollen of one colour, earning the Bronze Cog Amulet. R10: 10 roaming Cogmowers and 60M pollen, Silver. R15: 10 Mega Mechsquitos and 2B pollen, Gold. R20: 20 Cogmowers and 60B pollen, Diamond. Clearing R25 gives the **Supreme Cog Amulet** and the Robo Bear Cub Buddy. Amulets are handed out only when the challenge ends. |
| Score | `5000 * rounds completed + 1000 * progress% of the last round + total cogs earned`. A full clear scores `125,000 + cogs`. |
| End rewards | Honey; 1-2 Drives (Red, White or Blue; Glitched past R10, guaranteed for beating R20 once per 22 h and once more for R25). Plus 3 items from a pool: Star Jelly, Hard Wax, Field/Smooth/Loaded Dice, Whirligig, Honeysuckle, Micro-Converter, Jelly Beans, Glue, Oil, Neonberry, White Balloon, Purple Potion, Super Smoothie. Rare: Atomic Treat, Bang Snap, Gold Egg, Whistle, Small Shield sticker. Extremely rare: Diamond Egg, Mythic Egg, Turpentine, Gifted Silver/Gold/Diamond Egg, Robot Head sticker. Exceptionally rare: Pink Shades, Demon Talisman. Unfathomably rare: Cub Buddy Voucher, Offline Voucher. Nearly impossible: Gifted Mythic Egg. |
| Robo Bear's Shop | Red, White and Blue Drives at **50 Cogs + 250,000 x n^2 honey** (the nth of each colour). Glitched Drive at 100 Cogs plus 5 of each coloured Drive. The **Digital Bee** costs 5 Red, 5 White, 5 Blue and 5 Glitched Drives. |
| Drives | Used during a round, each lasts one round. Coloured Drive: x1.25 pollen of its colour, x1.25 field capacity of that colour, +1 attack for bees of that colour. Glitched: x1.25 all pollen, x1.25 capacity, +1 attack. Also the currency for repairing Robo Bear and for buying and upgrading Digital Bee. |
| Leaderboards | Daily and All-Time Top Robo Bear Challenge Scores. A top-10 daily finish gives the Robo Cub skin. |

### 1.3 Stick Bug Challenge
| | |
|---|---|
| Start | Talk to Stick Bug, who stands on the tallest mushroom in the Mushroom Field and needs a Translator. It is **free every 36 h**, or **50 Tickets** any time. It can also be triggered by a Beesmas Present, by Spirit Bear's "Dancing With Stick Bug" quest, or server-wide by Onett. |
| Play | A 10-minute multiplayer boss fight that moves across fields: Sunflower, Clover, Strawberry, Bamboo, Pineapple, Cactus, Pumpkin, Mountain Top. Each time you deal enough damage, Stick Bug levels up, moves to the next field, and leaves a ring of rewards behind. Its attacks run in a fixed loop: Splinter Trap, Spinners, Flailing Sticks, Stick Nymph summon, Stick Totem, Flailing Sticks, Hide (you collect pollen on its shadow to flush it out), Stick Flail. From level 6 it builds Defense Totems (+25% defense each, up to 3; destroying a totem drops loot). Damage and speed scale with level. |
| Rewards | All dropped as tokens: Honey, Treats, Royal Jelly, Gumdrops, Magic Beans, Enzymes, Oil, Star Jelly (only at 10M+ score). Rare: Smiley sticker, Kazoo, Thumbtack, Camo Bandana. Extremely rare: Autumn Sunhat. Unbelievably rare: Stick Cub skin, Pink Shades. Unfathomably rare: Offline Voucher. During Beesmas also Paper Angel and Pinecone, and Festive Nymphs with better loot. |
| Amulet | **Stick Bug Amulet**: Bronze needs 1M score and Stick Bug level 5+. Silver needs 8M and level 8+. Gold needs 20M and level 11+. Diamond needs 50M and level 13+. |
| Leaderboards | Daily and All-Time Top Stick Bug Fighters. A top-5 daily finish gives the Stick Cub skin. |

### 1.4 Retro Swarm Challenge
- **Where:** a portal in the 10 Bee Zone in front of Dapper Bear's Shop leads to a separate place: a classic-style lobby with five entry cubes, up to 4 players each, and a 25-second countdown. It was built for Roblox's 2024 *The Classic* event (May 23-28, 2024) and stayed in the game afterwards.
- **Play:** a co-op tower defence. Four claimable hives start with 10 HP. Slimes walk straight at the hives and trample flowers. Zombies chase nearby players and take extra damage from crits. Enemies level up each round. There are four fields (Mixed, Blue, Red and White Brick Fields), a shop and a cave. The run ends when the hives reach 0 HP or round 30 is beaten. Players bring in their own gear and bees; players without bees can rent and level bees with Bricks.
- **Bricks** (the challenge currency): you start with 50. More come from kills, leaves, Brick Blooms (which pop like Puffshrooms) and converting honey (10 Bricks at a time at a rising price; a hidden shop beside the cave sells 100 at a time). **The Brick count is reset when you enter.**
- **Shop (Bricks):** Classic Sword 10, Trowel 25 (spend a Brick to build a wall that lasts up to 5 min), Slingshot 150, Firebrand 300, Rocket Launcher 750, Illumina 1,500 (always crits), plus boosts and bee unlocks and levels. Swords also collect pollen.
- **Rewards (3-4 items, better at higher scores):** Tickets, Ticket Planter, Gumdrops, Honeysuckle, Whirligig, Micro-Converter, Jelly Beans, Oil, Enzymes, Red/Blue Extract, Field/Smooth/Loaded Dice, Soft/Hard Wax, Pink Balloon, Star Jelly. Very rare: Turpentine. Nearly impossible: Bear Bee Voucher, x2 Bee Gather Voucher, x2 Convert Speed Voucher.
- **Leaderboards:** Daily Top Retro Swarm Hive Defenders; daily leaderboards for each Brick field.

### 1.5 Robo Party (Beesmas machine: Robo Party Cake)
- Added in Beesmas 2022 and back every Beesmas since. Unlocked by Robo Bear's "Party Cake" Beesmas quest. **Cooldown 3 h.**
- A server-wide, **3-minute** event: party versions of the Robo Challenge mobs (Party Mechsquito, Party Mega Mechsquito, Party Cogmower, Party Cogturret) spawn across fields and stay put. If **all** are defeated, every participant gets the **Robo Party Blessing** buff, and the host gets that many stacks equal to the rank, the rank-up and items. If the party fails, the host's rank drops.
- **First-clear rewards per rank, the same for every player:** Tickets equal to the rank number, a rising stack of Stingers (3 to 19+), at least 1 balloon, and a rank-specific bundle (rank 1: 5 Field Dice and a Neonberry; rank 10: a Ticket Planter and a Purple Potion; rank 25: a Present, a Black Balloon and a Glitched Drive; rank 32: the Party Robo Bear sticker). At least one Drive is guaranteed from rank 19. The table goes past rank 35.
- Leaderboard: Highest Robo Party Cake Rank (removed).

### 1.6 Memory Match (all variants)
A pairs game on a 4x4 or 4x5 board with a limited number of picks; even a correct match uses up a pick. Owning certain field badges adds one pick each. The board is filled from a weighted pool with no repeats (each pool includes two guaranteed "filler" pairs). Chance of matching at least one pair with optimal play: about 37% with 3 picks on 4x4, and about 45% with 5 picks on 4x5.

| Variant | Location | Cost | Cooldown | Board, base picks | Badges for +1 pick | Headline prizes (rarest last) |
|---|---|---|---|---|---|---|
| Memory Match | In front of the Pro Shop | 25,000 honey | 2 h | 4x4, 3 | Clover, Sunflower, Pumpkin at Hotshot | 2x pairs of 1 Royal Jelly; Tickets, 15 of each fruit, 15 Treats, Jelly Beans, Gumdrops, Moon Charms, Honeysuckle, Magic Bean, Micro-Converter, Field Dice, 5 Tickets, Oil, Enzymes, Glitter |
| Mega Memory Match | Badge Bearer's Guild | 500,000 honey | 4 h | 4x4, 3 | Spider, Cactus, Sunflower at Ace | 2x 3 Royal Jelly; 3 Tickets, Micro-Converters, Dice, Gumdrops, Jelly Beans, Magic Bean, fruit, Oil, Enzymes, Glitter, Glue, Coconuts, Star Jelly, 10 Tickets, 5 Magic Beans, Cyan Decorative Border sticker |
| Night Memory Match | Inside the Bear Gate, near Bubble Bee Man (needs the moon parkour at night) | 5,000,000 honey | 8 h | 4x4, 3 | Pineapple, Dandelion, Clover at Master | 2x 25 Moon Charms; Magic Bean, Glitter, Oil, Enzymes, Micro-Converters, Star Jelly, 5 Stingers, 5 Tickets, 500 Treats, Honeysuckle, Field Dice, Night Bell, Star Treat (1 in about 1.5M) |
| Extreme Memory Match | Near the Pepper Patch (35 Bee Zone) | 25,000,000 honey | 8 h | 4x5, 5 | Spider, Sunflower, Pumpkin at Grandmaster | Star Jelly, 2x 25 Royal Jelly; 5 Tickets, Magic Bean, 3 Oil, 3 Enzymes, 3 Red/Blue Extract, Tropical Drink, Glitter, Gumdrops, Jelly Beans, Honeysuckle, Cloud Vial, Coconuts, Stingers, 2,500 Treats, 15 Tickets, 5 Glitter, Gold Egg, 3 Star Jelly, Sideways Spirit Bear sticker, Diamond Egg, Star Treat |
| Winter Memory Match (Beesmas only) | Near the Pine Tree Forest and Sticker Stack | **100 Snowflakes** | 4 h | 4x5, 5 | Pine Tree, Stump, Coconut at Master | 2x Gingerbread Bear; Jelly Beans, Micro-Converters, Field Dice, Magic Bean, Glitter, Honeysuckle, Star Jelly, Oil, Soft Wax, Enzymes, 10 Tickets, 100 Gumdrops, Tropical Drinks, Hard Wax, Smooth Dice, Swirled Wax, Gold Egg, Night Bell, Silver/Diamond/Mythic Egg, Super Smoothie, Festive Bean, Star Treat. Needs Spirit Bear's Beesmas quest done. |
| Spirit Bear's Quest Memory Match | Opened by certain Spirit Bear quests | free | once per quest | 4x4, 5 | Strawberry, Bamboo, Pumpkin at Master | 2x 10 Royal Jelly; Glitter, 25 Moon Charms, 25 Gumdrops, Jelly Beans, Magic Beans, 1,000 Treats, Oil, Enzymes |

Leaderboard: Daily Top Memory Matchers.

### 1.7 Other minigames (some removed)
| Minigame | Status | What it was |
|---|---|---|
| **Snowbear** (Snowbear Summoner) | Beesmas; unlocked by Panda Bear's Beesmas quest | Summons your own Snowbear in the Spider Field every **90 min**. You have 60 s to kill it. Its level goes up by 1 each time you beat it (level 10 = 100k HP, +5k HP per level after). Attacks: contact, and a snowball that freezes you. Drops: Tickets equal to its level, Snowflakes, and level-gated items (Ant/Robo Pass, Soft/Hard/Swirled/Caustic Wax, Thumbtack, Invigorating Vial, Bang Snap, Icicles, Snow Tiara, Single Mitten, Snowglobe). Leaderboard: Highest Snowbear Level. |
| **Golf** | 2024-08-01 to 2025-04-30 (Sun Bear, *The Games*) | Golf balls with pollen meters in the Dandelion, Blue Flower and Sunflower Fields. Fill a meter, then putt by collecting pollen near the ball (standing farther away hits it harder). Sinking a ball drops a ring of 7 honey tokens that scales with points and ball level. Targets gave Tickets. |
| **The Computer / Digital Bee puzzles** | *Ready Player Two*, Nov 2020 to May 2024 | Codes gave 7-Pronged Cogs, which crafted the Strange Goggles. Wearing them, you solved 3 symbol puzzles from Digital Bee for rewards, then entered the computer for a Star Jelly, the badge and the avatar hat. |
| **Sticker-Seeker hunt** | Permanent (Hive Hub) | See 7: endless ranked quests to find Seeker Stickers hidden around the map. |
| **Commando Chick** | Permanent | A capture counter that pays a milestone reward (see 2). |

---

## 2. Bosses, mini-bosses and mobs that pay out

`Respawn` is per player unless noted. A Gifted Vicious Bee in the hive cuts monster respawn times by 15%. Loot Luck raises item drops, and Honey From Tokens raises honey drops.

| Mob | Where | Respawn / trigger | Fight | Pays out |
|---|---|---|---|---|
| Ladybug (L1-3), Rhino Beetle (L1-5) | Starter fields | 5 min | Field guards | Battle Points (1), small honey, occasional items/tickets |
| Spider (L4) | Spider Field | 30 min | | 10 BP, items, rare Stinger |
| Mantis (L4-6), Scorpion (L5-6) | Pineapple/Pine Tree; Rose | 20 min | | 5 BP, items, Scorpion rare Stinger |
| Werewolf (L7) | Cactus, Pumpkin, Pine Tree | 1 h | 250 HP; dodge it behind a cactus | 50k honey, 750 bond, 25-50 BP; Tickets (50%), Gumdrops, Treats, fruit, Royal Jelly, Micro-Converters, Glue, Oil; rare Robo Pass, Star Jelly, Loaded Dice, Night Bell, Diamond Egg, Gifted Silver Egg |
| Aphids (Normal, Rage, Armored, Diamond) | Spawn from collecting leaves (about 0.93%; higher on quiet fields) | Random | Level by field | 10-20 BP, bond, items; some rewards have per-player cooldowns; rare Stinger |
| **King Beetle** (L7) | King Beetle's Lair (through the wall between Blue Flower and Clover) | **24 h** | 2,500 HP | 150 BP, about 1M honey, Royal Jelly, Tickets, bond. **1 in 7: King Beetle Amulet.** Pool: Moon Charms, Ant/Robo Pass, Gumdrops, Treats, fruit, Neonberry, Extracts, Glue, Magic Beans, Oil, Glitter, Enzymes, Smooth Dice, Star Jelly, Purple Potion, Night Bell, Silver/Gold/Diamond/Star Egg, Basic Blue/Red Hive Skin |
| **Tunnel Bear** (L9) | White Tunnel (enter through the Instant Converter chimney) | **48 h** | 10,000 HP; 1,000 damage, a one-shot; you run backwards through the tunnel | 200 BP, 5M honey, 1,000 bond per bee, guaranteed Royal Jelly, Tickets and Moon Charms, plus one of Gifted Silver/Gold/Diamond Egg or Star Egg. Pool includes Robo/Ant Pass, Glitter, Star Jelly, Loaded Dice, Diamond Egg, Baby Bee Egg, Black Balloon, Night Bell, Purple Potion, Super Smoothie, Bear Bee Voucher. Drops its loot in a straight line. |
| **Coconut Crab** (L12) | Coconut Field (35 Bee Zone) | **36 h** | 250k HP. Claw (40) and falling coconuts (150); HP resets if you leave. Beating it opens the **Coconut Cave** until it respawns. | 400 BP, 2,500 bond, no honey. Coconuts, Micro-Converters, Tropical Drinks, Bitterberries, Star Jelly, Glitter, Oil, Magic Beans, Glue, Robo Pass, Neonberry, Silver/Diamond/Gifted Gold/Gifted Diamond/Mythic Egg, Night Bell, Atomic Treat, Super Smoothie, Basic White Hive Skin, Star Treat, Cyan Hilted Sword sticker. Better loot for faster kills. Leaderboards: Daily and All-Time Fastest Crab Slayers. |
| **Stump Snail** (L6) | Stump Field | **96 h** | 30M HP, **damage is saved** between sessions; only hurts you at its head | 30M honey, 500 BP, 2,000 bond, **guaranteed Shell Amulet**, guaranteed Glue. 1-10 Star Jelly, 50-250 Tickets, 10-1,000 Royal Jelly, up to 10k Treats, up to 2.5k Gumdrops, 1-25 Magic Beans, Glitter, Oil, Enzymes, Neonberry, eggs up to Gifted Diamond, Mythic and Star, Basic Green Hive Skin, Gold Swirl Fleuron stickers. Loot goes straight to your inventory. |
| **Mondo Chick** (L8) | Mountain Top Field, server-wide | About every 45-60 min | 300k HP, loses 333 HP/s by itself, leaves after 15 min | Honey, Treats, Bitterberries (more for faster kills), Neonberry, Field Dice, Micro-Converters, Magic Beans, Star Jelly, Mythic Egg, Star Treat, sticker, Basic Pink Hive Skin. Gives a "blessing" buff (Mondo Blessing) [unverified name]. During Beesmas: Snowflakes and Snowglobe. |
| **Commando Chick** (L3-25) | Commando Chick's Hideout (cut the vines with Clippers or Scissors, then an obby) | 30 min | HP **saved**. Grows from 150 HP to 10M HP with your capture count; hides in its egg and throws grenades. | Honey (2.4k up to 18B by level), 1 Ticket per capture. Capture milestones: 5th Glue, 10th Gold Egg, 15th Star Jelly, 20th 3 Blue Extract, 25th 100 Tickets, 30th 10 Stingers, 40th 10 Ant Passes and 10 Stingers, 50th Mythic Egg, **100th Star Treat, 200th Commander Bee Egg**. |
| **Rogue Vicious Bee** (L1-12) | Clover, Spider, Cactus, Rose, Mountain Top, Pepper; server-wide | Randomly every 10-30 min, likely at nightfall; **guaranteed by a Night Bell** | Hides with only a spike showing; spike attacks; 1 in 30-40 is Gifted | **Stingers**: 1-4 by level, 6-15 if Gifted. Honey, bond, Moon Charms and more. During Beesmas: the Icicles beequip. 250 Stingers claim the Vicious Bee (see 5). |
| **Wild Windy Bee** (L1, no cap) | Dandelion, Pineapple, Pumpkin, Mountain Top, Coconut (more fields at Beesmas) | Spawns naturally about every 2 day/night cycles, or from a Wind Shrine offering, or from Spirit Bear quests | Hides in a cloud and leaves if left alone for 3 min. Its level rises with each of **your** kills. Throws tornados. | Honey, Cloud Vials, Royal Jelly, Sunflower Seeds (daily limit), **up to 20 Tickets per day**, Snowflakes at Beesmas, Field Dice, Oil, Magic Beans, Glitter, Star Jelly, Tropical Drink, Night Bell, cloud/tornado stickers, x2 Bee Gather Voucher. Leaderboard: Daily Top Wild Windy Token Collectors. |
| **Stick Bug** | see 1.3 | 36 h free, or 50 Tickets | | |
| Cave Monsters | Werewolf's Cave | | Dark; light it with a Honeystorm, Snow Storm or Meteor Shower to see the Gold Egg token at the end | 1 BP, no honey |
| Festive Nymph | Stick Bug Challenge (Beesmas) | | | 21-item pool, gives a blessing buff |
| Chicks, Hostage Chicks, Spotted Chicks | Egg Hunt 2020 only (removed) | | Captured, not killed | Quest progress |

Battle Points go toward the Battle badge and the Global Top Battlers leaderboard: Ladybug/Rhino 1, Mantis/Scorpion 5, Spider/Aphid 10 (20 for rare aphids), Werewolf 25, King Beetle 150, Tunnel Bear 200, Coconut Crab 400, Stump Snail 500.

---

## 3. Server-wide events and things that spawn rewards in fields

| Event | Trigger, cost and cooldown | What happens and what it gives |
|---|---|---|
| **Honeystorm** | A pad near Brown Bear; needs **4 Legendary bee types discovered**; **4 h**; also happens at random | 20 s of gold fog. Honey tokens rain on every field except the Hub (bigger flowers give bigger tokens; scaled by Honey From Tokens), plus some **Ticket** tokens. Server-wide announcement and voice line. |
| **Mythic Meteor Shower** | On the Badge Bearer's Guild roof; needs **3 Mythic bee types**; **22 h**; Onett sometimes triggers one | Purple fog; meteors hit 3 random fields; smaller meteors have better odds. Honey, Gumdrops, Moon Charms, Bitterberries, Neonberry, Royal Jelly, Tickets, Glitter, Star Jelly, Purple Potion, Atomic Treat, Diamond/Gifted Diamond/Mythic/Star Egg, Super Smoothie, Star Treat, 3 stickers. |
| **Sprouts** | Spawn at random; a **Magic Bean** plants one (5 s item cooldown); the **Special Sprout Summoner** (needs all **8 Legendary types**, **16 h**) gives a guaranteed Rare-or-better sprout | A field beacon with a pollen counter that you (and clouds) drain. Variants: Common, Rare, Epic, Legendary, Supreme, Moon (night), Gummy, Sticker (every 3 h in the Hub Field), Festive (Festive Bean), Debug (Onett only). Pays out by rarity and field: Tickets (Rare and up always give some), Royal Jelly, Treats, honey, eggs up to Star Egg, Star Jelly, Gumdrops, Glue, Glitter, Neonberry, Moon Charms, Bitterberries, Atomic Treat, Sticker Planter. Fruit depends on the field (red fields give 4x strawberries, Sunflower gives 7x seeds, Coconut adds coconuts and Tropical Drinks; 35 Bee Zone sprouts give +20%). Leaderboard: Daily Top Sprout Token Collectors. |
| **Night** and **Night Bell** | Night comes in the normal day/night cycle. A Night Bell (an item: Night Memory Match, rare boss drops, Robux 80) forces night. | Night guarantees a Moon Sprout and a Rogue Vicious Bee; brings Fireflies; makes the moon platforms solid (Moon Amulet needed) for the Bear Gate and 30 Bee Zone obbies. |
| **Fireflies** | 8 spawn at nightfall | They land in a circle on a field. Chase all 8 off to make sparkles, and sometimes Moon Charms, Glitter, Star Jelly, a Night Bell, a Star Treat or night stickers. They do this 3 times per field and keep going until day. Leaderboard: Daily Top Firefly Chasers. |
| **Puffshrooms** | Spawn at **:15 and :45** each hour in a random field; also from "smoking" planters | Collect pollen near one to pop it, within 5 min. Rarities: Common, Rare, Epic, Legendary, Mythic. Popping spreads spores that spawn higher-level puffshrooms. Loot: honey, Tickets, Gumdrops, Royal Jelly, fruit by field, Bitterberries, Neonberry, coconuts (35 Bee Zone), Soft/Hard/Swirled/Caustic Wax, Turpentine, Glue, Glitter, dice, Robo Pass, Star Jelly. Leaderboard: top damage to a single Puffshroom. |
| **Blooms** (added 2025-12-25) | Spawn naturally; a **Bloom Shaker** item summons 3 (3 min cooldown; only from Riley and Bucko "Petals" quests) | Big flowers with a pollen meter and 20 s. Popping one scatters petals (each gives a buff and honey) and spawns a higher-level "child" bloom for up to a minute. Bee Bear's 2025-26 quests were built on them. |
| **Sparkles** | The biggest plants in Sunflower, Pineapple and Pumpkin, and the Blue HQ bubble wand, blow sparkles about every 45 min; Fireflies also make them | A token with honey, the field's treat, Moon Charms, rarely Tickets, Royal Jelly, Neonberry, Star Jelly or Glitter. |
| **Bean Bugs** | From Wind Shrine offerings (more likely with 50-100 Basic Eggs or a Honey Bee Egg) | They hop between fields spitting **Jelly Bean** tokens anyone can take; rare Standing Bean Bug sticker. |
| **Snow Storm** | Beesmas: Snow Machine (**2 h**; Bucko Bee's Beesmas quest), random, a Present given to Spirit Bear, or Onett | A server-wide shower of **Snowflakes** lasting 20-30 s. |
| **Gummy Siege** | Beesmas: Gummy Beacon (**8 h**; Gummy Bear's Beesmas quest) | 5 min. Gummy Bear fires goo at 5 random fields, one minute each, with Gumdrop tokens, and summons three temporary level 8-20 Gummy Bees for 5 min. |
| **Naughty List** | Beesmas: Bubble Bee Man's quest; **8 h** | A lump of coal drops on every player in the server. If it kills you, you get the Lump Of Coal beequip and a 2 h **Beesmas Repentance** buff. It also damages mobs. Not obtainable at the moment. |
| **Clouds** | Cloud Vials and other sources; at most 6 per field | 1-5 min of rain, acting as a mobile sprinkler; feeds sprouts; +8% planter growth each (20% cap). |
| **Onett events** | Onett triggers these by hand, often under an alias | Meteor Showers, Snow Storms, night, special sprouts, Stick Bug, mobs. |

---

## 4. Dispensers and free timers

"Club" means membership of the Bee Swarm Simulator Club Roblox group (a growth hook: a free reward for joining the group).

| Dispenser | Location | Requirement | Cost | Cooldown | Gives |
|---|---|---|---|---|---|
| **Wealth Clock** | Near Brown Bear | 5 bee types discovered | free | **1 h of playtime** | x1.01 honey per pollen, stacking to x1.05 after 5 uses, plus **Tickets**: 1, 2, 3, 4, then 5 per use. Resets if you are offline for more than 15 min. |
| **Honey Dispenser** | In front of the Lava Obby | Club | free | 1 h | Honey = `floor(bees^1.7 + 0.5) * 100` (500 minimum) and x5 Haste |
| **Treat Dispenser** | Pineapple Patch, by the Pro Shop | Club, 10+ bees | free | 1 h | Honey (`bees^1.5 * 50`), Treats (`bees^2.5 / 100`, 10 minimum), 1 Pineapple, x5 Haste |
| **Blueberry Dispenser** | Blue HQ | Club | free | 4 h | 1 Blueberry per blue bee, honey (`blue^1.5 * 200`), x10 Blue Boost, x5 Haste |
| **Strawberry Dispenser** | Red HQ | Club | free | 4 h | 1 Strawberry per red bee, honey, x10 Red Boost, x5 Haste |
| **Coconut Dispenser** | Coconut Cave (beat the Crab) | Crab defeated | free | 4 h | Coconuts by Coconut badge tier: Junior 3, Cadet 5, Hotshot 7, Ace 10, Master 12, Grandmaster 15. Plus a Coconut Field boost. A secret tunnel behind it has 5 Tickets, 5 Jelly Beans and 1 Enzymes tokens. |
| **Glue Dispenser** | Gummy Bear's Lair | Goo Hotshot badge (lair entry) | free | 22 h | Glue by Goo badge (Hotshot 2 up to Grandmaster 5) and 3 min of **Unlimited Gumdrops** |
| **Free Royal Jelly Dispenser** | Star Hall (on the Noob Shop roof) | 1+ gifted bee | free | 22 h | **1 Royal Jelly per gifted bee in the hive** (up to 50) and Haste+ |
| **Royal Jelly Dispenser** | By the Clover Field and Noob Shop | none | **6 Tickets** | 3 s | 1 Royal Jelly and x10 Haste |
| **Free Ant Pass Dispenser** | Behind the Ant Gate | 20 bees; under 10 passes held | free | 2 h | 1 Ant Pass |
| **Ant Pass Dispenser** | Same place | 20 bees | **10 Tickets** | none | 1 Ant Pass |
| **Free Robo Pass Dispenser** | 30 Bee Zone | 30 bees | free | 22 h | 1 Robo Pass |
| **Robo Pass Dispenser** | 30 Bee Zone | 30 bees | **50 Tickets** | none | 1 Robo Pass |
| **Honeystorm Summoner**, **Special Sprout Summoner**, **Mythic Meteor Summoner** | see 3 | Legendary or Mythic types discovered | free | 4 h / 16 h / 22 h | Server events |
| **Field Boosters** (see 5.3) | Mountain Top, Blue HQ, Red HQ | bee types discovered | free | 45 min | 15 min field boost |
| **Wind Shrine** (see 5.4) | Past the Windy Bee Gate | 25 bees [unverified gate] | items | 1 h | Winds, honey, Windy Bee |
| **Honey Bee's quest** | Pine Tree Forest | 15 bees | | repeatable | x2 Convert Rate for 30 min each time |

Beesmas-only free timers are in 9.1: Stockings 1 h, Samovar 6 h, Honeyday Candles 4 h, Beesmas Feast 90 min, Gingerbread House 1 per 2 h, Onett's Lid Art 8 h, Snow Machine 2 h, Honey Wreath 30 min, Gummy Beacon 8 h, Naughty List 8 h, Snowbear 90 min, Robo Party Cake 3 h, Festive Bean 2 h, Winter Memory Match 4 h.

---

## 5. Machines and stations that use up items or honey

### 5.1 Blender (Badge Bearer's Guild; 15 badges to enter)
Crafts one recipe at a time, **5 minutes per item**. The timer runs only while you are in game, unless an Offline Voucher is active (then up to 24 h). Tickets speed it up. Ending early refunds the unfinished items. 20 recipes:

| Result | Ingredients |
|---|---|
| Red Extract | 10 Royal Jelly, 50 Strawberry |
| Blue Extract | 10 Royal Jelly, 50 Blueberry |
| Enzymes | 10 Royal Jelly, 50 Pineapple |
| Oil | 10 Royal Jelly, 50 Sunflower Seed |
| Glue | 10 Royal Jelly, 50 Gumdrops |
| Tropical Drink | 10 Coconut, 2 Enzymes, 2 Oil |
| Gumdrops | 3 Pineapple, 3 Strawberry, 3 Blueberry |
| Moon Charm | 1 Royal Jelly, 5 Pineapple, 5 Gumdrops |
| Glitter | 25 Moon Charm, 1 Magic Bean |
| Star Jelly | 100 Royal Jelly, 3 Glitter |
| Purple Potion | 3 Neonberry, 3 Red Extract, 3 Blue Extract, 3 Glue |
| Soft Wax | 5 Honeysuckle, 1 Oil, 1 Enzymes, 10 Royal Jelly |
| Hard Wax | 3 Soft Wax, 3 Enzymes, 33 Bitterberry, 33 Royal Jelly |
| Swirled Wax | 3 Hard Wax, 9 Soft Wax, 6 Purple Potion, 3,333 Royal Jelly |
| Caustic Wax | 5 Hard Wax, 5 Enzymes, 25 Neonberry, 5,252 Royal Jelly |
| Field Dice | 1 Soft Wax, 1 Whirligig, 1 Red Extract, 1 Blue Extract |
| Smooth Dice | 3 Field Dice, 3 Soft Wax, 3 Whirligig, 3 Oil |
| Loaded Dice | 3 Smooth Dice, 3 Hard Wax, 3 Oil, 1 Glue |
| Super Smoothie | 3 Neonberry, 3 Star Jelly, 3 Purple Potion, 6 Tropical Drink |
| Turpentine | 10 Super Smoothie, 10 Caustic Wax, 100 Star Jelly, 1,000 Honeysuckle |

Royal Jelly is the base input for almost everything, so the Blender is where Royal Jelly turns into boosts.

### 5.2 Sticker Printer
Past the Lion Bee Gate, next to the Mountain Top Instant Converter. Needs 25 bees, Club membership and a Roblox account at least 7 days old. **Costs one egg** (any egg except bee-specific ones) and prints **1 sticker**, hive skin or cub skin. **Cooldown 1 h.** Better eggs give better odds (Basic, Silver, Gold, Diamond, Mythic, Star; gifted eggs have their own tables). This is the main use for spare eggs.

### 5.3 Instant Converters and Field Boosters
- **Instant Converters**: 3 of them (by the Sunflower Field; past the Brave Gate at 10 bees; at Mountain Top at 25 bees). **1 Ticket** each, **15 min** cooldown. Each turns your bag into honey on the spot at your honey-per-pollen rate.
- **Field Booster** (Mountain Top; 20 bee types discovered): a random white or mixed field for 15 min. Sunflower and Dandelion get +300%; Spider, Clover, Pineapple and Pumpkin +200%; Cactus +100%. **45 min** cooldown.
- **Blue Field Booster** (Blue HQ; 5 blue types discovered): Blue Flower +300%; Bamboo, Pine Tree and Stump +100% (Stump only while the Snail is dead). 45 min.
- **Red Field Booster** (Red HQ; 5 red types discovered): Mushroom +300%; Strawberry, Rose and Pepper +100% (Pepper only at 35 bees). 45 min.
- Boost stacking also comes from Glitter (always boosts the field you're standing in), dice (Field Dice for random fields, Smooth Dice for better odds, Loaded Dice for chosen fields [unverified detail]) and Wind Shrine winds.

### 5.4 Wind Shrine
Past the Windy Bee Gate, by the Pepper Patch. You can **donate any amount of almost any item, once per hour.** Each donation gives honey (scaled by item and amount; not for Spirit Petals) and **Favor** (5,000 plus each item's favor value). Possible results:
- **Field Winds** (stacked field boosts) and clouds. More items and more Favor give higher stacks. Eggs other than Basic and Honey Bee Eggs always give winds.
- **A Wild Windy Bee** spawns (likely from Star Jelly, Magic Beans or Field Dice).
- **Bean Bugs** and a Jelly Bean.
- **Badge Shivers**: one-time bonus prizes when you donate a matching item and own a matching badge. Examples: Sunflower Master with Sunflower Seeds, Strawberry Master with Strawberries, or Pine Tree Master with Blueberries each give 6 Micro-Converters, 6 Field Dice and 1 Magic Bean; Rose Master with Oil adds 3 Magic Beans; Playtime Master with Enzymes gives a Night Bell. There are many more. Each badge can shiver only once.
- **Windy Bee**: donate a **Spirit Petal** first (once). That gives 500 Treats, 1 Star Jelly and 5 each of Enzymes, Oil, Red/Blue Extract, Tropical Drink and Magic Bean. After that, every **Cloud Vial** donation has a Favor-based chance to give the Windy Bee Egg (a Star Treat if you already own it).
- **Galentine Shrine** (Beesmas; Spirit Bear's quest): donating Strawberries gives a chance of the 2-day **Galentine's Blessing** (+50% capacity, +15% instant ability conversion, +50% Rose, Blue Flower and Sunflower pollen, and more). The chance is `1% at 1 strawberry` rising linearly to `100% at 50,000`.

### 5.5 Sticker Stack (15 Bee Zone, by the Pine Tree Forest)
Activate it with **25 Tickets**, or by stacking a sticker (or hive skin, cub skin or voucher) that isn't on it yet. That gives a **15-min buff** plus 10 s for every sticker ever stacked (1 h max), built from the stack boosts of every sticker on it. Each new sticker adds its own permanent stack boost and a one-time **stack reward** (for example, the critter stickers give a Magic Bean each, BBM From Below gives a Box-O-Frogs, and some give Tickets or Stingers). Stacking all 12 Star Signs gives the Star Cub. Badges for 25, 50, 100, 250 and 500 stickers stacked. Leaderboard: All-Time Tallest Sticker Stack.

### 5.6 Amulet generators (honey and Moon Charm sinks)
| Generator | Requirement | Cost | Notes |
|---|---|---|---|
| Moon Amulet Generator (between Spider and Bamboo, through an obby) | none | **100 Moon Charms** each | Each use raises the Moon Amulet's capacity buff by 25k, up to 250k. Other stats max out at 25 uses. A rerollable stat sink. |
| Bronze Star Amulet | 5 gifted types discovered | 25M honey | 1 in 100k Black Star sticker |
| Silver Star Amulet | 10 gifted types | 50M | |
| Gold Star Amulet | 20 gifted types | 250M | 1 in 100k Shining Star sticker |
| Diamond Star Amulet | 30 gifted types | 1B | 1 in 10k Cyan Star sticker, 1 in 1M **Star Cub** |
| Supreme Star Amulet | 40 gifted types | 10B, or **500B** for two guaranteed Supreme passives | |

All seven amulet families (King Beetle, Star, Ant, Moon, Shell, Stick Bug, Cog) roll random stats. A quality value tilts the rolls toward better ones, and each new amulet asks Keep or Replace. That makes every challenge repeatable, as a gamble on a better amulet.

### 5.7 Nectar Pot and Nectar Condenser
- **Nectar Pot** (30 Bee Zone): **5 Tickets** to store one kind of nectar buff (Satisfying, Motivating, Refreshing, Comforting or Invigorating) and take it out later, for example right before a boost.
- **Nectar Condenser** (35 Bee Zone): turns **12 h of one nectar into a 4 h Vial** (you can hold up to 10 per type). 4% chance of that nectar's sticker. Cooldown 5 s.

### 5.8 Planters (how growing works)
- Only 3 planters out at once, one per field and one of each type. They grow **only while you play**, unless an Offline Voucher is active (up to 24 h). Growth speeds up with Glitter on the field (+25% until harvest), clouds (+8% each, up to +20%), the planter's preferred field (for example a Red Clay Planter on red fields) and your bees sipping from it.
- Harvesting gives **nectar** (always), **pollen** (scaled to growth; anything over capacity converts instantly) and **items** (only past certain growth levels). At 95% growth a planter may "smoke", which means it spawns a **Puffshroom** when harvested (Ticket and Sticker Planters always smoke). Harvesting wears down the field, so the next planter there grows slower.
- Bonus drops: the Ticket Planter gives 10-150 Tickets; the Candy Planter gives Gumdrops; the Planter of Plenty gives Gumdrops and Micro-Converters; the Blue Clay in Spider gives 10+ Micro-Converters; growing the Red Clay fully in Clover, then Spider, then Cactus gives 10 Stingers (2-week cooldown); the Heat-Treated in Cactus gives 10 Stingers; the 35 Bee Zone gives coconuts; Pine Tree gives Whirligigs; Stump gives Gumdrops.
- One-use planters: Paper, Ticket, Festive, Sticker. Permanent: Plastic, Candy, Red Clay, Blue Clay, Tacky, Pesticide, Heat-Treated, Hydroponic, Petal, Planter of Plenty. Most are sold at Dapper Bear's Shop; the Heat-Treated and Hydroponic need 150 Riley or Bucko quests (see the shop file).

### 5.9 Sprinklers (Badge Bearer's Guild)
Placed items that water flowers and keep fields regrowing. Your own sprinklers must be 8 flowers apart; they can sit next to other players'. Each tier needs 10 badges of a rank and honey: Basic Sprinkler 1,111,111 honey (10 Cadet), Silver Soakers 22,222,222 (10 Hotshot), Golden Gushers 333,333,333 (10 Ace), Diamond Drenchers (10 Master), The Supreme Saturator (10 Grandmaster). Higher tiers place more sprinklers with more radius and power.

### 5.10 Egg claims and other one-time exchanges
- **Gummy Bee Egg Claim** (by the Ant Gate): **2,500 Gumdrops**, once, for the Gummy Bee. Using a gumdrop on the Gummy statue with Goo Hotshot teleports you to **Gummy Bear's Lair**.
- **Vicious Bee Egg Claim** (between Spider and Strawberry): **250 Stingers**, once, for the Vicious Bee.
- **Windy Bee**: through the Wind Shrine (5.4).
- **Digital Bee**: Drives at Robo Bear's Shop.
- **Commander Bee**: 200th Commando Chick capture.
- **Festive Bee**: Bee Bear's 2018 and 2020 questlines; also in the Ticket Tent.
- **Hive slots**: 25 extra slots at the Mountain Top Shop, from 3M honey up to about 2.17T honey for the 25th. The hive caps at 50 bees; there is no separate "hive builder" machine.

### 5.11 Gummy Bear's Lair
Needs the Goo Hotshot badge (5M goo collected). If you don't own Gummy gear, Gummy Bear kills you when you get close. Inside: the Glue Dispenser and a shop selling the Gummy Mask (250 Glue, 100 Enzymes, 100 Oil, 100 Glitter, 1 Satisfying Vial), Gummy Boots (500 Glue, 250 Glitter, 250 of each Extract, Satisfying and Motivating Vials) and the Gummyballer (1,500 Glue, 2,000 Gumdrops, 50 Caustic Wax, 50 Super Smoothies, 5 Turpentine, 3 Satisfying Vials).

### 5.12 Coconut Cave shop (opens after you kill the Crab)
Coconut Clogs, Coconut Canister and Coconut Belt, crafted from Coconuts, Tropical Drinks, Glue, Oil, Extracts, Purple Potions, Hard Wax, Turpentine and Refreshing Vials. Also the Coconut Dispenser and the crab leaderboard.

### 5.13 Public Sticker Board (Hive Hub)
Put a sticker on the board (10 min cooldown) or take one off (**22 h** cooldown). It's a free swap with strangers, and Sticker-Seeker quests sometimes ask you to post one.

### 5.14 Beequip waxing
Waxes are applied to beequips to reroll or upgrade their stats. Soft Wax, Hard Wax, Swirled Wax, Caustic Wax and Turpentine get stronger and riskier in that order [unverified details; the Waxes page was not read]. They come from the Blender, Puffshrooms, Snowbears, Honeyday Candles, Dapper Bear quests and the Robo Party. The Beequip Case comes from Dapper Bear with 5 slots, expandable to 15. Storage expands with Tickets: **123,500 Tickets** in total to reach 100 slots. Sticker Book slots also cost Tickets: 20 for the first upgrade, rising to 1,000 per upgrade, up to 400 slots.

### 5.15 Removed machines
- **Boost Market** (30 Bee Zone, until 2021): every 30 min you could buy a 30-min boost for Tickets and honey. Prices rose with how many players had bought it, like a stock market. The Nectar Pot replaced it.
- **Ornament Presents** (2019) and **Gift Boxes** (2020-2025): see 9.1.

---

## 6. Obstacle courses and map tokens

Fixed tokens on hard-to-reach spots: Royal Jelly, Tickets, Star Jelly, Glitter, a Diamond Egg, a Gold Egg, and so on. They are the payoff for movement skill and movement gear (Parachute or Glider, Propeller Hat, boots, cannons). They respawn on a timer for each player [unverified: the respawn period isn't stated on the pages read].

| Course | Where / gate | End reward |
|---|---|---|
| Mushroom Field Obby | Starter | Royal Jelly token |
| Lava Obby | Behind the Honey Dispenser or through the Noob Shop wall; lava kills instantly | Royal Jelly behind the Noob Shop; fork to the **Demon Mask** shop; 3-Ticket token |
| Commando Chick's Hideout Obby | Between the Blue HQ and the Wealth Clock; cut the vines with Clippers or Scissors | Opens the Commando Chick (formerly the Golden Present in Beesmas 2019) |
| Bamboo Field Obby | Spider to Bamboo, 5 bees | Royal Jelly; Moon Amulet Generator |
| Dapper Bear's Shop Obby | Planter displays up to the shop roof | Honeysuckle, Royal Jelly and Smooth Dice tokens |
| Cloud Obby | Past the Honey Bee Gate, from Polar Bear; needs a Parachute or Glider | Royal Jelly above a pine tree; leads to the **Diamond Room** |
| Diamond Room | End of the Cloud Obby | Glitter token, the **Diamond Mask** shop, and moon parkour (solid only with a Moon Amulet at night, or always with the Diamond Mask) |
| 30 Bee Zone Obby | Right of Onett; moon platforms at night with a Moon Amulet | Up to the Bear Gate: Bubble Bee Man and the Night Memory Match |
| Hive Hub Obby (2024) | Hive Hub entrance; needs a Glider | Smooth Dice, Red Balloon and (Beesmas) Gingerbread tokens |
| Star Hall | Roof of the Noob Shop (cannon and glider) | Royal Jelly and Robo Pass tokens outside, an Ant Pass token inside, the Star Amulet generators, the Free Royal Jelly Dispenser |
| Shadow Bear | Under Onett; the floor kills instantly | **Diamond Egg** token, reached by gliding |
| Werewolf's Cave | Dark cave | **Gold Egg** token at the end (light it with a storm) |
| Mythic Present Obby, Golden Present Obby | Beesmas 2019-2020, removed | Presents |

Other fixed Ticket tokens: the big pineapple (3), the Spider cave (1), the Red HQ ceiling, the Mountain Top Shop, a Cloud Obby ledge (5), between the Lion and Brave gates (5), behind the Bear Gate shoulder (10), Mother Bear's awning (1), on the Ant Gate (5), the Lava Obby (3), under the Basic Gate ramp (3), the Blue Maze (5), the Coconut Cave tunnel (5). Several Star Jelly tokens: on the Blender lid, in the Guild honeycomb room, and the Mysterious Figure's old spot reached through the Petal Shop.

**Hidden stickers:** up to 1-7 at once (more with more bees) spawn daily on map walls and last 7 days. Each gives the sticker and 1 Ticket. **Seeker Stickers** are visible only with the Sticker-Seeker and feed its quests.

---

## 7. Quest givers and what their rewards buy

Quests are the main structured path: collect X pollen in field Y, defeat N mobs, gather tokens, goo or nectar, feed treats, use machines. They hand out eggs, jellies, Translators, Drives and lasting buffs. 13 permanent givers, plus traveling ones.

| Giver | Location / requirement | Quests | Focus | What the rewards buy you |
|---|---|---|---|---|
| **Black Bear** | Sunflower Field, Ticket Tent; none | About 75 in a chain (6 to Silver Egg, 9 to Gold, 20 to Diamond, 20 to Star Jelly, 20 to **Mythic Egg**), then repeatable | Pollen collection | About 2.35B honey in total, Royal Jelly, Tickets (5 per quest on the Star Jelly leg), Silver/Gold/Diamond/Mythic eggs, Star Jellies, Extracts, fruit, Box-O-Frogs. Beesmas: the Honey Wreath. |
| **Mother Bear** | Sunflower Field, Treat Shop; none | 14 | Levelling bees and feeding treats (teaches what each treat does) | Treats, Tickets, Royal Jelly; **Star Egg** near the end, **Star Treat** last. Beesmas: the Gingerbread House. |
| **Brown Bear** | Clover Field, Wealth Clock; none | **Infinite**, scaling with your count | Pollen from sets of fields | Every quest: 1 Ticket, Royal Jelly (1 per quest early, 1M+ late) and honey. Jelly Beans every 3rd quest. Milestones: Field Dice, Micro-Converters, Bitterberries, Oil, Enzymes, Magic Beans, Silver Egg at 25, Gold at 50, Diamond at 75, **Mythic Egg at 100** (and later), 5 Box-O-Frogs at 111, 100 Tickets at 150, **Brown Cub at 300**, Star Treats. Beesmas: Stockings. Leaderboard: Top Brown Bear Helpers. |
| **Panda Bear** | Bamboo, Gumdrop Shop; 5 bees | About 28 (8 to Silver Egg, 4 to Gold, 15 to Star Egg/Star Treat with Ant quests) plus the Red Drive quest | Defeating mobs | Royal Jelly, Tickets, **Ant Passes** (nearly every quest), eggs up to a Star Egg and Star Treat, **Red Drive**. Beesmas: the Snowbear Summoner. |
| **Science Bear** | Yellow Cannon; 10 bees | 16 starting quests + 15 Translator quests + the Drive questline | Mobs, discovering bees, pollen, goo, tokens, badges | Honey and **Science Enhancement** stacks (permanent: +bee honey production) [unverified exact %]. **3 Translators** (quests 21, 26, 31) unlock Riley, Bucko and Stick Bug. Glue, Glitter, Star Jellies, waxes, Super Smoothies, the **White Drive** and **Glitched Drives**. Beesmas: the Beesmas Lights (falling lights that grant Inspire when caught after 25 ability tokens). |
| **Dapper Bear** | Inside his shop by the Stump Field; 10 bees plus Propeller Hat and Hiking Boots | 16 plus the Blue Drive quest | Nectar, planter tokens, Puffshrooms; the 16th is stickers | A Beequip Case and 3 Ticket Planters when you first meet him; **beequip slots**, waxes, dice, vials, honey; unlocks beequips in his shop; **Blue Drive**. Beesmas: the Samovar. |
| **Polar Bear** | Above the Cactus Field; 15 bees | **20 quests drawn at random, endless** | Mobs, pollen, catching petals | Honey, Treats, sometimes Tickets, and **Polar Power** (permanent, +5% max bee energy per quest, never lost). 1 in 100 Chef Hat sticker. Beesmas: the Beesmas Feast (bond and treats every 90 min, scaled by Polar Power). |
| **Honey Bee** | Pine Tree Forest rock; 15 bees; no Translator needed | One repeatable quest: collect 500 x n honey tokens | Honey tokens | **x2 Convert Rate for 30 min** each time, a random extra item, Star Jelly on every 10th quest from 10 to 100. Beesmas: upgrades the Honey Wreath (+50% and a temporary level 20 Honey Bee). |
| **Robo Bear** | Behind the Rose Field; 15 bees | "Repairing Robo Bear" (needs the Drives) | | Opens the Robo Bear Challenge. Beesmas: the Robo Party Cake. |
| **Gifted Riley Bee** | Red HQ roof; 15 bees, 4 red types, a Translator | **Infinite**, scaling | Red ability tokens and red pollen | Red Extract and honey each time (25M x Q on every 100th). Milestones: **Stingers**, Star Jelly at 25, Gifted Gold Egg at 50, Basic Red Hive Skin, Gifted Diamond Eggs at 100, 250, 500, 750 and 1,000; 150 unlocks the **Heat-Treated Planter**; 250 unlocks the **Dark Scythe**. "Petals" quest: Bloom Shaker. Beesmas: the Honeyday Candles. |
| **Gifted Bucko Bee** | Blue HQ, 2nd floor; 4 blue types, a Translator | **Infinite**, scaling | Blue ability tokens and blue pollen | Blue Extract and honey. Milestones: Moon Charms (3, 9, 75, 125, 175, 200), Star Jelly at 25, Gifted Gold Egg at 50, Blue Hive Skin at 64, Gifted Diamond at 100 and 250+, 500 Blueberries at 111, 10 Glitter and the **Hydroponic Planter** at 150, 25 Magic Beans at 222, the **Tide Popper** at 250. A Star Jelly every 25th quest, and an item every 5th. Beesmas: the Snow Machine. |
| **Stick Bug** | Mushroom Field; a Translator | Starts the challenge, plus Beesmas quests | | Beesmas: Festive Nymphs |
| **Sticker-Seeker Quest Machine** | Hive Hub; 15 bees and the Sticker-Seeker (Hub Field Shop: 1 Glue, 1 Oil, 5 Soft Wax, 5 Neonberry, 10 Micro-Converters) | **Infinite ranked quests** (milestones to 1,000) | Find Seeker Stickers in bee zones, shops and HQs; collect pollen with the Seeker; post to the board; collect sticker tokens | Stickers, Sticker Planters (more at higher ranks) and items. Leaderboard: Top Sticker-Seekers. |
| **Onett** (the developer as an NPC) | Past the Bear Gate; 30 bees | 5 "Star Journey" quests: 3.67B pollen, 136M goo, 153k tokens, 940 mobs in total | Endgame grind | **Star Treat** at the end. Beesmas: Onett's Lid Art. |
| **Spirit Bear** | Between Coconut and Pepper; 35 bees | **30** | Huge pollen totals; some quests open a free Memory Match, summon Wild Windy Bees or start the Stick Bug Challenge | **3 Spirit Petals** (quests 10, 20, 30): one for the Wind Shrine/Windy Bee, one for the **Petal Wand**, one for the **Petal Belt**. Lots of Glitter, Moon Charms, Micro-Converters, Royal Jelly, Star Jelly (quests 5, 15, 21-30), Magic Beans, Night Bell. Beesmas: the Galentine Shrine and access to the Winter Memory Match. |
| **Traveling: Bee Bear** | Beesmas (2018-2025) | 15-20 per visit | Teaches the year's new system: Presents (2018), Cub Buddy (2019), beequips (2020), planters (2021), Robo Challenge and Drives (2022), stickers (Summer 2024), everything (Winter 2024), Blooms (2025-26) | Festive Bee, a Cub Buddy (or a voucher or Star Treat if owned), a new cub skin every year (Bee Cub, Snow, Peppermint Robo, Doodle, Gloomy, Petal), Festive Planter, hive skins |
| **Traveling: Sun Bear** | Spring and summer events (2018-2025) | 10-14 per visit | Varies (Bean Bugs, Egg Hunt chicks, golf) | Belt Bag and Mondo Belt Bag, the boots line, 250 Tickets; 2024: golf and *The Games* Silvers |
| **Traveling: Gummy Bear** | Gummy Invasion (May-June 2018), then his lair | 15 | Goo | Gummy Bee Egg (2018); Beesmas: the Gummy Beacon |
| **Bubble Bee Man** | Bear Gate interior at night (Moon Amulet); 30 bees | Yearly Beesmas "Naughty List" quests (none in 2025; gave "BBM's Apology" instead) | | B.B.M. Mask line, the Naughty List machine |

**Present exchange (Beesmas):** each NPC accepts 1 Present per year and gives prizes and an **ornament** for the Beesmas Tree (see 9.1).

---

## 8. Currencies and tokens besides honey

| Currency / item | Main sources | Spent on |
|---|---|---|
| **Ticket** | Badges (5/10/15/25/40 by tier; 2,375 total), the Wealth Clock, quests (Brown Bear 1 each), Ticket Shop (honey, rising price), codes, Memory Match, hidden stickers (1 each), Sticker Stack rewards, **daily leaderboard top 100 (25/50/100)**, Ticket Voucher (100), planters (Ticket Planter 10-150), Meteors, Stockings, mob drops (guaranteed from Tunnel Bear, Stump Snail and King Beetle), Wild Windy Bee (20 per day), Commando captures, Cub Buddy gifts, Puffshrooms, Honeystorms, Retro Swarm, sprouts, sparkles, about 0.1% per flower (raised by Loot Luck and Ticket Chance), map tokens, Robux | Royal Jelly Dispenser (6), Gumdrop Shop (1 per 3), Stinger Shop (10 each), Magic Bean Shop (20), Instant Converter (1), Ant Pass (10), Robo Pass (50), Stick Bug restart (50), Nectar Pot (5), Sticker Stack (25), **Ticket Tent**: Silver Egg 50, Gold 100, Diamond 400, Mythic 2,500, Cobalt and Crimson 250 once each, event bees 500 once each, Star Treat 1,000. Beequip storage (123,500 to max), Sticker Book slots, Dapper beequips, speeding up the Blender. |
| **Royal Jelly** | Every quest line, dispensers (6 Tickets or the free gifted one), Royal Jelly Shop (honey), Memory Match, bosses, sprouts, map tokens, Brown Bear (up to 2.5M per quest late on) | Rerolls a bee into a random bee (a gamble; 0.02% mutation chance). The base input of the Blender (Extracts, Oil, Enzymes, Glue, Star Jelly, waxes). |
| **Star Jelly** | Rare drops from everything; quest milestones; Blender (100 Royal Jelly + 3 Glitter) | Rerolls a bee into a **gifted** random bee. Blender (Super Smoothie, Turpentine). |
| **Bee-specific jellies** | Ornament presents, events | Turn a bee into a chosen type |
| **Cog** | Only inside the Robo Bear Challenge (10 at the start, quests, Golden Cogmowers) | Rerolls, upgrades, Drives. **Wiped at the end.** 250,000 lifetime Cogs gives the Robo Cub. |
| **Drives** (Red/White/Blue/Glitched; Broken) | Robo Bear's Shop, Robo Challenge, Robo Party, the Drive quests | Repairing Robo Bear, buying and upgrading Digital Bee, per-round boosts |
| **Gumdrops** | Gumdrop Shop (Tickets), Blender (3 of each fruit), Gummy Siege, Stump Snail, Tunnel Bear, quests, Candy planters | Spreads **goo** (bonus honey = `pollen * sqrt(flowers/200)`; goo badges). There's an auto-use toggle every 2 s. 2,500 claim the **Gummy Bee**. Opens the Gummy Lair. Feeds Glue and Moon Charm recipes. |
| **Glue** | Glue Dispenser, Blender, Stump Snail (guaranteed), drops | A field/goo boost [unverified exact effect]. Gummy gear crafting. Blender (Purple Potion, Loaded Dice). |
| **Glitter** | Blender (25 Moon Charm + 1 Magic Bean), Night Memory Match, bosses, Spirit Bear (30 rewards) | **Guaranteed field boost** on the field you're in (not challenge fields). +25% planter growth. Blender: Star Jelly. Crafting gear. |
| **Moon Charm** | Fireflies, Night Memory Match, Bucko Bee, Blender, sparkles, bosses | +250 bond per charm (1 in 2,500 mutation chance on radioactive bees), the Moon Amulet (100 each), Glitter, the Helmet |
| **Treats** (Treat, Sunflower Seed, Strawberry, Blueberry, Pineapple; Bitterberry; Neonberry; Atomic Treat; Star Treat; Gingerbread Bear) | Treat Shop, dispensers, quests, sprouts, fields | Bond and levels (bees love particular treats). Bitterberry: 0.1% mutation (1% if radioactive). **Atomic Treat** guarantees a mutation. **Star Treat** makes a bee gifted. Gingerbread Bear: bond and a 1% gifted chance per bear. Fruit feeds the Blender. |
| **Stinger** | Rogue Vicious Bee, Stinger Shop (10 Tickets), Riley Bee, Robo Party, planters | x1.5 bee attack for 30 s; **250 claim the Vicious Bee**; crafting |
| **Oil / Enzymes / Red and Blue Extract** | Blender (10 Royal Jelly + 50 of a fruit), drops | Timed boosts (Oil: bee speed and gathering; Enzymes: conversion and abilities; Extracts: colour pollen) [unverified exact numbers]; major crafting inputs |
| **Tropical Drink** | Blender (coconuts + Enzymes + Oil), Coconut Crab, Extreme Memory Match | x1.25 white pollen, +5% crit, +10% instant conversion; Super Smoothie input |
| **Purple Potion / Super Smoothie / Turpentine** | Blender chain, rare drops | Big multi-stat buffs (Super Smoothie: 20 min, x1.5 capacity, x1.6 red and blue pollen, and more). Turpentine is the top beequip wax. |
| **Jelly Beans** | Bean Bugs, Brown Bear (every 3rd quest), quests, Memory Match; hold up to 100 | Spill buff tokens. **Sharing them with others gives the owner a sharing bonus**, which pushes players to play together. |
| **Coconut** | Coconut Dispenser, Coconut Crab, 35 Bee Zone planters and sprouts | Thrown as falling damage and pollen bombs; Tropical Drink; Coconut gear |
| **Spirit Petal** | Spirit Bear quests 10, 20, 30 (3 in total) | Wind Shrine (Windy Bee), Petal Wand, Petal Belt |
| **Nectar** (5 types, up to 24 h) | Planters, the Samovar, vials | Stat buffs that scale with time remaining; Nectar Pot and Condenser; Dapper quests |
| **Snowflake** (Beesmas only, removed after) | Snow Storms, Snowbear, Wild Windy Bee, Mondo Chick, sprouts | Used directly for the Cool Breeze buff; **Bee Bear's Catalog**; Winter Memory Match (100) |
| **Gingerbread Bear** | Gingerbread House (1 per 2 h), bosses, Gift Boxes, presents, Lid Art | Bee Bear's Catalog; feeding (1% gifted). Kept into the next year as "Aged". |
| **Brick** | Retro Swarm only | Retro Swarm shop; reset when you enter |
| **Stickers** (plus hive and cub skins) | Hidden stickers, the Printer, bosses, quests, leaderboards, trading, the Public Board. An "ID spread" limits which stickers each player can get every 6 months, which pushes trading. | Sticker Stack boosts and rewards, hive decoration (up to 50), quests, trading |
| **Battle Points** | Mob kills | Battle badge; Global Top Battlers |
| **Favor** (Wind Shrine), **Polar Power**, **Science Enhancement**, **Bond** | Donations; Polar quests; Science quests; feeding and fighting | Better shrine odds; permanent bee energy; permanent production; bee levels |
| **Vouchers** (Offline, Cub Buddy, Ticket, x2 boosts, Bear Bee) | Very rare drops, Robux | Offline growth and crafting for 24 h; cub; 100 Tickets; timed x2 boosts |
| **Marshmallow Bee, Cloud Vial, Box-O-Frogs, Whirligig, Micro-Converter, Night Bell, Magic Bean, Festive Bean, dice, balloons** | Drops, quests, codes | Utility consumables: white-pollen buff for 30 min; a cloud; 3 gifted frogs for 3 min; teleport home; convert your bag on the spot; summon night; plant a sprout; a Festive Sprout (2 h cooldown); field boosts; balloons that carry pollen home (Balloon Aura stacks up to x1.2 pollen) |

---

## 9. Events, badges, codes and meta systems

### 9.1 Beesmas, the annual winter event
Late December to spring, held in 2018, 2019, 2020, 2021, 2022, Summer 2024 (Jul-Oct), Winter 2024 and 2025-26. Its parts:
1. **NPC Beesmas quests:** almost every NPC gets one quest. Finishing it "decorates" their machine, which then **runs on a cooldown for the rest of the event**:

| Machine | NPC quest | Cooldown | Output |
|---|---|---|---|
| Stockings | Brown Bear | 1 h | 1 random **beequip** (quality scales with bee count) and 2 items (Tickets, Micro-Converters, Field Dice, Royal Jelly, Gumdrops, Magic Bean, Oil, Enzymes, Extracts, ... rare Night Bell, Box-O-Frogs) |
| Honey Wreath | Black Bear (+ Honey Bee upgrade) | 30 min | Converts your whole bag into 8 honey tokens at honey-per-pollen x Honey From Tokens; upgraded: +50% and a level 20 Honey Bee for 30 min |
| Gingerbread House | Mother Bear | 1 per 2 h of playtime, builds up | Gingerbread Bears |
| Snowbear Summoner | Panda Bear | 90 min | Personal Snowbear fight (1.7) |
| Beesmas Lights | Science Bear | passive | Falling lights grant Inspire |
| Samovar | Dapper Bear | 6 h | Nectar (+5 min per use up to 4 h) and Honeysuckle (+1 per use up to 30), in a fixed cycle: Oil, Enzymes, Gumdrops, Glitter, Ticket Planter; the 25th use gives Turpentine |
| Beesmas Feast | Polar Bear | 90 min | Bond for every bee, Bitterberries and fruit, scaled by Polar Power |
| Honeyday Candles | Gifted Riley Bee | 4 h | 3 random level 10 red bees for 30 min and 3 random waxes |
| Snow Machine | Gifted Bucko Bee | 2 h | Server Snow Storm |
| Onett's Lid Art | Onett | 8 h | 3 temporary bees (Bumble 20, Baby 1, one of Lion, Music, ... at 8) and items (5 of each fruit, a Gingerbread Bear, chance of Tickets, 10 Moon Charms, Glitter, Glue, Star Jelly, Toy Horn, Paper Angel, Box-O-Frogs, Festive Bean) and a Guiding Star |
| Gummy Beacon | Gummy Bear | 8 h | Gummy Siege |
| Naughty List | Bubble Bee Man | 8 h | Coal strike: beequip and buff |
| Robo Party Cake | Robo Bear | 3 h | Robo Party (1.5) |
| Galentine Shrine | Spirit Bear | 1 h (shrine) | Strawberry donations for Galentine's Blessing |
| Festive Nymphs | Stick Bug | | Better Stick Bug Challenge loot |

2. **Presents:** a consumable earned from Bee Bear and elsewhere. Give one to each NPC (once each) for prizes and an **ornament** that goes on the **Beesmas Tree** in front of the Ant Gate and gives a boost.
3. **Gift Boxes:** 13 boxes around the map (2025), each opens after you have helped **N NPCs** finish their decorations (the biggest, the Mondo Gift Box, needs about 15). This rewards finishing more of the event. In 2019 they were **Ornament Presents**, opened by collecting ornaments; their contents ranged from Extracts up to Mythic Eggs, Gifted Diamond Eggs and Festive Bean stacks.
4. **Bee Bear's quests** (see 7) and **Bee Bear's Catalog**: a one-purchase-per-item event shop paid in Snowflakes and Gingerbread Bears.
5. **Event-only content:** Winter Memory Match, Festive Sprouts and the Festive Bean, Snow Storms, Beesmas-only drops on many bosses (Snowflakes, Gingerbread, Pinecone, Icicles, Peppermint Antennas, Beesmas Tree Hat), Festive beequips, the Beesmas Repentance, Honeyday Event and Festive Blessing buffs.

### 9.2 Other events
| Event | When | Structure |
|---|---|---|
| **Gummy Invasion** | May 26 - Jun 24, 2018 | Gummy Bear fires the Gummy Cannon at fields (goo and gumdrops); 15 quests give the Gummy Bee Egg. Leaderboards: Top Gummy Soldiers. |
| **Egg Hunt 2019** (Roblox Easter) | Spring 2019 | Every NPC gives a quest for a **Marshmallow Bee**; hand 3 to Egg Hunt Info for the Flight of the Bumble Egg avatar hat and a badge. Plastic Egg tokens hidden around the map. |
| **Egg Hunt 2020** (Roblox Easter) | Apr 6 - May 21, 2020 | Sun Bear's hatched eggs let **Chicks** loose (normal, Hostage, Spotted, Commando, Mondo). Capture them for Black, Brown and Mother Bear; reward: the Swarming Egg of the Hive. Commando and Mondo Chicks stayed in the game. |
| **Ready Player Two** | Nov 2020 - May 2024 | Code hunt for 7-Pronged Cogs, then the Strange Goggles, the Computer puzzles, a Star Jelly and the avatar hat. |
| **The Games** | Aug 2024 | 5 hidden Shines and 3 Sun Bear golf quests for Silvers. |
| **The Classic** | May 23-28, 2024 | Retro Swarm Challenge, 10 hidden Tix, 5 Tokens for waves 2, 4, 6, 8 and 10. |
| **Winter Spotlight** | Dec 2024 | Bee Bear's first 3 quests gave a Standard Token; the Elite Gift Box gave an Elite Token. |
| **Halloween** | none found | No Halloween event category or pages exist on the wiki [unverified absence; BSS's seasonal events are Beesmas plus Roblox platform events]. |
| **2025 Mid-Autumn Festival** | 2025 | A category exists ("2025 Mid-Autumn Festival") but it was not read [unverified]. |

### 9.3 Badges and the Badge Bearer's Guild
- **155 badges** (30 unobtainable). Five tiers: **Cadet, Hotshot, Ace, Master, Grandmaster**. Each tier pays **5, 10, 15, 25 or 40 Tickets** and a **permanent buff** that replaces the lower tier's.
- Categories and thresholds (Cadet to Grandmaster): Honey 1M to 20B (convert rate x1.3 to x2.5); Quests 10 to 5,000 (capacity x1.25 to x2.25); Battle 100 to 500k BP (crit power +10% to +100%); Ability tokens 2.5k to 5M; Goo 500k to 10B; Playtime 8 h to 100 days; Sticker Stack 25 to 500; one per field (for example Sunflower 250k to 5B pollen, +10% to +50% capacity; Mountain Top 100M to 1 quadrillion), including Coconut, Pepper, Hive Hub and Mountain Top.
- Badges are **keys**: 15 badges to enter the Guild; 1 Ace for its back room (Honeycomb Belt, Crimson and Cobalt Guards, Honey Mask); 10 badges of a tier for each sprinkler; Goo Hotshot for the Gummy Lair; Coconut and Goo tiers scale those dispensers; field badges add Memory Match picks; badges enable Wind Shrine shivers; Playtime Cadet, Ability Cadet and Battle Hotshot unlock **trading**.
- Guild contents: the sprinkler shop, the **Blender**, the **Mega Memory Match**, the **Mythic Meteor Summoner** on the roof, Star Jelly tokens.

### 9.4 Leaderboards
64 leaderboards (18 on the map, the rest on the System Page): all-time, daily and monthly for honey, colour pollen, each field, ants, Robo, Stick Bug, crab speed, Puffshroom damage, sprout tokens, Windy tokens, firefly chasing, Memory Match, nectar, bee rarity pollen, honey gifts, aphids, and helpers for Brown, Riley, Bucko, Honey and Polar. **Daily and monthly top-100 placings pay Tickets (25/50/100), consumables or stickers.** Some cub skins come from top placings.

### 9.5 Codes
On the System Page; each works once and capitalisation and spaces don't matter. Valid now: FOURtunate, ThreeBeeVee, 15MMembers (Club), BeesBuzz123 (revealed by a Spirit Bear quest), GumdropsForScience (Club), ClubBean (Club), 38217 (number on Onett's bag), Bopmaster (Panda Bear's dialogue), Connoisseur (a clue behind the Instant Converter), Crawlers (song-title clue in King Beetle's lair), Nectar, Roof (on the Red HQ roof), Wax (the game thumbnail). About 218 codes have expired. Codes give Tickets, honey, Gumdrops, Royal Jelly, Marshmallow Bees, items, Wealth Clock charges (for example "FrogFix" gave x5), field boosts, Honeyday. **Several codes are hidden in the world itself**, which turns code hunting into exploration.

### 9.6 Trading, the Hive Hub and Cub Buddies
- **Trading** (since 2024-01-12): beequips, cub skins and stickers. Needs 20 bees plus the Playtime Cadet, Ability Cadet and Battle Hotshot badges. Onett sometimes switches it off.
- **Hive Hub** (through a portal past the Ant Gate): 36 hives for social play, the Public Sticker Board, the Hub Field, Sticker Sprouts every 3 h, beequip storage, the Sticker-Seeker. It's a good place to share Jelly Beans.
- **Cub Buddy**: a pet bear cub that collects tokens and gives gifts (including Tickets). Sources: a Cub Buddy Voucher, Bee Bear questlines, Robux. Skins are achievements: Brown (300 Brown Bear quests), Robo (250k Cogs, an R25 clear or a top-10 daily), Stick (top-5 daily or a rare drop), Star (12 Star Signs stacked, the Printer, or 1 in 1M from a Diamond Star Amulet), plus yearly Beesmas cubs.

---

## 10. Gaps and limits
- Not read page by page: the full Robo Bear upgrade numbers (only names and a few effects; the values sit in a Lua data module), the Waxes page (exact wax odds), Treat/Glue/Oil/Enzymes/Extract buff numbers, Science Enhancement %, the Sticker Printer per-egg odds, the full Wind Shrine favor/honey tables and every badge shiver, Brown Bear milestones past 170, the Riley Bee milestone table, planter growth times, the Gift Box contents for each year, the Bee Bear Catalog stock, Retro Swarm bee rental prices, the King Beetle and Shell amulet stat ranges. These are marked [unverified] or left out.
- Map token respawn timers were not found on the pages read [unverified].
- Shop stock (Noob, Pro, Mountain Top, Ticket Shop, Treat, Royal Jelly, Petal, Stinger, Gumdrop, Magic Bean, Dapper, Demon/Diamond Mask, Robux) is left to the other catalogue.
- Some removed content (Boost Market, Golf, the Computer, Ornament Presents, Chicks) is included so the history is complete; it is marked removed.
- The wiki marks the Beesmas machines {{RemovedContent}} between events: they return each Beesmas but are switched off outside it.
