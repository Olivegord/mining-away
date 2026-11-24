# Mining satisfaction

## November 23 — research: how comparable loops are built; what the owner ruled out

The owner asked for research into loops like Bee Swarm Simulator, then ruled out copying it ("i dont want to copy beeswarm") and said the game is chill ("it should not be running to collect tokesn"). The findings are kept as structure to learn from, not mechanics to lift. Sources: the Bee Swarm Simulator wiki (bee-swarm-simulator.fandom.com: Tools, Scooper, Basic_Bee, Ability_Tokens, Bags, Honey, Instant_Converter, Black_Bear, Mobs, Sprout, Field_Boost), the Pet Simulator, Mining Simulator, Vampire Survivors, Dome Keeper (plus gamedeveloper.com "How Dome Keeper focuses on systems that feed into one another"), Deep Rock Galactic: Survivor and Idle Miner Tycoon wikis. No developer commentary on Bee Swarm was found; "why it works" below is inference.

What those loops have that this one lacked, as mechanisms:

1. Automation produces things only the player can turn into more (Bee Swarm tokens last about 4 s, buffs 15-20 s stacking to 10; Vampire Survivors gems). **Ruled out here in that form: nothing to run to.**
2. The player has a production verb of their own that beats one unit early (a starter tool is about 5 pollen/s against a bee's 2.5). **Ruled out earlier: the player does not do the drones' work.**
3. Yield depends on where you are (flower size x1-5, colour match, depletion). Here: where you stake the plot.
4. A capacity limit with a deliberate cash-in (bags 200 to 1,000,000; standing on the hive pad). Here now: the plot is the unit, one payout when it is done.
5. A pinned, concrete next goal with a named reward ("100 Sunflower pollen for 200 honey", up to an egg at quest 6). Missing here.
6. Count gates that open places with different rules (5/10/15/25/30/35 bees). Missing here.
7. Something that prices idle time (mob respawns, 15-minute boosts, Dome Keeper's 72 s). Chill rules most of this out.
8. Units with distinct behaviours the player composes. Partly here (drone types).
9. Shared goals and hiding other players' effects. Missing here.

For a chill game the usable ones are 3, 4, 5, 6 and 8, plus what chill games add that these do not: visible completion, discovery, and a place that becomes yours. The brainstorm with the owner is open; nothing in this section is decided.

## November 23 — why the dig was not a game, and the foreman loop

**What the code showed.** In the dig the player had three things to do and none of them was a decision. (1) Rock came to the bag by itself within 14 studs of anywhere the crew digs. (2) About a third of all cells hid a gem, and every one sealed and waited for a jump: a chore the drones could obviously have done. (3) The jump streak needed two sealed gems within one hop, which almost never happens, and changed only the player's own bounce and speed; the server never saw it. Meanwhile the one command the player owns, the crew buttons, charged from dig breaks but could not be fired in the dig. The crew digs wherever the player stands and all rock was the same, so there was no reason to stand anywhere in particular: the player waited in the middle of the effects.

**The direction: the player is the foreman, the drones are the labour.** Three jobs only the player does:

1. **Where.** Ore is visible in the rock before it is mined, and the crew goes for ore near its focus. Walking the crew to a vein, or deeper, is the decision.
2. **When.** The crew strikes work in the dig. A Barrage takes most of a piece however hard it is, so it is worth saving for deep rock and ore instead of firing it the moment it fills.
3. **Catch.** Drones break ore open and the gems fly out past arm's reach. Catching them quickly is the streak, and the streak is money, counted on the server.

Nothing the drones can do is left to the player (no jump to open). This is the Nov 18 rule again: automation brings the mining to the player and never asks them to do its chores.

**Hypotheses, not results.** Check in Play:

- Can you see a vein from where you stand and does walking to it visibly redirect the crew? If the crew got there anyway, raise `ORE_PULL` or make drones ignore ore away from the focus.
- Is the fountain a chase or an errand? Tune the landing distance (`digLaunch`, 1.7-2.1x) and `STREAK_WINDOW`.
- Is x3 reachable only when several veins break together (a strike on a vein cluster), or does a steady trickle hold it for free? If free, shorten the window.
- Does holding a strike for hard rock feel like a choice, or do players fire on cooldown?
- Is the multiplier readable from the pickup text, pitch and speed alone, or does it need a visible timer?
- With 18 crystal clusters near you, is the field readable or busy?

**Later the same day: plots.** The owner found the loop still unsatisfying "in the grand scheme" and asked to try marking a rectangle and letting the drones dig all of it. That makes "where" one explicit decision with a visible start and finish, and lets the crew work while the player is elsewhere. Check in Play: does a finished plot feel like something you did? Is 40 studs the right size against how fast the crew is? Does coming back to a pit full of gems make the catch better or trivial (x3 is easy when twenty gems are lying there)? Do stronger drones read as stronger without being told?

**Not addressed yet:** what the money is for in the dig (card and shop choices that change how the crew digs), depth as a risk (the real 9 layers), other players in the same field, and automating the catch as an upgrade (a collector drone that keeps a weaker streak).

November 16 current-loop audit: [production-equation results](review/MINING_LOOP_AUDIT.md), reproduced with `python3 tools/mining_loop_audit.py`, expose a large difference between plain stone and gem progress. Test two questions in the current saved build: does a ten-stone stretch remain satisfying through tools, compaction and affordable cards, and does a gem feel like earned acceleration rather than the only worthwhile outcome? Do not retune the approved rare/high-value gem direction from expected-value arithmetic alone. The audit excludes movement and recharge and cannot measure fun.

November 16 friction repair: rare gems and geodes now count toward the same temporary-tool discoveries as ordinary finished deposits, once each. Confirming the same plot releases forced focus for future assignments. Failed geodes show that the crew needs upgrading instead of looking queued. Test whether players understand the failure, resume ordinary mining, earn a useful upgrade and return to crack the shell. Compare an opened gem with a stone finish for tool-discovery progression. These are correctness fixes and a playtest hypothesis; automated checks do not establish enjoyment.

November 8 reward and automation pass. Factorio separates growing by adding more machines from growing by improving individual machines. Its developers also describe keeping quality upgrades optional and making throughput visible. Crystal Run applies both kinds of growth: prestige adds a permanent worker and base power, while cards let the player focus on cutting, pickup, compression or hauling. Satisfactory’s long-distance transport is a useful reference for making a later field’s extra travel a problem the crew can solve. Shift Relay turns a successful Emptier sale into a 12-second, 50% damage boost at the current pin. Stacks extend the boost. The Compactor now gives a small output-colored pulse when it ejects a real upgraded piece. [Factorio on quality and growth](https://factorio.com/blog/post/fff-375) · [Factorio on throughput clarity](https://www.factorio.com/blog/post/fff-266) · [Satisfactory](https://www.satisfactorygame.com/)

Risk of Rain 2’s elemental bands moved to visible heavy-hit triggers. The equivalent here is a paid-off delivery producing a crew surge, alongside fractures producing Aftershock and a high battery enabling Live Wire. A controlled CHI study found that feedback tied to success improved the measured motives, while added amplification alone reduced them in its test game. The pack reveal puts the strongest cues at the card landing and uses its label, marks and color to communicate the actual tier. The prestige strip can be skipped, and its result comes from the same saved grant that grows the fleet. [Hopoo’s 1.0 notes](https://store.steampowered.com/news/posts/?appids=632360&enddate=1597330662&feed=steam_community_announcements) · [Kao et al. on game feedback](https://people.csail.mit.edu/dkao/pdf/3613904.3642656.pdf) · [Pichlmair and Johansen’s game feel survey](https://arxiv.org/abs/2011.09201)

In play, time the first earned pack and the time spent opening subsequent packs. Ask whether players can identify a card's rarity from the label and marks alone and tell which station to visit without a menu shortcut. Compare the same pin before and after Shift Relay, measuring the time the buff is active, ore left on the ground and Quartz banked. For prestige, check whether the common rewards still feel like growth, and whether players can predict what a new specialist actually does from its reveal and next cut. Current automated checks establish the transactions and modifiers. They do not establish the pacing or feel of the presentation.

November 8 deep-fields pass. Crystal Run multiplies mineable work by three per tier, up to 81× in Emerald, and the payout per ore by four per tier. Base yield is ten ore per rock. Violet has five intermediate cracks and Emerald seven, so richer fields give feedback and some ore before the last cut. At 30 DPS and a median-size rock, Emerald's first crack takes about 22 seconds of active cutting before upgrades. Its field center is 389 studs from the charger. A pinned deep rock keeps its damage while miners recharge, and miners prefer resuming that cut when they return. A Field Charger can remove that commute.

The first offer tests three different jobs. Double Beam speeds up one miner, Aftershock makes clustered pins more valuable, and the Compactor upgrades loose ore at the pin. Later cards can tighten the Compactor recipe, drop ore earlier for it to gather, or pair battery recovery on breaks with bonus damage above half charge. Compare time to first payout, backlog near the pin, round-trip recharge time and net Quartz per minute. For a deep test, compare a Double Beam build with an Aftershock build at similarly dense pins. Risk of Rain 2's developer notes describe moving the elemental bands from random triggers to a heavy-hit threshold and cooldown. We applied the idea of recognizable triggers to crystal fractures and battery state. [Hopoo patch notes](https://store.steampowered.com/oldnews/?appgroupname=Risk+of+Rain+2&appids=632360&enddate=1609488000&feed=steam_community_announcements)

November 8 fitted upgrade pass. The first pack now asks which miner should get two lasers, a pair of thrusters, or an ore duplicator. On a fresh run with three identical miners, a single double-beam kit raises ideal simultaneous cutting power from three units to four, before travel and charging. Thrusters favor repositioning and charging trips; the ore kit produces twice the ore from one miner but fills the same backpack. In play, check whether players can spot the fitted drone, predict what it will do from the illustration, and tell when choosing travel or yield was better for their route. Previous paid offers retain their original choices.

November 8 automation pass. Crystal Run now exposes separate delays in cutting, gathering, replenishing, charging and selling. The Workshop offers three initial event-driven picks. Aftershock rewards dense pins by letting a crack damage one eligible neighbor. Reclaim ties battery recovery to a finished cut. Loose Seams makes ore available earlier and easier to gather while a long cut is still underway. The Star menu lets the player buy the specific automation they need. These choices are candidates for testing. Watch which delay players notice, which purchase they choose, and whether they can see it change their next trip.

Factorio's developers made a mining drill's production rate easier to compare with belt capacity. Leaf Blower Revolution lets players buy machines that take over the original manual action. For the cards, Risk of Rain 2's Band redesign is an example of a small effect tied to a recognizable trigger. The n-gon tech source shows upgrades that alter existing projectiles. Our adaptation keeps the production path short and uses small, visible effects on events already in the loop. [Factorio design notes](https://www.factorio.com/blog/post/fff-266) · [Leaf Blower Revolution](https://store.steampowered.com/app/1468260/Leaf_Blower_Revolution__Idle_Game/) · [Hopoo patch notes](https://store.steampowered.com/oldnews/?appgroupname=Risk+of+Rain+2&appids=632360&enddate=1609488000&feed=steam_community_announcements) · [n-gon tech source](https://github.com/landgreen/n-gon/blob/master/js/tech.js)

November 8 Quartz pool: **mine Quartz → sell → buy a pack with one pick included → stack upgrades → prestige into a larger permanent fleet**. The owner rejected the three-blueprint cap and rarity as extra copies. The pool now has 13 upgrades, duplicate counts, increasingly expensive packs and direct repeat purchases. Pack rarity guarantees a useful upgrade of that tier; choosing it never costs additional Quartz. First prestige is still 360 Quartz sold, independent of spending. This supersedes the earlier slot limits, prices, free packs and direct drone purchases below. See [current evidence and human playtest questions](review/QUARTZ_POOL.md). An earlier native Play was stopped at 4322.6 MB; this pass used real worker logic and static native UI previews without Play. Full native interaction, multiplayer and enjoyment remain unverified. Current destination is **DRONEREVOLUTION**, place **124078027733625**, universe **10774898335**; older destination statements below are historical only.

November 6 core-loop correction: the owner explicitly identifies the missing **buy, sell, upgrade, prestige** loop. This supersedes the preceding interpretation that progression was out of scope. Direct sales, useful early purchases, permanent miners, visible prestige progress and the real one-drone Studio start formed that pass. See [earlier core-loop evidence and playtest criteria](review/CORE_LOOP.md). Neither successful transactions nor a completed native loop establish that the game is fun.

November 6 automation correction: after supplying [taw's automation-game essay](https://t-a-w.blogspot.com/2026/07/how-to-make-great-automation-game.html), the owner rejects complementary drones and requires one drone type per rock. The proposed worker handoff is removed; the implemented constraint covers direct assignment, queued help and automatic selection. Keep the rock interactions simple and automatic. See [current application and evidence](review/ROCK_INTERACTIONS.md).

November 6 follow-up: the owner explicitly rejects the extraction-timing pass as an answer to the mining-loop problem. [Rock interactions](review/ROCK_INTERACTIONS.md) adds bounded ballistic collapse chunks: intact neighbors can be weakened, prepared neighbors can trigger another wave, and a heavy Smasher break throws three chunks versus two. This changes the spatial consequences of a mining job. Rock size now snaps without rotation, and currency clears the rock on an outward arc. Enjoyment still requires owner evaluation; previous timing changes were not accepted as solving it.

November 6: the owner reports that the installed controls/cube/audio pass still does not make the game fun, and rules out insufficient mining control. [The extraction-loop candidate](review/EXTRACTION_LOOP.md) connects actual layer loss to collectible ore and removes the first-manual-shipment gate for new profiles. Total base ore stays conserved. Native observation motivating this change found 264 collected ore, a full 120-unit backpack, full 120-unit storage, waiting couriers and zero spendable Quartz. Automated validation establishes conservation and delivery behavior; it cannot establish enjoyment.

November 5 follow-up: [progression, tycoon and chance research](PROGRESSION_AND_CONSUMABLES_RESEARCH.md) leads to collected, placeable Orbital Beacons and Scrap Capsules in separate backpack pockets. This replaces the old multiplier discovery rewards. The report separates source evidence, implementation choices, simulated drop pacing and outstanding playtest questions.

Latest cloud candidate: [committed flight, outer-layer breaker/exposed-layer cutter mechanics and shell-to-core continuation](review/COMMITTED_MINING_FLIGHT.md). The report records current work-only estimates and cloud validation limits. Its current behavior supersedes historical fleet-freeze and identical-damage descriptions below; engine feel and fun remain unverified.

October 31, 2026. The owner prioritizes a substantially more enjoyable mining loop and cites bouncing/merging-ball and rock-paper-scissors particle videos. This document distinguishes research findings from our design interpretation. It does not claim that these mechanics cause addiction or establish retention results.

## Owner correction: automation is the progression

**Superseded by the latest backpack/swarm direction.** Miners now fill one player backpack. Workers regroup when idle/full and follow the owner away from the plot, preserving orders for the return trip. A courier collects at most eight units near the owner and sells only after reaching the converter; a healer follows injured allies and repairs 10 health every two seconds. Shared nearby-position separation and passing influence actual server movement goals. Uniform centered hex formations keep growing fleets spaced. These are implemented candidates, not playtested fun or engine-motion claims. See [current review](review/BACKPACK_SWARM.md).

The owner rejected the earlier candidate: differentiating beams and numeric target scoring did not make the swarm feel fun. The current implementation follows their explicit direction: click individual ores first; earn Plot Scanner to select a plot and let drones choose stones; earn Auto Hauler for a named drone to empty its own full hold and resume work. Cargo belongs to individual workers. Manual delivery remains available before the card. This replaces unconditional starting auto-targeting and preview infinite cargo.

The two early fleet milestones move to 160 and 400 sold credits without combat prerequisites, so the permanent swarm grows earlier while retaining exactly one starting drone and one added drone per prestige. These values are provisional. Original drones shrink to 58% scale and work close to real crystal surfaces; the permanent portrait/objective/test overlays are removed. No test runs were performed for this pass, at the owner's instruction. Historical results below do not validate the new progression or persistence changes.

## What the evidence supports

- **Readable consequences matter.** A preregistered action-RPG experiment (n=1,699) found curiosity the strongest enjoyment predictor. Feedback contingent on success improved the studied motives; stronger amplification reduced them in this implementation, possibly by obscuring agency. Effects should help players distinguish what succeeded and why. [Kao et al., CHI 2024](https://people.csail.mit.edu/dkao/pdf/3613904.3642656.pdf)
- **Choice and mastery contribute to enjoyment.** Four studies associated perceived autonomy and competence with game enjoyment; the multiplayer study also supported relatedness. This supports understandable build and route choices, not a universal formula for fun. [Ryan, Rigby and Przybylski, 2006](https://www.rochester.edu/warner/lida/wp-content/uploads/2022/11/02bfe513dd59366750000000.pdf)
- **Uncertain outcomes can sustain interest.** Two competitive-game studies found closer outcomes more enjoyable than overwhelming wins, mediated by suspense. Individual differences mattered. This does not prescribe random rewards or artificial failure in mining. [Abuhamdeh et al., 2015](https://scholar.usuhs.edu/en/publications/enjoying-the-possibility-of-defeat-outcome-uncertainty-suspense-a/)
- **Audio helps bind events.** In an ambiguous crossing-disc experiment, a brief sound near contact increased the perception that the discs bounced. This demonstrates perceptual integration, not enjoyment or addiction. Synchronize mining sounds with real impacts and fractures. [Sekuler et al., 1997](https://people.brandeis.edu/~sekuler/papers/SekulerNature1997.pdf)
- **Structure and surprise can work together.** Two music studies (analyzed samples 43 and 27) found preferences for intermediate predictive complexity. Applying that result to mining is a design analogy, requiring validation. [Gold et al., 2019](https://www.marcus-pearce.com/assets/papers/GoldEtAl2019JNeuro.pdf)
- **More feedback is not always better.** An action-RPG study (n=3,018) found medium/high feedback outperformed none/extreme on its experience, motivation, play-time and performance measures. Preserve readable mining events in a busy field. [Kao, 2020](https://www.sciencedirect.com/science/article/pii/S1875952118300879)

## Interpretation of the reference videos

We found relevant research on underlying mechanisms, not controlled evidence establishing why these exact viral simulations retain viewers. Our working interpretation is:

1. Bouncing creates a short prediction about the next collision, then promptly resolves it.
2. Merging permanently changes the situation: fewer objects, a larger object and a new reachable threshold.
3. RPS particles combine a simple local rule with uncertain overall fortunes. Small encounters can change the apparent winner.

The common opportunity is an understandable system with frequent consequential events. Mining should let players choose a promising situation, watch a recognizable behavior resolve it, and use the result to change their next attempt. Sound should make that causality easier to perceive.

## Candidate mechanics selected for this pass

These are provisional design choices, not measured optimal values or a claim that the implementation is verified.

| System | Selected behavior | Intended decision |
|---|---|---|
| Field hardness | Landing Quartz / Ruby Grove / Cobalt Ridge / Violet Basin / Deep Emerald use hardness 1 / 1.8 / 3.2 / 5.2 / 8. Retain within-field variation and starter pacing. | Quick harvesting versus committing a developed crew to harder, richer resources. |
| Blue cutter | Preserve continuous cutting and the original beam ramp, overhead station and eased travel. | Reliable ordinary mining establishes the baseline. |
| Red percussion | Deliver mining in 0.8-second pulses; gain 50% damage against geode shells/cores. | Commit a breaker to durable geodes; distinct rhythm reflects actual damage. |
| Green resonance | A primary target's quarter-health fracture sends a nonrecursive hit to one eligible neighbor within 10 studs. | Choose useful clusters; observe one break setting up another. |
| First pack | Prioritize an eligible mining-fork option alongside useful combat/economy choices; preserve all already-paid offers. | Try a visible mining interaction after the first sale, without waiting for another permanent drone. |
| Cargo completion | Preserve the final node's earned payout and return on reaching capacity. | Finishing a rock remains rewarding; near-full cargo must have bounded, tested behavior. |

Hardness alone would lengthen waiting. Evaluate effective work, value, travel and build advantages together. Preserve original crystal geometry and bounded size; higher health must not create giant crystals. All secondary damage must respect readiness, field entitlement and server authority. No unlimited chains, invented random rewards or client-authorized damage.

The loop is **choose a field/target → watch the crew's behavior produce useful consequences → sell → choose one of three saved cards → try a changed build or route → earn a permanent drone through prestige**. Existing geode reveals and fork cards should amplify this loop. Early upgrades should create observable differences; later crews should visibly outperform their earlier selves on familiar resources.

## Playtest criteria

Record the source commit, build checksum, crew/cards, field, session duration and viewport for each comparison.

- Compare equal crews across fields: arrival/warmup/break times, credits per minute including selling travel, cargo trips, and idle/travel/warmup share. Record unsuccessful guarded attempts separately.
- Compare cutter, percussion and resonance on ordinary, geode and clustered resources. Identify situations favoring each; investigate a universally dominant route or mode.
- Measure time to first useful card and first changed expedition. Ask players what their choice changed and why they picked the next target.
- Repeat a short session with sound off, varying order across testers. Can players still identify mining modes, anticipate fractures and explain the cause of a neighboring hit? Restore sound and assess whether it clarifies those same events.
- Inspect final-break rewards near capacity, target switching, recall, full cargo, blocked assignments and depleted fields for lost payoff or needless waiting.
- Inspect busy two-player and late-join scenes for consistent consequences, clear audio/visual priority and preserved original motion. Collect player enjoyment and friction reports; session length alone does not establish satisfaction.

## Verification record

**Target correction:** the single active game is **Drone Blower revolution**, Roblox place `136098934779395`. The source was merged with its captured live scripts, preserving its role loadouts, discoveries, TacticalHUD, CrystalAudio and world. The owner requested no further test runs and will test this integrated version. The automated results below apply to the earlier local candidate, before this live integration; they do not validate the current active game.

The earlier candidate passed its automated suite on pinned Luau 0.744, including 20 original-equation feel tests, 5 mining rule checks, 32 card tests, 28 persistence tests, 73 production-server tests using API doubles, 43 production renderer tests using API doubles, and server-to-client final-hit dispatch checks. The complete output is in [mining test results](review/MINING_TEST_RESULTS.txt). Pure modules use the default analyzer; the full generated dynamic bundles use Luau's supported old solver because the default solver exceeds its inference limit. This is standalone lint, not Roblox API type verification.

Across ten deterministic model seeds, the first pack takes a median 63.77 seconds and first prestige 659.80 seconds; the second run takes 44.82 and 928.82 seconds respectively. These feasibility estimates share production hardness, type timing, target scoring and whole-node payout. They exclude geodes, fork/echo damage, real collision, networking and human choices, so they do not measure the benefit of the new interaction or player enjoyment. Violet and Emerald sell for 7 and 10 credits per unit, preserving increasing ordinary reward per equivalent mining work.

Separate behavior/parity and pacing/presentation/multiplayer code reviews found a final-hit replication defect and an automatic-return cleanup edge. Both were repaired and covered by regressions: short cosmetic contacts survive resource retirement and automatic full-hold return without preserving a gameplay reservation; explicit recall/death/pause still clears them. Original crystal geometry, overhead stations, movement, beam ramp/fade, saved ownership and offer payloads remain covered.

Build from the unchanged asset using `python3 tools/release.py`; `build/revision.json` records the exact source commit, clean-source status and place checksum. Final-build motion/audio, desktop/phone layouts, two-player/late-join presentation and player satisfaction remain **NOT VERIFIED** until actual engine evidence is recorded. Automated checks establish mechanics and bounds, not the visual gate or fun.
