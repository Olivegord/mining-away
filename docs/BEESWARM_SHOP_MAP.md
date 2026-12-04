# Everything Bee Swarm sells, sorted for this game

Owner, Dec 3: "look at beeswarm for things that players can buy and sort them so they apply to our game and how we can use beeswarm techniques".

Status: **research and proposal; nothing in §3–§5 is built.** The endless ladder (§2) was built the same day (`3185b8a`, [PROJECT_STATE](PROJECT_STATE.md)). Bee Swarm figures are from the Fandom wiki, read through its API on Dec 3 (pages: Hive_Slot, Egg, Royal_Jelly, Treat, Bond, Items, Tools, Noob_Shop, Pro_Shop, Sprinklers, Planter, Wealth_Clock, Field_Booster, Instant_Converter, Dispensers, Ticket_Shop, Shops and the gate pages, Sticker, Beequip, Quests and the bear pages; base `https://bee-swarm-simulator.fandom.com/wiki/`). Filtered against [ITEM_LOOP](ITEM_LOOP.md) §7 (turned down) and the standing rules: cozy, nobody dies, no Robux, no upgrade gated by chance, simple and physical over new UI layers.

## 1. What Bee Swarm sells, in one table

| Bee Swarm | What it is | Price shape |
| --- | --- | --- |
| Hive slots 26–50 | More bees | 3M → 2.17T each, steeper every slot |
| Eggs (Basic, Silver, Gold, Diamond, Mythic) | A random bee from published odds | Basic 1k rising to a 10M cap; better eggs for tickets |
| Royal Jelly / Star Jelly | Reroll a bee's type (can roll down) | 250k + 10k per buy, cap 1M; free daily per gifted bee |
| Treats | Bond → bee levels (+5% gather, +10% convert each) | 100 honey rising to 10k |
| Tools (20) | Collecting per second | 800 → 10T; from #11 they become colour specialists |
| Bags (12) | Capacity, convert-rate perk | 650 → 25B |
| Boots, belts, guards, masks | Speed, capacity, colour bonuses | Honey **plus materials** from the fields |
| Gliders | Movement to hidden tokens | 500k, 5M |
| Sprinklers, planters | Placed in a field: faster regrowth; grows loot over hours | 1.1M → 55B (badge-gated); 25k → 100T |
| Field Booster, Glitter, Dice | A field pays +100–300% for 15 min | Cooldown or crafted |
| Instant Converter, Micro-Converter | Cash the bag without walking home | 1 ticket, 15 min cooldown; drop only |
| Wealth Clock | Hourly: x1.01 honey stacking to x1.05, plus tickets | Free, resets after 15 min away |
| Tickets | Second currency: eggs, Star Treats, passes | Badges, the clock, quests, honey at a rising price |
| Stickers, hive skins | Cosmetics on your hive | Printer (an egg an hour), quests |
| Beequips | Gear socketed on one bee | Rotating shop, honey + tickets |
| Quest rewards | Eggs, jelly, **permanent buff stacks** (Science Bear +25% honey each) | Free, by doing the next thing |

## 2. Already in this game (Bee Swarm equivalent → ours)

| Bee Swarm | Ours | State |
| --- | --- | --- |
| Hive slots, steeper each | Mining Drone, 26 levels at x1.42 ($400 → $2.57M) | Built Dec 3 |
| Zone gates by bee count (5/10/15/25/35) | Rings by drone count (10/16/24/32) | Built Dec 3 |
| Better fields pay better | `RING_PAY` 1/2/4/8/16 on rock | Built Dec 3 |
| Bags, a long ladder | Big Backpack, 20 levels | Built Dec 3 |
| Convert-rate perk on bags | Appraiser, 30 levels to +300% | Built Dec 3 |
| Eggs: random bee, published odds, restocking | Stock Shop shells with rarity, 10-minute restock | Built Nov 29 |
| Quests pointing at the next purchase | The Foreman's line and three daily orders | Built Dec 1 |
| Consumables with stack caps (Micro-Converter 15, Ant Pass 10) | Items with stacks of 2–5 | Built Nov 30 |
| Time-gated machine (planters, printer) | Research drone copies a source on a timer | Built Nov 29 |
| Field boost events | Weather marks pay 25–60% more | Built; nothing announces it |

## 3. Adopt: fits what is built, no new system

Ranked by how much they add for how little.

