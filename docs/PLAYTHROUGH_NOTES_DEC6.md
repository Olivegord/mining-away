# Playthrough notes, Dec 6

A fresh-profile playthrough of DRONEREVOLUTION (place 124078027733625) in Studio on Dec 6, from the title screen through the whole intro and into the open game. It was a muted agent Play: Studio preview profile, `main` at 036aafe plus the working tree as installed. Screenshots are in [review/media/dec6-playthrough](review/media/dec6-playthrough/).

What I did by hand: title, dropping through the hatch, digging and vacuuming, selling, the teleporter, the drone bay, the shell shop, putting a shell on, the first item, Sticky, Orders, the Basic, Expert and Shield shops, and one test-geode pull.

Shortcuts I took, so these parts were not played as a player would: I filled the bag with the Studio `MA_DevFill` hook after measuring the dig rate. I moved the character with scripts where the pathfinder could not climb out of pits. I bought the first bare drone by sending `BuyStock Drone` myself, because there is no button for it (bug 1). The geode I pulled was a Studio test geode, not one I had dug out.

## Fixed after the playthrough (same day)

- **Bug 1, the soft-lock.** The Drone is the Shell Shop's first card again; the Mining Shell is locked until you own one. The intro now goes: sell, then the shell shop for the drone and its shell (steps 3 and 4), then the bay to put it on (step 5). The shop opens at step 3 and the bay at 5 (`scene.INTRO_OPENS`, `TutorialView.BUILDINGS`).
- **Bug 2.** The pickaxe outline skips cells the server never digs: the landing slab, the ground sell spot and the teleport pads (`neverDugCells` in `DigCubeView`).
- **Bug 3.** Step 5 says "At the drone bay" instead of naming the hidden BAY button.
- **Bug 4.**
  - The teleporter's hold prompt reaches E.r+1.5 instead of E.r+4.
  - The ground SELL prompt reaches 11 instead of 14, so the two no longer overlap.
  - The Merge Machine's presses are off until the intro ends.
  - The sky counter's prompt says "Sell ore · SELL", like the ground one.
- **Bug 5.** A line hidden by the sale or a shop keeps its time until it can be read.
- **Landing.** On the grey slab, the step-1 arrow leads just past its edge.
- **Gates.** Shop locks and signs say "CORES", not "DRONES". The Shield Shop button says "NEED n MORE CORES".
- **Orders.** Each order shows its pay (cash and any item). With MORE open, at most three under-way orders show.
- **Names.** The bay says MINING, not MINER, and uses the shop's "digs the rock beside you".
- **Dead keys and words.**
  - L (launch storage), C (cycle carriers) and Q (Evade) are unbound.
  - "Reprinting for free" is now "reprinting".
  - "Sell your backpack at the Workshop or SELL ORE" is now "Walk to a SELL counter to sell".

Not changed:

- **Already changed by the geode-dust merge (`e929e42`).** The hotbar numbers now follow what you hold, and geodes now burst into named dust.
- **The DRONES battery %** is labelled on a press, by design ("a press describes").
- **Rubble.** Its piece life follows the owner's Dec 6 call.
- **Bug 6.** The notice text shows only 5 s; only the attribute stays.
- **Bug 7.** The failing sounds are in the authored effect pack `Workspace.Meshes/VFX` (261 sounds, plus licensed weapon models such as Sword Art Online blades). The server already moves it out at Play start; removing it from the map is the owner's call.
- **The Studio-only free-pack stand** by the Expert Shop.
- **The step-1 length** (100-unit bag) and the 6 starter rocks.

## Bugs (block or break something)

1. **The intro is a soft-lock at step 3, "Buy your first drone · At the drone bay".** On Dec 6 the bay's buy-drone button was removed ("remove that buy drone thing? thatas just the shop"; `src/DroneBayView.lua:289`). The Drone line is still `at='bay'` (`src/Shops.lua:538`), and the Shell Shop hides it on purpose (`src/ShopView.lua:830`, "the Drone is sold at the drone bay"). The Shell Shop is also still greyed at step 3 (it opens at step 4). The bay's `buy` callback (`src/Client.lua:961`) is no longer called from anywhere. A new player can sell their first bag and then cannot go on. Screenshot 03.
2. **The pickaxe aims at ground it cannot dig.** Next to the landing slab, the white aim outline sits on the grey slab. The server refuses those blows (`F.blocked`), so holding the pickaxe does nothing, with no feedback. `Field:shovelAhead` (`src/DigCubeView.lua:5806`) checks `shovelCell` but not the landing/sell/extract blocks. Screenshot 02.
3. **"Press BAY" names a button that is hidden.** Step 5 says "Press BAY, or go to the drone bay", but `Menu.bay` stays invisible until the intro ends. Screenshot 04.
4. **Two E prompts fight in three places.** Which one fires depends on which way you face:
   - The ground SELL counter and the teleporter's "Hold to go up" are both in range on the landing pad. My first E presses did nothing until I faced the counter.
   - On the station, "Get free pack" (Legendary Preview) sits inside the Expert Shop's prompt range. E opened the Expert Shop every time, even standing at the counter. That stand is Studio-only, but it still covers the shop in Studio tests. Screenshot 06.
   - The Merge Machine's two presses are also enabled and in range near the bay during the intro.
