# Depth against Bee Swarm, and the order things open

Owner, Dec 9: "check if this game has comparable depth to bee swarm in terms of upgrdades, progression,thins to do. also make the game unlock complexity like beeswarm. dont just make it throw you 5 systems at once got it".

The checks below come from the code on `main` (Dec 9) and the Bee Swarm research in [BEESWARM_DEEP](BEESWARM_DEEP.md) and [research/beeswarm/](research/beeswarm/). Part 2 is built. Part 1 is an assessment only.

## 1. Depth, system by system

| Area | Bee Swarm | This game now | Verdict |
| --- | --- | --- | --- |
| **Gates you grow into** | Bee count opens zones at 5, 10, 15, 20, 25, 30 and 35 bees, each with a new NPC, field or shop | Drone cores: Merge Machine at 4, Advanced Shop at 5, Cindrite at 8, Quartzite at 12, Expert at 15, Prismium at 20, Master at 25, Starsteel at 30. More Power digs layers 2 to 4. Zone teleporters are bought in order | **Comparable.** The core ladder is the same shape as bee gates |
| **Helpers** | 46 bee types up to 50 slots. Each has stats, a colour and ability tokens | 11 shells (Mining, Vacuum, Seller, Charger, Research, Cradle, Visor, Split, Shard, Roller, plus the bare Drone), six rarity tiers, merged cores (white, yellow, red) | **Fewer kinds.** A shell is a job. The Research and Split shells print items from formulas, a slower version of the research station's printing |
| **Ability tokens** | Bees drop tokens you run to; buffs stack and expire in 4–25 s; the field is always busy | **The printer system takes their place** (owner, Dec 9). A formula found in the ground (from a geode) is printed into items over long periods at the research station; a research drone does the same, more conveniently but more slowly. The items (Sticky, Quake, Tesla, Gravity, Ramiel, Orbital) break rock in their own shapes | **Answered differently, by design.** Slow and earned, not a constant shower. Its depth is the number of formulas, chambers and rack space |
| **Upgrades** | Memorable ones change what happens: tool shapes with an Nth-swing beat, masks with counted passives. Bags and belts are the forgettable part | About 46 gear things in four shops. Almost all are stat steps: reach, bag size, +dust, bits, rotors. More Power and the teleporters are the exceptions | **Thinner.** Most of the gear list is the part of Bee Swarm nobody remembers |
| **Quests** | Black Bear (75), Mother, Science, Polar (endless, +5% each), Brown (endless), Spirit (30), and more | The Foreman (10), six rock folk with 5 each plus endless favours, and 3 daily orders | **Comparable in kind, shorter.** The lines are 5–10 long where Bee Swarm's run 30–75. No quest leaves a permanent stacking bonus |
| **Luck and collection** | Royal Jelly, gifted (1 in 250, hive bonus), mutations, amulets | Geode pulls with 12 ore mods, shell rarities, the Stock Shop roll, the biggest gem of each ore on your plot | **Moderate.** No rare roll on a drone itself |
| **Server clock** | Mondo at :00, puffshrooms at :15 and :45, night, sprouts, mob respawns | Weather fronts (rain, ashfall, rime haze, rock storm), meteors every 3.5–6 min, day and night | **Thinner.** Nothing on a fixed timetable the whole server meets at |
| **Permanent stackers** | Field badges (a different stat per field), Polar Power, Sticker Stack, Science Enhancement | None | **Missing** |
| **Side things to do** | Obbies, decorations, the Ant Challenge, Robo Bear, Memory Match | Playthings (swing, ball), the Roller ride, plot decor with a rotating Deco Shop, the research station, daily rewards | **Comparable for a cozy game** |
| **Ceiling** | Trillions of honey; slot 50 costs 2.17T | Master gear up to $40M; the 30th drone about $450M; the Foreman's last order pays $100M | **Shorter.** It ends at 30 cores and the Master Shop |

**In short:** the skeleton matches Bee Swarm: a count that opens places, quest givers who send you around, shops by tier, and side activities. Bee Swarm's ability tokens are answered by the printer system (formulas printed into items over time), not by drones dropping things on the field. What is thinner: most upgrades are +%, nothing stacks for good, and the ceiling ends early. In order of payoff, the gaps worth closing are:

1. **Picks and vacuums with a shape and a beat** (BEESWARM_DEEP §4.2), in place of the plain stat steps in the Basic to Master shops. *Dec 9–10:* pick beats were built and then taken out "for now" (owner, Dec 10). The vacuum streak is now bought with the Vortex Tank, and the two vacuums after it hold a streak longer. A meteor shower, told only by the sky, gives the server one appointment (gap 3, in part).
2. **Biome badges and rock folk favours that stack forever** (§4.7): a permanent ladder beside the cores.
3. **A server timetable** (§4.5): one fixed appointment an hour, such as the ore spire coming alive or a geode bloom.

(Drone tokens, §4.1, are not a gap: the owner replaced them with the printer system, Dec 9: "those ability tokens are replaced by the printer system".)

## 2. The order things open (built Dec 9)

**Before.** The intro walked you through one thing at a time: your drone, your balance, digging, selling, the Shell Shop, the bay. Then, in the same second it ended, all of these opened: the Basic Shop, items from rock, BAY, DRONES, ORDERS, DAILY, DECOR, the Deco Shop, the Shield Shop, geode pulls, two rock folk, falling meteors, and the Merge Machine's prompts. That is the "5 systems at once" problem.

**Now.** After the intro, a ladder opens one rung at a time. Each rung opens once you have used the one before it. The Foreman's line names each new thing as it arrives, the way Black Bear walks you round the map. A square arrives with the same spin-in as the bay, its name lit beside it.

| Rung | Opens | When |
| --- | --- | --- |
| (intro end) | Basic Shop, BAY and DRONES, items from rock | As before |
| 1 | **ORDERS**: the Foreman's line only | 6 s after the intro ends, once the bay has landed |
| 2 | **Geodes**: the rope prompt and the pull | When the Foreman's line reaches "What Is In There" (after "Deeper") |
| 3 | **Rock folk** wake (Pebble, then the others as their ground is shielded) | Your first geode pulled (it gives your first formula, which also opens the research station) |
| 4 | **DAILY** square and the three **daily orders** | Your first rock folk quest turned in, or the Foreman reaching "Red Ground" |
| 5 | **Meteors** aimed near you | The Foreman reaching "Red Ground" (5 drones) |
| 6 | **DECOR** square and the **Deco Shop** | The Foreman reaching "Down Again" (8 drones) |

The rungs open at least 3–40 s apart, so two never arrive together. They keep their own gates and still open by cores or a formula:

- the Advanced, Expert and Master Shops;
- the Merge Machine (its prompts are now off below 4 cores, as the server already required);
- the **Shield Shop**, now grey with "NEEDS 8 CORES" until you could shield the first new ground;
- the research station.

Saves from before the ladder have no `opens` field and keep everything open. A tester who starts the intro again goes through the ladder; leaving it, or RESET, opens everything.

Code: `scene.OPENS`, `scene.opened` and `scene.opensTick` in `src/Server.lua`; `profile.opens` (checked in `src/Profile.lua`); the `MA_Opened` attribute read by `src/TacticalHUD.lua` (`HUD.LADDER`, `HUD:revealSquare`), `src/TutorialView.lua` (the `ladder` and `cores` fields on buildings), `src/RockFolkView.lua`, `src/GemTether.lua` and `src/GeodeRope.lua`.
