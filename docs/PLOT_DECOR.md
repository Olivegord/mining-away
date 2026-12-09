# What fills a plot

Owner, Dec 8: "brainstorm ideas for what to fill player plots with. get some
decorations like potted plants. your main issue with modeling is makign things
TOO small and not imposing enough. dont make this mistake for models for deco.
also add a rotating deco shop like grow a garden".

A plot is 80 × 80 studs and a player is 5 tall. Until now it held the ore
shelf, the area table, the kindness jar and the drone printers: a lot of empty
deck. Things that fill it should be big enough to see from the hub (12–40
studs tall), say something about you, and stay simple and physical.

## Built (Dec 8)

**Decor and the Deco Shop** (`src/Decor.lua`, `src/DecorView.lua`,
`ShopStands.decorStation`). A pink greenhouse in the hub, with a blossom tree
through its roof, sells 19 decorations. Its shelf rolls every five minutes
(`Decor.EVERY`), the same for every server, worked out from the round's number;
rarer things come up less often, and a Legendary or Mythic in stock is told to
the whole server. What you buy goes in your decor box. The DECOR square (left
column) puts you in build mode on your plot: pick from the tray, a ghost follows
the mouse (green fits, red does not), click to place, R to turn, click a placed
thing to pick it up and move it. Saved as `profile.decor`. Printers flow around
what you place; you wake on a clear spot.

| Tier | Things (height in studs) |
| --- | --- |
| Common | Fern Urn (11), Stone Cairn (11), Snake Plant (19), Park Bench (two seats), Lamp Post (22, lit) |
| Uncommon | Fire Pit (real fire, two log seats), Monstera (16), Ivy Arch (20, walk under), Sky Palm (31) |
| Rare | Bounce Mushrooms (22, caps throw you up), Wind Turbine (39, turns), Cloud Bonsai (17), Tiered Fountain (15, spray) |
| Epic | Star Dish (16, turns), Blossom Tree (26, petals fall), Amethyst Cluster (23, lit) |
| Legendary | Drone Statue (20, marble and gold), Prism Tree (27, every ore's crystal) |
| Mythic | Moon Rocket (32, with gantry) |

## More ideas, roughly in order of value

1. **Crystal garden (Grow a Garden mapped onto mining).** Geodes drop crystal
   seeds; plant them in plot beds and they grow over real time into crystals
   you harvest for dust or sell. The strongest idea: a reason to come back,
   plots that change while you are away, and a use for the plot that fits the
   game. Its own system, worth a separate design pass.
2. **Trophies you earn, not buy.** The biggest geode you ever cracked on a
   plinth, your first diamond, a meteor rock, a giant ore chunk per area
   unlocked. They extend the plot displays and show progress to visitors.
3. **Useful placeables.** Drone nap perches and charging pylons (drones nap on
   them instead of on the ground), an overflow silo, a second sell chute. Few
   and expensive, so a plot's layout matters.
4. **Ground.** Floor tiles, gravel paths, hedges and fences, painted per tile.
   Cheap, and they make a plot look finished.
5. **Plot themes.** Whole-plot sets (zen garden, junkyard, observatory) that
   change the deck's colour and edge, bought once.
6. **Social, solo-complete.** A like button on each plot's sign and a
   guestbook; the server's best-liked plot gets a gold sign. Never needs a
   partner.
7. **Expansions.** Grow the plot outward a ring at a time, a cash sink for the
   late game.
