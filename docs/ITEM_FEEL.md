# Item feel: research behind the six items

Research for the Nov 30 item pass. The owner's request: "add more items, and with them the research tools that generate them ... make sure they look and feel phenonomal. add the orabital laser and ramiels laser as functionally different items, and alos others. do research for modeling inspiration, but mainly focus and particles and feel". Code: `src/Items.lua` (rules), `Server.lua` `scene.itemPlan` (what breaks, when), `src/ItemView.lua` `MODELS`/`STRIKES` (looks and beats), `DigCubeView` ROLE_FX K/T/W/R/O (how each one's rock flies).

## General numbers used

- **Hitstop:** about 2–3 frames for light hits and 8–12 for heavy ones. Past about 20 frames it reads as a bug. Electric hits hold 1.5x longer ([critpoints](https://critpoints.net/2017/05/17/hitstophitfreezehitlaghitpausehitshit/), [SmashWiki](https://ssbwiki.com/Hitlag)). Here a 1–2 frame neon flash and a light spike stand in for a freeze (`V:flash`, solid for 0.035 s, gone by about 0.2 s), and there are no full-screen flashes (owner rule).
- **Shake as trauma** that decays (Eiserloh, [GDC 2016](https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing)), felt only near the item (`V:kick`, range 40–90 studs). Cozy ceiling: peaks of 0.45–0.8, with 0.06–0.14 sustained under a beam.
- **Anticipation, impact, follow-through** ([Vlambeer, "The Art of Screenshake"](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)): a longer wind-up for a bigger payoff, and debris and smoke that stay around afterwards.
- **Fine lasers** (owner rule): a thin white-hot core and a soft, wider glow.

## The six

| Item | Shape (server) | Beats (client) | Model |
| --- | --- | --- | --- |
| Sticky Bomb | crater, 2 deep | (unchanged, Nov 29) | green goo ball, lit fuse |
| Quake Stake | ring, 20 studs, top layer; the wave runs out at 26 studs/s | three pumps, quicker and harder (thud, dust, ring, small shake), then the slam: flash, shake 0.75, and a ring of light with a wall of dust running out; chunks and puffs along its front | steel stake, orange bands, dark head |
| Tesla Coil | chain, 10 hops of 4–18 studs over open rock, 0.13 s apart, leaning away from where it has been | wind-up: windings light one by one, small arcs crawl over the crown, the whine climbs. Each hop is a jagged bolt (midpoint displacement, three levels, recut every 45 ms, a fork or two, a faint wide twin), with a white flash, sparks and a crack that rises in pitch down the chain ([RoR2 Ukulele](https://riskofrain.wiki.gg/wiki/Ukulele_(Risk_of_Rain_2)), [bolt method](https://krazydad.com/bestiary/bestiary_lightning.html)) | copper coil on a dark base, cyan spark |
| Gravity Well | well, 10 studs, 3 deep at the heart; the edge goes first | it hops up and its rings spin up. It opens: a black sphere with an overshoot inside a violet ForceField rim, a whirling disc, sparkles and haze streaming inward (an inward sphere emitter), and loose rubble spirals in. Then it pinches to a point, a beat of nothing, and pops: burst, ring, everything thrown out ([Noita black hole](https://noita.wiki.gg/wiki/Blackhole)) | near-black marble with two tilted rings of neon segments |
| Ramiel Laser | line, 64 studs from in front of you toward the aim, 5 either side, 2 deep down the middle; cut at 62 studs/s | not thrown: the little diamond lifts off your hand and becomes the glass Ramiel rig over you (the drone's filmed transformation, `DroneConfig.ramielRig`/`poseRamiel`), with a thin pink sight down the cut and a mark where it starts. Then the beam (the drone's own `HeavyBeamFX` layers kept fine, plus a 0.22-stud white core): its contact runs along the ground with sparks, smoke and a hot light, and the cut glows behind it and cools over 2.6 s. The glass closes and the diamond pops into glass shards ([Evangelion Ramiel](https://wiki.evageeks.org/Ramiel)) | blue glass octahedron (the `RamielHull` mesh), red core |
| Orbital Laser | column, 7 studs, the whole dig deep; the nearest cell of each layer always goes, and the rock over the shaft caves in as a funnel | beacon: its fins snap open and its lens blinks quicker and quicker. The call (2.1 s): a thin red sight down from the sky, a ring closing from 2.4x to 1x, and pressure rings coming down the sight ([Helldivers 2 Orbital Laser](https://helldivers.wiki.gg/wiki/Orbital_Laser): a short call-in, then a long burn). The strike: flash, shake 0.8, thrown chunks, and the Orbital drone's `HeavyBeamFX` column following the melting floor, with embers and smoke boiling up and pressure rings at the foot. The core thins out first, then the glow; the rim glows and cools over 3 s | dark puck, red rim and lens, antenna, three fins |

Each item's rock has its own break (DigCube styles Quake/Tesla/Well/Trench/Shaft): heaved and crumbling, jolted apart crackling, falling in on itself, blown out burning, or shot straight up out of the shaft.

## Rarity and research tools

Weights for rock and for geodes (`Items.ITEMS` rock/geode), with stack and copy time:

| Item | Rock weight | Geode weight | Stack | Research copy time |
| --- | --- | --- | --- | --- |
| Sticky | 60 | 30 | 5 | 30 s |
| Quake | 18 | 22 | 4 | 45 s |
| Tesla | 12 | 20 | 4 | 45 s |
| Gravity | 6 | 14 | 3 | 60 s |
| Ramiel | 2.5 | 8 | 2 | 90 s |
| Orbital | 1.5 | 6 | 2 | 120 s |

- A geode gives one source (the research tool), rolled by the geode weights. The pull's stars flatten the odds toward the rare ones: each weight is raised to 1/(1+0.35×stars).
- Items also spill out of a geode beside its source: one at 50% plus 10% per star, and a second at 35% with three stars or more.
- Breaking rock: the same drop chance as before, with the kind picked by rock weight. The very first item is still a Sticky Bomb.

Other studied and not built: a Deep Rock satchel charge (remote detonation), a drill charge (a horizontal tunnel; too close to Ramiel's line) and freeze-then-shatter (Frostbite already owns that look).
