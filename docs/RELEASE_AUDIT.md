# Release audit, December 1

Owner, Dec 1: "think about the little things! for example the colors of rock layers and what they should look like in different biomes. exisitng systems to scrap. missing systems needed. this game is getting close to release and i want you to figure out what is missing ... then, its just polish."

Read from the code on `main` at `eb778a8`. Nothing here was play-tested. "Fixed" means written on `codex/release-polish`; see [PROJECT_STATE](PROJECT_STATE.md) for whether it is installed.

## 1. Decisions only the owner can make (these block "just polish")

1. **Money runs out of things to buy.** Every Gear level and shell together costs about $35,000 (`Shops.GEAR`, `Shops.STOCK`), roughly one to three hours. After that money buys nothing. (GAME_LOOPS says $40,230; that is stale.)
2. **Three of the five ore rings never open.** `DigCube.UNLOCKED_ORE=2` is a constant with no writer. Quartz, Violet and Diamond ground puts you back. `BorderField.refresh()` (the veil easing down) exists but nothing calls it. What opens a ring is undecided (ITEM_LOOP §6).
3. **Mining drones can never increase.** The `miner` gear only shows during the tutorial, which is off (`Profile.TUTORIAL=false`); `BuyDrone` always refuses. Every drone type past the starters is unobtainable.
4. **Prestige is wired but closed.** `ShopStands.hub` strips the station's prompt. The handler, the client modal and the rules remain. Reopened as it is, it would wipe the wallet and keep gear, for one drone.
5. **The dig is still at its test depth.** `DigCube.LAYERS=4` ("for testing ... set back to 9 for the full dig").
6. **No tutorial for real players** and nothing points a new player at the sell counter (the Sell billboard, the "Sell at the shop" line and the bag's worth were removed on Nov 29 at the owner's request).

## 2. Little things

| Thing | Now | State |
| --- | --- | --- |
| Rock layers per biome | Under its top, every ore biome showed the same dusty rose, muted purple, grey teal (the pastel ramp with a 24% lean to the biome). A Quartz pit and a Ruby pit looked alike one layer down. | **Fixed**: each kind runs from its ground colour to its own deep tone (`DigCube.BIOME_DEEP`: Ruby wine, Amber rust, Quartz deep sea, Violet indigo, Stone slate, Diamond midnight). |
| Gems against the biomes | A gem's ore comes from depth (layer 4 is Diamond anywhere); an ore biome then replaces it with its own ore 50 to 80% of the time (`groundGemTier`). So deep Amber ground mostly gives $30 Amber while the meadow by spawn keeps $200 Diamond. | Open. Suggest: depth raises the tier only up to the biome's ore. |
| Rock price | By layer and soft/firm/hard, not by ring. Walking out to Ruby pays the same per unit as firm meadow. | Open. |
| Geode luck | Each clover rolls an ore modifier and saves it as seen, then the result is thrown away; only the star count matters, and only to pick which formula. The geode's ore and biome change nothing. | Open. |
| Duplicate formulas | Only research shells use them, at most 4 shells for 6 kinds. After about four formulas a geode pays only its bonus item. | Open (ITEM_LOOP §4.4). |
| Artifacts | Counted and saved; nothing shows or spends them. | Open. |
| Weather | Marks pay 25 to 60% more on gems and rubble; no HUD line says a front pays. | Open. |
| Research shells | In stock in 25% of 10-minute rounds, one at a time: about two hours of waiting for three. | Open. |
| "Prestige ready" | Said at $160 earned with no station to go to. | **Fixed** (silent while closed). |
| Player list | A Prestige column of zeros for everyone. | **Fixed** on `main` the same day (owner: "no prestige, remove that for now"). |
| Keys that do nothing useful | L, C, R ("Recall [R]", "Orders cleared"), Q (Evade) and the CREW button's old Fleet screen with a cards tab are live for everyone. | Open: part of the scrap list. |

## 3. What a simple Roblox game needs

**Already here:** saves with retries, UpdateAsync only, session lock, autosave every 30 s, save on leave and on shutdown, no overwrite after a failed load, schema migrations; one remote with a rate limit and server-side prices; touch input and some gamepad; a loading screen with preloading; a Money leaderstat; plots claimed and released; Studio-only test hooks properly gated.