5. **The step-3 words are never seen.** After the sale, "Hold E at the teleport pad · Buy your first drone" is set while the sale animation hides the line. When the sale ends it has about 2 s left (`LINE_HOLD` minus the sale catch-up in `src/TutorialView.lua`), then it slides away. You are left standing on the pad with no words and no arrow.
6. **A stale notice.** `MA_Notice` still read "A drone! Buy it a shell at the shell shop" long after the shell was on.
7. **About 50 asset-permission errors at start.** Sound and other content ids (265536430, 651169602, 402347142 and others) fail with "User is not authorized" or "not approved". Something still loads a pile of old sounds the experience cannot use.

## Confusing (works, but a new player would not get it)

- **Landing with no direction.** After the drop you stand on an 80-stud grey slab that cannot be dug (`DigCube.LANDING`). On the ground the field arrow is off (`fieldSpot()` returns nil when you are not in the sky), and the "Dig and vacuum the rock" line has already slid away. Nothing says "walk off the grey". Screenshot 01.
- **Step 1 is long and samey.** The bag is 100 units. Measured by hand, one 10-second cycle of digging, switching tools and vacuuming gave about 5 units, so a full bag is about 3 minutes of the same motion. Nothing else happens during that time. A fresh profile also starts with 6 random rocks already in the bag (`Workshop.starterCargo`, `src/Server.lua:175`), which is odd as a first number. `scene.TUTORIAL_CELLS=2` and the "of the bag's five" comment are left over from the old 5-cell bag.
- **Rubble disappears while you dig.** Pieces live 5 s at the least (`RUBBLE_LIFE_MIN`). Hold the pickaxe for 8 to 9 s, switch to the vacuum, and the first pieces are already gone. One round gave me nothing. Swapping tools with 1 and 2 every few seconds is the main friction of the early game.
- **The hotbar toggles.** Pressing 2 while the pickaxe is out puts it away, and that is easy to do by accident.
- **Three ways to "get a drone".** There is a bare Drone ($10 at the bay, no button now), Mining Drone crew ($400 in the Basic Shop) and Mining Shell ($15, then $25). Drone cores gate everything: the Shield Shop, Merge at 4, Advanced at 10, Expert at 24, Master at 32. That makes the core count the main progression number, and its source is the least clear thing in the game.
- **Gates give no target.** The Shield Shop says "NOT ENOUGH CORES" without saying how many Ruby needs. Shop signs say "24 DRONES" while the screens say "drone cores". Screenshot 09.
- **BAY and DRONES overlap.** DRONES opens a small "Mining ▮▮▮▮▮ 99%" readout. 99% of what? It is the battery, but nothing says so. Screenshot 05.
- **Orders hide what they pay.** Every order has a reward (cash, items) and a Foreman line (`src/Orders.lua`), but the log shows only task bars. Opened with MORE, the list runs off the bottom of the screen ("Pay Day" is cut off). Screenshot 05.
- **One thing, several names.**
  - Mining Shell (shop) / MINER (bay) / Mining Drone (Basic Shop).
  - "digs the rock beside you" (shop) / "Mines rock with its laser" (bay).
  - Gravity (hotbar) / "Singularity Seed" (the drop).
  - Source / formula / "key codes".
  - Shells and the Research Shell talk about "formulas" and "items" before the player has seen either.
- **The hotbar skips numbers.** Vacuum 1, Pickaxe 2, Sticky 3, then Gravity 6. Screenshot 07.
- **Two kinds of buy confirmation.** The Shell Shop uses a NO/BUY dialog. The gear shops use "SURE? press again", which resets without a word if the second press is slow (my first try silently failed).
- **The geode pull pays nothing you can see.** Rock Hound went to 1/3, and an item dropped nearby, but there was no money, no formula and no "you got X" moment. The pull itself (rope, dimmed focus, clover in the green) reads well. Screenshot 08.
- **The ground SELL counter has no readable label** from the landing camera. It is a red kiosk; its sign faces away.

## Looks unused, or left over from earlier versions

Seen in play:

