# The final game loop: Bee Swarm's shape, this game's own pieces

Owner, Dec 3: "analyze the game and figure out the final game loop. it should be overall similar to beeswarm. but also contains lots of new stuff. analyze and figure out what is missing, and what can be removed".

Status: **proposal, nothing built.** Read from the code on `main` at `305b35f` and the docs it builds on: [GAME_LOOPS](GAME_LOOPS.md) (the facts comparison with Bee Swarm, Nov 29), [ITEM_LOOP](ITEM_LOOP.md) (items, sources, shells), [LUCK_AND_MONEY](LUCK_AND_MONEY.md) (research; its index-grid proposal was turned down), [RELEASE_AUDIT](RELEASE_AUDIT.md) (Dec 1). Nothing here repeats an idea listed as turned down in ITEM_LOOP §7.

## 1. Bee Swarm's loop, in one table

| Loop | Bee Swarm Simulator | Shape |
| --- | --- | --- |
| **Minute** | Stand in a field; you and your bees collect pollen into your bag; walk home; convert at your hive into honey. | Gather → carry → cash in **at home** |
| **Session** | Run around grabbing tokens and boosts in the field; do the bears' quests; buy the next tool or bag; hatch an egg. | Something to grab, something to do next |
| **Long** | More bees open new zones (gates at 5, 10, 15, 25, 35 bees); tools and bags cost honey **plus materials** from the fields; hive slots climb to trillions; luck (jelly, gifted, mutations, amulets) changes what your hive *is*. | A number that opens places, a ladder with no top, luck that changes your build |

Three things carry it: **every bee does the same job** (collect and convert; types differ in how well and with what ability), **one number opens the world** (bee count), and **money never runs out of things to buy**.

## 2. This game's loop, as it should end up

| Loop | This game | Status today |
| --- | --- | --- |
| **Minute** | Walk to a biome; your pickaxe, vacuum and crew break rock; rubble fills your bag; bag full, take it home and sell. Items and geodes pop out of the rock as you go. | Built, except "home": you sell at the hub counter, not your plot |
| **Session** | Set items off (crater, quake, coil, well, Ramiel, orbital) to break big; pull a geode with your crew (and friends) on the rope; the Foreman's order names the next goal; the Stock Shop restocks shells every 10 minutes. | Built |
| **Long** | Drone count opens the rings (Amber → Diamond); Deep Dig opens the layers; gear and drones climb with no top; luck from the pull changes your items; your plot shows what you found. | Rings and depth built; **no top, luck and the plot are missing** |

**What is this game's own, on top of Bee Swarm:** dig-anything voxel ground cut into per-server biomes, each with its own sound (salt, wood, glass); one-shot **items** that break rock in their own shape; the **geode pull** with your crew's clovers; **sources** that turn a one-off item into a supply through a research drone; **shells** you swap on a drone body; napping drones with a personality. Bee Swarm has none of these. Keep all of them.

## 3. Where it differs from Bee Swarm in a way that hurts

From the code, ranked by how much each one decides whether people keep playing.

1. **Money stops at about $58,000.** Every Gear level and shell level together (`Shops.GEAR`, priced by `gearPrice`): Mining Drone $11.2k, Appraiser $7.3k, Research $6.5k, Sharp Drills $6.3k, Big Plots $5.6k, Backpack $3.6k, Seller $3.5k, Deep Dig $3.2k, the rest under $2.5k each. A few hours in, money buys nothing. Bee Swarm's ladder runs into the trillions.
2. **The drone count tops out at 21 and the last ring opens at 17** (`RING_DRONES={0,8,11,14,17}`; 4 starters + 4 Crew + up to 3 Vacuum, 4 Seller, 2 Charger, 4 Research). The one long number ends the same afternoon it starts.
3. **The crew is four jobs that feed each other** (miners dig, vacuums carry, sellers sell, chargers recharge). The owner likes that every Bee Swarm bee does the same job and dislikes buying separate automators (ITEM_LOOP §8). Three of the four shells are exactly those automators.
4. **Luck decides nothing that lasts.** Each clover rolls an ore modifier and the result is thrown away; only the star count picks which source you get (RELEASE_AUDIT §2). Dug gems roll a second, separate set of traits (Prismatic, Flawless, Charged) that only pay as sale price.
5. **Ore and gems are only cash.** Bee Swarm's fields give materials the gear needs, so you go to a field on purpose. Here Ruby and Amber differ only in price.
6. **You cash in at the hub, not at home.** In Bee Swarm the hive is home: you convert there, you build it, others see it. Here your plot is where you start; the counter, the shops and the bay are all at the hub.

## 4. What is missing (in order)

