# Balance: the Dig loop's numbers

Owner, Dec 6: "work on adjusting all values: progression of ground thickness, damage of tools, shop pricing, etc". This page lists every tuning value of the dig loop, where it lives, what the Dec 6 pass changed and why. Re-run the model after any change:

```
python3 tools/balance_model.py <luau-dir> [--overrides file.lua]
```

It runs the real `DigCube`, `Workshop` and `Shops` modules in the Luau CLI and prints a per-layer table and a progression timeline for an ideal player (real play is slower, expect about 2x). The per-role digging table comes from `python3 tools/test_dig_flow.py <luau-dir>` (real server bundle, Roblox API doubles, one drone for 40 s). Neither is a playtest.

## Where the values live

| What | File | Names |
| --- | --- | --- |
| Layer count, depth, thickness | `src/DigCube.lua` | `LAYERS`, `HEIGHT`, `fieldThickness` (3.6–5.2 before scaling to 44 studs, about 3.1 each) |
| Rock hardness by layer | `src/DigCube.lua` | `HP_SCALE`, `HARDNESS_GROWTH`, `D.hardness(L)`, `DEPTH_BITE` |
| Rock value by layer | `src/DigCube.lua` | `ROCK_VALUE_BASE`, `ROCK_VALUE_GROWTH`, `D.rockValue(L)`, `ROCK_PER_UNIT`, `MAX_ROCK_DROPS` |
| Gems | `src/DigCube.lua`, `src/Workshop.lua` | `GEM_P_ORE`, `GEM_P_STONE`, `GEM_VALUE_K`, `TREASURES`; tier values `Workshop.CRYSTAL_TIERS` (gem = 8 x tier value x size) |
| Drone digging per role | `src/DigCube.lua` | `STYLES[role].power`, `rockMul`, `shot.chargeDiv`, chunk size `ROLE_CHUNK`, `CHUNK_SIZES` |
| Base mining damage | `src/DroneConfig.lua` | `miningDPS=30` for every role |
| Backpack | `src/Cards.lua` | `BASE_CAPACITY`; cards and shop add up to 3x |
| Packs | `src/Workshop.lua` | `PACK_BASE`, `PACK_GROWTH` |
| Prestige | `src/Workshop.lua` | `PRESTIGE_GOALS`, `PRESTIGE_GROWTH`, `permanentMiningBonus` |
| Quartz shop | `src/Shops.lua` | `CATALOG` costs (level n costs cost x 2^n) |

## What the model found on main (before)

- **Selling ate the game.** The bag held 10 (30 at most) while the crew fills it in seconds: 75–94% of a run was walking to the counter. Mining upgrades barely mattered.
- **Flat top, then cliffs.** Plain rock paid by ore tier: the top four layers all paid 1, then x4 jumps at layers 5, 8, 11 and 14.
- **Deep rock never reached.** Prestige came after about 4–6 minutes of ideal play at layer 4–7, so the Violet and Diamond layers (worth 100x the top per stud) were never part of the loop, and prestige goals (160, 400, 1000, then a slow curve) did not grow with the player.
- **Mining power outran everything else**: the Quartz shop's +50% power cost 20/40/80, so power hit x2.5 within three minutes.
- **The first prestige's drone was the weakest**: Ballcaster (always offered first) dug 0.64x a medium Striker and earned half its rock. Stormcaller, an uncommon, dug 1.61x, more than Ramiel; Starfall, a rare, dug 0.94x.

## What changed

| Value | Before | After |
| --- | --- | --- |
| Hardness per layer (work per stud of rock) | 1 + 0.38 per layer (bottom 5.95x) | x1.17 per layer (bottom 7.7x), softer middle, harder bottom |
| Plain rock value, layers 1..14 | 1,1,1,1,2,2,2,8,8,8,32,32,32,128 | 1,1,2,3,4,6,9,13,20,28,41,60,86,125 (x1.45 a layer) |
| Value per HP, layer 14 vs layer 1 | 31x, in steps | 24x, about +24% every layer |
| Backpack | 10 (max 30) | 25 (max 75) |
| Quartz shop: Bigger backpack | 30 | 45 (+12 a level) |
| Quartz shop: Mining power | 20 | 50 |
| Quartz shop: Faster miner laser | 35 | 70 |
| Packs | 20, x1.35 | 25, x1.45 |
| Prestige goals (Quartz sold in the run) | 160, 400, 1000, then 360(1+n)^1.35 | 800, 4000, 15000, then x2.2 each |
| Ballcaster | chargeDiv 1.4, rock x1 | chargeDiv 2.4, rock x2 |
| Starfall (Starforge) | chargeDiv 1.3 | chargeDiv 2.2 |
| Stormcaller (Resonator) | power .85 | power .72 |

Layer geometry is unchanged: the owner chose 14 thinner layers on Nov 22 so the pit stays walkable. Gems, the Ruby–Emerald shops (they spend old-field currencies the dig never pays) and Ramiel are unchanged. `BASE_CAPACITY` also sets the old fields' backpack.

## Model results (ideal player, 3 starter Strikers, one more drone per prestige)

| Run | Before: minutes, deepest layer, time selling | After: minutes, deepest layer, time selling |
| --- | --- | --- |
| 1 | 4.0, L4, 75% | 6.0, L7, 44% |
| 2 | 5.7, L6, 82% | 5.7, L12, 59% |
| 3 | 4.7, L7, 85% | 7.7, L13, 61% |
| 4 | 11.7, L11, 86% | 11.7, L14, 63% |
| 5 | 12.8, L11, 88% | 13.3, L14, 68% |
| 6 | 9.3, L11, 93% | 14.1, L14, 71% |
| 7 | 8.5, L11, 94% | 29.2, L14, 71% (a 44-stud chunk runs out; move on) |

First pack about 0.7 minutes either way. Each run now reaches a new ore tier until the bottom, and runs lengthen slowly; from run 7 the 44-stud chunk depth is the wall, which is where plots or deeper layers would take over.

Per role (rock volume per minute, x a medium Striker, 40 s sample, noisy): Striker 1.00, Needler 1.12, Lancer 1.32, Charger 1.41, Crescent 1.16, Frostbite 0.99, Stormcaller 1.61 -> 1.40, Starfall 0.94 -> 1.05, Ballcaster 0.64 -> 0.69 (and its rock per minute 6 -> about 12 from `rockMul`), Ramiel 1.57.

## Needs Play on the owner's Mac

- Does the first prestige (about 10–12 real minutes) feel earned, not long?
- Does the deeper, harder bottom feel worth it, and does the bag (25) still need a trip often enough to see the sale?
- Ballcaster's faster charge: still reads as a heavy charged shot?
- Stormcaller slower: still fun?
- A run that has not prestiged yet is measured against the new goal (800), so a player who had 160 sold must sell more.