1. **Shops opened by rings** (Bee Swarm: Noob 0 → Pro 10 → Mountain Top 25 → Petal 35 bees). Each ring's border gets a small stand that sells that ring's gear (§3.2). Opening a ring is then a new shop, not only new ground: the reason the drone count matters twice.
2. **Pickaxe and Vacuum as named tiers priced in money + ring ore** (Bee Swarm's tools and bags: from the Pro Shop on, every item costs honey **plus materials**). An Amber Pickaxe, Ruby Pickaxe ... Diamond Pickaxe, each one purchase, a big felt step (fewer blows, wider bite), priced like "$40k + 30 Ruby gems". Gems finally have a use besides selling, and you mine a biome on purpose. Replaces the Javelin and the four vacuum sliders (Long Nozzle, Wide Mouth, Long Rope, Turbo Suction).
3. **Biome specialists** (Bee Swarm's red/blue/white builds: Scythe vs Bubble Wand, mirrored HQs). Past the plain tiers, one pickaxe per ground kind: a **Salt Pick** (x1.5 on Quartz salt), a **Wood Axe** (x1.5 on Amber wood), a **Glass Cutter** (x1.5 on Diamond glass). The ground sounds and materials the owner just made become a build choice.
4. **Boots** (Bee Swarm: Basic → Hiking → Beekeeper's → Coconut, speed + jump). Walking out to Violet and Diamond rings gets long; four boot tiers on the same money + ore pricing. Physical and felt every second.
5. **The Foreman's clock** (Wealth Clock: hourly, x1.01 stacking to x1.05, resets if you leave for 15 min). A clock at the hub: press it once an hour of play for +1% sale price, up to +5%. Cheap, rewards staying, no new screen.
6. **Permanent stacks from orders** (Science Bear +25% honey per stack, Polar Power +5% energy). Every tenth daily order completed gives a permanent +5% rock price. Orders then build something lasting.
7. **Announce the weather** (Field Booster, Glitter, Dice: a field +100–300% for 15 min). A front already pays more; say it to the server with a countdown and a marker on the map, so people walk to it.
8. **A cooldown cash-in at a ring's stand** (Instant Converter: 15-minute cooldown). Sell your bag at the far ring's stand once every 15 minutes instead of walking home. Makes deep rings livable without removing the trip home.

## 4. Owner's call: good fits that change something you decided before

| Bee Swarm | Here it would be | Why ask |
| --- | --- | --- |
| Treats → bee levels (+5% gather each) | Feed rock or gems to a drone to level it (research drones already eat rock) | "Drone levels from luck" was turned down; these levels come from feeding, not luck. Still, drone levels were on the turned-down list |
| Royal Jelly: reroll a bee's type | Reroll a drone's shell for money | Input randomness that changes your build, not an upgrade gated by chance; but it is luck on drones |
| Tickets: second currency from badges and quests | Artifacts (saved, unused) become the second currency: earned from badges and orders, spent on rare shells and big items | Adds a currency |
| Sprinklers (placed, permanent, badge-gated) | Lamp-post drones or beacons on your plot that make your plot's rock regrow | Plots are never dug today |
| Stickers, hive skins, printer | Plot building with a refreshing part shop (owner asked Dec 1) | Already asked for; its scope is open |
| Gliders | Movement to hard-to-reach geodes | Only if the map gets heights to glide from |

## 5. Skip

| Bee Swarm | Why not here |
| --- | --- |
| Robux eggs, jelly, passes; BSS Club dispensers | No paid randomness, no Robux (owner rule) |
| Mobs, bosses, attack stats, Stingers, guards' attack | Cozy: nobody dies, no combat |
| Beequips (gear socketed on one bee) | Sockets were turned down (ITEM_LOOP §7) |
| Timed buffs from geodes to the crew | Turned down: "that is just bee swarm" |
| Blender crafting chains (Extracts → Potions → Smoothies) | A whole crafting layer; against "simple, physical, tactile". §3.2's money + ore is the part worth taking |
| Masks, belts, guards as separate slots | Four more stat slots; Boots (§3.4) carry the one that is felt |
| Star Amulets (rerollable stat items) | Stat rerolls behind luck |
| Planters grown over 1–16 hours | The research drone already is the timed machine |

## 6. Techniques worth stealing (the rules under the items)

1. **Two prices: money plus a thing from a place.** Money alone is a number; money + Ruby makes you go to Ruby. (§3.2–3.4)
2. **Each gate opens a shop, not only ground.** (§3.1)
3. **Every next one costs more**, so money always has somewhere to go. (Built: §2)
4. **Specialise by place.** Red/blue/white in Bee Swarm; salt/wood/glass here. (§3.3)
5. **Free things on a cooldown that bring you back**: the clock, dispensers. (§3.5)
6. **Quests that leave something permanent.** (§3.6)
7. **Short field boosts everyone can see.** (§3.7)
8. **Caps on consumables** so they are used, not hoarded. (Built: item stacks)
9. **Gates on breadth, not just count**: Blue HQ needs 4 blue bee types. Here: a ring stand could also need each item found once.

## 7. Suggested order

1. Ring stands + Pickaxe tiers (money + ore). The biggest change in why you go somewhere.
2. Boots.
3. The Foreman's clock and permanent order stacks.
4. Weather announced; a cooldown cash-in at the stands.
5. Biome specialist picks.