### 4.1 A ladder with no top (P0)
- **Drones with no cap.** One "Drone" purchase whose price keeps climbing (×1.35 a drone or so), on top of the shells. This is Bee Swarm's hive slots: the main money sink.
- **Ring gates spread out** to match: say 5, 10, 18, 28, 40 drones (from Bee Swarm's 5/10/15/25/35), with deeper rings worth enough to pay for the gap. Later rings or a second layer of biomes extend it.
- **Gear as tiers, not stat sliders.** A Pickaxe, a Vacuum and a Bag, each a ladder of named tiers (one purchase each, a big visible step), priced in money **and** ore from a ring: a Ruby Pickaxe needs Ruby. This is Bee Swarm's tools and bags, and it is the job ore is missing (§3.5). Pickaxe tiers were proposed in RELEASE_AUDIT §5.2 and not yet answered.
- **The full dig depth.** `DigCube.LAYERS=4` is still the test value; at 9, Deep Dig is an eight-step ladder.

### 4.2 Every drone does the same job (P0, owner's call)
- One drone body. **Every drone digs, and carries what it digs into your bag**, the way every bee collects into yours. Money still only appears when you sell at the counter, so this is not the turned-down "pays as it's dug".
- **Shells change how a drone digs, not what job it has**: the Blender models already differ (laser, puller, vacuum with an iris). A laser shell cuts lines, a puller rips loose cells, a vacuum shell sweeps rubble wide. Shells are the bee types; the Stock Shop's rarity and restock are the eggs.
- **The research shell stays** as the one special shell: it holds a source and drops its item. It is this game's own idea.
- Napping stays (personality). Drones charge by napping on your plot or a lamp post, with no Charger job to buy.

### 4.3 Luck that changes your build (P1)
- **Modifiers land on the source** (ITEM_LOOP §4.1, suggested, never answered): the pull's clovers put modifiers on the source you pulled, for good. A Titan Sticky Formula copies bigger bombs; a Charged one chains to the next rock. This is Bee Swarm's gifted bees and mutations, aimed at items, and it gives the pull's luck a job.
- **Duplicates level the source** (ITEM_LOOP §4.4), so a fifth Quake Blueprint is never a dud.
- **One modifier set, not two.** Fold the dug-gem traits into the same twelve modifiers, or cut them (§5).

### 4.4 A home (P1)
- **Sell at your plot.** A hopper on your plot converts the bag, like the hive. The hub keeps the shops, bay and orders. Coming home with a full bag is the minute loop's end beat.
- **Plot building and the index** (owner asked Dec 1, not built): a refreshing part shop for cosmetic pieces, and your best finds (heaviest gem, rarest modifier, each source) standing on the plot. Artifacts and `modsSeen` are already saved and unused; they become the index.

### 4.5 Reasons to come back (P2)
- Badges (first geode, each ring, each item), boards at the hub (richest, heaviest gem, deepest), codes.
- Weather as a server event: a countdown and a notice that a front pays more (it already pays; nothing says so).
- Settings saved (music on/off; `profile.settings` exists, nothing writes it).

### 4.6 The first five minutes (P2)
- The Foreman's line works as a tutorial, but nothing shows the way to the counter (the Sell billboard and line were removed Nov 29). One arrow on the first order, gone after the first sale.

## 5. What can be removed

### 5.1 Gameplay to cut or merge (changes what players see)
| Remove | Why | Goes to |
| --- | --- | --- |
| Vacuum, Seller and Charger shells as jobs | The automators the owner dislikes; a bad mix gridlocks the chain | Every drone carries; napping charges; sell at home (§4.2) |
| Long Nozzle, Wide Mouth, Long Rope, Turbo Suction (hidden) | Four small stat sliders for one tool | One Vacuum tier ladder (§4.1) |
| Javelin Pickaxe (one level) | An odd one-off | A Pickaxe tier ladder |
| `miner` gear (new starts only) | Duplicates Crew | The one uncapped Drone purchase |
| Prestige (closed, wiring left) | Bee Swarm has none; an endless ladder replaces it | Delete handler, modal, rules and the slab |
| Dug-gem traits as a separate roll | Second RNG system that only pays cash | The modifiers on sources, or nothing |
| Artifacts as a counter | Saved, never shown or spent | The plot index, or delete |
| Hidden CREW button and its Fleet/cards screen; keys L, C, R, Q | Dead controls | Delete |

### 5.2 Dead code (no player sees it; from RELEASE_AUDIT §4, all still present)
- Never bundled: `ConsumableView`, `FractureView`, `RockCascade`.
- Old field loop: about 3,000 lines of `Server.lua` (field rocks, junk, turrets, encounters, drone damage, ore press, Nomad, `MineOre`/`ReturnCargo`) with `CommandView`, `SelectorView`, `FieldInteractionView`, `AbilityView`, `SentryMotion`, `ToolView`, `ToolArt`, `ToolService`, `Consumables`, `ConsumableService`, `DroneAbilities`, `MiningDiscoveries`. Check `MiningAway.Resources` is empty in Edit first.
- Packs and cards: `PackView`, `PackDelivery`, `Packs`, most of `Cards`, `FleetView`, `CardView` (saved `run.cards` needs a migration).
- `Logistics`, `LogisticsView`; drone types outside `DroneCatalog.ACTIVE` and `NomadView`; showcase code (`LaserShowcase`, `ShowcaseVFX`, `CelestialRainPreview`, `WindVortexV1`); `World.lua` 742–1015 with `HarborLighting`, `NativeMeadow`; the Quartz Workshop and Star Shop screens; unused saved fields.

Cutting the dead code shrinks `Server.lua` (10,782 lines) by about a third and the client bundle with it, and makes every later change cheaper. It changes nothing in play.

## 6. The whole loop, drawn

```
            ┌──────────── minute ─────────────┐
 biome ──► dig (pickaxe · vacuum · crew) ──► bag ──► home: sell ──► $
   ▲            │                                                │
   │            ├─► item drops ──► use ──► big break ──┐         │
   │            └─► geode ──► pull (crew + friends) ───┤         │
   │                     source (+modifiers) ──► research drone ─┘ (item supply)
   │                                                             ▼
   └── more drones open rings ◄── buy drones · shells · gear tiers (money + ring ore)
                                  Deep Dig layers · plot pieces · orders point the way
```

## 7. Decisions for the owner

1. **One job for every drone** (§4.2): shells change how a drone digs, and Vacuum/Seller/Charger stop being jobs. Yes or no?
2. **Sell at your plot** instead of the hub counter (§4.4)?
3. **Gear as tiers priced in money plus ring ore** (§4.1), replacing the stat sliders?
4. **Modifiers on sources** (§4.3), or cut the clover's modifier roll?
5. **Delete prestige** for good?

The dead code (§5.2) and the ladder with no top (uncapped drones, wider ring gates, 9 layers) need no new direction and can go first.