| Missing | Why it matters | State |
| --- | --- | --- |
| A failed save load left you in the server with no profile | After a server crash the lock lasts 180 s, so every quick rejoin hit this | **Fixed**: six tries over about 90 s, then a kick with a plain message |
| Falling out of the world | No catch | **Fixed**: back to spawn |
| Server full of plots | Silent, no plot | **Fixed**: a notice. Max players must be set to the plot count (8) on the game page |
| Rubble command unthrottled | Each call walks the server's rubble list | **Fixed**: 30 a second |
| Geode star quality is the client's word (`payload.q`) | A cheat always sends 1 | Open; harmless while the roll is thrown away |
| Every sale is its own DataStore write, no budget check | A seller drone or the sell pad every 3 s can run into throttling, which pauses the player | Open |
| Tutorial / first minute | See 1.6 | Open |
| Settings | No volume, no low-detail switch; music on/off is not saved (`profile.settings` exists, nothing writes it) | Open |
| Touch buttons | Several actions are keyboard only (Z/X, G/B, hotbar 1 to 8); the sound button sits at a fixed offset that may sit under Roblox's top bar; the Drone Bay ignores safe insets | Open, needs a phone |
| Update handling | No soft shutdown: an update kicks everyone | Open |
| Analytics | No funnel or error events, so launch problems are invisible | Open |
| Reasons to come back | No badges, daily reward, codes, quests, global board | Daily orders since Dec 1; a 7-day **daily reward** since Dec 8 (`Shops.Daily`, the HUD's DAILY square). Badges, codes and a global board are still open (badges need IDs made on the game page) |
| Game page | Icon, thumbnails, description, genre, max players, age questionnaire: none tracked | Owner |
| Loading screen | Runs from the client bundle, not ReplicatedFirst, so Roblox's default screen shows first | Open |

## 4. Systems to scrap

Module lists live in `tools/build.py`; a module ships only if named there. Many tests cover the old loop and go with it.

**Dead, safe to delete**
- Never bundled: `ConsumableView`, `FractureView`, `RockCascade`.
- Commands nobody sends: `AssignSlot`, `CancelDrone`, `VacuumGem`, `PlaceConsumable`, `BuyPack`.
- The Quartz Workshop and Star Shop screens (`Client` openShop/openStars, `ShopView.render`/`renderStars`, `buyShopUpgrade`/`buyStarUpgrade`); nothing grants Stars.
- `World.lua` 742 to 1015, the build-from-capture path, with `HarborLighting` and `NativeMeadow`.
- Saved fields never read: `run.droneCargo`, `run.offersWithoutCombat`, `purchasedDrones`, `lastMigration`.

**Dead if the old fields are retired in the place** (check `MiningAway.Resources` is empty in Edit first)
- About 3,000 lines of `Server.lua`: field rocks, junk, turrets, encounters, drone damage and death, ore press, prism/cluster/Nomad, support and attack drones, `MineOre`/`ReturnCargo`.
- Their client: `CommandView`, `SelectorView`, `FieldInteractionView`, `AbilityView`, `SentryMotion`, the Evade button.
- Field tools and consumables: `ToolView`, `ToolArt`, `ToolService`, `Consumables`, `ConsumableService`, `DroneAbilities`, `MiningDiscoveries`. The server still steps `scene.fieldTools` every tick.
- Packs and cards: `PackView`, `PackDelivery`, `Packs`, most of `Cards`. Saved `run.cards` still feed stats, so this needs a migration.

**Live, owner's call**
- Logistics carriers (`Logistics`, `LogisticsView`) and their keys; the Drone Bay and the helper drones replaced them.
- The CREW button's old Fleet screen (`FleetView`, `CardView`).
- Drone types outside `DroneCatalog.ACTIVE` (Bubbler, Halver, Singularity, Nomad...) and `NomadView`.
- Dig flags stuck off: `LAYER_GEM`, `DEPOSITS`, `SEAL_GEMS` and the sealed-geode path the rope geode replaced.
- Showcase code in the client bundle: `LaserShowcase`, `ShowcaseVFX`, `CelestialRainPreview`, `WindVortexV1`, the `DigCubeView` gallery.
- `DigCube.STRATA` (unused table), `run.resources` dust and stone (credited on every sale, never spent), the old mineral shop catalog (22 upgrades in Ruby/Cobalt/Emerald).

**Clutter outside the game**
- 37 git worktrees and their branches; `studio/` (the retired Script Sync mirror); `build/` at 905 MB of ignored artefacts; 75 one-off `tools/refresh_*.py`; 156 MB of review media in `docs/`.

## 5. Systems (owner, Dec 1: "you arent thinking big enough. like systems")

Built the same day: **Deep Dig** (start on the top layer, buy each layer down), **rings opened by drone count** (8, 11, 14, 17) with a sign on each veil, and **buyable mining drones**. That answers §1.2 and §1.3. Proposed, not built, in the order suggested:

1. **A deep dig.** Four layers make Deep Dig three purchases. At nine layers it is an eight-step ladder, each layer its own colour and ore, and depth becomes the game's second long number beside drones.
2. **Pickaxe tiers.** Hand mining has no upgrade but the Javelin. A pickaxe per ring (fewer blows, wider bite), made from that ring's ore, gives gems a use besides selling and a reason to mine one biome on purpose.
3. **Drones without a ceiling.** Rings need 17 drones and the shop tops out at 21. A drone price that keeps climbing, and drones that level up from the work they do, turn money into the long sink the game lacks (§1.1).
4. **Orders at the hub.** A board with three orders ("40 kg of Ruby", "dig 200 cells in firm ground"), paid in money and a formula, refreshed daily. This is the tutorial, the goal after it and the reason to come back, in one system.
5. **An index and a plot that shows it.** Every ore, weight record, modifier and artifact you have found, each first find a small permanent bonus; your best pieces stand on your plot for visitors. Artifacts and `modsSeen` are already saved and unused.
6. **Away earnings.** The crew fills a plot store while you are gone, capped, emptied when you return.
7. **Server events.** Weather already exists and pays: announce a front to the whole server with a countdown, and give the rare ones something only they drop (a meteor geode).
8. **A market.** Each restock round one ore pays double: a reason to walk to a different ring this ten minutes.
9. **Friends.** A friend's drones add clovers to your geode pull; gems and items can be given.
10. **Boards at the hub**: richest, heaviest gem, deepest dig (OrderedDataStore).
