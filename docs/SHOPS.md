# The shops: Basic, Advanced, Expert, Master

Owner, Dec 3: "rework the shops. taking a page from the beeswarm research md files. instead of having one or two shops for specific items. the items are BOUGHT in the shops and are the upgrades. so there is the basic shop, advanced shop etc. and there are DIFFERENT selections of items in there. (get images of how beeswarm organizes their shops) you can reuse and recolor the shop models".

## How Bee Swarm does it

Images from the Bee Swarm Simulator Fandom wiki, fetched Dec 3 (`shop_media/`). Item lists: [research/beeswarm/6_shops.md](research/beeswarm/6_shops.md).

| | |
| --- | --- |
| ![Noob Shop](research/beeswarm/shop_media/Shop1New.png) | ![Pro Shop](research/beeswarm/shop_media/Shop2New.png) |
| Noob Shop, open from the start: a green box with "Shop" on it | Pro Shop, behind the 10-bee gate: the same box in yellow and blue |
| ![Noob Shop inside](research/beeswarm/shop_media/Shopinterior.png) | ![Pro Shop inside](research/beeswarm/shop_media/InnerProshop2.png) |
| Inside: tools on one counter, bags on another, the bear behind | Pro Shop from above: tools along the left, hats, guards and boots on the back shelf, bags on the front counter |
| ![Mountain Top Shop](research/beeswarm/shop_media/GliderShop.png) | ![Red HQ](research/beeswarm/shop_media/RedHQShop.png) |
| Mountain Top Shop, 25 bees: a dark version | Red HQ: one shelf, gear in price order |

What we take from it:

1. **The same building in a new colour** for each shop. Nothing tells you which shop is which but its colour and its sign.
2. **Each shop is opened by a count** (bees: 0, 10, 25), not by money.
3. **Every shop sells every kind of thing** (a tool, a bag, boots, a hat), each a step up from the last shop's. You don't go to "the bag shop"; you go to the next shop and find a better bag.
4. **Things are bought once and are yours.** The best one you own is the one in use. You can skip to an expensive one.
5. **One repeatable** (hive slots) at a rising price.

## Ours

Four shops on the sky station's ring of slabs, each the gear kiosk model (`87719447397925`) painted in its colour with its name on the sign (`ShopStands` `storeStation`, `storeKiosks`). The prompt shows the drones needed.

| Shop | Opens at | Colour | Slab | Price band |
| --- | --- | --- | --- | --- |
| Basic | 0 drones | green | old Vacuum slab | $100 – $8k |
| Advanced | 5 drone cores | yellow | old Crew slab | $1.7k – $200k |
| Expert | 15 drone cores | violet | old Pack slab | $300k – $6.5M |
| Master | 25 drone cores | black and gold | old Prestige slab | $10M – $600M |

(Owner, Dec 6: "the second shop should not be 10 drones! rework the whole progression thing". It was 10, 24, 32, each landing with a ground. Now one ladder of drone cores with something every few: Merge Machine 4, Advanced Shop 5, Ruby ground 8, Quartz 12, Expert Shop 15, Violet 20, Master Shop 25, Diamond 30; `Shops.STORES`, `DigCube.RING_DRONES`, `Items.MERGE_AT`, and `Shops.nextGate` for "what do my next cores open". A shop your cores have not opened is shut: grey, no prompt, NEEDS n CORES on its sign; `TutorialView` `store`.)

Each shelf (`Shops.shelf`) is sorted like Bee Swarm's: by slot, then price. The things are future tech (owner, Dec 6: "the upgrades and models are futuristic! dont do model vacuums. do like vacuum cell ... or like magnetic boots"): names and models; ids and numbers are as before.

| Slot | Basic | Advanced | Expert | Master |
| --- | --- | --- | --- | --- |
| Pickaxe | Copper, Iron, Amber | Ruby, Cobalt | Violet, Emerald | Diamond, Prism, Star |
| Vacuum (reach, cone) | Vacuum Cell 21/70° | Vortex Tank 27/80° | Cyclone Turbine 30/90° | Storm Core 33/100° |
| Filter (extra dust; meteors, Dec 6) | Fine Mesh +10% | Nano Filter +25% | Cyclone Filter +50% | Star Sieve +100% |
| Backpack | Storage Pod 400, Field Pack 600 | Cargo Tube 900, Ore Crate 1,200 | Cargo Pack 1,700, Mine Cart Pack 2,200 | Hauler 2,800, Star Vault 3,500 |
| Boots | Grip, Magnetic | Spike, Dash | Rocket | Comet |
| Drill bits (crew dig speed) | Steel 140%, Titanium 200% | Carbide 280%, Tungsten 360% | Diamond 460%, Laser 560% | Plasma 700%, Star 900% |
| Rotors (drone speed) | Light 130% | Fast 160% | Jet 190% | Comet 220% |
| Scanner (sale bonus) | Pocket Scanner +20%, Ore Scanner +50% | Laser Gauge +90%, Assay Kit +130% | Spectrometer +180%, Assay Lab +230% | Prism Scanner +300%, Star Appraiser +400% |
| Tether (gem rope) | Tether Reel 21 | Mag Tether 26 | Grapple Line 31 | Star Tether 36 |
| Beacons (crew patch) | Survey Beacons 56 | Holo Flags 72 | Wide Claim 88 | Grand Claim 96 |
| More Power (depth; slot `Dig tool`) | 2 layers, $150 | 3 layers, $2,400 | all 4, $100,000 | |
| Javelin | | Javelin Pickaxe | | |