- **A second sell station on the sky station.** `Workspace.Converter` has a "Sell cargo" prompt next to the station counters. With the ground SELL counter that makes two, and the intro only teaches the ground one.
- **Legendary preview stand and free packs.** Studio-only (`src/Server.lua` ~9638 destroys it in live). It still gets in the way of the Expert Shop prompt when testing in Studio.
- **The Merge Machine** is live and pressable during the intro, long before 4 drone cores mean anything.
- **OPEN PLOT signs** stand on the plots, but nothing in the intro or the HUD sends you there or says what a plot is for.
- **Combat fields on every drone.** The fleet data still carries Striker roles, `combatDPS` and `maxHealth`, and the client still has the "PYRAMID SENTRY" enemy HUD, "Sell [U]" unload, evade and recall paths. None of them came up in play.
- **The pack and card economy.** `cards`, `packs` and `packCurrency`, `prestigePreview` and a five-currency wallet are still in the profile. Only cash showed in play.
- **The Star Shop, logistics and launch cargo** have client code and never appeared.
- **TEST buttons** (TEST GEODES and others) show in Studio. They are meant for Studio, but they are part of the screen every Studio test sees.
- **Old sound ids.** The ~50 failed asset loads at start (bug 7) are most likely from these older systems.

From the code sweep (read-only; `file:line` against the Dec 6 tree). Not dead after all: OreSpires (decoration), GemNodes (the geode rope), GemRefinement (gem looks).

- **Pyramid turrets and encounters.** The old fields are retired, so `patches` is empty. Still, `turretStep`, `encounterStep` and `activeAssault` run every tick and are checked by nearly every command (`src/Server.lua` ~2835-2891, 11353-11426). The client keeps a 5 Hz PYRAMID SENTRY scan (`src/Client.lua` ~2851).
- **Evade (Q) and Recall (R).** Q still fires `Evade`, which does nothing. R also walks the logistics carriers and the old turret "Patch" branch.
- **"Striker" is today's mining drone.** It is a combat name, required by save validation (`src/Profile.lua:292`). `combatDPS` and `maxHealth` are stored in every save, but nothing damages drones now. "Charger" is both an old role and a helper shell.
- **Old roles and abilities.** Nomad, Bubbler, Halver, Orbiter, Scrapper and the others, plus AbilityView (Orbital/Scrap), are reachable only through old saves or Studio loadouts. AbilityView still runs every frame.
- **The Pack Counter and run cards.** The counter is hidden, but the server still accepts a crafted `BuyPack` within 12 studs of it. An old save holding a pending offer auto-opens the card modal and says "Pick a card at counter". Card effects still feed bag capacity. The bag size has four sources, and only the Gear backpack is live.
- **The Star Shop.** It is never opened, and stars come only from cards. `starLevel` is still read for walk speed, vacuum reach, autosell and capacity.
- **The Quartz Workshop, mineral-shop items, Prestige, BuyDrone.** None of them can be reached. A notice still says "Visit the Quartz Workshop". Prestige text and `prestigePreview` are still published.
- **Five currencies.** Cash is `wallet.Quartz`. The wallet keys (Quartz/Ruby/Cobalt/Violet/Emerald) do not match the biomes (Amber/Ruby/Quartz/Violet/Diamond). Mineral "dust" (`run.resources`) builds up on every sale and is never spent.
- **Logistics, launch cargo and carriers.** "No more orbital launch stuff" (Nov 29), but:
  - `logistics:tick` runs every tick for every player.
  - L near a sell kiosk replies "Fill storage before launching: 0 / 120".
  - C cycles carriers.
- **Four sell points.**
  - The station Converter ("Sell cargo")
  - The hidden Pack Counter
  - The Basic Shop
  - The ground SELL
  One message still says "Sell your backpack at the Workshop or SELL ORE".
- **The Drone Yard / Printer station** is quieted. Its name clashes with the new plot printers.
- **Discoveries, consumables and field tools, weather fronts, JunkField, cell gems.** All of them are dormant, and several still step every heartbeat over empty tables. The five weather payout marks can never roll.
- **Contradictions in the words.** "Drones reprinting for free" vs the paid reprint. `Profile.TUTORIAL=true` vs the "off for everyone since Nov 27" comment.
- **Unbundled files.** ConsumableView, FractureView, MysteryCubeView and RockCascade are in neither build list.
- **TEST controls** (INTRO, RESET, the loadout reroll and T, the test bed) show when `MA_TestingEnabled` is set: in Studio, and also when `GameId==0`, which includes Team Test.

The biggest runtime costs of the dead parts:
- Every publish JSON-encodes the whole profile, cards, logistics and prestige preview included.
- `logistics:tick` runs every tick for every player.
- `packView:update` and AbilityView run every client frame.

## What felt good

- The title, the drop through the glass hatch and the teleporter lift are clear and quick.
- The step-2 arrow and "Your bag is full · Press E at the sell station" work well.
- The Shell Shop and the drone bay screens are clean. "PUT ON BARE DRONE" is obvious.
- The first miner digging beside you with its beam is a good moment. The Sticky crater is satisfying.
- The geode pull's dimmed focus and single bar are easy to read.
