# What to add so there is always something to buy

Owner, Dec 3: "this is a lot more complicated than our current, sad, shopless system. figure out what the most important things to add are". Built on the full Bee Swarm catalogue ([6_shops](research/beeswarm/6_shops.md), [7_minigames_machines_events](research/beeswarm/7_minigames_machines_events.md)), filtered by the standing rules: cozy, nobody dies, no Robux or paid randomness, no upgrade gated by chance, items drop from dug rock, new things are introduced one at a time ([ITEM_LOOP](ITEM_LOOP.md) §7–8).

Status: **proposal.** Built so far: the endless ladder, pickaxes (10) and boots (6) at the tools stand (`62d65f4`).

## Why Bee Swarm never runs out of things to buy

Not the number of items. Five rules under them:

1. **Two-part prices.** Almost everything past the first shop costs honey **plus things from somewhere**: fruit from a field, Stingers from a boss, Extracts from the Blender. Every system feeds every other, so each one matters.
2. **Gates open shops.** Bee count, bee colours, badges, an obstacle course, a beaten boss: each opens a new counter. The map is a progression of shops.
3. **Gear slots, each a ladder.** Tool, bag, hat, belt, boots, two shoulders, mask. Seven to twelve steps each, the top ones with a passive. 31 shops, about 195 items.
4. **Repeatables with rising prices.** Eggs, Royal Jelly, Treats, Tickets, hive slots. Money always has somewhere to go.
5. **Timers.** Dispensers, the Wealth Clock, bosses every 24–96 h, minigames on cooldowns, server events. A reason to come back every hour.

Our game has one shop grid, one shell shop with a restock, and items that only drop. Gems are cash and nothing else.

## What to add, most important first

### 1. Keep what you dig: materials (the foundation)
Each biome's gem (Amber, Ruby, Quartz, Violet, Emerald, Diamond) goes into a **materials pouch** as well as being worth money: you choose to sell it or keep it. Rock stays cash. Items found in rock count as materials too.
Everything below is priced in **money + materials**, so you dig a biome on purpose and the counter is no longer the only use for a gem. Without this, every new shop is just a bigger number.

### 2. A stand in every ring, opened by drone count
An Amber stand, a Ruby stand ... at each ring's border, opening with the ring (the drone-count gates that exist). Each sells **its ring's tier** of every gear slot, priced in money + that ring's gem. The pickaxes and boots move out to these stands. Opening a ring is then a new shop, not just new ground, and the trip there is the reward.

### 3. Gear slots as named ladders (replace the stat sliders)
Pickaxe and Boots are built. Add:
- **Bag:** named bags instead of Big Backpack's 20 levels; later bags convert faster (sell for more at the counter).
- **Vacuum:** nozzles instead of Long Nozzle / Wide Mouth / Long Rope / Turbo Suction; each a new cone shape, the top ones pulling gems from further away.
- **Lamp (hat):** a passive that fires on a count of something you already do (every 25th gem vacuumed: a gem rain round you).
- **Belt:** item stack size and how often rock drops items.
The top of each ladder sits somewhere hard: the bottom of the deepest pit, the top of an ore spire.

### 4. Repeatable buys with rising prices
- **Item counter:** buy items (Sticky Bomb, Quake, Tesla ...) for money. Each buy costs more; the price falls back over the day. Items stop being only luck.
- **Mining Drone:** already endless.
- **Treats for drones** (owner's call: drone levels were turned down when they came from luck; these come from feeding): feed gems to a drone to make it dig faster, rising price per level.

### 5. A workbench (Bee Swarm's Blender)
A few recipes, opened one at a time: gems into items; two items into a stronger one; gems + a source to copy it. Ties gems, items and the research drone together. Starts with three recipes, not twenty.

### 6. Timers that bring you back
- **Foreman's clock:** hourly, +1% sale price, up to +5%; resets after 15 min away.
- **Dispensers at the hub:** a free Sticky Bomb every hour; a free geode every 4 h.
- **Server events opened by what you have found:** a gem rain (Honeystorm) once you have found 4 items; an ore meteor shower once you own 3 sources.

### 7. Big rocks on timers (bosses, cozy)
Mining a giant, not fighting it: a **Boulder** every 24 h, a **Deep Vein** every 48 h, a **Giant Geode** every 96 h whose damage is saved between visits and whose pull needs the crew. Each pays materials, never only money.

### 8. Minigames on cooldowns
- **Dig Challenge** (Ant Challenge): 5 minutes in a closed pit, each wave harder rock; score gives a fixed reward ladder (no chance gate).
- **Rock sorting** (Memory Match): pay money, 2 h cooldown, flip stones for pairs, prize pool of materials and items.

### 9. Badges as keys
Per-biome dig totals, items used, geodes pulled. Each rank pays a little and a permanent boost, and some open things: the workbench at 5 badges, the item counter's top shelf, a stand's last tier.

### 10. Your plot (later)
Placeables that work while you dig elsewhere (Bee Swarm's sprinklers and planters): a drill on your plot that grows ore over hours. The owner asked for plot building on Dec 1.

## Introduced one at a time
After the intro: the Amber stand opens at the first ring, with materials explained by its first price. The item counter and clock open with the first item found. The workbench opens with the first badge. Each new counter is lit and the rest stay grey until reached, as in the intro.

## Suggested build order
1. Materials pouch + the ring stands + moving pickaxes and boots there (1, 2). This turns the shop from a list into a map.
2. The item counter and the Foreman's clock (4, 6): small, and money gets a sink every session.
3. Bag, Vacuum, Lamp ladders (3).
4. Workbench (5), big rocks (7), minigames (8), badges (9), plot (10).