Shells (vacuum, seller, charger, research) stay at the Stock Shop.

## Rules

- A thing is one purchase (`Gear` level 1). In a slot the best owned is used (`Shops.current`, `lineBest`, `gearValue`), whatever order they were bought in. The shelf says "Power 2x → 3x", IN USE, OWNED, or faint "yours is better".
- The server sells only what that shop sells, only at that shop's station, and only if your drones have opened it (`Shops.buyGear` `store`, `drones`; `scene.buyGear`).
- No gear shop sells a drone (owner, Dec 6: "no buying drones in these shops"). The `crew` ladder is hidden (`hidden=true`; saved levels still count); a drone is bought at the Shell Shop (`ball`, growth 1.8).
- **More Power** (owner, Dec 8: "these should be like one per shop. not 2 in the first shop! just call it more power (and say another layer)"): digging deeper is one thing per shop, all named More Power (ids `dig1`–`dig3` kept). The dig is 4 layers, so the Master Shop has none. It is the one thing on a shelf drawn apart: a tile twice as wide with a small cut-away of the four layers in their own colours (the ones you can dig solid, the one it opens with an ink rim, the ones below faint), and on the stage the same cut-away down the right side, ANOTHER LAYER over the name, "Deeper rock pays more". Buying it drops the new layer into place (`ShopView` `strata`). The "Too deep" notice names the shop whose More Power is next (`Shops.depthNext`).
- Every thing's model is in `src/ShopArt.lua` (`Art.model(e)`, by slot and id), shown standing still (`Art.angle`, `Art.tilt`): no viewport turns.
- **Saves**: the old ladders (Sharp Drills, Appraiser, Big Backpack, Long Nozzle, Wide Mouth, Long Rope, Fast Rotors, Big Plots, Deep Dig) are off the shelves but their saved levels still count: each stat is the better of the saved ladder level and the best thing owned. Pickaxe and boots ids (`pick1`–`pick10`, `boots1`–`boots6`) are unchanged.

## The shop screen (Dec 6): one thing at a time

Owner, Dec 6: "shops are HORRIBLE. they just have a bunch of slop squares and unreadible upgrades for a roblox game ... take inspiratin from bee swarm simulator". The screen of 18 equal cells (name, level squares, "Power 2x → 3x", tiny 1x and MAX) is replaced.

### What Bee Swarm's shop screen does (from the in-game screenshots on its wiki)

- The camera leaves you and frames **one item** on the counter, the real 3D thing, filling most of the screen. A ◀ and ▶ either side of the action button step along the counter.
- One fixed panel: the **name is the biggest words**, then the price ("25,000 Honey"), then a description: one sentence, the slot in brackets ("[Boots]"), and **one stat a line**, written sign, number, unit, name: "+5 Player Movespeed", "+25% Pollen", "x1.25 Capacity".
- The button is the state: green "Buy for N", "Equipped" faded when worn, "Can't afford". Two blues, white words, green for go.
- About 50 words on screen, most of them the stats. It shows no comparison with what you wear.

### What readable-shop guidance adds

- With 10 to 25 things, a **list of small tiles (picture and price only) beside one big detail** beats a grid where every cell carries everything (master-detail; Roblox's own UI guide: show only what matters now, group by kind).
- In the detail, lead with the **one number that matters for that slot**, and put the change against what you hold **right beside it** ("1040 → 1326 (+28%)" in Clash Royale's notes; Diablo IV's one green number).
- Few words, plain verbs, kids read symbols literally; pair a state's colour with a symbol (a tick for owned).
- Thumb-sized targets (44 pt iOS, 48 dp Android); text no smaller than about 18 px on a desk screen; press feedback layered: a squash, a sound, the money counting down.

### Ours

`ShopView.gear`: the stage (the thing as a small outlined model of parts in its colour, turning, beams behind, ◀ ▶ either side), beside it the kind, the name, what that kind does in a few words, its numbers a line each with a green "+N" over yours (our addition: things here replace each other in a slot, so the gain is the point), and one big BUY $n that asks SURE? before it spends (owner, Dec 6, of the Shell Shop: no red money, a confirm instead). Under it the counter: every thing as a square with its model and price, a tick on what you own, by slot then price. Screens: `review/media/dec6-shops/`.

## Not done

- The things are drawn on screen as small part models; they are not on the kiosks' counters in the world.
- Prices are first guesses on the old ladders' bands; the owner tests pacing.
