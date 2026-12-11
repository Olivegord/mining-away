## December 10 (phones) — "optimize all ui for phone"; check every screen; a gallery of the phone screens

"optimize all ui for phone"; then "also double check ui screens in general, and use the unslopify skill (or just look it up) to make sure that every single ui screen is amazing and fit for roblox"; then "also send a photo gallery of like the mobile screens when done".

Read: on a phone on its side nothing may sit on the touch controls or open off the screen, and a sheet is laid out low and wide there instead of being shrunk. The second message is a review of every screen against the Unslop checklist (looked up; the skill is not installed here), within the soft kit, which wins where they differ (capitals, bold tile words, mesh surfaces). The third is pictures of the phone screens. Built and still owed in PROJECT_STATE.

## December 10 (release check, the confirm card is the model) — play it blind; every screen as plain as "Buy Mining? $15"

"ok make sure this game is ready for release. play and blind and then go back in and make sure it introduces systems correctly and is fun"

Of the Basic Shop on a phone: "too much text and just elements here. it is SO muddled and nto good for roblox, tiny screens"

Of the Shell Shop's buy confirmation (a pale rounded card: "Buy Mining?", "$15", NO, BUY): "hooWEE this right here is the ultimate ui. every other screen should strive to have this level of elegance"; "its buetiful. no flavor text. clear heiracrhy. amazing. no weird outline. good corner radius. oh my goodness"; "please get that everywehre"

Read:

- That card is the model for every screen: a thing is said once; a name, one big figure, one main button and a quiet NO or close. No flavour or explainer lines, kickers, stamps, counters or duplicate labels.
- No ink outline round a card or cell (a thin ring on the picked one may stay). Soft corners, about 28 px on a card.
- Sheets are laid out low and wide so they scale up on a phone; nothing readable is small.
- Asking before in-game money is spent is that same card everywhere (`Flat.ask`).

## December 10 (intro reworked) — start on your plot, the drone is met with an OK, a mission under the bag bar, a new way and outline

"ok completely rework the intro stuff. i think you should spawn in your pretty bare field with no other ui or anything, and then your drone flys in while being completely highlighted. bare drones should not have the glowing eye, and should be larger. it then says like this is your droe. but instead of being like half transparent text in the middle, it should follow the drone, and then you press ok in a prompt etc. then the backpack ui appears and it says like mission; fill the backpack. and THEN it directs you away from your plot into the drop zone. this whole time all buildins have no titles, completely greyed out. you drop sell, return then the shop is highlgihted

etc

also rework both the highlighting and the pointer arrow. they look horrible and vibecoded"

Read:

- The intro starts on your own plot with no HUD. Each piece of HUD comes when the intro reaches it: the bag bar with the mission, the cash when there is rock to sell.
- What the intro says is never see-through words in the middle of the screen. A thing being introduced has a solid card that follows it, with OK. The standing task is a "mission" under the bag bar.
- Through the intro every building is one flat grey with no name (and no lights); the one you need gets its colours back.
- A bare drone is a plain dark ball, larger, with no lit eye.
- The guide arrow and the highlight are remade: no neon chevrons, no gold wash.

## December 10 (picks out, streak in a shop, no warnings) — take the pick beats out; the vacuum streak is bought; events are told by the world

"ok remove the pick effects for now

streak is something you unlock in a shop later. also dont do warnings for anthing like metoer shower, instead it should be enviromental story telling"

Read:

- "Remove the pick effects for now": the Dec 9 pick beats are gone. Picks are back to their round every-Nth burst from before. "For now" means they may come back later.
- "Streak is something you unlock in a shop later": the vacuum streak (its count, the bar under it, the bonus into the bag) is off until you own the Vortex Tank in the Advanced Shop. Before that, a vacuum just vacuums, with the climbing tinks still there. The Cyclone Turbine and Storm Core hold a streak 0.4 s and 0.8 s longer.
- "Dont do warnings for anthing like metoer shower, instead it should be enviromental story telling": a rule for every event, not only this one. Nothing announces an event: no notice, no floating words, no HUD line. The world shows it coming. For the shower, far shooting stars start to cross the sky out of one point, rare at first and more and more over the 30 seconds before it, many while it runs, and then they stop.

## December 9 (picks, vacuums, meteor showers, dust) — the assessment's first gap built, a meteor event, a use for dust

"yes do picks. also do vacuum upgrades but nothing crazy

work on events for metiorites, and make sure dust has a use"

Read:

- "Do picks": gap 1 of [DEPTH_VS_BEESWARM](DEPTH_VS_BEESWARM.md). Each pick from the Amber Pick up keeps its power and break shape. Its every-Nth break no longer sets off the same round burst. Each tier now has its own named beat, the way Bee Swarm's tools each call something of their own: Splinter (a line ahead), Shock Ring, Fault Cross, Spiral, Vein Chain (the joined cells of the ground you hit), Shatter Star, Prism Fan and Starfall (`Shops.PICK_BEATS`, Server `scene.PICK_BEATS`). A thin bar on the pickaxe's toolbar square fills toward it and throbs one break before. The beat's name floats up in its colour with a thump. The shop line names the beat.
- "Vacuum upgrades but nothing crazy": reach and cone stay as they were. Past the first vacuum, each also holds a vacuum streak a little longer between pieces: Vortex Tank +0.35 s, Cyclone Turbine +0.7 s, Storm Core +1.1 s (gear stat `hold`, shown in the shop).
- "Events for metiorites": a meteor shower for the whole server, Bee Swarm's timetable idea (§4.5). About every 15 to 21 minutes everyone out in the field is told 20 seconds ahead. Then for 90 seconds a meteor comes down every 6 to 9 seconds near someone, with Nebula and Comet far likelier. The single meteors wait while it runs. Players still in the intro, or before the meteors rung opens, do not see it.
- "Dust has a use": dust had uses only in recipes from the Advanced Shop up. Now any dust finishes a research chamber's print at once, 1 dust for every 3 seconds left (a whole Sticky Bomb, 5 minutes, is 100). It is paid from your biggest pile, so the dust you are saving for a recipe is left alone. The button on each chamber card says which dust and how much. This ties dust to the printer system, the owner's answer to ability tokens.

## December 9 (Bee Swarm depth, unlock order) — check the depth against Bee Swarm; open the game one system at a time

"check if this game has comparable depth to bee swarm in terms of upgrdades, progression,thins to do. also make the game unlock complexity like beeswarm. dont just make it throw you 5 systems at once got it"

Read:

- "Comparable depth": an honest assessment of upgrades, progression and things to do, system by system, written in [DEPTH_VS_BEESWARM](DEPTH_VS_BEESWARM.md) §1. Nothing was built from it.
- "Unlock complexity like beeswarm": the Dec 3 reading still holds ("bee swarm is smart because it introduces complexity": each thing is unlocked by the one before). The intro already worked that way. It ended by opening about ten things in one second: BAY, ORDERS, DAILY, DECOR, the Deco Shop, the Shield Shop, geode pulls, the rock folk, meteors and the Merge Machine's prompts. Now a ladder opens them one at a time after the intro, each once the one before has been used, with the Foreman's line naming them (Bee Swarm's Black Bear). The shops, Merge Machine, Shield Shop and research station keep their drone-core or formula gates. Saves from before keep everything open.

Then, of the assessment's top gap (drone tokens): "no no no.those ability tokens are replaced by the printer system. where the thing you find in the ground can be used to print items over long periods. the research drone performs this same function, convientient but slower". Read: the research station's printing (formula from the ground → items over a long time) and the research shells (the same, more convenient, slower) are this game's ability tokens. Drone tokens are not a gap and are not to be built.

## December 9 (rain) — a soft day rain front

"Yes, add rain"; then, while it was being built: "but make sure it is good and not sloppy and not distracting and subtle but also rainy"

Read:

- "Add rain": a new weather front of its own among the day's fronts, harmless like ashfall and rime haze. When it clears, the drones shake it off (the Dec 9 shake-off).
- "Subtle but also rainy": fine, long, pale streaks that read as rain against the sky and over the ground without hiding the field. A light cool grey grade, low grey cloud, little extra haze, no camera shake, small splashes at your feet, a soft drizzle sound. The drops never pulse with the music, and there is no rain inside the shelter.

## December 9 (funny, part 3) — ragdolls, drones play with the ball, a swing passenger, shaking off the weather, rock folk that seem alive

Of the second list of "funny, not punchline" ideas:

"rain is good. add ragdoll in random scenarios like the teleporter up animation. rock folk animation is a great idea. they should be VERY expressive even without talking and seem alive.. the drones kicking the socer ball if you leave it alone is a great idea. swing passenger is good if you stay for a while."

Read:

- "Rain is good" is the drying-off idea: a drone shaking itself like a dog. The game has no rain; its wet or gritty weather is its fronts (rock storm, ashfall, rime haze). So drones that were out in one, past the dome, shake it off when it clears, throwing grit in the front's colour.
- "Ragdoll in random scenarios like the teleporter up animation":
  - About one teleport float in three now goes limp, the limbs flailing as you tumble.
  - Out in the world, a real ragdoll now and then on landing: most landings after a swing flings you, and some hard falls. You go limp, flop and get up.
- "Rock folk ... VERY expressive even without talking and seem alive": no new words, only body and eyes.
  - They glance about, and do a double take when you arrive.
  - Their eyes lead their body, and they tilt their heads when you stand still.
  - They can't keep still when they have a quest for you, and they flinch if you rush them.
  - They copy your jump, droop when you leave, doze when alone and wake with a start.
- "The drones kicking the soccer ball if you leave it alone": once nobody has kicked a ball for a few seconds, a drone following its player nearby now and then darts in and bonks it, often toward the goal. It chases it a little and gives up. A drone's goal counts for its player.
- "Swing passenger is good if you stay for a while": after about 8 s on a swing with the other seat empty, your first drone hops over, sits on it, and that swing works itself up, a little out of time with yours.

## December 9 (Robux prices, money packs) — Robux buys what the shops sell, when in stock; a SHOP square sells money

"game passes should be buying upgrades. not skummy permanent stuff. for example, deco and shells should be able to be bought with robux IF IN STOCK"

"additionally, all stuff in shops too shoudl have robux equivilants, and there should be a shop ui square where you can buy money with robux"

Read:

- No permanent perk passes (VIP, 2x bag, auto sell): turned down.
- Every shop thing (gear levels, shells, decorations) has a Robux price beside its cash price, under the same rules: in stock, the shop's cores, standing at the shop. Robux replaces only the money.
- A HUD square, SHOP, sells money for Robux. This lifts the old "no Robux purchasing" rule for these two things; paid random packs stay out.

## December 9 (release check, monetization) — fix what blocks release, find spots for game passes

"is this game ready for release?", then "if not, fix things, and find spots for gamepasses / monetization"

Read:

- Release: fix what stands between the game and players, as code can; list what only the owner can do (the game page, publishing).
- Monetization: find the spots first (`docs/MONETIZATION.md`). Nothing is sold until the owner picks the passes and creates them on the Creator Dashboard. The rules so far said no Robux purchasing and no paid random packs; this request opens the question, and paid random packs stay out until the owner says otherwise.

## December 8 (plot decor, Deco Shop) — fill the plots with big decorations, potted plants first, and a rotating deco shop like Grow a Garden's

"brainstorm ideas for what to fill player plots with. get some decorations like potted plants. your main issue with modeling is makign things TOO small and not imposing enough. dont make this mistake for models for deco. also add a rotating deco shop like grow a garden"

- Decorations are big: taller than a player (5 studs) at the smallest, potted plants 10–19, trees 25–30, the biggest near 40. Never small trinkets.
- The Deco Shop's stock rotates on a timer, as Grow a Garden's shops do; rare things are seldom in. (This is the "refreshing cosmetic part shop" of Dec 1.)
- Players place, turn and move what they buy on their own plot; it is saved.

## December 8 (lobby courtyard) — the sky station hub is "very very confusing" and wastes space

"work on reorginizng the lobby area. it is very confusing. very very confusing and does not make good use of space"

Read:

- "The lobby area": the sky station hub at y 700, where you spawn and where the lift brings you back. An earlier note calls it "the main lobby thing".
- "Very confusing": ten small buildings stood evenly round the whole ring at r 85, in between eight identical plot gates. Every way you turned looked the same, nothing was grouped, and you spawned facing away from the hatch.
- "Does not make good use of space": the big glass middle stood empty while everything sat far out at the wall.
- So the hub becomes one courtyard round the hatch, open towards where you spawn and arrive. Things that belong together stand together on a shared pale terrace: selling and drones on the left, the shops in one row at the back, the zone shield and research on the right. The gaps between the groups lead to the plot gates. The Sell kiosk keeps no name over it (owner, Nov 29: "remove the giant billboard gui sell").

## December 8 (drone antics) — rare bumps, sneezes, hops copying a held jump, a tumble on a failed pull, a sag under a load

Of the "funny, not punchline" ideas offered after the funny-moments work:

"i like the bump. make it rare though. especially when in contact with other people's drone swarms. sneezing idea is great! especially for vacuum drone. i like it. jumping ideas is great! just trigger it after the player holds jump. so drones dont jump until like after 4 jumps tumbling is great heavy ore sag is also good"

Read:

- "The bump ... rare ... especially when in contact with other people's drone swarms": two touching drones only now and then knock apart and wobble back. Inside your own crew it is very rare. Where your swarm brushes another player's it is about ten times likelier, though still occasional.
- "Sneezing ... especially for vacuum drone": the vacuum drone often sneezes a little after it finishes sucking up a pile. It sneezes out of its iris, downwards, and bounces itself up. Other drones only sneeze once in a while after digging, forwards, and are thrown back.
- "Trigger it after the player holds jump ... after like 4 jumps": jumps count in a row while they come close together, as holding jump makes them. From the fourth on, your drones copy each jump, in a ripple out from you. A drone at work does not join in.
- "Tumbling": a drone on a geode rope whose pull fails goes over backwards, lies on its back a moment, then flips upright with a hop. A good pull keeps the old small throw back.
- "Heavy ore sag": the miners carry nothing, so this is the automation drones with a whole cell under them: the vacuum drone bringing a full cell, the seller drone carrying one to the counter. They hang lower and bob slow and heavy. Their speed is the server's and is unchanged.

## December 8 (locked pads, ball arc, dizzy drones) — a pad you have not bought shows only a lock; the kicked ball lobs with heavy gravity; your drones swing along late and get dizzy

On pictures of the marble playthings and a locked Amber pad (it had "Amber Teleporter / Basic Shop" over it): "for the teleporter just show a locked sign, and not light on. nothing that says that. the soccer ball should arc upwards with exxegeratted gravity"

"also your drones should swing with you but delayed, so they like try to catch up, and when you get off, they all get dizzy"

Read:
- "A locked sign" is a lock symbol, not words. "Not light on": the pad's ball, its light, halo and lit cap are all off; the ball is hidden and the lock stands where it was. "Nothing that says that": no teleporter name, no shop name, and no notice when you stand on it.
- "Arc upwards with exaggerated gravity": the ball is kicked steeply and falls much harder than anything else, so it pops up high and drops fast.
- "Your drones should swing with you but delayed": the drones following you trace your swing a beat behind, each a little later than the one before, chasing you. "When you get off, they all get dizzy": the drones following you wobble, tilt, droop and spin down for a few seconds, with a woozy beep. They are plain grey cubes whose personality is behaviour (Nov 26), so there are no cartoon stars.

## December 8 (rock folk) — a floating rock in each zone that gives quests like Bee Swarm's bears; each in its zone's rock with contrasting eyes; the Diamond one is the star rock

"so beeswarm simulator has bears that give you quests. in addition to the daily quests there should be rock mpcs, on per zone that spawn and have a quest progression similar to beeswarm that requires different fields and stuff. they should look like the image (minus the antana) where they are floating rocks with eyes" (with a picture: a fat faceted stone with pale plates, an overhanging lid, a dark starry hollow down its front, two round glowing eyes, two antennae, an ink outline). Then, while it was being built: "and also make them based off of the rock design of that area with contrasting eyes. for the diamond zone. replace the rainbow sort of diamond with the star rocks already in that area".

Read:
- "Rock npcs, one per zone": one quest-giving rock in each zone of the ground (DigCube biomes): the meadow, Amber, Ruby, Quartz, Violet and Diamond (the placeholder Rock rim and the Far Lands have none). Beside the Foreman's line and the daily orders, not instead of them.
- "A quest progression similar to beeswarm that requires different fields": what makes Bee Swarm's bears work, not their names: you walk to the giver and talk to get one quest at a time; counts start when you take it; tasks name other fields (here grounds), deeper layers and geodes; you walk back to that giver to turn it in; a line that grows harder and ends in a big reward (here a free Drone); endless smaller repeatables afterwards; a giver in a zone you have not opened waits there in sight.
- "The rock design of that area": the zone's own ground colours and material (wood for Amber, salt for Quartz), its deep tone in the hollow, grass over dirt for the meadow. "Contrasting eyes": each rock's eyes in a colour that stands against its own rock.
- "For the diamond zone, replace the rainbow sort of diamond with the star rocks": read as the Diamond zone's rock folk being made like the black star rocks of that zone (the StarSpires landmark and its tetrapods), not the glassy Diamond. (Not read as removing the Diamond crystal towers from that zone.)

## December 8 (funny moments) — the teleport float, drone paragliders, dying flings you apart and drops your drones

"lets make the game more funny in a few ways: 1. change teh teleporter animation. after you are done charging up, the player begins to float upwards and also spin on random axes slowly gain speed. as they float up at a constant rate and spin faster, random body parts do the glow animation and teleport up. at the top can be the same 2. there should be an upgrade that is paragliders for drones. self explanatory but still pretty funny 3. when you die it should not fade to black. isntead hte body parts should sort of be launced, and your dones should also fall to the ground to signify you need to reprint (this is a bug where they dont actually go awaay any other ideas that are not punchline jokes but just funny?"

Read:

- "Done charging up" is the end of the hold on a pad's prompt. What comes after it, the old 1.1 s glow, is now the float, 2.8 s.
- "Float upwards at a constant rate": you rise at one steady speed, reached almost at once. "Spin on random axes, slowly gain speed": you tumble about two axes picked at random for each lift, slow at first and much faster by the end.
- "Random body parts do the glow animation and teleport up": while you float, your parts catch one at a time in a random order, each glowing briefly before it zips up the column alone, each with a note a little higher than the last. The last part goes as the float ends. "At the top can be the same": the arrival at the station is unchanged.
- "Paragliders for drones": an upgrade at the Basic Shop. Whenever your crew catches up with you (after a drop from the station or a lift up to it), each drone, the automation drones too, comes down on a small wing along a weaving path instead of dropping in. On landing the wing folds away. "Paragliders" is the owner's own word and is kept. The wing is an arch of lit panels, in keeping with future tech.
- "Not fade to black": the dark fade on death is gone. "Body parts launched": everyone sees the body fly apart, bounce and settle until that player wakes on their plot. Your own camera rides your head.
- "Drones fall to the ground to signify you need to reprint": your drones die with you. Each drops where it was as a dark wreck and stays there until you print it again at the kiosk on your plot. "A bug where they don't actually go away": the automation drones never died and kept following you. Now they die too, each with its own row and price at the kiosk.
- "Any other ideas that are not punchline jokes but just funny?" was answered in chat. Nothing was built from it.

## December 8 (title in the sky) — the menu camera in the sky, drones crossing it, no text box, everything bigger

Of the fourth loading screen and title (paper, ink name, a glass card with PLAY over the orbit round the hub):

"this looks too much like software. also the bacground should not be that. that is unsightly. just make the menu camera in teh sky and show the skybox! that is cheap and pretty. in the bg also have loaded drones flying across in the bg. because the skybox is so bright, you can remove the text container and make everything bigger"

Then, while it was being tuned: "drones in bg are too far away. should be closer and overall less"; "also tilt camera so you cannot see the skybox bottom fade"; "also make the camera slowly rotate so the skybox moves"

Read:

- "The skybox" is the game's bright day sky, the one that showed round the old orbit, not the station's space sky higher up.
- "Loaded drones": the game's own drone model, and about half of them hang a block of ore, so they read as loaded either way.
- "So bright": with the day now turning every minute the title could fall at night, so the title holds noon.
- "Too much like software": the paper page, the card and the small type are gone. The words stand on the sky in ink, big.

## December 8 (marble playthings, Roller bump, zone teleporters) — marble swing sets and a ball to kick out in the biomes; the Roller's bump throws you, not the camera; one teleporter pad per zone, bought in order

"add some fun stuff throughout the map to reward exploring! you can add small swing sets made of marble, or a soccer ball that can be kicked for fun. these should fit the styel of the white broken things. moreover, they should be fun. kickign the sockerball should have a windup, a pause, and then screenshake, particles, etc. the swing set should have a fun animated like qunitic in out curve that is super slow"

"moreover the ball you ride should NOT bump the camaera, or have a sound. it should bump the player higher, but the camera is on the ball"

"also make sure that you unlcok the teleport stations in the shop for each zone one by one. more upgradse"

Read:
- "The white broken things" are the Dec 6 landmarks: one paper white, SmoothPlastic, chunky, tilted, chipped, every foot running on under the ground. The playthings are small ruins in that stone, found out in the biomes (not at the hub), the same spots on every visit to a server.
- The swing's "quintic in out curve that is super slow" is the swing's motion itself: each swing from one side to the other is a quintic in-and-out over several seconds, so it hangs at the top and falls through the bottom. It is drawn, not simulated.
- The kick's "windup, a pause, and then screenshake, particles" is a sequence you watch: you turn to the ball and draw your leg back, hold, strike, a short stop at contact, then the ball flies with a shake, stone chips, dust and a thump.
- "The ball you ride" is the Roller. Going over a rock it no longer jolts the ball or the camera and makes no thud; the rider is thrown up off it and lands back on it, and the camera stays on the ball. "Have a sound" was read as the bump's sound; the Roller's rolling sound (asked for earlier) is kept.
- "Teleport stations" are the extraction pads that lift you back to the sky station. "For each zone one by one": one pad per ore zone, each its own shop upgrade, bought in zone order (Amber, Ruby, Quartz, Violet, Diamond). The middle pad stays free.

## December 8 (station floor, drop hole) — no lines in the glass floor; a smaller drop hole; the hatch falls away when you drop

On a picture of the sky station's glass floor at dusk, many fine dark lines running out from the middle: "notice all these black lines. that is z fighting. combine all these glass piecies with a join". Then: "also make the floor drop ring smaller. the circle is too big, and animate it disspearing when you drop. just have it fall down, thats funny"

Read:
- "These black lines" are the fine radial streaks in the glass, not the 16 broad ribs under it (they are the station's frame and stay). The glass had already been joined into one union earlier that day, but a union of the old 144 blocks and wedges, and its mesh kept every seam: hiding the glass in Edit took the lines away, hiding everything under it did not. So "combine with a join" is now a floor cut from one disc, with no seams in it at all.
- "The floor drop ring" is the hole in the middle you drop through, with its metal lip and lit edge. "Smaller": r 8, not 21 (the size first asked for on Dec 6). The lip, its lit edge and the collar under it keep their widths and shrank with the hole; the glass floor runs in to it.
- "Animate it disappearing ... have it fall down": the glass hatch over the hole drops out from under you when you press Drop, tumbling, faster than you fall, so you watch it go before the white. It is your own copy (the hatch opens only for you); everyone else's hatch stays shut.

## December 8 (bag bar, vacuum bonus, starter stock) — the old square bag bar; a much smaller streak bonus that flies in; the starter shells always on the shelf

"make sure to get the old mining bar back! and make the bonus thingy from vacuuming much less and animate better. also make sure the shop is always stocked for the starter stuff"

Read:
- "The old mining bar" is the bag bar at the top, the bar mining fills, as it was before the Dec 7 soft kit: square, the rock running straight into the track, the count white and heavy with a full ink outline. Dec 7 had made it a pill with a gap and a tiny marker, and put the count on a glass tag. "Make sure" because the earlier "get the old large backback bar back" was read as its size only. The bag bar is the one exception to the soft kit's pill meters.
- "The bonus thingy from vacuuming" is the vacuum streak's bonus paid into the bag when a streak ends. "Much less": a tenth to a quarter of the streak by tier (was 30% to 100%, raised by an agent on Dec 6, not by the owner). "Animate better": the flickering outlined block filled by fire is gone; "+N" in the streak's colour pops up where the counter was over you, curves up into the bar and pours in.
- "Starter stuff" in the shop is the shells a new start buys in order after the Drone and Mining Shell (both already always there): the Vacuum Shell (Common) and the Seller Shell (Uncommon). They are on the shelf every round; the rarer shells are still rolled every ten minutes.

## December 8 (research station) — research is a hub building you drag formulas into; research shells come later; items are rarer; the shops stand together; locked shells are black shapes

"lets overhaul research. so the research shell is just one thing you unlock later  the main use of research is after you find your first thing that cna be used for research, you unlock the research station in the hub. this has slots in a ui you open and you can drag in the researhc thing. on like a 5 min timer it generates that thing for you and then you cna take it and it goes into you inventory. this introduces some upgrades: make space for how many research items in the machine, and how many it can hold in the output   additionally make finding single use items in the world rarer   this means that the hub has a lot of buildings. but all the shops next to eachother and make sure this research stand has a large vial over it"

Then: "also for shells, make it so that shells you have not unlcoked in the shell shop only show a completely black silloueete of the drone shape and not text. so suspense without knowing what it is"

Read:
- The research station is a building in the hub. It is shut (grey, no prompt, FIND A FORMULA under its name) until your first formula, then opens for good. Its screen has chambers (slots): drag a formula in and it makes one of its item about every five minutes (a Sticky Bomb 5 min, the rarer items up to 12), onto an output rack; take them from the rack into the toolbar. A full rack stops the chambers until you take something. It keeps working while you are away.
- Two upgrades sold in the shops once the station is open: more chambers (formulas worked at once) and a bigger rack (items held before you take them). One step of each per shop.
- The research shell stays a shell, just a later one (it opens at 12 drone cores, as does the Split Shell).
- Items found in the world (from rock and spilling from geodes) are rarer.
- The hub has more buildings, so the shops (Shell, Basic, Advanced, Expert, Master) stand side by side in one row; the research station stands on its own with a large vial over it.
- In the Shell Shop, a shell you have not unlocked (cores not reached, or for a new start the shell before it not bought) shows only a black silhouette of its drone, no words at all.
## December 8 (playtest, second list) — a 400 bag with the test crew; rubble that stays and piles up; day and night again; a toolbar and a title screen in the game's look; a geode gives up its formula, not a crystal

Sent while the comets, the bag bar, the sell station and the station glass were being done:

"when you get all your droens back for testing, your backpack should be like 400"; "rocks shrinking SUCKS. they go away too fast and all at the same time. find a better solution where there is actually permanance. let rocks pile up and stuff"; "add the day night cycle back, make it like 10 minutes in the real game, but for now make it every 1 min."; "fix the loading screen and make it look better. the main menu is horrible and looks ai generated"; "make the toolbar ui fit the game"; "pulling something from a geode should not use the old crystal models -- that is a bug"

Read:

- "All your drones back for testing" is the testers' INTRO toggle leaving the intro (and RESET), which already hands back every layer; it now hands back the Storage Pod (a 400 bag) too.
- Permanence: a pile of rubble lies until it is vacuumed. Only a large cap (160 piles of yours) retires the oldest, and then one piece at a time. Rubble at rest is solid to rubble falling on it, so it heaps.
- Day and night: only the clock was asked for, so the weather stays calm. A day is 60 s while the owner tests it; 600 s is written down for the real game.
- "Looks AI generated": a saturated full-screen colour, a giant outlined title dead in the middle, joke status lines with a percent, and a 3D button floating alone. Rebuilt in the game's own soft kit (Dec 7) and its cozy identity: paper, ink words in one left column, one of the grey drone cubes as the loader, a glass card with PLAY over the live world.
- "Fit the game": the toolbar was still the Nov 26 dusk-mesh squares; it now uses the Dec 7 soft kit.
- The old crystal: since Nov 29 a geode holds a formula, but what flew out of it was still the faceted gem you dig. What flies out is now that formula.

## December 8 (daily reward, menu columns) — a DAILY square; every menu square in a column at an edge

After asking whether the game is ready for release and whether there is enough to buy (the answer listed no daily reward among the reasons to come back):

"ok there should be daily reward as a ui square. also make all ui squares vertical rows, not encrouching in"

Read: "a ui square" is one of the HUD's menu squares (BAY, DRONES, MUSIC, ORDERS). DAILY joins the right column between MUSIC and ORDERS and opens a daily reward screen in the shops' look; it wears the green dot while today's reward waits. "Vertical rows, not encroaching in" is the menu squares standing in columns at the screen's edges: the two testers' squares (INTRO, RESET) had stood in a row leftward of MUSIC, out into the screen, and now stand in a column of their own at the right edge from the bottom up. The hotbar at the bottom is not one of these squares and is unchanged.

The reward itself was not specified. Built: seven days in a row, one claim per UTC day, a missed day starts the row again (`Daily.KEEP_ON_MISS` turns that off); cash is a share of the next Drone's price so it keeps its worth, dust is the best open ground's, day 7 is a free Drone and cash.

## December 8 (comets, bag bar, sell station, station glass) — rarer, slower and finer comets that colour the rock they hit; the large bag bar; a simple sell station; one glass floor

"also comets should be rarer, and be more visible and probably fly much slower when they get close so you can see them and stuff. they should look better and Acutally change the color fo the cells they hit, not just the debris"; "get the old large backback bar back"; "model a new sell station in the simple style"; "fix the z fighting and flickering by joining all the glass bits in the main lobby thing, and also make the whole you drop through ,the inner area also glass". Then, while that was being built: "make sure to give the comet a long beam and particles and make its arc natural".

Read: "comets" are all the meteor kinds (Meteors.KINDS). "Change the color of the cells" is the rock round the landing, every cell of it you can see, while it is meteor rock. "The old large backpack bar" is the bag bar at full size: since Dec 1 it shrank on any window under 1100 x 640 (a Studio play window with its panels open), which the Dec 1 request meant only for phones. "The simple style" is the carved shop buildings of Dec 6 (one hollowed solid in its colour, an ink foot, a pale counter). "The main lobby thing" is the sky station; "the whole you drop through" is the drop hatch in its middle. A "natural arc" is a fall that leaves the star flat and comes in steeper. Built in PROJECT_STATE.

## December 8 (More Power) — digging deeper is one upgrade per shop, called More Power, and looks unlike everything else on the shelf

Asked how players unlock digging deeper: "i feel like that is an important upgrade that should be visually unique in the shop, but still in the shop". Shown that it was three dig tools (Plasma Spade and Shaft Drill in the Basic Shop, Core Borer in the Advanced) drawn like every other thing:

"these should be like one per shop. not 2 in the first shop! just call it more power (and say another layer)"

Read: one More Power in each shop, each opening one more layer: Basic the 2nd, Advanced the 3rd, Expert the bottom (the dig is 4 layers, so the Master Shop has none). Its words say another layer. It stays on the counter in its usual place, but it is the one thing that shows the ground: a wide tile and a cut-away of the layers on the tile and on the stage.

## December 7 (soft UI) — the reference vibe: rounded, hairlines, pill meters, no halos; important things big, decoration tiny

With five reference images (a pale panel with neon glows, blurred blobs and line art; a globe ringed by glassy arc sliders; outlined rounded isometric cards with small outlined label chips on leader lines; a gradient slab; "User Research" gradient pill bars split by a marker with a small triangle, big thin numbers with a grey %, a green chip):

"here is the vibe of the ui i am going for. work on implementing while keeping elements that make sense, minimal, good vibes, adn still roblox"

Then: "show me the current kit examples". After the kit board (`docs/review/media/dec7-soft-ui/kit-preview-1.jpg`):

"i like this. however, the bg shadow is very ugly. fix that and then i think this is good. also make sure that any important elements are all large. you can have tiny decorative elements, but make sure they are -- tiny......"

Then, of the HUD in Play (thick ink-outlined words): "also make sure the text fits it. the font in that recent image is ugly especially with the border". Shown four text treatments over the station (`text-options-1.jpg`: the outlined words now, clean words with no edge, dark words on pale glass chips, a rounded font with a faint edge), the owner chose:

"do C but less padding and stupid extra room. make it more transparent, and no borders on text pills. a little less rounding"

and: "for the reset buttons, to show heirarchy make it bold and black"

Read of the text: "C" is the third panel counted from the left, the chips, since every change asked for is about the pills. Words on the world sit on small see-through glass tags that hug them: dark words, no outline, no border on the tag, a small corner (4–7 px), little padding. A colour that means something tints the glass or deepens the words. The menu tiles' words (RESET, INTRO, MUSIC, BAY, DRONES, ORDERS) are black and extra bold, above their icons.

Read: the square rule of Nov 26 is over. Surfaces are softly rounded (pills for long low things), edged with hairlines, and meters are split gradient pills with a small gap and a tiny marker. Nothing glows, halos or casts a shadow behind anything (the kit's glows and blobs are gone). Two sizes only: what you read or press is big, decoration (markers, leader lines, tiny labels, dots) is truly tiny. Mesh gradients, meaning colours, Builder Sans and floating words with an ink edge stay; the words are Bold now, the edges thinner.

## December 7 (meteors) — they streak across the sky and land at an angle; held chunks fill the ground again; a fountain from the meteorite; calmer blue arcs

"ok when i mean the segments are cut up and floating, when -- in the blue for example -- they go back, they should fill the ground, tehse segments. there should also be more particles coming from the center of the metteorite to signify there is somethign there. the blue beams should also be less agressive and smaller adn change less frequently."

"finnaly, there is no time for a player to chase a meteor down! make it so that while they keep they far in the sky effect, once they get close enough they streak across teh sky, not straight down and land at an angle. this requires some thinkng on how to make it a seamless transitionla trick so that players can follow them"

Read: the floating Voronoi chunks of a Nebula or Comet come back down into the cells they were broken out of, the way they lay, so the ground is whole again (cracked) and they are vacuumed from there. The meteorite gets a fountain of particles of its colour so you can tell from afar something is in the middle. The Comet's arcs are fewer, thinner, softer and stay on one pair of chunks for a second or two. The star still appears far off and flickers; then it moves, and it is the meteor itself the whole way: a long, low, slanting flight across the sky over several seconds, landing at a shallow angle some way off, with a trail you can follow, and no visible switch from the far drawing to the near one.

## December 6 (futuristic gear) — the upgrades are tech, not old-time or household things

After seeing the new shop models (a hand vac, a canvas sack, a brass balance, a magnifying glass, rope lassos):

"reminder that the upgrades and models are futuristic! dont do model vacuums. do like vacuum cell or something like that. or like magnetic boots"

"teh scale and lassos make no sense, along with magnifiying glass. like why are they old timy"

"most of them just require a rename. the models are ismple enough to pass"

Read: every upgrade is a piece of future tech, in name and in shape. Most models stay and are renamed (Vacuum Cell, Vortex Tank, Storage Pod, Magnetic Boots, Plasma Spade). The old-time ones are remodelled: scales, magnifiers, the loupe and the ledger are scanners; lassos are tether reels; wooden stakes are lit beacons; the cloth sack is a pod. The slots Scale, Lasso and Stakes are Scanner, Tether and Beacons. Ids, prices and numbers do not change.

## December 6 (shops, progression, dots, loading) — real models, a title bar, no drones in the gear shops, one core ladder, shut shops stay shut, dots on main UI, a new loading screen, still viewports

With a screenshot of the Advanced Shop (locked at 7 of 10 cores, a Shop Vac on the stage, the "E Shop" key showing through the open screen):

"1. every model in the shop makes no sense, and looks ugly 2. the main thing needs a bar 3. no buying drones in these shops 4. the second shop should not be 10 drones! rework the whole progression thing 5. the thing holding the item viewport should have a border, more of the patterned dot effects 6. the beams in the bg are super ugly if you see behind. make them a gradient where they are NOT colored in the middle -- only the ends. 7. you should not even be able to open the shop if you dont have enough drones 8. overall MOST main ui in the game needs to have the patterned dot effect 9. rework the loading screen to fit thenew ui"

Then: "also dont animate the viewports, it looks laggy"

Read:

1. Every thing in the four gear shops is modelled again as what it is (`src/ShopArt.lua`), not a few blocks.
2. A screen's name rides a title bar: one strong colour under the depth stack with the halftone dots at its ends (`Flat.bar`). Gear shops, Shell Shop, Shield Shop, Drone Bay.
3. The gear shops sell no drones. A drone is bought at the Shell Shop only.
4. One ladder of drone cores with something opening every few: Merge Machine 4, Advanced Shop 5, Ruby ground 8, Quartz 12, Expert Shop 15, Violet 20, Master Shop 25, Diamond 30. The Drone Bay says what the next cores open.
5. The card behind a thing has an ink border and the halftone dots in from its sides (gear stage, Shell Shop cards, the bay's stage).
6. Beams behind a thing are clear in the middle and lit only toward the ends.
7. A shop your cores have not opened does not open: its building is grey, its prompt is off, its sign says NEEDS n CORES.
8. "Patterned dot effect" is the halftone of `Flat.depth`. Main surfaces (title bars, buttons that act, the card a thing stands on, the loading bar) wear it. My reading of "most main ui": not small buttons, cells or rows.
9. The loading screen is the new UI: one strong colour with dots, the name as inked words, one chunky bar, white inked words.
10. No ViewportFrame turns or bobs: gear shops, Shell Shop, Drone Bay. Each thing stands still at its own best angle.
## December 6 (meteors) — stars glint, meteors slam down; meteorites and meteor dust; dust recipes in the shops

"add meteors. they should fall from the sky. how it should look is somewhere random in the sky a glint spawns (use the drone mining lens flare ASSET not something custom) it will nto actually appear in the sky -- for low end devices it needs to be near. but use trickery and moving it so that it APPEARS like a distant star. it flickers for a littel bit, then a beam spawns there and it slams into the ground with many layered particles and some new sounds and a flash and a blur effect. the meteor landed! you can pick it up as an itme, and also the rock around it is modified so it drops meteor dust (functions as any other dust, but instead of getting from ores you vacuum it)"

"this dust ALONG with the other dust is used for recipes for items (just more things you need in shops. all shops should have a few just straight cash items. but as you progress, more require different combiniations of DUST to get good items. this requires some luck. of course, some upgrades should include like finer vacuum +10% dust etc."

"anyway this system should be good, and not all metors should look the same. like for example the best meteor, when it hits splits a few cells into voronoi chunks (as if they are broken) and they get launced into zero gravity with some velocity and drag, so there are like chunks in the air. there should be small particle effects in this radius and also beams between random floating chunks that sizzle. when you get close, they all fall and you can vacuum."

"along wiht the default meteor, and this blue meteor. add one other color with a similar cool effect"

"all of them should be marked in the map with the same flare and beam as teleporters, but in the color of the metoerite"

Mid-task: "record video of meteors"

Read: the star is the drone mining lens flare (`MINING_STAR`), drawn a short way from the camera on the exact line to a point far up the meteor's path, so it sits where a distant star would and costs nothing; it flickers, then the beam comes down that line and the impact layers flash, particles, sound, a camera beat and a blur. The meteorite is an item each player near picks up once (kept by kind). The rock round the crater, for a while, gives that meteor's own dust when its rubble is vacuumed, counted like the geode dusts. Shops keep their plain cash items; the better gear in each takes a recipe of dusts (geode dusts and meteor dusts, the best also a meteorite), which takes luck to collect. A new Filter slot (+10% to +100% dust) is the "finer vacuum". Three looks: the common orange Meteor (a crater), the pink Nebula (its rock lifted into a slow ring that flings out and falls when you come near) and the best, the blue Comet (Voronoi chunks hanging in zero gravity with sparkles and sizzling arcs between them, falling when you come near). Each live one has the teleporter pad star and beam on the map in its colour.

## December 6 (needle) — the thing you steer in the pull's bar is a plain white bar

"ok the thing you control in the bar should just be a white bar, not a star"

## December 6 (rubble, streak) — rock pieces settle away slowly; hand-mined rocks stop jumping up; the vacuum streak

"rework rock peice fading. it happens too fast! find a better solution"

"2. vacuuming rocks, the noise should get more and more high pitched for a while and then reset. also no text next to the vacuum other than a counter for like 1x 2x etc. and then it changes colors and gets new particles as you get more of a streak so like yellow red, blue, then white for 200x! this thing should have a bar under it that when it runs out your strreak goes away, and then you get a bonus in your bar. this looks like a portion of the bar getting hihglighted, then fire particles fill it up really fast with a fire sound and the colro of your streak and thats that! fire particles are squares btw"

Mid-task: "also player mining STILL has an issue where rocks teleport up. i think you instantiate the rocks in the same spot before moving them is my guess"

Read: "rock piece fading" is a rubble piece's end (a 1.4 s shrink to nothing); it now settles into the ground over several seconds. The streak counts every piece the vacuum takes; its bar is its time left; tiers yellow, red, blue, white (200x); when it ends, a share of it is paid into the bag as a bonus shown in the bag bar. "No text other than a counter" drops the FULL word too. The teleport is the pickaxe's rubble being let loose inside its cell's rock before the server carves it. Built in PROJECT_STATE.

Follow-ups: "no more play, just fix stuff" (agents start no Play for this work, not even a muted look). "why use a world billboard and not screengui over teh player??" (the streak counter is a ScreenGui placed over the player's head each frame; the world BillboardGui never showed). The bonus share was too small to see (1 unit for a 16x streak) and is now 30/50/75/100% by tier.

## December 6 (stars) — the pull's clovers become stars

"change clovers to stars"

Read: the luck icons in the pull (the row over the rock, over each drone, the one that flies in) are stars again, gold for luck; the mechanics stay.

## December 6 (tugs, holograms, dust at the break) — chunks fly off on every tug in a hidden time; the glowing drones in the sky; dust when the rock breaks

"dust shuld come when the rock breaks"

"also make chunks fly off during succesful pulls! instead of it being staged. you just have an amount of time (not shown) and every tug pulls off random bits. also notice those 4 glowing blue drone outlines. that is a bug"

Read: the dust bursts at the yank, where the rock shell bursts off, not after the landing and reveal. A pull lasts a time the player is not shown; every tug in the green tears random bits of the shell off, rather than pieces coming off a clover at a time. The four glowing blue drones floating in the sky during a pull are a bug.

## December 6 (tutorial exit) — leaving the tutorial unlocks all four dig layers

"also exiting the tutorial and getting all drones back should unlock 4 dig layers"

Read: both ways out of the intro that give every drone back (the Tutorial button pressed again, and RESET) give the dig tools, so depth is 4.

## December 6 (bag masks) — the bag's bars slide in from the side under a mask

"the bars still teleport. try to use masks to clip bars because they appear suddenly instead of coming from the side"

Then: "no i mean teh uis above the drones have the teleporting" (the squares over the drones, not the bar).

Read: "the bars" are the bag's moving chunks with their diagonal lines, in the bar and in the square over a drone. A chunk showed at full width on its first frame, and one whose place moved (one before it ended) jumped there.

## December 6 (bag square, puller) — the square over a drone without a background or pop, one size; the puller pulls again

"for teh uis above the drones for the backpakc, make sure there is no bg, no rectangles that just pop in, and give it a fixed size above. also the puller is broken and never pulls"

Read: the UI above the drones is the bag-bar square over a helper moving rock (TacticalHUD BagMark). "No bg": no track behind it. "No rectangles that just pop in": no pop, swell, gulp or white flash; it fades. "A fixed size above": one size in the world on every drone, a fixed gap over the top of its model. "The puller" is the seller drone (its model is the Puller).

## December 6 (geode dust) — geodes fly over and burst into dust; dust buys upgrades; item looks; a real hotbar; every drone pulls; a pulling animation

"i foudn a use for geodes: 1. make sure pulling something still makes it fly over 2. when you get a geode add a bunch of dust particles that fly out (circles with low opacity wiht HUGE range in sizing) then some text that says like ruby dust or depedning on where you get it 3. you use this dust for various upgrades! like some upgrades require you to get like 1k ruby dust in better shops! 4. make sure all the formulas and ITEMS have unique models. dropped items and formulas should have the glow, the spinning things, and particles that ores used to have when they droppe.d overall should be lot larger and float 5. make sure the toolbar does not have specific spots for each one. its like a minecraft hotbar, except if you are only holding three things there are only three squares. also add a little gap and divider lin between hotbar cells for permanent things like shovel and temporary items. pickup up a non usable items animates it into the inventory square. duh 6. all drones should be able to \"pull\" not just mining drones 7. make sure the player actually has a pulling animtion"

Read: "pulling something" is the geode pull (the Nov 29 quick yank had made the rock vanish where it lay). The dust is named by the geode's ore (Amber, Ruby, Quartz, Violet, Diamond) and kept across prestige. "Better shops" are the Advanced, Expert and Master Shops; the Basic Shop costs no dust. The permanent hotbar things are the vacuum and the pickaxe. A "non usable item" is a formula (it goes to the drone bay), so the "inventory square" is the BAY button; a usable item flies into its own toolbar square. "All drones" includes the helper drones (vacuum, seller, charger, research). Built in PROJECT_STATE.

## December 6 (bag bar) — the backpack bar reworked; a square over the drone; a rolling count

"rework the main backpack ui. it is janky, there are weird flashes, linear curves. ugly things. make it much more expressive, playful, and just work"; "also when anything is happenign ot the bar it should be shown above teh respective drone. so the rectnagle should appear (always a square) with same red or green styling and diagonal bars and should animate with the EXACT same progress just so you can see what is happening."; "also the number above the bar for how full it is should animate up or down (greyed out) and then when it is done the number bounces and turns white to signify the change state".

Read: the bar keeps its look and its earlier rules (one fill, no outline, chunks lifted out, white endings, no shaking, exact width at rest); its motion is what changes. "The number above the bar" is the count drawn over the bar (it sits inside it since Nov 30).

## December 6 (shops, bay) — the shops and the bay, redone

"shops are HORRIBLE. they just have a bunch of slop squares and unreadible upgrades for a roblox game. look at how to do this better. do lOTS of research and fix hte shops"; then "next, go rework the drone inventory equp stand. actually make that ui and not location bsed and rework that UI completely to be better and not suck"; "take inspiratin from bee swarm simulator upgrades and stuff".

Then, of the bay: "these squares look bare. make sure most squares have some kind of outline. preferably the 3d treatment. also rework the inventory thing so that there is less wasted space by making EVERYTHING fit on the left side, and just have a divider box that says shells or formulas and then it keeps going in that grid.there are tabs at the top to quick scroll too. also extend that grid left, and also right by pushing the detail tab to the edge. also remove that buy drone thing? thatas just the shop"; "those dividers are TOO big and imposing. just lines"; "also for those cells. make the bg color just a gradient. so most cells are grey, but the bottom 3rd is the color"; "make teh gradient smoother"; "hmm. also make it on the edges too, and get back the old thing. but still vertical gradient too over the entire thing. so no gradient at top. but do add edges".

Read: "the shops" are the four gear shops (Basic to Master), whose cells were the squares and the unreadable lines; the Shell Shop was reworked earlier the same day and was left. The "drone inventory equip stand" is the Drone Bay. Built in PROJECT_STATE.

## December 6 (late) — a big structure in Ruby; more Diamond islands; glassy Diamond, clear Quartz

"rework locations. move oen of teh big structures to ruby"; then "also for diamond add mroe of those structures in different \"islands\" around. also make sure that the diamond area rocks are reflective and have a glass break sound"; "quartz should have the transparent rocks".

Read: the aqueduct goes back to Ruby beside the pillars (Violet keeps the colonnade); every Diamond biome gets its own star-spire cluster; Diamond rock is reflective and breaks with a glass sound; Quartz rock is see-through.

## December 6 (landmarks) — Ruby pillars, Quartz lancets, a broken arch anywhere, everything underground

"more enviroment stuff. using the same method used to build the arches, build these in the same style. these will be in the ruby area. the purple area will hold the arches currently in ruby. but same rock, and make sure to capture the tilt, ruined aesthetic, voxel size of other builds, and smaller structures at the bottom when building this one"; of the gothic window: "ok make this and its smaller conuterpart for the amber area", then "i meant quartz"; of the broken arch: "this can also be used anywhere really"; "also, all structures should extend underground. many of them dont, liek the giant arches. remove any flat bases (looking at you giant arch) and then EXTEND the models to go down like 5 layers! so you can mine under and even around them without it looking funky"; of the pillar: "remove teh break at the bottom. you read it wrong. that is just it gettign thicker at the base. also none of the grey lines. those are just indents", then "no OTHER COLORS ... NO BEND> the entier stucture is straight and leaning ... it should be getting tehicker ON THAT plane. not sideways".

Read: the leaning notched pillars (one straight slab each, one colour, panel lines and the groove as indents, the foot thickening toward the viewer) are Ruby's landmark; the colonnade and aqueduct move to Violet; the gothic window and its twin are Quartz's; the broken arch goes wherever is left. Every landmark reaches under the dig's floor with no flat base or loose pieces, and its footprint digs like any ground.

## December 6 (night) — the drop hatch, the white, the test crew

"ok also for the drop down fade the player should not slow down nor should it fade out instantly, give it some time."; "also for dropping down, the hole should be smaller and plugged with a glass cylicnder. you press a prompt to drop and then you fall through"; "also when there is the test crew have 2 lasers, 1 vacuum, puller, charger".

Read: the way down is a glass plug in a small hole with a press prompt; pressing it drops you through. You fall at full speed under the white, which comes in and clears slowly. The tester's default loadout (RESET) is two mining drones, a vacuum drone, a puller (Seller) and a charger.

## December 6 (later) — drone merges, cores, shell rarities

"work on drone merges. so basically you unlock the merge machine after you get like 4 drones. and it lets you merge drone cores into a different colored core. so the first core is obviously white. then you get yellow, red cores by merging. the reason this is significant is that after you unlock drone merging in the shell shop teh amount of cores each drone needs is shown there with large circles. so the current shells only need 1 core. and then later ones need 2, 4 etc. add all the shells from blender into the shop. also give each drone a rarity, regardless of this. so even if they require the same amount of cores it can still be rarer. look at grow a garden shop for this".

Read: every drone has a core; white first, two of one colour merge into the next (yellow worth 2, red worth 4). The merge machine opens at 4 cores. A shell needs so many cores and fits only a core worth them; the shop shows that as large circles once merging is open. The five shells so far need 1. The four unused Blender drones (Cradle, Visor, Split, Shard) are shells that need 2, 2, 2 and 4. Rarity is separate from cores: how seldom the shelf has the shell.

Then, of a MERGE sheet in the drone bay: "what does shop ui look like. also merge machine should not be a panel. it is a machine dude". The Merge Machine is a machine standing in the hub that you work at with its own prompts; no screen.

Of the shell shop's cards: "shell shop is too darn complicated. this is roblox. look at good roblox ui and try again. too many elements. for example there should be NO cell for rarity. just the bg should denote that. it should never say none or 2 left in the top right. if out of stock, just dont have that cell, and if in stock it should be large borderless text that says like 5X for the stock. also dont make them grey if they are out of stock. just dimmed so you can still see rarity"; "and remove that stupid own n/m . also remove the border on the price text and just make it bigger and have a gradient. you arent the best at ui"; "maek the bgs more instersting. particles perharps. the beams. (no repeating pattern here)"; "and give all the models a black outline too"; "and money should not be red, should be confirm prompt after".

## December 6 — fall, start text, hold pads, ringed map, pickaxe, rock drops, yellow charger rope, vacuum

"there are still sharp enviromental effect transitions when falling. NO NO NO"; "start text stays there"; "also work on making the teleporters use a prompot you hold for, and not standing which is stupid"; "change the map. purple should not be RIGHT NEXT to the start area, and there is currently no amber. try again dude"; "handheld mining needs a new sound, and also currently sucks majorly. it just chooses seeminlgy random cells. fix that and completely fix that. it hsould also not have rock chunks teleport up"; "rock drops should not shrink the way they do, they should wait a while, and then shrink. each rock should have a random lifespan in a LARGE range so that some go after like 5 seconds, while others go way longer. also remove and shrink old ones if you are mining super fast and making too many".

Then: "work on the charger drone. it should use the rope system and give drones yellow ropes. all ropes should glint much more often too, like 5x more often while still being readible"; "make sure this one has the new shells"; "make sure you cant pull ores when you are in tutorial"; "make the vacuum cone pulse periodically to show its shape. same for vacuum drone"; "vacuum drones should be reworked. they should fly really slowly while vacuuming instead of moving around really fast".

Of a preview of the new map (`docs/review/media/map-rings-preview.png`): "those preview zones are great. get a LITTLE less randomness though"; "i dont like the tiny one cell islands. everything should be connected".

Of the first pass: "i meant the drone revolution start button stays there; it should go away after you click"; "also remove the fog thing. just make it fade to white for a while as it loads teh ground, and then you fall down etc".

After playing it: "ok teh rocks being hand mined still have the issue of teleporting up. fix this"; "teh bacuum cone should light up more more and also have a slower sin wave fade in and out for this extra visible state".

Read: the drop starts in white (the sky changes under it, the ground loads), then you fall; no haze or veil mid-fall. PLAY goes on the click. An intro line is said for a few seconds and leaves; the arrow stays. A pad is a hold prompt. The ores come in rings as well as spokes (Amber all round the green, Violet only far out), every kind one connected piece, no random patches. The pickaxe hits the cell you point at, else the one ahead of where you point or face, and finishes the cell it started; its chunks ease loose. A rock piece lies full size for its own random life (5 s up to its pile's, piles 14 to 90 s) and only then shrinks; over 60 piles of yours, the oldest go. The charger's cable is the fishing line in yellow. Not the owner's words, a reading: "start text" was taken as the intro's line (the hole line stayed up through the fall, the dig line through the whole first bag); "this one has the new shells" as the charger wearing Plated, which it already did.

## December 5 (later) — field colour: only the squares, in long gradients

"also work on field coloring. instead of the large per cell coloring ON TOP of the square shaped colors, just have the square shaped colors. use them to create larger more natural gradients across larger distances. make them smaller if its cheap enough. but you get the idea. so less grainy noise, and more nice coloring".

Read: a patch's colour is the regions' colours blended at its middle (DigCube BLEND, 300 studs), not its region's flat colour with a random turn; the random turn is a trace; patches are about a third smaller. What a region holds (ore, toughness, ground kind) is unchanged.

Of that: "for the gradient you made it TOO smooth. find an inbetween. furthermore, make sure that there are still sharp color divisions between zones. so it is clear where the border is". Only regions of one zone blend with each other (220 studs); zone to zone is a hard line; the random turn of each square is about half the original.

## December 5 — shells at the shell shop, drones elsewhere; selling is a press

"ok more issues. so the shells should be bought in the shell shop . drones from elsewhere"; "also selling should be pressing a button".

Read: the bare Drone is bought at the drone bay (a BUY DRONE button in its title bar), never on the shell shop's shelf; the intro goes sell, bay (buy a drone), shell shop (its Mining Shell), bay (put it on). Walking up to a sell station no longer sells: its prompt (or U beside it) does; the Star Shop's Auto-sell is unchanged. "Elsewhere" was not named: the bay is a choice, not the owner's word.

Of the small gem clusters: "by the old gems polishing the field i menat the REALLY LARGE sparse ones. do that instead. they are decoration not tinty guys". The gems in the fields are the Nov 26 towers again, one cluster per ore biome (OreSpires, 20 to 42 studs).

## December 4 (late night) — chute camera, lodged drones, buy a drone then its shell, compact bay, starter meadow, spinning idles, gems in the fields

"the camera thing is BAD. it gets too close to the player too soon. and drones that drop should have mroe screenshake and also get lodged in teh ground"; "the shell configure station is bugged in some cases and the tutorial is locked there. furthermore buying a shell just gives it to you. you should first have to buy DRONES THEMSELVES and then they are just balls that follow you. you can then give them shells."; "rework the shell configure ui. it is bad and wastes space"; "in tutorial there is no prompt to go into teleporter!"; "rework the map itself some. so the green area should be larger in ONE direction so there is a nice starter area. so it kind of alternates outward in a way if that makes sense"; "for drone idles remove the weird jarring animations. give them more ones where they just spin. for this spinning use velocity so that they spin and continue spinning for a while. make it sort of random with a chance to get one when an idle drone starts spininning faster and faster and then it stops and slowly stops with stars overs its head to signify its dizzy"; "add a way to buy digging deeper (totally rework shops to be like beeswarm" (unfinished); then: "ok also, so for the old gems. place them in fields as decoration as they used to be".

Read: a drone is bought bare (a ball that follows you); shells are bought apart and put on at the bay, and a Mining Shell on any ball makes a miner. The bay step of the intro ends when any miner of yours flies. The green has one lobe reaching out (D.BIOME_MEADOW). Idle drones only spin, with momentum (DroneNap.SPIN). The gems in the fields are small scenery clusters (OreSpires, on again, small), not the Nov 27 towers. Digging deeper is already bought as the Dig tool at the Basic Shop; the shop rework was not started on an unfinished sentence.

## December 4 (night, UI second pass) — wider softer shines, no clipping, zoomed-out patterns, the 3D look, everywhere

After the first depth pass: "not bad. make sure that the shines are wider, more subtle and fill more of it. fix the clipping issues, make the patterns more zoomed out and mor esubtle. figure out how the exemplar captuers the 3d look versus ours looking flat"; then: "then apply everywhere".

Read: what makes the AFTER button 3D is that it is lit (light tint of its own colour on top, deeper at the bottom), has a side (a solid darker band of its own hue under a step line), its light is coloured not white, its texture is a real halftone shrinking from the ends, its words are 3D (white, ink outline, ink drop), and its outline wraps everything inside its own bounds. "Everywhere" is every main surface (title bars, buttons that act, PLAY, the prompt and geode keys, the tether chip), still not the secondary ones the first message excluded. The side band reverses the Nov 25 "no lipped buttons" rule for main surfaces; corners stay square.

## December 4 (night, UI) — depth on the main buttons and title bars: texture, reflections, inner glow

With two pictures (a cartoon Settings panel whose title bar has faint gears; a flat red BEFORE button beside a green AFTER one): "ui redesign. look at the before and after. the main thing is the texture behind the buttons. make it applicable to the ui. for example the settings button bg has gears. additionally the buttons have those diagonal lines. also not every button needs this treatment. in settings note how secondary buttons or sections dont have the bg".

Of a first try (an even fill of diagonal stripes): "no no no"; "look at the vertical lines"; "in the references they are not a pattern. there are a few and variable width. they are reflections dude"; "also teh other patterns are more dense and not multicolored. also not EVERY layer of the after button. it has a LOT to give it good depth and you need them ALL"; "you are missing that one of the layeres should be a sort of glow that wraps the inside. go check the after thing again".

Read: a main surface is a stack of layers, not one texture: its colour, light on its top half, a dense one-tone texture (a halftone of diamonds coming in from a button's ends; on a title bar, what the screen is about: gears, cubes), a few reflection streaks of different widths in the middle, a glow wrapping the inside of its edges, a bright rim on top, a dark lip at the bottom, an ink outline. Only title bars and the buttons that act wear it; small buttons, close, cells and rows stay plain. Not asked and not changed: corners stay square, and the words on buttons keep their Dec 4 style (the reference's are white, outlined, with a shadow).

## December 4 (night) — drones flying up, a heavier drop-in, a bigger round map with the Far Lands

"bug: mining drones just continue to fly up / also when you drop down your drones should land with louder noise, further apart, faster, more impactful, larger radius, and more spaced out timing, and also wait a random amount before waking up / make the map 60% bigger. also instead of having you be able to fall off the world, have it extend forever, but after the last biomes the wall just says far lands and there is nothing there except for like lots of dust particles. this means the actual map is more of a circle from the biome genereator and not a perfect square"

Read: the map's radius is 60% more (700 to 1,120 studs) and round. Past the circle is the Far Lands: flat dust that runs on, a border wall that says FAR LANDS, dust in the air, nothing to dig or find, and it takes your health like any ground with no shield.

Then: "also when done make the area around the main teleporter unminable stone plot. so that is where the sell station and teleporter are so you cant mine under them". Read: a round stone slab under the middle pad and the sell station that is never dug.

## December 4 (later) — shop words black, the bay's right panel is the description, a ground sell station, the main pad stands out

Asked which words the "black, no outline, larger" should reach: "All shop panels". Then: "also, for the inventory drone shop, make it so that the right panel is just the description panel. so if you click an item that item description fills the entire thing. not just the bottom"; "also add a sell station at teh very middle fo teh map where selling drones will go"; "also differentiate the main teleport pad where you drop down. it should look mroe promient. on the other hand the other teleport pads you unlock later" (the sentence stopped there).

Read: every shop panel (Gear Shop, Shell Shop, Shield Shop) has near-black words with no outline, larger. In the Drone Bay the right panel describes one thing: a pressed shell or formula takes the whole panel; otherwise it describes the picked drone. The very middle of the ground is the main pad, so the sell station stands beside it, and the selling drones, you and towed gems all sell there. The unfinished sentence is read as: the pads opened later are the small, plain ones.

## December 4 — eight fixes: the real health bar, area names, a small green, printers, the map's words, flicker, helper drones, the pad's star

"a few changes 1. dont use that weird fake healthbar, use the real ting 2. dont have it say how much it costs to unlock a new area, just say the area name on it, like ruby or whatever 3. change the map so that the green starter area is not huge 4. for drone repriniting, each printer should show a hologram of the drone it will reprint. overall that entire thing should have bigger models, it is tiny adn rather ugly 5. for the map, the text is tiny and there is lots of blank space for said text and your drones cna fly in the way. fix all of these 6. there is INSANE z fighting and flickering in the space station. go union piecies or other things to fix 7. some drones dont behave like drones: they teleport to you, dont fall when dropping, etc 8. the teleport pads glowing ball is not where the lens flare is coming from?"

Then, while it was being done: "also teh text in the war table thing is issentially unreadible. just maek the text black with no outline and larger?"; "this can apply to lots of things".

Read: the health bar is Roblox's own. A locked border and the Shield Shop's rows say an area's name and no number of cores. "The map" in 5 is the Shield Shop's hologram and the words beside it. "Some drones" in 7 are the helper (automation) drones, which jumped to you and never dropped in as the crew does. The lens flare in 8 is the four-ray star over an extraction pad. "This can apply to lots of things" (black, no outline, larger) was applied to the Shield Shop only; where else is the owner's to say, since the Nov 28 rule for words on the world is the ink outline.

## December 3 (later) — a shop that unlocks areas with drone cores; cores drawn as circles

"add the means by which to unlock new areas. this should be a shop that requires drones ofc. so basiically eventually drones themselves will be combined to make merged drone cores (make the cores spheres) so the ui to represent how many drones you have is circles. so each circle is a color. you start out with white circles with black outlines. while there are no merged drones yet, they will use this ui. so in your inventory at the drones section next to the drones text draw these circles and it goes Drone cores: 4 if you have 4 drones. in the unlock shop, it shows a map of the area with the cells and then you can unlock it for free in this shop if you have the correct amount of drone points. there is then a nice animation and those cells turn from grey to their correct color. of course this needs an in game explantion. what are you buying? a map (this one kind of stupid) a radioatoion suit (weird) to explain unlcoking areas that damage you"

Then, of the first screen (a map of squares): "yeah well it should be a replica of the map. is that impossibe because no shaders in roblox?"; "well we dont even need viewport then ehh?? how about like a war table thing where it is a hologram"; "and becuse it is actual 3d pieces, you can make the pieces in teh hologram move downwards a bit along with being colored so the uncolored cells form walls"; "also send a picture here when done".

Then, of the table: "in the hologram remove teh war table, and just have it be the pieces extending all the way down. also remove all the texture variation within the cells. eahc cell of each rock type should be one color. also in the ui you are saying n/10 like 3 different places. change teh bottom text to say not enough cores, and the /10 bar to have no limit or the unfliied circles. just show only the circles you have".

Then: "no. you still have cell color variation"; "also you can keep the colors of not unlocked ones, just make sure they are DARKENNED"; "make the area you have unlocked have an outline"; "hmm. only highlight the top faces. that looks confusing"; "also make eveyrthing else darker. i knwo i said that already but i cant really tell at all. and also a bit transparent too".

Read: areas stop opening by themselves at a drone count; you open them at a shop, free, once you have the cores (one a drone for now; merged, coloured cores are later work and are not built). The explanation was left open: chosen here, a shield that drone cores power (the Shield Shop), which also says why nothing is spent and why locked ground hurts. The circles are an exception to "no rounded corners", because a core is a sphere. Built in [PROJECT_STATE](PROJECT_STATE.md).

## December 3 — friends the Bee Swarm way: small kindnesses; plot displays of what you have

Asked to brainstorm friend play past trading, group boulders and a friend bonus, then: "this is not a duo game like dead rails etc. or something that should rely on others. beeswarm is good". Then: "i like small kindnessness. also in plots there should be like displays that show you which rocks and areas and stuff you have". Read: everything stays doable alone; other players make it nicer in passing (no two-person pulls, role splits or party-only content). Built in [PROJECT_STATE](PROJECT_STATE.md).

## December 1 (third follow-up) — build them: orders like Bee Swarm's quests; plot building like Grow a Garden with a refreshing part shop; friends; make it good

"start working on these. yes, do order, and take a page from bee swarms quests. yes, index in plot -- take grow a gardens building system and a refreshing cosmetic part shop. friend stuff". Then: "then make sure everything looks good, unique models, fun things. this game should be good".

## December 1 (follow-up) — think in systems: a depth upgrade; drone count opens areas

"you arent thinking big enough. like systems. for example there should be an upgrade that makes it so you can dig to the next layer (you start at only the top). bigger systems like this. you should add the system for drone amount unlocks areas! think much harder about what this game needs. idk how you missed those". Built as Deep Dig and the drone-count rings ([PROJECT_STATE](PROJECT_STATE.md)); the other systems proposed are in [RELEASE_AUDIT](RELEASE_AUDIT.md) §5.

## December 1 — a release audit; the little things; then robloxify and polish

"think about the little things! for example the colors of rock layers and what they should look like in different biomes. exisitng systems to scrap. missing systems needed. this game is getting close to release and i want you to figure out what is missing. so dig around, read around, and find out what this game is missing that a symple roblox gmae needs. then, it sjust polish. but i need to figure the rest out first". Then: "when done, also implement just a nice robloxification and get this game polishjed up". The findings are in [RELEASE_AUDIT](RELEASE_AUDIT.md).

## November 22 — less shake, pauses for big breaks, the old char split, rubble never rests, Ramiel hull

"overall, screenshake is too much. tone it down, and reserve large shakes for big attacks. furthermore, most attacks need screenshake! for example the smasher is missing shake." "most rock splitting attacks should use the client side pause, albeit just for a little bit and only big rock formations." "reuse the OLD rock splitting animation in the old fields game loop where the rock turns black, then splits in half with an angle! ... be more creative with how rocks are broken. not everything needs to be the laser." "ramiels animation is broken in that the main pyramid model stays visible. it should immediately cut to the parts." "make sure rubble never 'rests' as soon as it stops moving it instantly starts shrinking ... use velocity for this."

# Owner requirements

## November 30 — the bar heads the card; numbers on the drone bars; the rock never squashes; chunks whiten, then drop in or leave and slide

"ok make the main bar ui at the top 2. give the drone info bar numbers next to relevant bars (no outline and small) make sure if there are multiuple drones than the drone bars are vertically stacked. 3. for the main bar, i have noticed sometimes the thing can squash and stretch. some elemetns are fine but the bar that represeents how much ore you have should never do that. it can move and bounce, but it always needs to represent the width perfectly 4. moreover, for when ore is being added, it should not fill horizontally, rather the filled square moves downwards after it turns white with a nice slower animation. same for going out. after the respective rectangle is filled un fllied, it should turn white and either leave or enter vertically. for entering, there is no animation for the rest of the stuff. for leaving, it leaves fully, then everything slides left"

Read: "at the top" as the top of the card (bar first, then the count, then cash). Built in PROJECT_STATE.

## November 29 (latest, thirteenth follow-up) — a quieter Drones panel; test the top of the card

"ok for the ui, the drone panel thing is WAY too much info. there should be no text per drone. also if a drone has two bars they should be stacked. also green red is reserved for battery, use other colors for other bars finnaly, test the main ui at the top. the huge bar and the money amount. and make the text outlines on the drone panel thing less jarring"

Built and tested in PROJECT_STATE.

## November 29 (latest, thirteenth follow-up) — a Stock Shop that restocks every 10 minutes; the ring keeps, with square plots

"now that drone shells are deterministic. the player needs a way to .... get them. taking the route of grow a garden, there is a stock shop that updates every 10 mins. with this, there are now enough buildings to warrent a map resturcture" Asked to choose between the circular map with radial plots and a Grow a Garden layout (shops at one end, a 2x3 grid of plots and a central walkway), and told the ring suits this game (the work is out in the ringed biomes, so every plot should be the same distance from the shops and the field) if the wedge plots became squares: "smart. do the ring, with square plots"

Built in PROJECT_STATE.

## November 29 (latest, twelfth follow-up) — glints fade

"also glints shoudl never abruplty start or stop, they should just fade either way"

Built in PROJECT_STATE (Drones list entry).

## November 29 (latest, eleventh follow-up) — a Drones list under the bag; no glints while rock leaves, angular glints; no bag worth, no "Sell at the shop", no Sell billboard; low battery only as they go to recharge; helpers nap mid job

"below the bag, also add a smaller ui that says drones. that shows each of your drones battery life, how full theyre storage is. everything that you need to see that may not be shown. sort it with headings by types of shells. also for the full bag glint, in the image it should not be glinting if something is getting removed, adn the glints should be angular. also remove teh $13 indicator thing and the sell at the shop tex.t also remove the giant billboard gui sell that exists. now that the battery life exists elsewhere. only make the drone low battery appear AS they are going to recharge. not before. also make sure that they can sleep mid job. i had a dead carrier carry all the way to shop and back on a dead battery. it should be able to stop"

Built in PROJECT_STATE.

## November 29 (latest, tenth follow-up) — seconds on the research bar

"also add timers to the research thing. in seconds"

Built in PROJECT_STATE.

## November 29 (latest, ninth follow-up) — a larger card, a thicker bar, lines on top, research 2x faster, sparkles when full, no "Bag"

"also make sure that the backpack ui is larger overall, and the bar is thicker. make sure the diagonal lines pattern is on top always. make the research process 2x faster. also when the bar is full it should have little sparkles instead of like turning grey" "and remove the text "bag""

Built in PROJECT_STATE.

## November 29 (latest, eighth follow-up) — a bar on the vacuumer; the research bar yellow; thicker lines; line drones higher and further back

"also give the vacuumer drone a ui too, make the reseearch drone's ui yellow. make the in out tubes thicker and the drones that use them hover higher and further so you mainly see the lines"

Built in PROJECT_STATE.

## November 29 (latest, seventh follow-up) — chunks with diagonal lines and a vertical fill; one cohesive bag card

"when coming and going and the ui bar is moved up or down, the shadow of the bar should not remain. nor should there be an outline of the part being removed. just give it that diagonal line treatment. also, instead of filling those pieces left and right, fill them vertically (animated down when going out and going in)" "also overhaul the backpack ui. first of all it is unreadible, money is yellow for some reason. remove the in and out per second counters, remove the money to next upgrade thing, and remove the compass ui. then combine everythign else into a cohesive thing"

Read: "the money to next upgrade thing" is the Next drone row (cash earned toward the next drone); "the compass ui" is the sell arrow and distance under the bag. Built in PROJECT_STATE.

## November 29 (latest, sixth follow-up) — vivid lines with fast glints; one bar with chunks; research gulps then studies and drops; low battery drains; mine while vacuuming; beeps

"ok this is nice. some changes: 1. the glint should always go in the direction of the rope, be much faster and larger, and come in random intervals to be more real; the fishign line should not be transparent at all. just make it vivid 2. so the mega ui bar is currently seperated into chunks like earlier. i mispoke. there should be no dividing lines and no outline! instead each drone takes a chunk out of the bar when it moves it up or down. also it should not be sucking forever. take the research drone -- it should no suck forever. instead, it should mark what it needs to take, and suck it out pretty quick, in a few seconds, EXANDING up a NEW thinner progress bar above that drone. as soon as that bar is materialized, the rope detaches and the bar starts to fill for the formulatng the thing it will give you. it should also drop it instead of like putting it into your inventory 3. the low battery thing is bad rn as an indicator. it should show the battery draining, but only appear when the battery is low, instead of just appearing 4. drones should keep mining while vacuuming for now 5. i cannot hear the cute drone beeps. fix this"

Supersedes the segmented bar, the research drone's slow eating and the blinking low battery in the entry below. Built in PROJECT_STATE.

## November 29 (latest, fifth follow-up) — drone status UI back; research drones fed with rock; one segmented bar; fishing lines; ore per second

"drone uis are coming back! get back the old thinking ui and the bars, now with gradients of course. when you first mark a plot, drones should get an exclamation mark above them signifying they understood the prompt. when you walk away, they should start thinking for a bit, then exclamation mark, then they start following you. any time they have exclamation mark the drone should not be accelerating, so use it decently sparingly in situations i have not outlined. they should also only have a low battery symbol, and when they go to sleep, they dont have a unique icon, it just shows the battery thing filling up, when its full, it flashes white then, it fades away. also start each drone off with random battery so they dont all sleep at once"

"the reserach drones dont just have a timer, they are now fed with rock! this means they take it from your backpack! to rework the ui for all these ins and outs, it will still have the segments, but it will be one bar now, divided with lines. each individual square can animate on its own still, but now they are all together. to show in and out, lets say a drone is taking out, it marks the first segement, and pulls its ui square a little bit downwards, off center from the rest of the bar. for going it, same thing but its up, and at the front. if there are two drones going in, then there are two segments. this removes the reserving squares system. its just additive"

"this mean there will now be a lot of lines going in and out of the backpack. i want them to look sort of like fishing lines. theyre pretty thing and hard to see, but sometimes glint in sections occasionally. when they are being attatched or removed they should flash though. also no more pulling or pushing in with these ropes. they should all look the same and all connect, and either be red or green. DUH. also below your bar ui it should have like +5 ore / sec | -10 ore / sec averageed over a few seconds just so you can see what is happening"

Read: "no more pulling or pushing" is taken as: nothing is towed on a line, your walk is never slowed, a seller pulls at one pace (walking away no longer speeds it), and cells no longer slide along the rope. Built in PROJECT_STATE.

## November 29 (latest, fourth follow-up) — lag, shells come off, test items

"viewport models are VERY laggy. also make sure you can drag off shells, and start the inventory out with a few test items"

## November 29 (latest, third follow-up) — the drone bay

"create an intuitive ui for this system. each drone should be in a visual grid in this ui. you can press on a drone for a sidebar with shell and gadget. there is also a scrollable backpack section with all the stuff you have. everythign is squares sort fo like minecraft inventory. you can drag a square from your reseearch thingy inventory into the gadget section, and they switch spots. this ui should be responsive, fun, and simple without ANY explanatory text. it should also look and fit in wioth the game" — and, while it was being built: "make sure to use viewport frames to show the actual drones and 3d models of stuff".

## November 29 (latest, second follow-up) — no rock show for a formula

"the rock animation and everything still plays! make it just show the stuff"

Read: after the pull no luck charge, no flight, no modifier reveal: the rock goes and the formula is there with its name.

## November 29 (latest, follow-up) — a geode gave a gem

"i found a geode and got a gem......... ????"

Read: a geode holds the item's source, not a gem. What lands from a pull is the formula itself, and the pull's final word names it. Built in PROJECT_STATE.

## November 29 (latest) — build the item loop

"docs/ITEM_LOOP.md. implement this"

Read: the item loop proposal (the owner's idea, Nov 29: items drop from rock into the toolbar and are used once; a geode gives the item's source; a research shell given a source drops the item every minute). Its section 4 additions are not agreed and section 6 is open, so this builds section 9, the first build: one item, its source and the research shell, end to end, for the owner to feel in Play before anything else changes. Built in PROJECT_STATE.

## November 28 (latest, fourth follow-up) — play it and fix what looks wrong; the old bar shape back

"now play and fix issues; things that look unrealistic/bad. just make this thing amazing. and get the old ui shape back"

Read: an agent play-and-fix pass on the pull (the owner asked for it, so muted agent Plays are wanted here), both endings, fixing what looks unrealistic or bad. "The old ui shape": the horizontal bar under the rock again in place of the halo, keeping the clearer roles (your clover slides into the moving green and grows there; no line under it). Built in PROJECT_STATE.

## November 28 (latest, third follow-up) — heaves on a beat: taut lines, hauling and being dragged back, a green wash; locked in place; the last pull's luck

"so for drone and person pulling the lines are currently just slack the whole time. that make no sense. to show it, have the characters pull with a vibrate and then get pulled back a bit by the tension, so they pull the line taut, but then get pulled back. the playaer should have their hands on the rope and have a pulling animation for this." "furthermore, this pull only happens when the indicator is inside the bar of the mini game. so it happens on like a pulse, where if you are inside there is a slight subtle screen flash of green (flash the bcakground grey effect) and the animation happens. either way have the player controller locked while in this state" "moreover, when you finish the last pull time should slow down to show all the luck icons merging into text that says like 100x luck then it pulses through the air"

Read: while your clover is in the green you, and your drones, heave on the line in pulses: hauled back with a shiver, the line snapping straight, then dragged back by its tension; each pulse washes the grey background green, subtly. Out of the green there are no heaves. You cannot move for the whole pull. At the end of a full pull time slows, the clovers merge into a luck multiplier ("Nx LUCK") that pulses out. Built in PROJECT_STATE.

## November 28 (latest, second follow-up) — a little easier; no green bar; bigger clovers; real mesh outlines on drones; a clearer reel of our own

"make the mini game a tiny bit easier, remove the green bar below, make the luck things bigger, make the drone outline an ACTUAL MESH OUTLINE with a highlight, and simplify and minimilize the mini game bar to make it more clear (i assuem i am trying to move something into the greenm, it is confusing) it should also fit the game, and look less like a carbon copy of fish it"

Read: you move your thing into the green (not a green zone onto a target). Fewer parts, no progress bar under it, its own look rather than Fish It's bar. Clovers larger. Drones outlined round their own mesh, the way a Highlight outlines. Slightly easier. Supersedes the bar in the entries below. Built in PROJECT_STATE.

## November 28 (latest, follow-up) — the focus redone on screen; luck clovers, centred, no assumed max; drones and ropes highlighted with their clovers; taut, straining ropes; drones out of the view

After the first video: "ok good start, but the focus mode is terrible and looks laggy and is not instant. find a better solution (could be completely client side) that looks much better and still focuses completely" "also, the 4 stars should not show, ther eshould not be an assumed max. instead stars should be centered and come as they come. also they should be luck clovers instead, not stars i decided." "also in focused mode the ropes and the drones should stay highlighted with their new symbols on top. make sure the ropes from drones are taut and they are straining to pull. also animate drones so that they never cloud the view"

Read: the focus must be instant and complete, all client side (not relighting the world). No empty places for the ones still to come: luck clovers appear one by one in a row that stays centred. In focus the ropes and the drones stay highlighted, each drone that has given one with its clover over it. Drone ropes taut, the drones visibly straining. Drones never hang between the camera and you or the rock. Supersedes the stars and the lighting focus in the entry below. Built in PROJECT_STATE.

## November 28 (latest) — a focused pull; the UI on the rock; stars from your drones instead of breaks and modifier pauses; a strain and a yank when it goes badly; a slow arc that cycles looks; modifiers revealed on the ground

"make the player "focused" when pulling an ore. make everything else fade to black for a second and then its just the rock and you and the drones. also move the fishing ui up so your eyes dont have to dart back" "also rework how teh modifers work. it is far too confusing giving modifers and pausign the game during it." "so in this focused mode all you see is the drones yourself and the rock, everythign else is like super greyed out and darkened and really in the bg" "then as the mini game progresses, the better you do the more "stars" your rock gets. also move the mini game ui up to and basically on the rock so they are closer. so as you do better in the game, your drones give stars. this is shown when your drone flashes an outline on itself and the rock and a stars ui above the rock fills with stars, this just happens during the game and much more freequently thanm the old three stages (remove the three stages) and this can happen as many times as you have drones. do poorly in the game, and it ends early (this should be shown wiht anticipation as your character pulls extra hard and slides back a bit and time slows down and then they yank (these all need animation) and that is when they fall back" "also the rock arc is now much slower and in the air it cycles through various sizes and outlines and effects and when it lands the cycliung stops and it just has the star ui, then in multiple stages based on the stars it collects modifiers. so first it coujld get really big, then get an effect, then another effect, then like other modifers, you get the jist. and then the final ui should show the stars and all the modifiers" — then: "send a video of how it looks".

Read: pulling puts you in focus: the world dips to black, then only you, your drones and the rock are lit, the rest dark and grey behind, the HUD out of the way. The reel and a row of stars sit on the rock on screen. No breaks, no carousel, no pause: each full bar is a star, given by one of your drones (it flashes an outline on itself and the rock, a star flies into the row), as many as you have drones. Each star is one modifier, not shown until it lands. Playing badly ends it early: strain, slide, slow motion, yank, fall. It flies slowly, cycling sizes, outlines and effects; landed, one modifier a star lands on it in turn (its look, its name, its odds); the final UI shows the stars and all the modifiers. Supersedes the carousel, the breaks and their pauses in the entries below. Built in PROJECT_STATE.

## November 28 (latest) — no glitch at a first dig, for real this time

"fix the persisting issue of visual glitches when first mining. every time, there is either a flash, disruption, z fighting. all sorts of issue.s you have tried many times to fix and have still failed"

Read: the first hits in fresh ground must look like nothing happened except the hole you dug. No flash where the rocks load in, no lines or colour changes across the ground, no surfaces fighting. The Nov 26 and Nov 27 fixes (a shrunk retired part, client copies until the replacement arrives) did not do it, and their causes are to be found and recorded, not guessed. Built in PROJECT_STATE.

## November 28 (latest) — the old pull back with the simpler UI; motion graphics per modifier; each modifier changes the rock; a taut line holds you; a bigger fall

"nah i liked the old pulling method. but just keep the ui simpler. this is a good change. no get some motion graphics animation on different modifiers and we are good to go. also for each modifer show something that happens to the rock (for example size modifiers should change the size of the rock (there should be various outlines and effects, just more fun)" "also during the initial pull, teh line should go taut after you walk some distance from the hole, you can currently just keep going. also the falling down animation should also ahve the camera fall back a tiny bit, and have the player slide some really otu of the way"

Read: bring back the hold-to-pull reel (grip zone, the geode jerking, break and strain) but keep the simpler look of the rework (one bar, gradient word art, the word roll); the tap-on-green heave is dropped. Each modifier gets its own motion graphics as it lands on the roll, and its own change on the geode in the world (size modifiers make it bigger; outlines and effects per modifier, stacking). Once the line goes taut you cannot keep walking away. When it flies, the camera falls back a little with you and you slide well clear. Supersedes the heave entry below. Built in PROJECT_STATE.

## November 28 (latest) — rework the pull UI: not fun, too much going on; gradient text, better text animation

"completely rework the "fishing" ui for pulling. it is not satisfying adn not fun. look up examples please please and change the colors and everything. TOO much is going on" — then, mid-task: "but it should also be colorful gradient text and better text animations. it is the sum of the parts"

Read: replace the Fisch-style hold-and-track reel, not just restyle it. Research real games (findings in [LUCK_UI_RESEARCH](LUCK_UI_RESEARCH.md), Nov 28 rework). Far fewer things on screen at once, new colours, every word a colourful gradient that animates letter by letter, and the feel built from many small parts (sound, jolt, camera, word, burst) working together. Supersedes the Nov 28 reel (bar, fill, grip zone, diamond, ticks, strain line, "+ DRONE" over the bar, tile carousel). Built in PROJECT_STATE.

## November 28 (latest) — rubble shrinks away: lag from running round breaking rock

"so there is lag if you just run around breaking pieces. make it so all rock parts slowly shrink over time with a curve that gets faster"

Read: every rubble piece left to vacuum shrinks with its age, slowly at first and faster toward the end, and is gone; the pile goes with it. This supersedes Nov 23's "picked up when you touch it instead of fading overtime" (piles kept 900 s). Built in PROJECT_STATE.

## November 28 (latest) — border walls: elegant, smooth, only the part beside you

"make the border walls look better and less choppy and nasty; the entire wall should not show whne you are near say just an edge of it, and it should be a more elegant solution that is less jarring"

Read: no more whole border lighting up at once in red hazard stripes, and no popping as you move. Only the stretch of wall near you shows, strongest where you are closest, fading smoothly to nothing along it and up it, and calm to look at (cozy, not a warning sign). Still solid: it still stops you. Built in PROJECT_STATE.

## November 28 (latest) — a test area by spawn

"add a test area near spawn to test without having to go out and actually dig"

Read: for testing the pull (and what comes after it) in Studio: geodes ready to rope a short walk from spawn, coming back after each pull. Not for live players. Built in PROJECT_STATE.

## November 28 (latest) — more satisfying and fun; fix issues

"research and make game more satisfying and fun and fix issues more"

Read: an open brief inside the cozy, simple, physical direction. Find real faults (the owner's own Play logs as well as the code) and fix them; make the core moments land harder through feel (sound, rumble, the reveal) rather than new systems. Findings in [LUCK_UI_RESEARCH](LUCK_UI_RESEARCH.md); built in PROJECT_STATE.

## November 28 (later) — UI research: vivid, fewer containers; the pull UI first

"research ui. ui ui ui. currently the pulling ui is really bad. it looks bland, ugly, and uses most space on containers and ugly ui. research fisch, fish it, steal an egg, throw food for animals and how they do their luck based and pulling stuff. notice how colorful everything is. if you find other findings, apply it to other ui while keeping the vibe of the game. the oen thing i am noticing is there are too many redundant colors and containers. it needs to be more vibrant, and less slop"

Read: study the four games' real screens and copy how they work, not their art. No box behind a moment: words float on the world, heavy, outlined; one bar is the whole reel; each colour means one thing (green go, gold cash and luck, red strain, rarity tiers for odds); the landed roll is a small tag, a huge name and "1 in N". Then the same to the rest of the UI, keeping the cozy, square, Builder Sans feel. Findings in [LUCK_UI_RESEARCH](LUCK_UI_RESEARCH.md); built in PROJECT_STATE.

## November 28 — the pull minigame: PULL prompt, a reel, drones joining, modifier carousel with odds, one ore

"make sure that the animation for the players i asksed for are there. also once you start pulling yourself and make the line taut , there should be a ui prompt to pull! this enters the player into a pulling minigame which i have not decided (look at roblox charts games, i think fish it ui might be a good one to take) once the player enters the pulling minigame the camera animates so that is shows both the player adn the rock on the same line (so on screen space the rock is above the player if you do good on this minigame, your drones slowly join in, shooting their grapple hooks with force. this mini game continues for the three breaks then it releases. it needs more force, more of a pause, and more rock displacement beneath it the three pauses are also when the modifiers are applied. after each break there is a ui that appears that is all the modifiers in a clippped carasol that spins super fast with motion blur and lands on a modifer pretty quickly (so lots of drag on that) this needs ticking sound effects and also a land sound effect. ) as soon as the modifier lands, you also have text beneath it that says the odds (research how top charts games do this) this happens [i lied, not three times but depends on your performance in the mini game] each consectutive break this ui effect lasts a little longer and then there is one last sort of charging and cracking noise and the rock flys out, the player and drones fall back and then as the player stands up the camera animates back to usual. also dont split the ore any more, what dropped IS the ore. each effect should come with particle effects, glows, outlines, and auras that stack. additionally each modifier should have a shorthand ui icon for it, and the final odds of the ore too"

Read: a taut line shows a PULL prompt that starts a reel minigame (chart fishing games: keep the geode in your grip zone to fill a bar); the camera moves behind you so the geode sits above you on screen. Playing well brings your drones in one by one, their grapples shot in hard. Each full bar is a break (harder jolt, longer pause, the ground heaving) and rolls one of the ore modifiers in a fast, dragging carousel with ticks, a landing sound, the name and "1 in N" beneath; more breaks for better play, each carousel a little longer. Then a charge and crack, it flies, you and the drones fall back, and the camera returns as you stand. What lands is the ore itself, with stacking particles, glow, outline and auras per modifier, two-letter icon tiles and its total odds. Built in PROJECT_STATE.

## November 27 — tutorial off, drones back, a button to try the tutorial

"game is broken. rocks dont break. and disable the tutorial and give back drones .add ui button to enter tutorial to test"

Read: new players start with their whole fleet and no tutorial; a button (testing only) starts the join tutorial for you and leaves it again. "Rocks dont break": no cause found yet in the code or the Studio log (no errors and no cuts in the Play at 06:52 UTC); see PROJECT_STATE. Built in PROJECT_STATE.

## November 27 — geode rope gate: dig it mostly out first; plain stone until then

Asked how to make players dig more of a geode out before roping it ("because you dont want to be able to rope it when you jsut see the stop"), offered a gate, a heavier pull per gripping cell and dust from the gripping rock: "ok do gate. and have the geode FULLY covered in stone so now particles or glowing beams until that threshold, then a few cracks appear with the prompt".

Read: a geode can be roped only once it is dug out far enough (about half the rock round it, its side open, not just its top). Until then it shows as plain stone with no cracks, light or particles; at that moment a few cracks open together with the rope prompt. The heavier pull and the dust were not picked. Also: "dont close studio when done". Built in PROJECT_STATE.

## November 27 — geodes on a rope: no ores sticking out; rope, back out taut, hold to pull, three stages, fly out, fall on your behind

"remove the large ores stickign out of fields and rework buried ores. they are currently super frustrating because you see most of it and hitting it does nothing. new idea, as soon as you uncover one, you can attath a rope to it (all your drones throw ropes too (same rope for pulling ores) you can then make the line taut by walking away from your field (behing the scenes this means at least a few studs away from the nearest hole. then you hold a button to pull (when you do your drones start pulling and shaking and your character starts slowly walking away and the rock starts shaking and it has the three stages with a pause and then finnaly it flys out with an arc landing right where the player's position is. luckily, because the player was pulling and the tension is gone there is an animation where the player falls on their behind and the drones also fly back a bit before settling. when the rock lands, it should have screenshake and stuff, and disloge some fake effect rocks where it lands. overall super satisfying." "one more thing, the buried ores should have a shell around them made of rock, like a geode with small cracks, this shell falls away with the three stages and particles. overall this should be one of the most fun parts of the game"

Read: the giant ore spires and the gems poking out of the ground are gone; every gem is buried in a rock shell (a geode with small glowing cracks). The pickaxe no longer works on a gem. Once you dig to one, a key ropes it and your drones throw ropes too (the tether's rope). The line goes taut once you stand a few studs from the nearest hole; holding the key then pulls: the drones strain and shake, you back away slowly, the geode shakes, and through three stages with a pause each its shell falls away in thirds with particles. Then it flies in an arc to land where you stand, you fall on your behind, the drones are thrown back and settle, and the landing shakes the screen and knocks fake rocks out of the ground. The fun centre of the game. Built in PROJECT_STATE.

## November 27 — loading screen: no static, big name in mesh-gradient rectangles, nothing still building behind it

"rework teh loading screen. after it is done, i still see stuff going on in the bg??? alos remvoe the tv static loader. instead the text should be bigger and have mehs gradient elements in rectangles"

Read: no live grain ("tv static") on the loading screen; the name and status are much larger; the screen is built from square rectangles filled with real mesh gradients (the name's plates and the step loader). The screen must not lift while the world is still streaming or building in behind it, and the title over the live world shows no gameplay pointers. Built in PROJECT_STATE.

## November 27 — one drone feel: helpers fly and nap like the miners; a wider, calmer flock

"restore drone feel. the mining drones have the correct weight and feel. the other drones are far too floaty and never sleep. standardize this. also make drones fly a little further apart, and better boid behavior"

Read: the mining drones' flight is the reference. The vacuum, grabber and charger drones get the same weight (no overshoot, no bobbing goal, no swinging round with your facing), the same battery and nap (drift down, drop, z's, wake), and the whole crew keeps more room between drones without jostling. Built in PROJECT_STATE.

## November 27 — dig bugs: crew leaving gems, the first-dig hole to the sky, the crew stopping, the gem burst

"when mining the 3 stages of a gem, drones give up randomly"; "when doing the first hit, an old issue where rocks would flicker and sometimes reveal teh skybox belwo is STILL happening"; "when drones are done mining, they should not stop, they should just continue to widen teh whole on all layers"; "when opening a gem ALL the ores should come out at the same time. furthermore it shoudl use the client freeze not just a regular pause".

Read: once the crew is on a loose gem it stays until the gem breaks; no frame where the ground is missing at a first dig; a dug-out plot keeps widening (every layer, from the middle out) instead of the crew going idle; a gem's break freezes the game (the client hit-stop) and then all its gems fly out together. Built in PROJECT_STATE.

## November 27 — fog over ground you cannot mine yet; only up to Ruby shown for testing

"we want a way to make sure that players dont stumble into areas early or get confused by large structures they cant even mine yet. i think fog is teh best solution, but roblox has no way to do distant fog in select spots. so we have to sort of fake it, find a solution and make it so that only up to ruby is shown first for testing"

Read: the ground past the shown ore (Quartz, Violet, Diamond for now) sits behind faked local fog, and its tall structures do not show over it. Built in PROJECT_STATE.

## November 27 — artifacts: collectibles with a painted core

"add this as an artifact in the game. these will be collectibles. it is important that you TEXTURE it yourself ok. you can model the outside bits, but make sure that the inside part is a texture" (with a picture: a white glowing pillar engraved with a pale periwinkle labyrinth, inside a loose shell of dark charcoal segmented blocks with engraved lines).

Read: the inside is our own painted image (not modelled, not generated); the shell is modelled from parts. They are collectibles found in the ground and kept. Built in PROJECT_STATE.

## November 27 — a tidy hub; every plot claimed and named; plots on the hub's ground

"work on the map further. the main base is hideous. also each radial plot should be claimed by a player and have placeholders that say like somebodys plot. they should also just have the same ground as the middle"

Then: "radial plots should be grey, as should the entire circular base" and "yeah well teh walkways should still be green". Read: the plots and the round base grey; the lanes between and round them green.

Read: clear the hub's clutter into one calm layout; each joining player gets a plot whose sign shows their name (OPEN PLOT while free); the plot ring is the hub's plain lawn, not biome patches. Built in PROJECT_STATE.

## November 26 (latest, seventeenth follow-up) — buried gems: held by the cells round them, falling loose, broken with the pickaxe in three stages

"rework gems/ores! these puppies should be buried in the ground at various sizes. they are connected to voronoi cells touching them. they are firmly anchored if at least 3 cells are touching them. when there is one or less cell overlapping, it becomes a physical object and falls. you can then start hitting it with pickaxe (no longer shovel please change it) and it has a lot of health. your drones can join in and this uses the OLD three stage breaking thing, except instead fo getting smaller and blacker it just gets more cracks and glows brigther more particles. it then drops a bunch of ores DEPENDING on its size with the arc and the screenshake and lightign and all that fun stuff. this size is of course random. also when they drop their mass is really big so even though they are physical, you can barely budge thme" "these can be buried, or sticking out a little like rn. so that is the new gem system"

Read: gems are no longer secret per-cell finds; every gem is a crystal of random size set in the dig rock, deep or poking a little out of the ground. Three or more touching cells hold it fast; at one or none it drops as a very heavy physics object. Loose, it takes many pickaxe hits (the tool is now a pickaxe everywhere it is named and in hand); your crew joins in. The old 75/50/25% stages stay, shown as more cracks, brighter glow and more particles (not shrinking or darkening). The break throws out more gems the bigger it was, in the fountain arc, with shake, a flash and the break effects. The giant non-mineable ore spires were not mentioned and stay. Built in PROJECT_STATE.

## November 26 (eighteenth follow-up) — readable lighting; keep the current looks as presets; studs

"lets work on lighting. keep the current lighting as presets and make everythign mroe readible. i currently feel like getting flashbanged when i play. i want it to look good, but this is not it. also give everythign the stud texture"

Read: the existing presets stay selectable; a new, calmer default with no burned-out whites or screen-wide glow; Roblox's stud texture on every block. Built in PROJECT_STATE.

## November 26 (sixteenth follow-up) — no flat seam walls, no first-dig flash, a round hub, radial plots that dig, test pieces in one plot

"avoid the formation of flat walls like these. further, when the player first starts mining, there is a flash where the rocks load in and it looks ugly. it happens a few times and then never again in that area." "also lets work on the map while we are at it. so i want the central area to be a cricle. currnetly it is a square in a circle cutout?? it is also cluttered and ugly. make the plots around it radial, not a grid, and make it so you can mine in those plots." "also a lot of test studio stuff still exists in the base. effects testers and stuff that will obviously not be published cna stay in teh game, but just put it in a random plot so the center area is not cluttered."

## November 26 (latest, fifteenth follow-up) — heftier, larger drones; heavy sleep landings; ropes only while working; mini vacuum; calm day

"ok ok. make all the drones heftier and larger. when the drones go to sleep, their bodies should have a LOT of weight when they hit the ground. the drone should actually pull with its body etc. also remove those nasty ahh dangly bits from the new drones, the ropes should only appear when they are active" "also, for the vacuum drone, remove its dongle completely and replace it with just a mini version of the player vacuum but simplified. moreover, it should fly overall higher" "also disable all weather events for now and just make it day"

Read: crew drone cubes and the automation drones are bigger and move with more inertia. A napping drone slams down hard and lands with a thud. A drone towing on a taut rope leans and heaves away from you. Ropes, hooks and plugs are hidden unless in use. The vacuumer's cord and dangling vacuum are replaced by a small fixed copy of the player vacuum, and it flies higher. Weather is off and the clock holds at a pastel 11:00 (temporary: "for now"). Built in PROJECT_STATE.

## November 26 (latest, fourteenth follow-up) — five big cells; drones move cells in and out on green and red ropes

"lets work on the transfer system and look of teh backpack ui. to start, there should only be 5 squares. keep the same total backpack storage so the squares, or cells are much larger. it should be more visually apparent when a cell is going or leaving. for going, the grabber should fly somewhere above and behind you and shoot a rope to your backpack. then, the grabber will pull the little actual cell model out of your backpack slowly. after a few seconds of sliding and the tiny rectangle is fully out, it pops open to its full size to signify what happened, the drone then reels it in and lugs it back. for coming, instead of dropping cubes, the vacuumer should use the same rope (use green and red ropes to signify these) and just have it attatched (in boht cases walking around pulls the drones so make sure the drones feel hefty. this can be achieved by slowing wakling speed if the line is taut. also for a gameplay mechanic, if you pull the opposite was of a grabber, it comes out faster)"

"while this is happenign in the world, the ui should mimic this fun! when coming, teh empty square shold be reserved and filled with a lined pattern then slowly gets vertically filled wiht white as it fills, and when done, the cell has a nice spring animation signicying the square is filled. going needs a bit more effort. so same diagonal line pattern as coming, except now the square is drained the other way. choose a random square from all the filled cells, and when it is taken, the other cells slide down with a nice jiggle physicsy animation as they fill the gap. finnlay, eahc drone needs a unique shape. vacuumer should be an upside down pyramid, and the grabber can be a tall skinny rectangle"

Read: the bag is five cells of a fifth each (supersedes the twenty squares). The vacuumer no longer drops packed cubes: it feeds a whole packed cell into the pack along a green rope; the grabber pulls a random whole cell out along a red rope. Tied ropes tow the drone and slow your walk when taut; walking away from a grabber speeds its pull. The HUD squares mirror each transfer (lines, white fill in, drain out, spring, slide-and-jiggle). Vacuumer: upside-down pyramid; grabber: tall slab. Built in PROJECT_STATE.

## November 26 (latest, thirteenth follow-up) — lamp posts hold light drones; benches are drones that fly up

Offered more things to give the recurring treatment (after the twelfth follow-up), the owner picked two: "2 is excellent" (the hub's lamp posts hold the same light drone in the same socket as the backpack, rising and flickering on at dusk) and "5 is good a little modified: when you sit on a bench it transforms a bit, revealing its a drones a flying up".

Read: every lamp post around the hub (the bench lamps too) holds a light drone ball in a round socket on its cap; at dusk each one rises out, flickers on like the backpack's and hovers over its post, at dawn it drops back in. A bench is a drone in disguise: sitting wakes it, its legs fold into plain grey cube drones and it carries whoever sits up into the air, where it hovers; it sets down when everyone stands up. The others offered (sales as cubes, drone batteries as squares, tools hanging on the pack, one money chip) were not picked. Built in PROJECT_STATE.

## November 26 (twelfth follow-up) — systems: things that recur; the vacuum drone's cube; the backpack holds the light drone

"systems sytems systems. good games trhive on reoccuring THINGS." "the vacuumer should drop a mini vacuum out -- danglishing from a reused cord from pulling ores! and should it pipe into the backpack? no. instead, it should drop a cube made of a bunch of facets that you pick up, and lo and behold this cube fits ONE WHOLE CUBE in your backpack ui! wow. smart. one thing, make each cube store like 3x rock for now". "also start the player with grabbers too". "what is the light drone supposed to be. who knows? what about part of the exisitng backpack! smart, so it comes out leaving a small half circle hole in the top of the backpack when its dark, then flickers on! smart. while we are at it, the backpacks back should be visually showing the squares that are filling up. of course, only for aesthetics as the ui shows actual values". "while workign on these, look for other things in the game that can get the same treatment and tell me before".

Read: reuse what the game already has instead of new one-off parts (the ore cord, the bag's squares, the backpack). The vacuum drone's tool is a mini vacuum on the tether's rope; it packs one bag square of rock into a faceted cube dropped beside you; walking over it puts it in the bag as one square holding 3x the rock's worth. "Grabbers" are the seller drones (they hook cells with a grappling hook): everyone starts with one. Everyone wears a backpack whose back shows the bag's twenty squares lighting up; the light drone lives in a socket on its top. Other candidates for the same treatment are to be proposed to the owner before they are built. Built in PROJECT_STATE.

## November 26 (latest, eleventh follow-up) — every piece the vacuum takes pays

"vacuum system is still KILLING me. it is not working. you suck up rocks, and the ui reacts, but nothing in the numbers changes. stop being so STRICT with the server checking. just let them get money."

Read: every piece of rock that goes into your vacuum must visibly add to the bag, and the server takes the client's count instead of second-guessing it. Supersedes the sixth follow-up's per-pile whole units (a pile was worth 1–3 units however many pieces it broke into). Built in PROJECT_STATE.

## November 26 (latest, tenth follow-up) — larger biomes; weather that fits; no black rim on ash

"biomes should overall be larger. furthermore make weather effects fit the game bettter. ashfall should use a bigger particle system with smaller particles that are more transparent, slower, and less windy. the circle ash particles have a black outline. FIX THAT". Built in PROJECT_STATE.

## November 26 (latest, tenth follow-up) — giant shiny ores standing out of the ore biomes, not mineable

"add large, shiny version of all the ores in the newly created ore biomes sticking out, and not mineable". Asked which biomes, while the biomes were still being built in another chat: "Another chat is making them" (the ninth follow-up's ground regions).

Read: every ore biome shows its own ore as giant crystals standing out of the ground, the real gem you dig, many times its size; scenery only: nothing about them is dug, sold or picked up, and the rock under them stays. Then, while that was built: "this is not it. this is a rainbow. it should be somewhat circular, so the better ores are GENERALLY further out, and also biggerish cells"; "also same cells can have similar colors, but right now there is too much variation between each of the plot colors"; "ok more cells than that. ALSO NO VORONOI GIANT TEXTURE PLEASE. IT SHOULD BE COLORED IN GAME WITH PARTS ... like each server should be unique"; "ALSO, there should be no areas to dig on spawn or near the plots. bring the starter plots closer to spawn"; "why is everything yellow?" and, offered a choice for the plain ground by the hub, "Pale stone, neutral". Then: "add tiny little things to spice up each zone. green zones can have some little RECTANGLE grass bits. some others can have little boulders etc. keep these simple" and "now that the map colors are physical, you can add color variation within each area".

Read: biomes in rough rings, better ore farther out; neighbours of a kind may look alike; the map made in game from parts and different on every server (no ground image); the plots pulled in near spawn and never dug, nor the ground round them; the plain hub ground a neutral stone. Built in PROJECT_STATE.

## November 26 (ninth follow-up) — biomes, not a wash

"not quite..... the map should not be an image wash mesh gradient???? there should be BIOMES so you know what you are mining. so there should still be distinct cells" and, while that was being built, "biomes should NOT line up with the plots."

Read: the ground is cut into distinct regions, each one flat colour, so you can see where one ends and the next begins and what each holds; their borders run at any angle through plots, never along the chunk or plot grid. Hue still says the ore and depth of colour the toughness (eighth follow-up), and the whole field still reads as a rainbow around the hub. This replaces the eighth follow-up's mesh-gradient ground (its UI mesh gradients stay). Built in PROJECT_STATE.

## November 26 (eighth follow-up) — automation drones; a rainbow mesh-gradient ground; mesh gradients across the UI

"work on automation drones! add a vacuum drones that does exactl ythat, albiet slower and less than the player, and add to starting stuff. add seller drones that go take out the "cells" from your backpack and fly off and sell it. add a mini light drone you strat with that is just a tiny circle that follows you slowly and responsively and turns on when its getting dark, hovering above and to the side". "add a recharger drone that charges sleeping drones. most of these drones should use the amazing rope system in place for dragging ores. os the charger should shoot out a cable to attatch. the seller should use like a grappling hook to grab your cells". "overall it should be a fun well oiled machine to watch". "lets get some gradients going too! so the ground itslef should be a MASSIVE gradient of colors that is basically impossible to see in a single plot, but looking everywhere it is a huge rainbow of ground signifying different ores and toughness of ground! moreover, start addign gradients to the ui everyewhere! ui that needs to change can use linear gradients sparingly. howover, most gradients shoudl be mesh gradients from either free images or made using online tools. NO FAKE MESH GRADIENTS WIHT CIRCLES> ONLY REAL MESH GRADIENTS> this will overhaul the desing language of the game".

Read: everyone starts with one vacuum drone and the light drone; seller and charger drones (and more vacuum drones) are Crew shop gear. A "cell" is one square of the HUD bag (a twentieth of capacity). The ropes are the gem tether's verlet rope. Drones stay plain grey cubes (the light drone a tiny ball). The ground's hue says which ore a gem there leans to; how deep (dark, rich) the colour is says how tough the rock is and how much it pays. Every gradient surface is a real mesh gradient image (SwiftUI MeshGradient: colour points joined by Bezier patches), never stacked circles; linear gradients only on things that change (bars, the bag). This changes the Nov 26 "flat and grey" UI rule: the language stays square and flat (no rounding, shadows or lips), but its surfaces are now mesh gradients. Built in PROJECT_STATE.

## November 26 (latest, seventh follow-up) — shovel SO much better; rock bits on all mining

"make shovel mining MUCH better. new animation, less janky, less lag when the pieces finnaly break, overall make it SO much better. so so so so much better" and "moreover ALL mining should shoot off new small rock bits with trails just for more pizzaz". Built in PROJECT_STATE.

## November 26 (latest, sixth follow-up) — the backpack count

"go in and fix the backpack filing systyem. it is super janky and somtimes the number does not go up!". Built in PROJECT_STATE.

## November 26 (latest, fifth follow-up) — shovel mining must feel good

"make mining with the shovel a LOT better. currently it is a horrible gratign experience". Built in PROJECT_STATE.

## November 26 (latest, fourth follow-up) — the vacuum bag, client driven

"still horribly broken. it does not respond well, and sometimes goes down?????? ok dude, just make it client driven completely, and then give currency based on how much of the active debris is currrently being sucked up??? then just check the TOTAL on the server??????". Built in PROJECT_STATE; supersedes the MA_BagLead estimate of the third follow-up.

## November 26 (latest, third follow-up) — the bag must fill as the vacuum sucks

"what NO NO NO. i mean the UI THAT THE VACUUM FILLS UP AS IT SUCKS!!! THAT STILL DOES NOT RESPOND". Read: the HUD bag must visibly fill with every piece the vacuum takes, at once. Built in PROJECT_STATE.

## November 26 (latest, second follow-up) — vacuum UI; UI at spawn

"VACUUM UI IS STILL BROKEN. MOST UI DOEES NOT ANIMATE IN AT SPAWN". Read: the visible fault in Play was the Vacuum slot's band (a garbled strip of grain under the block); the HUD came up in one frame when the title lifted. Built in PROJECT_STATE.

## November 26 (latest, follow-up) — a slow shovel with its own breaks; the backpack not filling; animated UI

"the starter shovel shoudl NOT one shot rocks. itr should be much slower than drones. it should also have unique break effects, dotn just reuse the laser effects. that is sloppy. also the backpack filling up is broken. it just sometimes doesnt fill up". Then, while that was being built: "also while you are at it, the main UI sucks. it should not include depth, or the next upgrade? thats useless. also usign what previous chats found in the ref video, refresh the ui further. it should animate it! not everything should just be giant blocks, especially the weather banner, it should be made up of lots of cool animated shapes. ui should animate in and out with the amazing curves in the video".

Read: the "ref video" is the Flat reference (EP0BJYhZMDo): bars that draw in, squares that turn in from 45 degrees, long exponential ease-outs. Built in PROJECT_STATE.

## November 26 (latest, gems) — every find rolls

After asking what the top Roblox charts have that this game lacks ("no i mean for gameplay. not just superficial fluff. like figure out the gameplay loops and do much mroe thorough research"), the owner picked gap #1 of the report: "Yes, build #1". Read: each gem differs in weight (its price and its drawn size) and sometimes a trait, shown on the gem itself before it is secured; physical, not a new UI. Built in PROJECT_STATE.

## November 26 (latest) — a smaller shelter; the shovel; the javelin becomes the Javelin Shovel gear

"the shield wall should be smaller, only protecting the shop area." "the plot thrower thing needs a rework. so in the game you will have vacuums and shovels. vacuums make sense, but shovels should just be another item in the tool bar (no adding extra text to that bar) so when the game starts out you just start digging with the shovel, and your drones then help you, so your first dig marks an imaginary flag that the drones mine around, and if you start digging outside that radius your drones quitely update their flag in the bg if that makes sense. the curernt plot marker is then going to be a later gear upgrade for javeling shovel where you throw it and have to pick it up to start mining again, but it lets your drones get a head start".

Read: the "shield wall" is the weather shelter dome. The toolbar is Vacuum and Shovel, one word each. The flag a dig plants is never drawn and moves without a notice. The Javelin Shovel is a one-level Gear Shop item; thrown, it stays where it lands until you walk over to it. Built in PROJECT_STATE.

## November 26 (later) — more polished and cozy

"make this game more polished and cozy, just really work on it please. it should seem polished". An open brief inside the Nov 26 cozy lofi identity (below). Read: keep the identity and the flat grey UI; fix what looks unfinished in Play and add warmth through light, sound and small moments rather than new systems. Built in PROJECT_STATE.

## November 26 — a new identity: lofi, cozy mining; the old flat UI back

"ok so the game now has a new identity! the game will be moving towards LOFI mining, or cozy mining. that means get some lofi tracks playing and remove the current songs from the song list. the game should be a lot more chill, so no dying. instead, just keep the ragdolls as that is punishment enough. to aid in this vibe, the main base should have some more cohesivness. perhaps add some benches you can sit on that just locks your camera forward". "this means really dial lighting in. no more crazy wash at night, or any ugly lighting. so go fix that." "also, drones should have a bit mroe personaility. this will be done by ironically simplifying them. drones should just be grey cubes. nothign more or less. bring back the battery system and when they are low they float down to somewhere clear of mining, then drop, and after settling with physics, little "z"s float out from the drone for some time. also give them like cute little beeping sounds. make sure this arent random, and play when they are assigned, going to sleep, etc." "to help the lofi vibe, make any ambient enviroment particles noise responsive to the music. get a lens flare going when you look at the sun. this game should be really cozy and fun. this combined with the already flat and grey ui will give an excellent vibe". Then, while it was being built: "also get the old ui back. the new overly rounded one is NOT it".

Read: the game is cozy and chill from now on. Music is lofi only. Nobody dies; a hard hit ragdolls you. Drones are plain grey cubes whose personality comes from behaviour (naps, beeps), not parts. Night must not wash out. The UI is the earlier flat, square, warm-grey language (before the primary-colour splashes and the rounded "Roblox, minimal" pass); this supersedes the Nov 25 (night, last) "Roblox, minimal" UI direction. Built in PROJECT_STATE.

## November 25 (night, last) — not Bauhaus: Roblox, minimal; keep the grid and the whites

In the Figma icons chat: "the design language turned into bauhaus?????? no. this is roblox for kids. fix that", then "however, i do like the grid pattern and the whites, just make it less.......like that". In this chat: "so there are a bunch of chats that tried ot change uis and stuff. make sure you rectify all these changes and add them in. i dont want bauhaus, it needs to be roblox and minimal. then playtest and make sure it all works". Read: one UI language across every screen; keep the whites, the grid layouts (shop grid, bag grid) and a faint grid pattern; make it read as a Roblox game for kids: rounded corners, Builder Sans heavy, buttons you press down, soft shadows, friendly colour by meaning (green buy/ready, gold cash, blue progress/owned, red full/close). This supersedes the primary-colour splashes in the UI (red/yellow/blue blocks, the colour band, the Mondrian loading screen) and the flat pass's square corners, mono caps and film grain on blocks. The world's red/blue stand signs and yellow sell ring were not changed. Built in PROJECT_STATE.

## November 25 (night, last) — splashes of pure primary colour on the parts that matter; especially the loading screen

"now that the new ui shop is all grey and drab. add splashes of color. very bright color. like 255 0 0 kind of red and other primary colors. especially in the loading screen. the whole thesis of the enviroment is its pretty bland, but the parts that matter are super cool and colorful". Read: the Flat language stays (warm greys, squares, grain); pure red, yellow and blue go only on what matters (what you can buy, what you own, cash, the next thing to do), never as decoration on everything. Then, offered the same for the world's key objects (sell counter, shop stands, drone accents): "Yes, do the world". Built in PROJECT_STATE.

## November 25 (night, last) — bug list; then "GREAT, not good" UI, grey drones, blocky sell stations

"there are a few bugs that are bugging me: the intro camera cframe has a huge jump at the end; drones dont follow the player if you leave a plot; plot placing javelin fov jump is hideous; debris srhinkings into tiny weird piles if you leave and come back?; remove the camera can see through ground gimmick; make sure that the vacuum sucks at its old capacity, and the backpack just starts with liek 300 space, not 40; dome is basically invisible if you are not looking at it right; the nighttime thing pisses me off because somehow dusk is the darkest, then night hits, and it suddenly becomes bright????" Then, while those were being fixed: "also remove the giant pulsing particles inside of gems"; "make sure that the lights the drones project are much softer and wider, and dont just follow the player. also please remove the square that marks the edge of a field, instead just keep the flag, and only remove the flag once the rock under it breaks. also please do one final ui check. ours is stilll far too crowded compared to the amazing boxes and grids of the exemplar. also there should be static elements of ui, not just the bg blur (which should not be static) overall it currently looks too much like a sci fi ui. it needs ot be more abstract and overall larger. also make ui animate in with some of the curves and techniques in the video"; "overall this ui needs to be GREAT not simply good, especially the shop. also get the drones more grey and stuff, based on the ui too, same with sell stations, they shouild be mroe abstract and blocky, made of cubes with the different texture,s and then oen colored element like a ring or something ot differentiate"; "also there is currently a bug where the backpack ui just doesnt fill up". Read: "static" is the grain (on the UI blocks, not the background); the background behind a screen is a real blur. Built in PROJECT_STATE.

## November 25 (night, latest) — UI overhaul: super flat, grid based, barely any text, live grain; a mature grid shop with 1x and MAX

"UI OVERHAUL https://www.youtube.com/watch?v=EP0BJYhZMDo make all the ui super flat and grid based with barely any text. make the shop also more mature, less icons and big boxes, and just a nice scrollable grid shop with buy 1x, buy max buttons. make it based on the textures and shapes of the video, and make sure the grain texture constantly refreshes like in the video. this will be great. extend this ui language and SIMPLICITY to the entire game. no stupid prompts or icons for everythng." The video is a minimalist cube animation: warm greys from near-white to dark taupe, flat squares and bars on a grid, no outlines or gradients, and some blocks filled with film grain that changes every frame. This supersedes the Catch a Brainrot look (chunky slabs, glossy rims, cartoon fonts, egg-style cards with models and rays). Built in PROJECT_STATE (Flat UI).

## November 25 (night, later) — cards tabled; an amazing, simple shop UI in the Catch a Brainrot spirit, not studs

"ok table the cards for now and get an amazing shop ui going that is simple and minimal, yet also super cool (look up catch a brainrot on roblox and look at their approach to ui [just use a different texture other than stud]) have fun, and make sure all UI is amazing and works". Built in PROJECT_STATE (Gear Shop).

## November 25 (late, third pass) — a backpack you fill and sell; no ore above ground; far rarer gems; fewer effects

"also work on the backpack. you should get full of rock and have to sell. also you cant see the rocks anymore becasuse all the effects. i dont liek the vien idea or frankly seeing any rocks above ground, as they shoudl be a lot more rare". This supersedes the visible deposits (outcrops, glints, labels, veins) and the loot pillars of the second pass. Built in PROJECT_STATE.

## November 25 (late, second pass) — not ready yet; keep iterating; the ores system

"do another pass. this is not quite ready at all. keep iterating until this game is great, not good. a lot of this is in teh ores system. so work on that". Built in PROJECT_STATE.

## November 25 (late) — polish everything; a real-game feel; then showcase VFX

"polish teh game and ui. really polish everything. make it all barebones to start, but get this feelign like a real game, such as loading screen etc, better selling, modifiers from weather. really just research and make this all amazing". "Barebones to start" was read as: the first screen shows only what a new player needs (cash and the backpack) and the rest appears once it means something. Then, mid-task: "use caffeinate for this too. also when done, just look at examples of tuff roblox vfx on youtube (that has lots of comments to signfiy it is good) and use the assets in this game to make a few. use these with drones in the drone effect showcase area (one more thing is that the current laser drones use a different effect than the showcase laser drones, so add the current laser drones there)". Built in PROJECT_STATE.

## November 25 (night) — clean up and polish the main area; hide the effect packs on start; old field mostly removed

"lets start polishing this game up. currently the main area is really bad. work on cleaning it up, and hiding all the effect packs in workspace as soon as you start. the middle should definetely be better. also the old field thing can be removed for the most part. really start making this look more polished. this could take a while". Effect packs stay in Workspace for Edit but leave the world when a game starts. The loop is converging on vacuum rock, fill the backpack, sell for cash. Built in PROJECT_STATE.

## November 25 (evening) — tether on E, small close prompt, no see-through rubble; rope from the backpack, longer and stretchy; no big glow in the gem

"make tether e, and the prompt much smaller and only when you get closer, also remove the visibility thing where rocks become see through". Then: "the tether should be the backpack [not] the hand, it should also be longer and more stretchy, and remove the GIANT particles in the middle of the gems, or at least make them smaller", corrected while it was being built: "no i like those effects. i just mean the GIANT particle glow in the middle", "if anything, those effects should be bigger". Built in PROJECT_STATE.

## November 25 (later) — no big vacuum particles; tow gems to a sell station

"the large particles from the vacuum are very distracting. also, the tether should just have them be dragged behind you and then you have to drop them off at a sell station". And: "i like the aniamtion for the tether quite a bit though" (keep the shot, bite and reel). Supersedes the gem popping into your hand. Built in PROJECT_STATE.

## November 25 — vacuum: more fun, reach a step up or down, less clutter; gems on a tether, a smaller glow, gems fall

"rework the vacuum. make it way more fun. also make sure it can reach rocks that are a step above or below you. visually, the vacuum is cluttered, and picking up gems is not satisfying. there has to be a better way. perhaps when you see a gem, there is a prompt to tether too it, which attatches a rope to the gem. also tone down the giant particle in the middle of the gem, and make sure gems call fall". This supersedes the Nov 24 gem pull through the vacuum (hold aim, jiggle, fly, jam, pop) and the three-layer cone. Built in PROJECT_STATE.

## November 25 — mostly big rubble back; the biggest pieces split

"hmm. get mostly big rubble peices back. i liked how they looked. also, you cna make it so that the biggest peices split instead". The big pieces are the look to keep; this supersedes the 60% crumble test as the default. Built in PROJECT_STATE.

## November 24 (night) — rubble size range, no floating rubble, gems jiggle then fly

"ok make the rubble have a range where it could be 60 or could be full. also make sure it cant float. also make sure that gems dont move, they just jiggl,e then suddenly fly and get stuck in the vacuum, then the pause and the pop". The gem note supersedes "it gets slowly pulled closer" (Nov 24 later). Built in PROJECT_STATE.

## November 24 (night) — keep improving; simple, physical, tactile

"find osmething amazing to improve and keep improving until there is no more usage", then, while the first thing was being chosen: "and remember to keep things simple, physical, and tactile". An open brief, with that steer for every choice. First pick: the rubble pile, the thing the player touches, was a ghost. Built in PROJECT_STATE (Nov 24 night, live rubble). Not yet judged by the owner in Play. One part is a test the owner did not ask for by name: rubble pieces crumble to 60% of full size as they land (`V.RUBBLE_REST_SCALE`), for the standing "FAR too cluttered" and "REALLY hard to see depth" notes.

## November 24 (later) — constant sun and moon, ringed-planet moon, bloom and DoF

"also just tune the overall lighting more ! maybe some dof, bloom in some situations. make sure the day night cycle does not have giant jumps in the sun and moon, but rather a constant cycling speed. also change the moon texture to a ringed realistic planet (where like half of it is in the dark) so it looks good and sells the otherworldy feel". Built in PROJECT_STATE.

## November 24 (later) — a clear radius in the haze

"i like the haze, but make sure there is a radius where you can still see". Built in PROJECT_STATE.

## November 24 (later) — the shelter's own air; an aurora front; less haze elsewhere

"insdie teh shelter it should look different atmospherically, so theres a visual change". Then: "a few more things, most weather is now just always hazy. like one can be aurora borealis and stuff with really no haze and just nice auroras". On the first auroras: "nice. auroras should have more gradient and move slower though". Built in PROJECT_STATE (Nov 24 later, shelter air and aurora).

## November 24 (later) — weather every minute; gems: hold your aim, the gem creeps in and sticks

"make the weather also change every minute". And: "for sucking up gems, i have a change. so make it so that you have to aim your thing at the gem for a whle (no looking away then back) and during that time it gets slowly pulled closer and shakes a bit. this is essentially a trick to clear the view of all other debris in that time. visually, the rock should also be full size and clearly stuck to the front of the vacuum before being pulled in". This supersedes the gem flying straight to the lip. Built in PROJECT_STATE (Nov 24 later, weather every minute and the gem pull). Not yet judged by the owner in Play.

## November 24 (later) — weather: skies, 90 s presets, danger and scale, the shelter dome, real fog

"ok, make sure it changes skyboxes, lighting, all that stuff. also make the day night cycle 90 seconds for each right now so i can test. also ion front and rock storm there should be a greater sense of danger and scale. ion storm needs ot have giant lightning strikes in the distance (use billboards for ones that are far away) thunder etc. rock storm should have rocks visually flying through the wind that may sometimes hit you and ragdoll you. also, it should be clear what is happning when you enter the safe zone. add one of those forcefield parts where you can only see it at an angle so its clear when you enter it. also make it clear that the forcefield exists as a physical object, so rocks in the rock storm can hit the edge with a thud. inside the dome these sounds and enviromental particles should be muffled. overall make it seem much more dangerous and cool and harder to see". Then, on the first build: "no no no. the atmosphere effects are not being used nearly enough. there is no visible fog or real recolorign, it just looks cheap. keep trying". What was built is in PROJECT_STATE (Nov 24 later, weather). Not yet judged by the owner in Play.

## November 24 — weather and a day-night cycle

"add a weather system to the game, with a litle bit of sci fi extreme conditions that are cool and understated and not cartoony. use the current lighting presets as part of a new day night cycle too, with weather that works on both. some weither like rock storm reduces visibility and does damage, punishing you for going too far from the base. of course there is like 20 seconds where the effects start up until when you actually start taking damage. add a few ones". What was built is in PROJECT_STATE (Nov 24, weather and day-night cycle). Not yet judged by the owner in Play.

## November 24 — a layered swirling cone; gems only by vacuum, with a jam and a pop; a real javelin wind-up that fades

"very nice! but make sure the cone of the vacuum is a cone, and has layers too it! physics based particles, a swirl, clouds coming in! also, no more picking up gems by walking through them, when a gem gets sucked up it hits the front of the vacuum making it more high pitched for a few seconds -- teh vacuum also starts shaking a bit -- and then it gets sucked up with some particles, a slight fov pop, and a delicious pop noise. also make sure the javelin actually has an animation for winding up, and make it fade after it landss". This supersedes the earlier "no visible wind ... whirlwind" and "no spiralling" vacuum notes: the swirl is now asked for. What was built is in PROJECT_STATE.

## November 24 — vacuum and javelin: polish, fun and impact

"the vacuum and javelin placer need to be a LOT more polished. javelin should actually have an animation wind up etc, some fov work, and a much better arc, arrivial and finish. vacuum needs even more work. the vacuum effect itself is very sloppy, and shoul only look forward, not up and down. it should have a nice looping sound, and not randomly pause. its behavior needs to be reworked quite a bit as it is NOT fun to use currently. overall these tools need much mroe FUN and impact". What was built is in PROJECT_STATE (Nov 24, vacuum and javelin rework). Not yet judged by the owner in Play.

## November 23 — rock shadows, a little darker, a sunset sky; test: no outline or wash on mined rock

"do rock shaders, and fix top layer walls", then "no teh layers thing is actually fine nvm. just shadows and make the world overall a little darker, sunset skybox", then "also test removing the outline and wash of rocks being mined". ("shaders" was read as shadows: it answered the note that rock casts none.) The top layer's walls stay as they are. The outline and wash removal is a test.

## November 23 — centre out, a little force on the rubble, pastel layers under the dark lighting

"make drones work from the center out from the hole. also have some force applied to broken rocks, just not nearly as much. also make teh rock layers more pastel like that reference you found, while keeping lighting dark". The reference is `docs/review/media/pastel-dim/pit.png`. The lighting was not touched.

## November 23 — visibility: every hole a pit, the Nov 22 debris back, depth you can see

"hmm. the main issue is its just too hard ot see what is happening, and ores dotn feel rare. figure out visibility. its just hard to see that you are mining. one idea is to make sure every hole is a hole, so the top layer is the wides, and the bottom is the least wide so there are no outcrops and it looks like a pit. other than that, you have ot figure out how to tune rock bits and highlights so it is clear what the heck is happening when drones mines". Then, on a frame of `docs/review/media/dig-nested-stages-gems.mp4` (the Nov 22 12:45 build, `578ded8`): "whoa. that old picture you pulled up had much better debris. get that debrris treatment vibe back. where the rocks did not go flying, they were the same color, etc. the main issue i found is depth. it is REALLY hard to see depth".

This supersedes the Nov 22-23 debris direction (thrown further, aimed throws, hinged halves and chain hops, dark scorched rubble, high-flying chips): rubble does not fly and keeps the rock's colour. Earlier the same evening, on the loop itself: "nah still no. these are really not adressign teh issue of what th eplayer is looking for. ores? rock? jumping on ores, auto ores. trying to automate. what what what". That question is still open; "ore is the part for your next drone" was proposed and not answered.

## November 23 — 4 layers, rarer gems, far less clutter; a chill game, not a Bee Swarm copy

"ok make it 4 layers. teh issue is the game is FAR too cluttered rn. first of all make gems rarer, then figure out how to make the game fun. research the gameloops of similar games like beeswarm sim". While that was being built: "yeah i dont want to copy beeswarm", then "help me brainstorm other ideas. this is a more chill game,. so it should not be running to collect tokesn".

So: the dig is 4 layers; gems are rarer; clutter is the main complaint. The game is chill: nothing the player must run to before it disappears, and no Bee Swarm mechanics (ability tokens, stacking buffs). The loop itself is still open and being brainstormed with the owner; do not build a new core mechanic without their pick.

## November 23 — mark a rectangle plot, the crew digs it all out; better drones hit much harder (test)

"hmmm. also mining gameplay is not satisfying in the grand scheme of things. try the player chooses a rectnagle plot and the drones just dig the whole thing out. to test this make different drones do MUCH more damage. better drones should not just be cosmetic". Then: "and by choose a rectnagle plot i still mean in the open world, and you press a button to mark the surrounding area with a rectnagle".

So: in the open dig field, one button marks a rectangle around where you stand, and the drones dig that whole rectangle out. This replaces "the crew digs within 16 studs of you" and the tap that moved the crater. The power differences are a test, not final numbers.

## November 23 — the game itself must be fun; ore opened by drones, not by jumping

"figure out how to make this game's mining fun. currently pickign up rocks is lame, jumping streaks dotn do anything, and you just stand around trying not to get flashbanged. the idea here is novel, it is a cool game. but it currentl yis carried by effects. teh game itslef needs to be fun". Then: "also rock ores appear lazily, and opening them is sort of anithetical to the whole drone automation idea. really keep working. i need this game to be great, not good".

This supersedes "gems only by jumping" (Nov 22) and "the jump-to-open gems stay" (Nov 23, earlier). What was built for it is in PROJECT_STATE; the design reasoning and what is still a hypothesis are in [MINING_SATISFACTION](MINING_SATISFACTION.md). Not yet judged by the owner in Play.

## November 23 — two layers; no falling through, just ground underneath

"2 layers now, and make it so you dont fall through, its just the ground". The test field has 2 rock layers; under the last layer is solid ground that looks like the surface ground and is never dug.

## November 23 — three rock layers (test)

"also add just 3 layers of rock for testing purposes". The dig field has 3 layers of the usual thickness (about 14.7 studs deep) until the owner asks for the full 9 again.

## November 23 — rock-breaking lights back

"also get the lights around breaking rocks back". The toned-down break lights (`b92d88a`) are reverted to their earlier brightness and range.

## November 23 — wider cells; camera zoom-out capped

"make every single voronoi cell break bigger in width so its easier to navigate. also cap the camera zoom out in game at a reasonable amount".

## November 23 — quieter rock-breaking light

"tone down the lighting effects of rock breaking. make most effects smaller in radius and less max brigtness".

## November 23 — a test toward the old rocks: one cell, no raise, higher hover, shrinking beams

"there is still somethign compelling about hte old rocks....... to test, make it so that lal the starter laser drones only break one cell at a time, remove the visual cell raise, make them hover higher above the rocks, and finnaly, make it so their beams shrink in width when they are done".

## November 23 — no lag before the rubble; any pause is the full freeze; frantic radial jitter

"there is still some lag between the rock breaking and the rocks flying out. if it is an intentional pause, make sure it is the client side freeze and it freezes everything. also make the rock jittering under the laser animation get more frantic as it gets closer to BREAKING, not just the next stage, and make it more frantic, and also somewhat radial".

## November 23 — raise only while mined; rubble thrown better; ores reworked

After trying the raised targets: "the raise should only happen during mining, same with the full highlight, which should also be toned down. also teh rubble is a regression. it should be thrown better. finnaly, ores should be completeley reworked in how they look, and how they appear. currently they just, appear".

## November 23 — readable digging: raised targets, every cell splits, chain reactions, bigger cells

"the old mining was a LOT more visible ... there were ores that were lasered, then broke, and then the crystal popped out. currently the sandbox gameplay is so hard ot see what is going on, and unclear what is being broken". Asked to choose between crystals in the field and a raised highlighted cell, the owner chose the **raised highlighted cell**. Then: "i really like the debris, but do rework it so that it actually goes further, makes use of physics and forces, and is often animated intentionally and does not just appear for no reason. also perhaps consider making each cell have a nice split animation, and for drones that mine multipel cells (while it still has the deepening crater) the end result could be a chain reaction where each cell opens one by one from the beam cell so that there can actually be a split! also make evvvvvvvvery cell bigger and deeper so the map is more navigatible". Keep the amount of debris. The jump-to-open gems stay; they exist so the player is not just standing around and has agency when opening ores. The target outline is now in the drone's color (supersedes the Nov 22 rock-colored outline).

## November 23 — flat map: shops in the middle, eight plots, a flat expanse

"shops in the middle, then the expanse there should be no elevation really anywhere", with "8 player plots where you can expand" around the hub; plots grow outward, and "the entire map is now a dig cube. this will require some optimization and only spawning chunks when they are needed". Direction discussed: a circular map, the shared field around the plots is effectively infinite and anyone can mine it, and a personal plot is a major upgrade. Built so far: the flat map and the ring (see PROJECT_STATE). Not built yet: the chunked whole-map dig field and any plot gameplay.

## November 22 — see what you are mining; keep the depth gradient

"some blackening is still needed. its impossible to see what you are mining" and "also make sure the color gradient as you dig still exists". The piece being cut darkens as soon as cutting starts and deepens with the work (never black); the top-to-bottom color ramp stays.

## November 22 — the first pastel sky back; blackening and layer contrast back

"its probably the skybox i dragged in" and "also, there should still be blackening of rock and color differences between layers!" The dragged sky (SkyboxUp 18703232671) is archived to `ServerStorage.OwnerSkyArchive.DraggedSky_20261122` in shared Studio and `Lighting.ToyWorldSky` (Roblox default blue sky, sun 14, no stars or moon) is back, as in the canonical file. Striker cells darken about halfway toward charcoal while cut (never black, no split), rubble near the hit is scorched, and every other layer is a band 14% darker and a touch warmer (`DigCube.LAYER_BAND`).

## November 23 — Sunset lighting brighter, and the default

"i like the dark lighting the most, but it is too dark. keep it dim and moody with emphasis on lights, but not that dark". Sunset (`FunFX.LIGHTS[2]`) is now sun x.92, ambient x.52, outdoor x.5, haze x.55, diffuse x.68, clock 17.35, shadow .18, saturation −.13, contrast .1 (was x.78/x.36/x.34/x.45/x.55, 17.7). Every player starts on Sunset; the switch still cycles to Pastel day and Shadow day.

## November 23 — rubble: timed + velocity mix; the old dark scorched rubble back

"also get a mix between the two rock debris systems, the timed one and the velocity one" and "get the old blackening from a while ago back" (chosen: the dark scorched rubble). Loose rubble keeps tumbling and starts shrinking at whichever comes first: it slows under 3 studs/s (from 0.3 s), or its turn in the timed pile clear (from 1.15 s, lowest first, one every 0.07 s); 2.8 s at the latest; shrink 0.42 s. Rubble darkness cap back to .9 (was .5): Striker rubble dark .06–.2, near .6, cap .85; Ramiel's charred (dark .7–.8 toward (12,6,10)). The piece being mined is unchanged.

## November 23 — lighting switch beside the dig field (three presets)

"keep the current lighting saved. make a button right next to the field to cycle through different lighting settings. have there also be the old darker sunset lighting, and a more realistic shadow based darker day one. so three i can choose between". A lamp post just past the dig launch pad cycles `FunFX.LIGHTS` (prompt L / gamepad Y, or click the lamp): 1 Pastel day (the current first-pastel look, default, unchanged), 2 Sunset (the `ff69838` darkening, clock 17.7), 3 Shadow day (clock 15.3, full sun over low fill, crisp shadows, less haze). Client-local, per player, not remembered between sessions.

## November 22 — the FIRST pastel look back (blue sky, bright sun, washed colors)

"revert the FIRST instance of the pastel look. with the blue sky, bright sun, washed colors. get that one back, not the many different iterations, but the first one when i was happy with it and did not ask for changes for a while". That is the authored washed daylight (`6ff08f1`) under the light play grade from `53ebe40` (saturation −.16, contrast .03), unchanged from 11:52 to 19:27. The client darkening `Fun.DARKEN` (every later iteration) is removed; `Fun.colorPop` only adds that grade. This supersedes the earlier "revert the pastel colors and the blue sky" lighting note. Rock strata colors were not changed.

## November 22 — thinner dig layers; no black split from the laser drones

"overall teh map is getting really hard to navigate while digging! make it so that each layer is overall thinner. also sometiemes the laser drones STILL turn stuff completely black and cut it in half -> not good".

## November 22 — not every rock black; the split for select drones; smoother attacks

"not every rock should be black. and the splitting rock effect should only be for select drones. also all three of your attacks have issues with choppy effects". Earlier in the pass: "the elbows of the electric look bad"; "the lens flare of the star is bad, there already exist lens flares in the files of the game".

## November 22 — three new attacks from references (crescent slash, wandering star, living lightning)

Three reference images. "add these three as attacks, replacing old weaker ideas. the first one is a new novel idea. it attacks the rock with slashes at an angle. note the colors, the gaps in the arc, the gradient, and the particles on its edge. the second can replace an extraneous drone attack, it launches a meandering star with a feathery trail behind it, lens flare in tow. this stars impact can reuse one of the two effects currently just playing unused in the workplace, albeit toned down. finally, replace another extraneous drone with this lightning attack. this is objectively the trickiest in roblox because the lightning is NOT just a bunch of jagged purple beams. instead it seems alive, has angles yet is fluid, and ends in a cool electric shape". Follow-up: "for a feathered trail you can literally use a trail part with a feathered width curve".

## November 22 — revert the pastel colors and the blue sky

"also fully revert the pastel colors and the blue sky". Reverted `d74413c` (pastel rainbow strata and brighter midday pastel light): back to the cool lilac-to-slate strata and the dimmer early-afternoon light (`FunFX.DARKEN`: sun ×.72, haze ×.7, clock 14.2, exposure −.12).


## November 22 — no black rocks; rubble shrinks while it still tumbles

"some rocks are just straight black. that is not good. also the velocity based rock breaking looks kinda weird because of the delay between rocks stopping and then just shrinking. it would be nice if they somehow just keep tumbling a bit longer and maybe started shrinking BEFORE they came to a complete stop".


## November 22 — no floating regular cells

"make sure floating rocks/cells cannot exist. they look horrible and make map unreadable." Then: "no no no. sealed gem cells are fine"; "the OTHER regular cells are the issue".


## November 22 — no reaction while charging; Ramiel and Ballcaster thought through physically; ore combo

After `d2edc68`: "rocks can slowly break while select drones are charging". "ramiel should shoot debris and PARTICLES pretty far because it is a giant laser. the purple ball shooter should have purple particles on impact (for example debris could have large purple smoke that is super subtle like the rocks were burned) think about this more physically. also make the ores move on the animation fps restriction of the rock bits, and be a little more rare and shiny. also make it so that jumping on them sequentially gives you higher bounce and a tiny movement speed boost each time, along with more of the electricity and delay (your first crack in this sequence should have less effects -- more toned down than it currently is)". And: "the particles that cracking those rocks leaves should be a LOT smaller, more like dust".


## November 22 — rocks react the way the attack would; old Ramiel, Needler and gunner effects back

"rocks reaction to drones should make more sense! currently the default laser is good because i told you how to tune it. i want you to be able to generalize better. for example the breaker should seem very heavy! it should slowly float up, then get dropped with a lot of weight and a metallic sound causing an animated part shockwave. its final break should launch rocks much higher in the air and have different particles; it should have a different reaction than a constant laser that is slowly burning." And: "bring back old effects. for example ramiel's old chargeup was SOOO cool, along with its old animation. same with the needler, the old yellow gunner. do this step FIRST, then make the effects unique".

## November 22 — more fun, less clutter, drones that differ; then six drones, keep Ramiel, see-through rock

"make this game more fun and less visually cluttered! visual effects should be used to show things! not be overused. take videos and analyze everything and make sure it all looks good. chief complaint is all drones do the same progression of damage, and look the exact same, they just have different skins. also its not too fun the current game loop, and the lighting and textures are very ugly. it looked better in pastel, but that was too bright." Follow-ups: "only work on like 6 drones or less. all 14 is too much of an undertaking before all the game is ready"; "make sure rocks never block the camera when you are digging, they just become sorta transparent"; "keep ramiel for now".

## November 22 — gems only by jumping; a hit that feels great; darker map; less color

Make sure drones don't randomly break the ores: the player has to jump on them. When the player hits one: make the ore brighter, lightning extending out in 1–4 random directions extra long, longer god rays, overall feel really good. A crack noise AFTER the pause, pitched up to signify combos when jumping between rocks midair. Earlier in this pass: the map overall darker (keep the pastel look, but don't wash out the bright effects; drones and gems should pop); less color on the chunk effects (only the few segments nearest the beam colored); chunk effects stepped at about 8 fps; some particles (the circular ones) stay near the beam on big breaks; chunks jump and twist at each stage; break effects spread over many-cell breaks; rock effects as animations, not editable meshes.

## November 22 — rubble in sync with the break; one look per drone type; deforming rock

"lets work on rock breaking gameplay!" (1) There is still a delay between the rock bits spawning and the rock breaking event ("lag"). (2) Make each drone (type) visually different: they all look the same; remove the individual per-drone color so all drones of a type look exactly the same. (3) Cooler rock breaking effects using mesh animation: rework the rock mesh system so rocks do cool events (the rocks are very low poly). For the laser, a pulsing ripple from the origin; for other drone attacks, random points displaced at perfect angles so rock chunks pop out.

## November 22 — every drone digs its own way; the old 3D rectangles; no long wait before breaks; a pulse-laser drone

After `c03a747`: make gem arcs shorter; bring back the OLD 3D rectangle particles (the recent ones were wrong and too numerous); remove the long wait where the outline and rock pieces sit before breaking. Add the other drones to the game with unique particles and rock responses. Example: the purple ball shooter makes rocks darker, throws them higher, attacks one cell at a time and one-shots it, but only small cells. Each type has a base attack color with differing secondary colors. Work out how gem cells behave when drones crack differently sized pieces, keep mining clear and fun, and test several drones. Then, from a reference video (DoubleCats, "the secret of laser vfx"): implement it in a new laser drone.

## November 22 — floating layered rock, instant rubble, shorter pause, louder music

After `b382d33`, with a screenshot of the pit: there are weird floating rock formations that still have layers. The physics rocks should appear instantly and start with a little upward force to show they are displaced. The pause is too long for rock breaking; make it shorter. Make the background music a little louder ("there is probably an optimal value online").

## November 22 — the gem freeze still reads as a pause; rectangles back; smaller circles

After `aa36f3b`: "better, but it still feels like a pause". Make sure the crack sound is there at the start (choose louder crack sounds for gems). The pieces should frantically shake during the pause, with jagged, long electric beam particles coming out for a bit. Don't fade in the camera effects. Make sure the old lingering rectangle particles are back ("i dont see them"). Make most of the circle particles smaller.

## November 22 — terraced stages, darker rubble near the beam, a pause that reads as tension

After `d3f37c7` ("very good"): (1) for the stages, make sure previous stages are preserved so there is more depth; (2) rubble closest to the beam should be darker; (3) the rock pause feels good but can read as lag: research what to do visually with the pause so it reads as tension, not lag.

## November 22 — instant pause, no floating cells, pulsing outline, gem blast, shallower stages, rubble away from the beam

After `c4c2708`: no delay before the client pause on the gem break ("the client pause is the pause"). Gem cells can float, but regular cells must not. The rock mining outlines must pulse while being mined. Sealed gem cells need more glowy particles and a much better explosion with LOTS more particles, some that linger and some that go quick; reuse effects. Then: make each deeper stage cut a little more shallow, and when the rock breaks, make the little physics rocks point slightly away from where the beam was, so it is clear what cracked it.

## November 22 — sealed gem anticipation looks bad: tighter shiver, rays all around, jump to open, full-game pause

After `a77a01b`: the anticipation "looks REALLY bad right now". Pieces should have much less displacement but vibrate faster; god rays should come from all directions, shift, and be shorter; the gem arc much less tall; the player needs some vertical velocity, so you actually have to jump; and the opening must use the client-side full game pause, not just a pause of the rock breaking.

## November 22 — sealed gem cells you jump on; progressive holes back; no combo or gem text

After `3365b45`: bring back the stages with the progressive holes ("i kind of liked it") and the physics rubble of the previous pass. Remove all on-screen text for combos and gems. Gem opening: if a cell contains a gem, keep THAT cell without breaking it, split into its pieces, each wiggling a little with anticipation, with tiny glowing particles coming out and god-ray beams showing there is something cool inside. When the player jumps on it: a pause of some milliseconds, then it breaks and the gem flies out; the player is bounced straight up; the gem has a much higher arc and a longer, thicker trail.

## November 22 — lighter DOF, a stage is just a bigger cell, attached effects, old rectangles, bigger gems

After `cfae949` ("nice work"): (1) DOF is too much, tone it down; (2) with the stages of the Voronoi cell getting bigger, the outline of the previous cell is irrelevant to the next: no cutouts, just a cell getting bigger; (3) all effects firmly attached to the drone; (4) restore the old rectangle particles, the new ones are worse; (5) gems overall bigger and brighter.

## November 22 — dimmer lights, rubble only at the end, centered drones, rock-colored outline, gems that shine

After `ed8ee05`: (1) lights "like a flashbang", much less max brightness; (2) the physics rock debris should ONLY appear after the final cut, the stages before are just the cell outline expanding; (3) drones sometimes dig cells not right under them: a drone chooses its FINAL large cell first, hovers above it and its laser goes there, and the small cells emerge from the laser center, so it is all centered; (4) the mining outline in the rock's color, not the drone's; (5) dropped crystals need MUCH more: particles and effects for the break, the arc, the glow, emissions. Now that everything is colored, ores need to look nicer.

## November 22 — mining is visually confusing: simpler, make the important things pop

"boy o BOY is this game visualy confusing. when mining its impossible to tell what is going on, what the player is doing, too many extraneous effects when breaking rock etc. lets make this simpler, and make the important things POP. make better use of lighting and and glows and stuff". This names the break effects, so it overrides the November 19 "do not strip the effects" rule for the layers removed in `ed8ee05` (see [VFX instructions](VFX_INSTRUCTIONS.md)). It also overrides "no Neon in dig effects" for the short break flash of your own breaks and gems.

## November 19 — Dig Cube breaks must carry the old break over

"Make sure breaks carry over almost all effects of the old system, ESPECIALLY the cocktail of particle effects and frame pauses when breaking rocks." The field rock break (sounds, combo, camera hit, sparks, ring, particle burst, tumbling pieces, pop, and the frame hold before it) is the standard for every break in the Dig Cube.

## November 19 — do not strip the effects: "most effects are missing dude. bad"

After the cracking rework removed most Dig Cube effects, the owner rejected it. Breaking must keep its burst, sparks, shock ring, chips, beam contact feedback and glow. What the owner disliked earlier was noise, low-quality particles, glare, blur and jagged drawn lines, not the presence of effects. Keep the piece-by-piece breaking and the shards; remove an effect only when the owner names it.

## November 19 — rework the cracking: it must move in chunks; far less noise, brightness and blur

The owner hates the black spreading crack "because it is constant (should move out in chunks) like the old rock fields"; none of it is satisfying. The game is "far too cluttered", the indicators "suck", breaking is not satisfying and the particles are "really really bad". Then: it is **too bright**, the **effects are shrouded**, there is "too much noise and not enough good quality of particles and lighting", **tone down blur**, and **jagged edges (mainly the cracks, circles and effects) look bad**. The owner approved this plan ("Build all of it"):

- A chunk breaks off in **real pieces at damage steps** (nothing moves between steps), not along a drawn line. No crack lines, no target circle, no neon rods.
- The **shards are the break**: pieces of the actual rock pop out and fly to the bag. One hit and one sound for plain rock; the hold-then-reveal only when a gem is inside.
- **Far fewer particles**, small and sharp (circle discs stay). Text only for gems and treasure.
- **Less glare**: no Neon in dig effects, dimmer pit lamp, muted rock, less haze, saturation and bloom.
- Still open: an audit of the HUD and the rest of the screen for clutter.

## November 19 — make it more fun; focus on satisfying cracking

"Make it more fun", then: **focus on making rock cracking satisfying and reworking the growing cracks.**

## November 19 — back to Voronoi chunks, sized per drone; ore arcs

Owner: "nah" to the shape cutters. Go back to a **Voronoi system**: each drone takes out **a single chunk, marked as such**. Keep it flexible: **some drones start with tiny chunks, others larger ones, so they collect more rock**. **Give ores their arc back.**

## November 19 — perfect shapes, no jagged leftovers

Still too jagged: **spheres should cut out a perfect sphere**, and most cuts left **a bunch of extraneous little edges**. The owner suggested using the **negate feature of parts** (done with runtime CSG, `SubtractAsync`).

## November 19 — readable, navigable digging that stays fun

The owner: make everything **more readable and navigable**; too many edges and facets make it **really hard to see what is happening**. Then make sure it is **still fun**. Also requested: **give the player a drone with different attacks** (done: the first starter drone rotates through every cut).

## November 18 — the rock must support any kind of cut

Make the Dig Cube ready for **all sorts of manipulation**: drones that take out **circular chunks**, others that take out **straight rectangles**, "on and on"; support **Voronoi and other tessellations**. Also: **too much flash when opening rocks**, and the **weird edges** on the rocks have to go.

## November 18 — dig cube readability and reused effects

The owner found the 3D facets confusing and everything hard to see; after flat per-rock colors they approved ("oh yess"). For the mining outline, **reuse the pulsing outline from the field rocks**, and **reuse many particle effects from the old loop**.

## November 18 — dig cube: back to one cell per cut, 3D cells, gradient

After the seamless/chunk version: the owner preferred **one cell per cut with bigger cells**; asked to **rework the edge cracks**, make the **break debris look better** (the split was hard to see), give the rock a **top-to-bottom color gradient** so depth reads, and **try 3D Voronoi cells** (not 2D prisms) for more freedom, such as bigger explosions.

## November 18 — the dig cube's mining look

The owner loved the Dig Cube ("a stroke of genius", "excellent gameplay") and directed the look: **no wiggling until the very end of a rock's life; no visible cracks from the start**; cracks should **form along the Voronoi edges as a drone mines**, so you can see the damage about to happen. **Drone upgrades include bigger cells**, computed in real time; starting cuts a tad smaller than the prototype. Instead of pieces flying everywhere, **still cut it into halves** so the particles show, then a **large pause and something more significant than a regular rock** (the gamble).

## November 18 — try digging down into one huge cube

After rejecting several whole-world concepts, the owner asked to try digging down: a **huge cube** on the flat plane, cut by a tessellation (not cubes; Voronoi or better) whose cell size can scale for small and big cuts, with **different parts to break (ores)**. Digging must not drill holes or go layer by layer: drones need a way to choose spots that looks organic. The owner's insight is that the satisfying breaks become pieces of a larger mass, so stone needs no placeholder drops; you might get a gem instead. Routine saves only; no release requested.

## November 18 — stop watching paint dry: run and collect

The owner says players just click and watch. Breaking a rock is super satisfying and the gem chance looks cool, but unlike Bee Swarm Simulator, where you run around and collect things, here you watch. From the proposed plan (crew mines around the player, run through the loot, tokens, shared field events) the owner chose **part 2, run through the loot**, first. Routine saves only; no release requested.

## November 18 — not candyland: fewer colors, bigger world, a buff you can see, keep the mineral stands

After playing the Toy World build the owner said the game seems tiny and reads like candyland with too many colors, the ability "buff" (Overdrive, a hidden damage multiplier) sucks, and the glowing mineral display stands must not be removed. Keep the map simple and abstract but with a restrained palette and a sense of scale; abilities must be visible actions. Routine saves only; no release requested.

## November 18 — make the simple loop fun; Toy World map

After a game-loop discussion the owner set this goal: make the loop work, look good and function well, keep it simple, and make it fun. Remake the map colorful and simple with no extraneous assets, preferring abstract shapes done artistically; shops can be rectangles, obelisks and other simple shapes; use particles to explain things. Routine saves only; no release requested.

- **What the owner likes:** rock breaking is phenomenal; ores look great and are a great drop.
- **What is wrong:** the loop is mostly watching (Mindustry is fun to watch because you made the decisions); selling is horrible; the game has an identity crisis between the large field and the square fields.
- **Hard constraints:** it HAS to work in multiplayer in a shared world. Field rarity keeps pros from going back and taking beginners' resources. It HAS to work on mobile with super simple controls. The target age is young.
- **No player building.** Pressing individual rocks is a good start; the owner likes **abilities that differ by drone type**.
- **Do not work on pricing or upgrades yet.**

## November 18 — game direction: mining feel first, automation that brings the work to you, a clean view

The owner rejected the three-click geode opening. After a design discussion they set the direction below and asked for all of it ("do everything"). Routine saves only; no release requested.

- **Mining feel is the most important thing.** The owner loves watching rocks explode with screenshake and effects, the feeling of automating away work, and seeing cool things unearthed. They also love the RTS/automation feel of Mindustry.
- **Automation brings more mining to the player; it never sends the mining away.** The player stays where the breaks happen. Automate chores (collecting, selling, recharging, choosing the next rock), never the spectacle. Progression should make the storm of breaks around the player bigger (multi-break combos, later chain reactions).
- **Player engagement comes from commands, not chores.** Walking onto a field puts the crew to work there. A geode is opened by calling a swarm strike (walk up to it or click it once); the drones charge and blast it open in front of the player. Rare geodes should stay the player's moment even after automation.
- **Clean view.** The owner finds the screen cluttered and ugly: giant white drones, scenery that looks like mineable rocks, outlines and glows on everything, a double field border and a broken-looking HUD. Fix these; keep floating text only for payoffs.
- Still open for later discussion: making rare finds change what the player can do (for example gems as drone cores), one currency, and an explicit automation ladder.

## November 18 — satisfying gems, no E to open geodes, a simpler Roblox loop with luck

The owner asks to make the game more satisfying and fun, make gems very satisfying, and rework the weird "press E to open the crystal" interaction. They add that this includes making the game loop a lot better: simpler, befitting a Roblox game, including gambling, and fun. Gambling here is interpreted as earned in-game luck (loot tiers, lucky rolls) — no Robux or paid random items, per the standing rule. Routine saves only; no release requested.

## November 18 — make the game more fun, colorful and less flat

The owner says the game is not much fun yet. Polish effects, fix bugs, and make it more colorful and less flat while keeping it very simple. Use particle effects. This supersedes the plain gray cube look for the flat-field fleet; cubes stay cubes. Routine saves only; no release requested.

## November 18 — counter sale shows the rocks, modifiers and a large total

The owner calls the current sale terrible. Show the physical rocks, the effect of their modifiers and large text with the sale amount, using good UI practice and taste. One press at SELL ORE remains the action. Routine shared Edit and canonical saves apply; no player release requested.

## November 17 — raise drones and fill the squares organically

Raise the cube drone flight. Fill the small test squares evenly without rows or large empty patches. Repair visible glitches while keeping both mining areas and the square-field controls. Routine shared Edit and canonical saves apply.

## November 17 — keep both mining areas

Restore the original Crystal Run on its side of spawn and keep the flat test fields on the opposite side. Make the square fields smaller and fill them evenly with rocks. Mine with straight-down beams and hide battery UI in the square fields. This supersedes the instruction to remove the original mining fields. Routine shared Edit and canonical saves apply.

## November 17 — flat field and four laser drone test

Replace the old active terrain and 3D quarry with spaced, flat square rock fields on the opposite side of spawn. A single click commands the whole field. Start fresh players with four laser miners, use larger plain gray cubes, and keep coordinated flock flight on a low shared plane. Let beams narrow before retiring and let existing particles finish after emission stops. Routine shared Edit and canonical saves apply.

## November 17 — reject the backpack appraisal screen

The owner rejected the previous trade-in redesign. The replacement returns to one action at SELL ORE and uses one physical counter payoff with a brief, non-interactive receipt. The prior request to restore two-piece rock openings still applies. No player release requested.

## November 17 — rework selling and restore rock splits

Replace the counter appraisal sequence completely. Restore the old two-piece rock split at the opening beat. This supersedes the earlier removal of the two-piece release for ordinary stone and sealed geodes. Routine shared Edit and canonical saves apply.

## November 16 — full drop arcs, smaller aimed prompts and honest drone status

The owner rejects the shallow/immediate stone drop, current stone-opening treatment, smooth geode appearance, large proximity-selected E prompt and misleading spinners. Every drop needs an arc. Replace the hinged stone/geode look, make the smaller prompt follow the intended aimed object, use spinners only while drones actually think and pause/float, and show batteries whenever drones are inside the accepted plot. Diagnose repeated down/up/down travel instead of treating it as intentional animation. The owner ended their Play session to permit the shared Edit install. Routine saves only; no publication.

## November 16 — simplify the selling presentation completely

In the concurrent selling chat, the owner rejects the sale UI and authorizes a full redesign around actual rocks, individual payouts, totals and modifier effects, with simple color/motion and no added clutter. Integrate that chat's stable SaleView/SaleLedger work with this same canonical game. No publication requested.

## November 16 — finish mining, leave sealed discoveries; contextual interactions

The owner approves separating geodes from mining: drones completely break ordinary rocks and drop stone, occasionally leaving a sealed geode as a separate discovery. Remove the continuous-field geode power trial, reset and partially finished gem targets. The mystery and reveal wait for the player's interaction; carriers must not take the sealed reward. Improve E interaction UI substantially: put the button above its actual target, highlight that object, and emit white selection particles when interacting. Routine shared Edit/canonical saves only; no publication requested.

## November 16 — repair geode focus and opening

The owner reports that geodes do not work because the drones do not focus together. Fix the real click-to-crew flow and make the power challenge achievable by a sufficient crew. Travel and warmup must not turn sufficient mining power into an accidental failed attempt. Preserve the intended insufficient-power recoil, field gems and player-controlled E opening. Routine shared Edit/canonical saves apply; no publication was requested.

## November 16 — geodes, focused mining, and player-opened gems

Add occasional circular geodes, slightly offset from the normal stone color in their field. They take substantially longer to mine and keep their size while a hinged crack opens farther. Leak small amounts of every part of the existing rock-break particle cocktail. After the first crack, insufficient sustained mining power must snap the shell shut with particles, camera feedback and distinct audio. Let players click a rock inside their accepted plot to direct the mining crew onto it. Near depletion, gems and geodes must wait in a visibly cracked, strongly glowing and humming state until the player presses **E** nearby. Opening a geode has a longer anticipation, heavier shake, distinct sounds and a bunch of that field's gems. Ordinary stone continues to break automatically. This request authorizes implementation and routine saves, not publication.

## November 16 — reject the receipt-panel layout; make the sale understandable

The owner rejects v365 as worse and clarifies that the UI layout itself is confusing. Show the rocks themselves, what each is worth, totals and modifiers. They still somewhat like the adding-up receipts but authorize choosing the best overall solution. Do not interpret structural checks as evidence that selling feels good. Prioritize a coherent layout and clear object-to-value relationships over adding more labels or delay.

## November 16 — reject the flat, ambiguous ore sale

Keep the addition system, but replace the single shared bar with separate readable currency calculations. Make it clear which ore is being sold. Research both clarity and satisfaction: stronger text impact, coherent sounds, useful pauses, screen shake, lingering particles and velocity-based motion. This supersedes the earlier removal of all item/currency labels where that made the sale ambiguous. Routine shared Edit/canonical saves apply; this request does not ask for another publication.

## November 16 — sale arithmetic and a starter backpack

Put the ore in a loose cluster on the left. Give the rocks more size, a visible glow, and the same cut, tint, outline and particles as their field drops. On the right, show stacked numbers, a line and the totals underneath. Drop the headings, labels, cards and borders. For each modifier, briefly show a tilted name with a larger multiplier below it. Apply the bonus before posting the addend. Keep the totals open until **E**. Give new players a backpack of randomized rocks and modifiers. Publish the completed change to DRONEREVOLUTION.

## November 15 — larger payouts and slower sale pacing

The owner likes the currency animation but reports that the entire sale is too fast, the text is too small, and the result still lacks impact. Research how to make the sale more satisfying. Give the boosts time to read and feel while keeping the individual rock break quick.

## November 15 — colored sale amounts and weighted currency tokens

Show how much each rock sold for in lingering colored text, with green money and material-colored dust. Give money and dust different token shapes. Tokens burst out quickly, slow as they drift, and carry their motion into the pull toward their counters. Pull money first and gather dust in waves, with a little variation between tokens. Play an arrival sound and increase the displayed balance as each token lands.

## November 15 — one sale break at a time

Break the rocks in order, one at a time. Keep each break animation fast and let the particles linger. Reuse the particle system from a gem reveal.

## November 15 — preview and confirm the sale, recognizable gem rewards

Show the backpack contents before selling. Fill the screen with substantially larger rocks. Offer **E to sell** from that view. After confirmation, give the sale a short pause, screen shake, particles and sounds. Let each reward linger near its rock before flying to its counter.

Ordinary rocks can take a small arc. Restore the stronger particles and effects when a rare gem drops, and give it a distinct sound. Ballcaster, the purple shooter, needs audible charge and release cues and a separate impact.

## November 15 — occasional field and sell-route music

Use the six ambient tracks from Downloads as background music. Give the
mining fields reserved songs that can start after sustained work, and give
frequent sell trips their own song. Keep stretches of silence and let the
current song finish when the player leaves or changes activities.

## November 15 — Downloads rock and weapon WAVs

Split artninja's rock impact/crash recording into distinct breaks, sort the cuts
by volume and duration, and randomly select an appropriate pool for regular
rock sizes. Use either identical Elementus low-mid file for laser startup,
the distorted spaceship for the purple Ballcaster, and layer the synthesized
explosion and cinematic boom over Ramiel's existing sound and Orbital. The
owner confirms all files inside this project folder are approved for uploads.

## November 15 — selling cascade, field rocks, and material rewards

Selling should briefly soften the real-world background while the player's ore rises into a grid in front of the camera. Sort by rock/mineral type, with ordinary stone at the top left and the highest available crystal at the bottom right. Sell individual pieces in a very fast reading-order cascade, using a short screen shake and particles at each piece. Money icons must fly from that piece's screen position into the actual money counter at the top left.

Each sold item also pays its own material: stone from rocks, ruby shards from rubies, diamond dust from diamonds, and corresponding materials for other minerals. Animate these into counters beneath money, then fade the material rows to avoid clutter. Ordinary field rocks become the common drop and crystals become rarer. Ordinary rocks appear immediately without a launch or waiting beat. Better-field rocks pay more money and have visibly distinct shades and outlines. They also pay a small amount of their field's material, about 4–10% of the corresponding actual crystal reward. Crystals must pay much more money than rocks.

## November 15 — battery tells the drone's story

Keep the battery as the only indicator throughout gun windup and firing, including Ballcaster. Flash a red lightning bolt when a drone flies to charge. Draw a fixed amount of power in each rectangular segment and animate gains and losses in the style of the Overwatch health bar. When the Compactor merges, show its battery draining. Give it two merges on a full starting battery before it has to recharge. Keep a single indicator per drone so power explains the waits it actually causes.

## November 15 — rendered pickup outline and two visible grapples

The pickup highlight must visibly outline the rock in play. Show only one indicator at a time. Display battery only while mining, and remove the spinner background. The Compactor must cast a separate grapple for each rock and use screen shake. Reserve its pair while it thinks, favor the larger matching rocks, and have Emptiers choose smaller rocks first.

## November 15 — Compactor reliability, battery bars, and pickup highlight

The Compactor did nothing in the owner's Play session. Give it a reliable opportunity to find matching loose rocks before Emptiers take them. Guns use the same real battery display as laser drones. Use thick rectangular bars and square spinner elements. Show the spinner during useful work transitions, including Recall. Put a visible Roblox Highlight on the exact loose rock offered for pickup.

## November 15 — plot, mining crew, and Compactor polish

Keep the selected plot floor whitish and put color on the edges. The yellow Needler should shoot about four times as often for the same sustained damage; keep the other guns distinct. Highlight the loose rock offered for pickup and show its larger modifier pills only while highlighted. Modified drops never blink or expire during the run.

The Compactor should fly to open space, mark two visible loose rocks of the same size, reel them in with two grapples, then eject a single larger rock in an arc with the existing particle treatment. Prefer a larger matching pair when there is one. Its size progression is ordinary → Big → Massive → Titan. Add useful indicators above the drones: a battery bar for lasers, merge progress and a spinning wheel for the Compactor, and a short staggered thinking wheel for new plot orders. Place workers on a shared rock according to the drones actually there to mine it; reservations in flight should leave no gaps.

## November 15 — direct reel

Remove the slack and ground drag. The Emptier should lift the rock into the cradle as soon as it grabs it.

## November 15 — cable slack and E interactions

Start the winch as soon as the Emptier grabs the rock. The cable begins loose, and taking up the slack should create the ground drag before the shortening cable lifts the rock.

Clicking on a bed positions or moves the plot preview. Confirm it with E and show the active action at the bottom of the screen. Players also press E to pick up reachable loose rocks.

## November 15 — natural gaps and giant outcrops

Keep the clustered rock direction. Break up the single wide, winding corridor so players find several smaller ways through the rocks and the beds look organic. Make the mineable clusters bigger and sharper. Add giant unmineable rock formations between the beds.

## November 15 — highest-health reinforcements and a two-second ground pull

When helping on an occupied rock, drones choose the eligible rock with the most health left. The first workers still take weaker unclaimed rocks first, and helpers still join after the staggered delay.

The Emptier should keep its momentum from the pickup turn into the flight to the counter. After the grab, drag the rock on the ground for two full seconds before winching it into the cradle.

## November 15 — ground-only selection and delayed teamwork

Remove the custom selection cursor and the rising walls with their particles. Keep the two-click selection, expanding preview, rock highlights, confirmation wash, and full confirmed footprint.

Drones still seek weaker rocks first. When every available rock already has a worker, idle drones can join cuts after a few seconds. This applies while multiple rocks remain, including a crew of ten working three high-health rocks.

## November 15 — two-click selection and last-rock teamwork

Before selecting, the pointer controls a small plus that eases between stud-grid cells. The first click anchors an expanding square and highlights the rocks inside it. The second click confirms the area, opens the walls with edge particles, and brightens the rocks as the temporary wash fades. The confirmed footprint keeps a fill over its entire base.

Drones choose the weakest available rock first by remaining health. They work separate rocks while more than one is standing inside the selection and can share the last one with their own crew. A replacement rock growing inside the footprint ends that shared assignment.

## November 14 — varied stone poses, shorter walls, and guns overhead

Give both mineable rocks and loose ore more orientation variety. Cut the selection wall height by about one third. Smooth the Emptier's grapple and make seating feel like a solid catch, with small crystal-colored particles that linger. Restore Needler and Ballcaster to the regular Studio starter crew. Mount their guns underneath so they fire downward. This supersedes the earlier Studio-only exclusion of the starter guns.

## November 14 — reliable field placement and pickup; outline and wall feedback

Fix intermittent field selection and loose ore pickup. The cursor follows a thin outline while the full set of walls stays on the accepted area. On a click, briefly flash the floor and the rocks within the new area white. Outline every actively mined rock. Walls always have a visible minimum brightness: appear at full flash intensity, hold, then fade linearly to that minimum. The rise should hit quickly and throw lingering particles along the edges. This supersedes the previous hover fill and the close camera wall cutoff.

## November 14 — continuous grappling sweep

The courier's climb and turn should read as a single arc. Use a physical Roblox rope for the grappling hook and reel the grabbed rock in while the courier keeps flying.

## November 14 — one sweep through the pickup and a wide return

Make the descent, moving grab, and climb one continuous motion. The courier should carry through the pickup and turn back in a wide arc. Smaller drones should respond faster and fly lower while following the player.

## November 14 — descent first, fly-through grabs, and laser test crew

Drones leaving formation should lose height before curving across to their job. Emptiers should swoop through the pickup and close their claw while moving, with momentum making the claw and rock swing. The regular Studio starter crew should have lasers and utility drones only; omit the starter guns for testing.

## November 14 — nearby ring joins and a plot-edge queue

The calmer flight is approved. Make room in the formation only when a returning drone reaches within ten studs of the ring. Line up drones waiting at a plot just outside one edge, with carriers grouped in the same line.

## November 14 — reject frantic swarm; coordinated, heavy flight

The owner rejects the first swarm pass as constantly jostling, circling and rabid, including in flight. Make the whole movement system coordinated and robotic while organic and smooth. Use nearby available ring positions, letting neighbors yield, rather than fixed drone-to-slot assignments that force crossing. Increase weight and separation. Fix flight and arrivals as well as resting formation.

## November 14 — physical swarm flight and solid rocks

Drones should ease into a ring when the player stands still. While following a moving player, break the visible formation: let drones spread into different heights and speeds, move through a loose swarm and steer around each other. Make gun recoil push the drone itself so it has to correct its flight. Carriers should feel heavier and move slower with a crystal. Players should collide with field rocks.

## November 14 — reliable field selection, one-ore sellers and clearer drone movement

Fix clicks that fail to place a new mining area and keep the accepted square outlined. Show aiming with a fill, then brighten it immediately on click and fade the flash quickly. Raise idle and attacking drones, and pulse the outline of rocks taking attacks. Make loose ore reliably collectible. A seller should hold one ore and go sell it. When a drone retrieves a rock, it should arrive above it, draw a dotted beam down, descend for the grab and climb back up.

## November 14 — wider mining beds, stout rocks and higher idle drones

Double the width of all five active Crystal Run beds. Widen field rocks, make them shorter and more stout, and have drones hover higher while idle. The goal is more open space in the field. Drones still descend for their usual work.

## November 14 — rejected compact finishes and polygon Diamond

The owner rejected revision e113a17/3830888 with screenshots: the compact versions do not look like the originals, particularly Ruby's faint body and missing white inclusions; Diamond looks horrible. Compact variants must inherit their original mineral's appearance, changing only the cut. The hollow, flat rainbow-triangle Diamond is rejected and must not be restored as an approved direction.

## November 14 — broader Diamond, stronger gradients and a second cut row

The owner reports Diamond rendering problems and a painted appearance. Use the broad, low-face-count crystals at the top of the newly supplied photograph as the direction; avoid the many small facets of its lower crystals. The follow-up asks for MORE gradients across all five displayed gems and a second row behind the original, using one compact faceted shape from the second image. Keep the existing distinct shapes as well. The second row is a comparison set, not a replacement for the production mineral silhouettes or progression. These latest requests supersede earlier requests to freeze Amber's gradient and to shuffle Diamond textures.

## November 14 — restore layered Diamond; angle-driven refraction and clearer dark zones

The owner rejected the smooth/opaque-inner revision as painted on and prefers the earlier layered spectral appearance. Restore that depth. Try shuffling the refraction textures as the gem rotates or the player changes viewing angle, and make uncolored/dark regions more transparent instead of fully black. Preserve approved Amber. This supersedes the opaque-inner solution below.

## November 14 — preserve spectral Diamond; smooth texture and stop flicker

The owner strongly approves the dark rainbow direction. Refine it without another redesign: reduce the mottled/mold-like texture and fix flickering white edges and the inner diamond. Keep the bright spectral depth and approved Amber.

## November 14 — dark crystal with bright internal rainbow refractions

The owner rejected the pale Diamond as looking like plastic or ordinary glass. The newest two references supersede the uniformly light pastel direction: use a dark crystal body, sharply contrasting highlights and saturated rainbow refractions inside it to give depth. Preserve approved Amber. Dark reflective faces are desired; dull muddy shading without luminous internal color is not.

## November 14 — Amber approved; brighter Diamond and colored edges

The owner explicitly likes the revised Amber. Preserve it. Diamond still looks muddy/dark compared with the supplied photo and lacks its light emission and colored edges. Lift its dark texture, retain light pastel color through the body, and add selective luminous pink/cyan/mint/peach rims, short facet rays and small sparkle flares. Compare the actual pickup renderer against the image.

## November 14 — rejected first Amber / Quartz / Diamond pass

The owner says Quartz and Amber look bad, need stronger gradients and less symmetrical shapes; the asymmetry critique applies broadly. Diamond is especially far from the supplied reference. Inspect the actual engine result against the three attached photos before handing it back. Replace the hollow regular diamond containing floating colored patches; aim for irregular cuts, color through the body and cloudy fractured texture. The previous implementation and passing checks are not visual approval.

## November 14 — orange starter, blue/gold Quartz and top-tier Diamond

The owner supplied three crystal photos and requested more mineral variation. Make the first mineral a matte orange translucent cut with a strong warm gradient and no blanket of white specks; move Quartz later. Make Diamond the highest tier, with pink, blue, green and orange facets, muddy internal texture, a few beams and the small sparkle effect. Use the third reference for a nearly clear crystal with speckled blue tips and a yellow, finely grainy base. The implementation uses this blue/gold treatment for later Quartz. Preserve the accepted Ruby cut and the real-drop specimen replay.

## November 14 — restore the earlier Ruby drop

Use the Ruby model from the mineral variety pass (3b1f622), immediately before the owner’s “amazing!” message. Match the east plaza Ruby specimen to the drop while retaining the current preview animation and the other minerals.

## November 14 — move the specimen row and show the drop

Keep the specimen display near spawn, away from the shops and other displays. Replay the actual ore launch, tumble, landing and hover so the specimens demonstrate how each mineral appears in play.

## November 14 — softer cracks, distant plot walls and honest previews

The owner rejected the long parallel crack rays as strange-looking. Keep the thin opening and glowing core, but remove the string/fence appearance. Plot boundary beams must only appear when the camera is far away. The spawn specimens must match the actual in-game drops, including their effects; a separately styled showcase is not an acceptable comparison. This supersedes the parallel ray-fan presentation below.

## November 14 — thin open cracks, core rays and spawn specimens

The owner rejected the recessed vein strips. Open the stone shell with a very thin crack, reveal a luminous inner core, and make the principal effect visible Beam rays escaping the opening. The supplied light-shaft photograph is the beam reference. Make dropped minerals substantially different: elongated needles, multi-point formations, a mostly dark crystal with concentrated glow, and geometric bismuth terraces. Add all five dropped minerals in a line near spawn so they can be compared without mining. This supersedes the previous inset-channel direction.

## November 14 — mineral variety and recessed veins

Make fixed white interior specks visible, increase the color gradients, and give each ore its own palette and shape. Use the newest Mines board crystal sketches for varied silhouettes. Remove mineable-rock modifier outlines and replace them with small, deeply inset mineral channels releasing soft light and slow glowing particles. The attached blue seam photo is the vein reference, with substantially more recess requested. This supersedes the earlier all-red loose ore and modifier outline direction; preserve the white aiming preview and the existing pickup display.

## November 14 — Pinterest particles and volumetric gems

Apply the Mines board’s particle palettes, shapes and smooth eased motion. The owner especially favors pin 968344357402992555 for gem volume, color gradients, luminous edges and white inclusions with fixed positions inside the stone. Aim toward that reference in Roblox. The loose gems should feel crystalline and internally detailed. The owner authorized implementation after the reference review.

## November 12 — Inkbeam and varied attacks

Replace one of the three starter Laser Miners with Inkbeam. Match the supplied still's tapered yellow-to-cyan beam, juxtaposed near-black organic curves and sharp cuts, and different sizes, shapes and colors of particles. Apply the layering principles to the rest of the attack effects while keeping motion smooth and each attack distinct. Keep existing permanent fleets and base traits.

## November 12 — reference-led game feel in the simple abstract scene

The owner says the scene is intentionally very simple and abstract. Preserve that direction; do not interpret open space or simple shapes as missing scenery/detail. The owner will handle UI. Focus on model proportions and especially effects, faithfully recreating supplied references before introducing new designs. The physical card style stays; the flattened dark-card experiment was rejected and reverted.

The owner subsequently authorized applying the applicable tenets from Design Diary's [10 Ways to Improve Game Feel](https://www.youtube.com/watch?v=qCj9CZoAvFY). Use action-linked recoil, particles and lingering aftermath, local lighting, convincing surface contacts, visible hit/death reactions, selective squash/stretch and restrained screen shake where they fit this game. Preserve precise mining lasers, rigid mechanical bodies, accepted attack references and the existing simple map. The video's gun spread and platformer dashes are not blanket requirements to add those mechanics.

## November 12 — corrected rollback: one revision earlier

The owner corrected the rollback: restore **`44f061c`**, the version immediately before `4bbbc70`. This supersedes the preceding visible-drone restoration selection. Use the smaller 14.2-stud hull, broad wing/ring/keel projector banks, original attack-only scanner cuts, original flight and immediate five-rock blast/mushroom effect. Do not retain the middle-teeth apertures, 2.5× enlargement, cruise scanning or larger delayed particle blast introduced by `4bbbc70`. Preserve unrelated later work.

## November 12 — explicitly restore the visible Nomad

The owner confirmed restoring Nomad from `4bbbc70f830f0b4009955b1319df67571b525208`: visible above the regular drones, slow wide arcs, a stop above its target, the original hull-mounted cycling scanner, and the larger particle explosion with delayed cluster death and white flash. This explicitly supersedes the later off-screen whole-field patrol, broad field-fixed scanner revisions and 1.8-second blackout request for Nomad. Preserve unrelated later work.

For the consolidated beam/VFX direction, critique-to-implementation record and superseded experiments, read [VFX_INSTRUCTIONS.md](VFX_INSTRUCTIONS.md). Later explicit owner instructions take precedence.

## November 11 follow-up — put Nomad on a high world patrol

Keep Nomad out of sight high over the world. It should circle the map and sweep in from the side to strike essentially a whole field. Restore the broad scanner shapes from before the middle-teeth pass. Sync the scanner audio to the changes in the lights, including the cutoff and release.

## November 11 follow-up — slow the ore hover and start effects at touchdown

Slow the dropped ore's bobbing. Start its effects seamlessly as the ore hits the ground.

## November 11 follow-up — steady rocks, larger circles and complete effects

Fix the rapid rock flicker. Make the ore's rising particles larger and keep them round. Let the drop's trail finish when it lands. Check nearby mining and pickup effects for abrupt cutoffs and let their visible tails finish.

## November 11 follow-up — Risk of Rain ore and a current Studio build

Use the pickup in the supplied Risk of Rain screenshot as the reference for dropped ore. Give it a swirling strand, rising particles, a glow on the ground, and a visible outline. Include the longer rock regrowth in the same Studio update. From now on, verify that shared Studio is ready to run the newest gameplay changes before handing them back for testing.

## November 11 follow-up — slower rock regrowth and blinking ore

Wait more than a minute before mined rocks start to grow back. Dropped ore should blink before it disappears at expiry.

## November 11 follow-up — maximum drop reflectance and visible twinkles

Set cut gem drops to reflectance 1 and make sure their transparent four-point glint flashes.

## November 11 follow-up — restore the earlier Ramiel animation and polish cut gems

Restore the earlier Ramiel slab animation. Dropped cut gems need clearly visible reflections on their faces and the small four-point glint.

## November 11 follow-up — keep the working Ramiel rig and latest rock effects

Keep the split diamond and crossed slabs. Slabs travel outward once and disappear before the solid hull latches. Keep their axis fixed throughout the attack so steering cannot make them turn back. Include the latest rock and cut-gem changes in the shared Studio build.

## November 11 follow-up — rebuild Ramiel's silhouette

The owner rejected the animation in Team Create version 202 as completely different from the reference. Match the first attack's visible shapes and timing. Keep the pointed halves through the initial split and narrow column. Let smaller layers grow outward once along the centerline, then form the broader crossed stacks and reveal the tiny pyramids. [Reference video](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19s)

## November 11 follow-up — remove the gem's default shine

Remove the white reflection shapes and replace the gem's star with a small four-point glint on a transparent background. Use the native metallic material for the gem and keep its landing cue.

## November 11 follow-up — Ramiel's one-way slab sweep and short beam

Generate new glass layers near the core. Each layer grows and moves outward continuously until it disappears, with no return trip. Start fading the red beam as soon as it appears. Explode the blackened rocks sooner and give their blast a stronger camera shake. [Reference video](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19s)

## November 11 follow-up — make the cut gems read in play

Give the gems visible reflections and bright dotted glints. Make their fall faster and their landing feel planted, with a deeper and more audible clink.

## November 11 follow-up — Ramiel's layered slab motion and hard close

Closely follow the first transformation at 0:19. Stagger the outward growth through many layers and finish the open pose with small pyramids. When the shell closes, keep it moving up to a hard stop and put one metallic thud on that beat. [Reference video](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19s)

## November 11 follow-up — restore Ramiel's earlier slab animation

Restore the slab animation from before the fixed-height pass. The solid flight hull, heavier flight and red cluster blast still apply. [Reference video at 0:19](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19s)

## November 11 follow-up — Ramiel's weight, solid hull and cluster blast

Keep the glass pieces at fixed heights as they turn and widen. Show a seamless diamond in flight, and make Ramiel accelerate, turn and travel more slowly. Blacken the rocks near the beam impacts as soon as it hits. Let the cluster shatter together with red particles, a blast sound and a camera shake.

## November 11 follow-up — Ramiel's delayed one-shot break and two stars

Keep every crystal hit by Ramiel at its current health throughout the beam. When the beam ends, leave each rock black for a brief silent beat, then destroy it in one hit with a distinct explosion. Keep the launch star at peak size while its opacity flickers and fades. Give the separate firing star its own fast flicker in size and opacity.

## November 11 follow-up — Ramiel's glass motion and firing star

Rewatch the first attack and match the motion of the glass. Keep the camera shake level with a faster, denser tremor while the beam fires. Keep the star visible into the shot so its source still reads.

## November 11 follow-up — cut gems and a hard landing

Give dropped gems a distinct cut and reflective faces with thin dotted four-point shines. Let them take a slightly higher arc, drop hard with one clink, and stop on the ground. Keep the existing pickup behavior.

## November 11 follow-up — Ramiel's outward sweep and sustained shot

Remove the glass heat cylinder so the beam reads clearly. Make the glass pieces grow and loop outward in sequence like the first attack. Bring the charge up before the last pieces settle. Use stronger easing to give the expansion weight and let a much larger star release into a longer lighting fade. Keep the sound and level camera shake running while the beam fires.

## November 11 follow-up — Ramiel's crossed glass and white release

Make the three waves deliberate and let the glass settle into two opposing stacks of intersecting rectangular slabs, with smaller jagged prisms in the gap. Watch the first attack's star spin and release. Use lighting for its brief white flash. Keep the camera level and moving gently throughout the beam. Show heat with one large transparent cylinder that fades in and extends below a ground hit. Leave char at the contact. Leave the owner's active Studio Play session running.

## November 11 follow-up — three rolling waves and a piercing Ramiel beam

Run the first Ramiel transformation in three rolling waves. Give the release more weight and let one thin beam strike multiple rocks along its path. Show its reach with heat distortion and lighting around the line.

## November 11 follow-up — match the first Ramiel transformation frame by frame

Use the [first attack in the short reference](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19). Match the individual shapes and their spacing through the entire charge. The diamond pinches into a thin column while the outer tips stay nearly fixed. The bands reverse inward around the core, then broaden separately and open again. Match the held pose, the accelerating flare, and the impact beat before the beam.

## November 11 follow-up — Ramiel's first attack and flare

Use the first attack in the [short Ramiel clip](https://www.youtube.com/watch?v=US5yoHbv-6Q), around 0:19–0:24. The diamond separates into counter-rotating stacks around the exposed core. Follow the timing of the small held flare and its rapid expansion. Make Ramiel about three times wider, raise it substantially across flight states, and hold its fine red beam longer.

## November 11 follow-up — large translucent circle particles

Apply the layered attack research. Make plain, larger, partly transparent circles the main particle shape for drone charge, shots, cutting contact, and fallout. Keep the silhouettes and timing of each attack distinct. Rings, physical breakup pieces, and the reward's four-point glints have separate jobs and remain.

## November 11 follow-up — Ramiel's glass rig, moving sights and audible stone landings

Make Ramiel larger and fly higher, with the other flagship drones given a smaller lift. Give Ramiel a longer charge and a single fine red beam that holds briefly, fades in along its length after a small gap at the aperture, and kicks the camera without tilting it. The glass shell must transform by folding the same facets. Reveal more of the gun sights as they extend and move their bright dashes instead of stretching a fixed pattern. Make the clinks from the rocks that fall audible in normal mining.

## November 11 follow-up — animation timing, effect size and owner play sessions

Study animation tutorials and give Ramiel and the gun drones clear anticipation, a readable hold, and overlapping follow-through. Make their charge effects, rock chips and contact particles large enough to see from the usual camera. While the owner is playing in Studio, leave their session running and continue work that does not require Edit.

## November 11 follow-up — beam hold, hovering ore and aiming cues

Keep the mining beam visible until the compressed crystal splits. Let the collectible ore finish its arc and hover steadily above the ground with four-point glints. Give Needler and Ballcaster a thin red sight with uneven segments and gaps while they aim. Make breakup debris fall with more weight and add small crystal tinks at the split and as selected fragments touch down.

## November 11 follow-up — review the recorded gameplay

Keep the camera level and reduce the break shake. Make final rock particles visible during ordinary gameplay and strengthen the effects on charge, contact and reward. Give Orbital visible fallout after the beam ends. Bring the regular and specialist drone bodies to roughly the same size. Compare Ramiel's main attack against timestamped frames of the moving reference and reproduce the changes in speed and direction through the full windup.

## November 11 follow-up — rock impact and Ramiel’s main shot

Give the final rock break a brief pause, screen shake, and a distinctive sound with shiny twinkles. Use moving footage to match Ramiel’s main red beam attack. This supersedes the earlier opening panels and silent split.

## November 11 — make the break feel earned

The rock should show pressure before it gives way. Make the split much more satisfying and make the dropped rock look valuable and stay still after landing. Try distinct crystal silhouettes in the existing mineral style. Research the charge and effects. Add a glass Ramiel drone with unfolding geometric motion and bring back Orbital with a stronger warning and strike. Preserve the curated starter fleet and keep these two as earned permanent options.

## November 10 follow-up — curated starter fleet and follow ring

Start Crystal Run with the three basic laser miners, the simple dart and energy-ball gunners, Vacuum, Compactor and both Emptiers. The earlier all-role grant was too broad. Restore the idle follow ring and preserve earned drones and progress when correcting the oversized grant. The packing and hauling changes use visible input sockets and cargo mounts, preserve cargo value and handle partial loads.

## November 10 follow-up — ore arcs and beam pulses

Give the new physical ore a readable upward arc, a tapering trail and a visible fall before it can be collected. Remove the added drawn crack lines. Let the first white contact flash fade gradually, then pulse the rock faintly with the continuous beam's rhythm. This is a visual follow-up to the mining pass; rewards and choices are unchanged.

## November 10 — readable mining, cargo slots and chosen prestige drones

Preserve the existing Crystal Run, shops and pack crate. Prioritize physical, readable feedback for each accepted discrete shot and distinct sustained laser contact; show persistent fracture stages, bounded cosmetic breakup, and a separate collectible reward. Keep damage, rewards, choices and ownership authoritative. Make roles legible through their equipment and work; use the neutral Roblox Smile on the existing drone body.

Start with ten cargo slots and try one large raw cargo object per ordinary crystal, with deeper crystals more valuable per slot. Keep both starting Emptiers. Preserve the existing Compactor for players already entitled to it and make intake, pressing and output readable. Preserve the sum of input values; the current batch sizes remain tuning. New packs improve owned capabilities and Stars buy run convenience. Already-paid offers, installed legacy cards and owned Star automation remain valid. Eligible prestige presents three distinct permanent drones and the player chooses exactly one. The expanded roster, Polisher, new sources of Compactor ownership, rare rock gambling, final economy numbers and draw weights are not settled.

## November 8 latest — physical counters, readable rarity and drone rolls

Press E at the Pack Counter to buy, let the crate drop, then press E on the crate to open. Make card rarity clear in the reveal and give permanent drone unlocks a spinner ticker. Open each shop from its physical location and remove links that jump between different shops. Research automation, growing power and satisfying feedback, then improve the experience of watching the swarm work. Studio is subject to Screen Time.

## November 8 latest — harder deep fields and an automation-first crew

Make later Crystal Run rocks much harder with a nonlinear health curve. Start with backpack emptiers and fewer projectile drones. Add a Compactor that sucks up loose rock bits and compresses them into the next tier for a better sale. Use Risk of Rain 2 as a reference for card upgrades that introduce new behaviors and combine into builds. Preserve existing permanent drones and paid choices.

## November 8 latest — visible parts for a chosen drone

Upgrade cards should offer self-evident visual changes the player can give to a specific drone. The owner’s example is Double Beam: two beams aimed at the same crystal, dealing twice that miner's laser damage. Cards should animate into visible offer slots. These slots present the three choices; they are not limits on equipped upgrades. Preserve the existing paid offer and run reset rules.

## November 8 latest — larger and clearer drones

Make the drones larger, animate their visible models on the client and use game references to improve contrast against the mining fields. Keep the original miner mesh and the established direction for beam contact and world outlines.

## November 8 latest — drone automation, small upgrades and readable pickups

Use Factorio, Satisfactory and Leaf Blower Revolution as references for a simple Roblox loop where the player can see which step is holding up production and automate it. The owner points to subtle upgrades in n-gon and Risk of Rain. Let small upgrades change what happens while mining. Make drones follow when the player gets too far from the pin. Start Studio with a crew that includes a side-firing dart drone, a side-firing energy-ball drone, a vacuum and automation to try. Show the amount of ore picked up on screen. Remove the current tool drops and keep mining drone-driven.

## November 8 latest — open plots and keep mining with a full bag

The base backpack holds 100 ore. Drones keep mining at the pin when the bag fills. Ore stays on the ground for collection after a sale, with readable movement into the backpack. Remove the walls from Crystal Run and give deeper zones distinct crystal colors and more health.

## November 8 latest — one plot per square and three basic starters

The default selector is the size of one Crystal Run mining plot (30 × 30 studs). New profiles start with three permanent basic Blue miners. Existing profiles keep their saved fleets, and prestige still adds one drone. Keep the intermediate crystal crack sound and make the final break silent.

## November 8 latest — lower the miners, restore the sound, remove depth of field

The owner reports that the outward route's drones fly too high, the mining sounds differ, and the presentation is unsatisfying. Use the actual Mining Away cut, measured from its hidden crystal primary, as the comparison. Remove the world depth of field in DRONEREVOLUTION. This correction leaves the larger outward route in place.

## November 8 latest — take the fields outward and match the small details

Use the other open Studio document, **mining away**, as the read-only reference for texture scale, lighting, crystal size and spacing, and drone height during mining. Send the main Crystal Run in the opposite direction, out past the service deck into the open checker field, and make the fields larger. Keep the current mining selector, charging, ore economy and shared game. No Roblox publication requested.

## Earlier — one starter drone

New profiles start with one permanent mining drone. Existing profiles keep their fleets, including players who started with four drones. Prestige still adds one permanent drone.

## Latest — the Crystal Run and Stars

The shop is on one side of the hub. In the other direction, one large crystal field forms the main mining route, with walls dividing zones as players walk deeper. Mouse or touch aims a square made of beams with a vertical fade. Click or tap to pin it. Crystals touching the square are available to drones. Repositioning changes their next target while work already underway finishes. Use yellow while the placed square is working, and green plus particles while an idle damaged crystal heals. A depleted mining drone returns to the charging station automatically. Players carry ore back to sell when their backpack fills.

The selector snaps to a grid and aims through crystals to the ground. Walking away leaves drones stationed at the pinned square until Recall, and charged miners return to the pin. The later full-bag rule keeps miners working while the player sells.

Packs offer three upgrades and grant one chosen upgrade plus a positive amount of Stars. Upgrades can reduce chores or add battery capacity. A scrollable Star Shop shows costs and lets players buy effects such as +4 studs of selector width or faster walking. The owner confirmed that Stars and Star Shop purchases reset with the run on prestige. Permanent fleet rules still apply.

## November 8 latest — use Mining Away's actual rock shading and remove world outlines

The pre-crack effect looked too black. Use the shade calculation from the enabled Mining Away script. Remove world outlines from drones and rock targeting. Retain the selection fill and health readout.

## November 8 latest — black, then smaller and red again

The black phase comes before each crack's size change. As the crystal shrinks and turns, its red returns. Check the finish against the open Mining Away crystal too. This supersedes the earlier cumulative darkening direction.

## November 8 latest — rocks darken and shrink while lasered

Rocks should darken toward black while taking laser damage and get smaller at each crack. Fresh starter crystals remain shiny red and full size when they appear. Keep the beam on the visible surface as it turns and shrinks.

## November 8 latest — match crystal spawns and the idle swarm

Use the open Mining Away ruby patch as the reference for starter crystal placement, mesh size, health and respawn timing. Match its default drone spacing and height while the swarm follows the player. Keep the shiny red crystals, collectible ore, moving beam contact, four permanent starters and existing progression. No Roblox publication requested.

## November 8 latest — keep the beam on the turning crystal

Follow Mining Away's crystal-local beam contact as the crystal snaps to a new facing and shrinks. Keep the contact on the visible crystal surface. No Roblox publication requested.

## November 8 latest — crystal turns, original sounds, collectible fragments only

Restore Mining Away's quick direction changes and original RockCrack/RockBreak sounds during mining. Only release fragments the player can pick up; remove decorative chips and the separate flying collapse fragments. Keep the red starter crystals, ore payouts, and current progression. No publication requested.

## November 8 latest — match the first Mining Away patch

Match the reference ruby patch's 30 × 2 × 30 stud size. Clear the ground around the first field down to the checker baseplate, and use shiny red crystals. Keep Quartz as the reward so the existing packs, upgrades and prestige still work. No publication requested.

## November 8 latest — match the open Mining Away document

Use the lighting, sky, bare finishes, checker floor, and simple trees from the owner's open **mining away**, place **14302916915**, universe **4945273529**. Match its drone movement, low mining downtime, and power closely inside the existing **DRONEREVOLUTION**. Keep packs, upgrades, and distinct drone types. When asked about starting count, the owner chose **four permanent drones for new players**. Existing saves keep their exact fleet, and prestige still earns another permanent drone. This replaces the earlier one-drone and quarry art directions. No publication requested.

## November 8 latest — implement the combined purchase loop

After pointing out that a Legendary pack is unsatisfying when its upgrade costs more money the player cannot afford, the owner says: “think of a solution and add it to the game.” Implement an answer, without another design-approval pause. The chosen implementation charges once for the pack and includes one of its three choices; rarity guarantees a useful upgrade of that tier. Owned upgrades can be bought again at increasing Quartz prices. This is an implementation decision to test, not a claim that the owner has accepted the result. No Roblox publication is requested.

## November 8 — reject slots and extra-stack rarity

The owner rejects the three-blueprint restriction and the workshop UI. Use a shared upgrade pool; duplicate upgrades should merge and display a count such as 2×. Research the actual n-gon sidescroller upgrade loop and real Roblox UIs. The owner also rejects Common/Rare/Epic/Legendary = +1/+2/+3/+4 stacks. Preserve increasingly expensive repeat purchases like Leaf Blower Revolution and limited random offers like n-gon. The later instruction above authorizes implementing the solution.

## November 8 latest — one Quartz upgrade, pack, drone and prestige loop

Start small and make progression depend only on Quartz. Combine the shop and pack system, and give pack rarity a real gameplay consequence. Combine roguelike limited choices with repeatable upgrades that become more expensive, taking inspiration from Leaf Blower Revolution. Connect that build to prestige and drone management. Keep it colorful and enjoyable, not gray and drab. Test whether upgrades have meaningful effects; automated correctness alone does not establish enjoyment. This request authorizes implementation and testing, not Roblox publication.

## November 8 latest — fix platform z-fighting

Remove the flickering from overlapping platform surfaces. Preserve the restored stylized textures, restrained regional colors, rock mining and the waterfront sample display.

## November 8 latest — more colorful, without overdoing it

Keep the restored stylized textures and rock mining. Make the world more colorful and stimulating while still looking good; realism is optional, but avoid an overdone treatment. Use restrained regional colors and retain readable mining surfaces.

## November 8 latest — restore rock mining and the photographed earlier look

The owner chooses rock mining again. Keep the random photo/pattern objects in the waterfront display, but remove them from the playable fields. Restore the attached earlier version's low-resolution grass, gravel, foliage, rock textures and colors, with lighting only a little brighter. Preserve the current map and subsequent gameplay fixes rather than reverting the whole game. This supersedes the earlier Arts & Crafts/Tech mining prototype and the assistant's recommendation to make junk the main mining identity.

## November 8 latest — alive and distinctive on low-end devices

The owner finds the current game dull, drab and dead. Research Roblox's top charts for low-end devices and identify what those games do well. Keep the existing low-resolution textures and develop a more distinctive result; an all-over saturated stud-texture treatment is explicitly rejected. See [chart research and the read-only visual audit](LOW_END_VISUAL_DIRECTION.md). Its proposals are not installed changes or owner acceptance.

## November 8 latest — keep old marks and shrink by health

Preserve earlier tool marks on subsequent hits. Use the same health thresholds to shrink mineable objects regardless of whether damage came from a drone or a dropped tool.

## November 8 latest — visible tool marks on flat junk

Restore visible marks where tools hit junk. Keep the cubes solid and preserve their flat patterned faces around each mark.

## November 8 latest — make the reserve an island

Replace the high walls with an island coastline and open water. Keep the six areas and their connected routes. The island supersedes the enclosed basin in the prior request.

## November 8 latest — an outdoor Backrooms reserve

The map is a fake nature reserve where players and lost objects fall in. The drones are the reserve's old maintenance machines. Keep the existing skybox and add low floating blocks printed with clouds that drift back and forth. Enclose the basin fully with much higher walls. Keep the first clearing a sparse grassy meadow and give the other areas distinct, familiar landscapes that look deliberately staged. Place a few eclectic found objects among the scenery. Apply this map direction after the mining and tool handoff.

## November 8 latest — flat junk, direct mining and dropped tools

Keep the patterned junk faces flat through damage. Remove plot borders and let players choose any available rock or junk cube in the area. Every usable dropped tool should act on an empty click and should help aim at nearby rocks when the intended target is clear. Rework how each tool is held and how the avatar winds up, uses it and recovers.

## November 8 latest — Arts & Crafts and Tech

The owner chooses each junk theme. The first clearing is Arts & Crafts with brick. The second is Tech. Use straight-on, close, recognizable photos of components. The motherboard reference centers one dark square chip on a green board, with traces around it. Use a different single photograph of a dense gumball pile, with no mirroring. Keep broad patterns such as plaid at their authored scale. Break the waterfront sample grid into separate areas, with remaining samples unassigned.

## November 8 latest — photo textures and Studio Edit grid

Use real photographs for the new junk cube textures. Keep faces low resolution at 64×64 pixels. The candy cube is covered with actual gumballs, with no dispenser. Show one cube for every Quartz junk type and each existing patterned prop finish in a grid on the tan waterfront ServiceDeck in the authored Workspace. The owner should be able to inspect the grid in Studio Edit.

## November 7 latest — natural basin landforms

Add grassy mounds and broad raised plateaus. Blend the perimeter walls into rising ground so the map feels like a natural basin rather than a cage. Preserve mining beds, routes, smooth textures and selective bright grass accents.

## November 7 latest — natural planting and selective bright grass

Return to the softer palette before the all-over saturated grass/orange dirt pass. Add gradual yellow-green variation, more tall tiered and little stepped trees, grass tufts, bushes and flowers. Spread planting naturally while keeping routes and beds clear. Bring the previous bright greens back selectively for pops in a few spots, not across all the ground. Retain smooth grass, physical raised patches, existing textures and brighter daytime lighting.

## November 7 latest — saturated grass and warm brown-orange dirt

Make most grass surfaces richer and more saturated green. Use warm brown/orange for dirt and earth faces instead of the drab/pastel treatment. Keep the restored smoother grass texture, raised patches and bright midday lighting; do not copy pack materials.

## November 7 latest — brighter daylight and color, NEVER copy pack materials

The owner imported Stud pack V1 to show vivid colors. Use it as a COLOR reference only. The owner emphatically rejected applying its studded materials to the quarry. Retain the existing foliage/bark textures, smoother grass and raised green patch parts. Improve both light and color: the long dark morning shadows were still depressing despite pastel scenery changes.

## November 7 latest — actual old grass material and physical layers

Restore the smoother earlier grass image itself, not just disable overlays. Keep the green patches and brighter lighting. The patches should be actual solid parts raised above the turf, with visible shallow edges as in the reference. This supersedes the previous requirement that patches be visually flush.

## November 7 latest — restore the old grass texture

The added grass grain is rejected as too grainy. Restore the original grass finish while keeping the rectangular color patches.

## November 7 latest — visible grass patches and cheerful game color

The reference grass uses broad rectangular patches with different greens and texture phases. Fine grain over a whole slab alone does not match it. Keep walking surfaces flat, but make those patch boundaries visible. Research Roblox lighting and the visual direction of Grow a Garden / Steal an Egg; use fresher greens and colorful accents while retaining the photo textures, crisp shadows, sparse props, and existing mining levels.

## November 7 latest — restore the reference feel visibly

The owner rejected the courtyard follow-up as too unlike the reference and could not see the layered ground or new tree. Keep the photo-textured grass/gravel and mining elevations, make the stepped tree plainly visible, and make the lighting brighter, colorful and happy. A successful save alone does not establish visual acceptance. Do not claim an exact recreation from parameter checks.

## November 7 latest — colorful courtyard and layered ground

Use the reference's palette and layout together. Give the hub olive grass and quiet gray gravel around a rose focal block, red brick, plaid, small stepped trees, and colorful cross flowers. Bring the palette to the other fields while retaining their characters. Lift the shadow fill and soften highlight contrast while keeping clean shadow outlines. Layer a second ground grain at a different scale and offset so the grass and gravel repeat less obviously. Keep those layers visually flat.

## November 7 latest — sharper shadows

Give the trees and patterned blocks clean, distinct cast-shadow edges like the reference. Keep the authored morning sun direction and use low shadow softness.

## November 7 latest — more visible patterned surfaces

Use the reference's variety of large, readable motifs on the first view from spawn and along each field approach. Include stars, daisies, blue and red gingham, dark dots, waves, knit, and studs alongside wood and brick. Put patterned cubes of different sizes and flush inlays in loose groups. Keep continuous terrain, clear routes, and the original trees, rocks, flowers, and mushrooms.

## November 7 latest — continuous ground and original detail

Keep the original trees, flowers, rocks, mushrooms, and distinctive textures. Reduce clutter by fixing the ground and spacing those details. A single level should read as one uninterrupted surface. Keep the six mining elevations and deliberate terrace edges and ramps. Use the supplied reference for large quiet grass and gravel surfaces, with small, colorful patterned props.

## Earlier November 7 direction — sparse blocky quarry

Make the entire quarry much simpler and blockier while keeping its levels. Use the reference for open ground, bold color, simple textures, and occasional varied props. Keep the six mining elevations, connected routes, and recognizable biome silhouettes. Favor broad rectangular rock and grass steps over dense faceted walls, deep woodland, and complicated decoration.

## November 7 latest — abstract color, patterns, and leaf shapes

Spread brighter color, simple abstract shapes, and distinct low-resolution finishes through the quarry. Use the supplied reference for the balance of bold patterns and quieter surfaces. Give different trees and leaf shapes distinct textures and silhouettes. Keep each biome's established palette and character, including Cobalt's mushroom-only canopy.

## November 7 latest — extend each biome and lengthen its transition

Give each biome more terrain beyond its mining bed. Carry its signature silhouettes through the extension, with smaller, more widely spaced forms toward the far edge. Use the existing authored materials, preserve the established routes, and keep the Cobalt extensions mushroom-only.

## November 7 latest — taper the trees and rebuild the main wall

Keep the woodland dense next to the clearings and thin it gradually across the outer shelves. Rebuild the main quarry wall from rectangular rock masses, with staggered columns and broad, stepped grass ledges. Use the existing low-resolution rock and turf materials.

## November 7 latest — extend the wooded edges

Extend the map with taller, denser woodland. Fill the unused edges around Quartz until its outer canopy reads as a wall of trees and leaves. Carry the larger woodland scale across the other suitable biomes, retain the clear Quartz entrance and mining space, and keep Cobalt's forest mushroom-only.

## November 7 latest — enclose the quarry and enlarge the terraces

Use the supplied terrain image for scale and relief. Surround the quarry with high rock walls, add broad tiered landforms near the working areas, and use green, lime and warm ground patches to separate elevations. Let dark rock show below the grass. Fit the new land around the existing paths, mining beds, and biome landmarks. Save the authored map in Studio Edit and the canonical file through the background workflow.

## November 7 latest — drone silhouettes and selective texture contrast

Give the drones recognizable shapes and materials from the quarry. Use quiet painted panels, rougher hardware, and clear effect cores; preserve each tool's motion, timing and function. Mix the stronger photo textures from the earlier look with the subdued finishes. Use strong mineral veins, rougher Quartz gravel, and selected lush turf patches against quieter surroundings.

## November 7 latest — deeper biomes, patterned props, and background saves

Use a few of the exemplar's bold patterns on distinct blocks throughout the quarry. Set a much larger Ruby cliff wall behind the original outcrops, with enough setback for separate depth layers. Extend the Cobalt grove and use dense mushroom canopy and understory there; remove ordinary trees from that biome. Increase tree scale elsewhere. Make each biome a coherent landform and blend its edges into neighboring ground and routes. Keep color textures in the recorded low-resolution range.

Do not open a local save/export dialog over the owner's browser for routine work. Prefer a [background snapshot](COLLABORATION.md#background-saves) and verify that it matches the shared Edit document. Local saves are sufficient; do not publish routine changes. Wait for an owner request to release.

## November 7 latest — balance quarry textures and retain low resolution

Use the supplied reference for contrast and pattern hierarchy. Grass should read as soft olive turf with small clumps; give mining gravel clearer grains, keep broad cliff faces quieter, and reserve strong repeating shapes for selected paths and fixtures. Avoid the same high-contrast mottling across the world. Keep quarry color tiles in the **32×32 to 64×64 px** range; the current replacement tiles are **64×64 px**. See [texture sources and sizes](../assets/quarry-textures/README.md).

## November 7 latest — environment rejection and composition rework

The owner rejected the quarry environment again after v39. The stated problems are poor scale, weak map composition, muddy textures, fog that is not visible in play, and lights that do not visibly contribute. Inspect the actual in-game result and use the supplied references more closely. Build a convincing hierarchy of large landmarks, supporting forms and readable approaches, with distinct foliage, stone and ground values and visible local lights. Low-resolution photo textures and the original cubic ore remain required. Prior screenshots and successful publication are not acceptance of the art. Keep the static environment current in the shared Studio Edit Workspace and the canonical native file, as recorded in AGENTS.md.

Use different pattern sizes where they help players recognize a surface: clearly laid paths and station pads beside quieter rock faces and mining beds. The later reference illustrates this separation; carry over its texture hierarchy without the cloth, flowers, stars or craft theme.

## November 7 latest — brighter quarry lighting and dry surfaces

After the quarry and gameplay changes are integrated, make the shared quarry feel brighter and more stylized. Keep some distance fog, make the sun render consistently, and give dry surfaces an appropriately matte finish. In particular, dirt should not look like shiny plastic. Preserve the authored routes, models, and low-resolution photo texture character.

## November 7 latest — in-use mining effects, cards and shops

Compare the effects on working drones to the demo. Give the Orbital a thin red sight that lasts a few seconds, run its firing column down to the ground, and scale the circles to the rock. Give gadgets and drones stronger rock reactions: a cut should visibly divide the rock, then a light central push should separate the pieces. Review the cards and shops for upgrades that do nothing useful in the player's current run. Preserve the existing map and its ore models.

## November 7 latest — livelier quarry and connected biomes

Keep the low-resolution, realistic photo textures. Give the original trees dedicated canopy and bark textures so they belong in the scene. Dark surfaces are fine where there is contrast; avoid darkening the whole map, and add visible glow and local lights. Use free online sources without image generation.

Give the mining patches distinct surrounding biomes and blend them along their approaches. The mushroom grove references show tall blue trumpet caps with cream rims and smaller coral fans with curved stems. Ruby's reference shows scarlet ground cover against cool, broken gray cliffs. Make a watery area with turquoise water, bright white rocks and green foliage. Compose the scene around a clear view and better scenery forms; the first tiny circular pools were rejected. Preserve the quarry's connected routes and mining layout. The ore should look shiny through its textures; keep the existing rock models and geometry.

## November 7 latest — low-resolution photo textures, visible sun, weighted ore

Use free online texture photos with visibly low resolution. The reference cues are Brainchip Arena's large mortar seams and ribbed panels and Nullscape's worn, repeating tiles. Keep the quarry lively and preserve its existing setting and dawn lighting. Make the sun and rays more visible. Ore currency needs a heavier fall and landing, with a restrained sparkle and a short motion trail. The shipped texture files are sourced from Poly Haven. [Brainchip Arena](https://medal.tv/games/roblox/clips/nLt9rIzUkRVLyp6vG) · [Nullscape](https://www.youtube.com/watch?v=ndx3rRFgrYQ&t=12s) · [Texture sources](../assets/quarry-textures/README.md)

## November 7 latest — old realistic textures in the existing setting

Replace the studded, brightly colored finish with realistic textures in the style of older games. Apply the direction across the existing world. Brainchip Arena and Nullscape [Delusional Descension] are texture references. Keep the authored quarry, layout, models, lighting, and gameplay. The [project state](PROJECT_STATE.md) records the texture choices and release.

## November 6 latest — click the rock surface and start Studio with the tools

Click **where on the rock** to attack; remove the trajectory preview. Give the ball and crowbar heavier windups and the crowbar a metal pipe impact. Tighten jelly's stick and detonation. Add a giant sword that slices real rock geometry, plus a molten steel ball held in circular tongs that drops and melts the rock. Use more physical rock reactions and distinct sounds. Ore currency should visibly glow and sparkle. Scrap and Orbital are mining drops in the same hotbar; share the Orbital melt with other heat sources. Start a fresh Studio test with one of each tool.

## November 6 earlier — temporary mining drops, physical throws and player damage

Take inspiration from the surprise of Bee Swarm Simulator's drops. Mining rocks can drop temporary tools, while drones remain permanent. Touch drops to collect them in a custom hotbar with durability bars. A held bowling ball previews a steep gravity arc and falls fast; a hit can crater a rock. Touch the ball to recover it three times; it shatters on the final use. A one-use jelly grenade sticks to a rock, then explodes. The owner also suggests a crowbar. Make rocks solid enough for players to touch, add physical rubble, and make lasers and explosions able to hurt players. Keep the original map, drones and progression. Current implementation and publication evidence are in [project state](PROJECT_STATE.md).

## November 6 latest — sustainable sync and stop excessive Studio activity

The owner rejects opening menus each time for Script Sync and asks for a sustainable workflow. Investigate the actual disconnect cause and verify repeated source changes without menu repairs; do not call a disk export a working native connection. The owner then reported Studio using **4 GB RAM** and explicitly requested stopping the activity causing it. Play/tests/previews and device simulation have been stopped. Do not continue native test loops or menu repairs under this request. The existing initially-open Studio rule still applies unless the owner authorizes saving and quitting.

## November 6 latest — keep mining outlines; flat currency side list

The owner reports that a drone loses its outline when sent mining. Preserve its outline throughout assignment, travel, charge, mining and recall. The currency UI must be a compact list on the side, with no padded panels or outlines. Show each mineral currency only after its area's unlock. This supersedes the immediately preceding all-five-wallet cards and full-width counter strip.

## November 6 latest — do not use the history panel

The owner explicitly requests: “stop using the history panel now and in the future.” Keep Roblox Studio Version History closed and do not use that panel for publication verification. Use other direct evidence, and state any remaining verification limit accurately.

## November 6 latest — drone outlines and physical station UI

The owner reports that drones are difficult to see, requests outlines on all drones, and wants a much cleaner HUD. Prestige, shops and other progression menus must be reached through physical proximity prompts. Remove permanent progression shortcuts and duplicated interaction panels. Display every mineral currency and keep other mineral rocks visible; field unlocks and server mining/combat gates still apply. Preserve the existing pack reveal, map, assets and accepted VFX.

## November 6 latest — free packs, direct E order

Packs are free for now. The Pack Shop proximity prompt must show the price and pressing E orders a crate immediately; remove the intermediary pack purchase menu. Keep delivery, continuous crate hold and choose-one-of-three reveal. The temporary free-price switch applies in production as well as Studio, including later packs. This supersedes the paid pack prices and compact purchase-menu requirements below.

## November 6 latest — preserve the initial Studio open state

Check and record whether Roblox Studio is already running before starting work, without launching it just to check. If it was already open, leave it open when finished. If it was closed and you open it for the task, close it when finished. Always stop Play/Run before the handoff and verify Studio is in Edit mode; never leave a playtest or simulation running, even when Studio must remain open. Save changes as needed before the handoff. This replaces the older unconditional close-Studio rule.

## November 6 latest — continuous slowdown, no restart

The owner rejects restarting the circle between rarity stages: one fill must advance continuously and become slower as it goes. Keep the native ProximityPrompt for input and server hold completion, but use a single visual indicator to express the nonlinear fill. This supersedes the stock-circle stage workaround below. No resetting/restarting holds at color changes.

## November 6 latest — native pack prompt and Script Sync

The owner reports that the station proximity prompt consumes E before the custom crate input. Replace the custom progress GUI with a regular Roblox ProximityPrompt whose hold stages become longer. Retain the rarity colors and crate/card effects, give the crate prompt priority while nearby, and connect native Script Sync. This supersedes the earlier custom-bar requirement. The default circle restarts for each longer stage; the player keeps holding E.

## November 6 latest — standing publication permission

The owner explicitly reaffirmed “you can publish” after replacing the chat-supplied AGENTS.md. The obsolete publication restriction and earlier review rejection do not require another routine approval.

The owner grants continuing permission to keep the existing DRONEREVOLUTION place 124078027733625, universe 10774898335, current with completed project updates. Apply this permission until revoked. Reconcile shared collaborator edits, update the canonical native file and repository, publish to the same starting place, and verify the shared Studio entry point. Routine releases require no repeated permission question. Existing restrictions on new experiences, access settings and deleting experiences continue to apply.

## November 6 latest — delivered packs and floating card choices

Buying an upgrade pack sends an unmarked company drone to drop a glowing crate in the gap between the buyer and the shop. Leave space for the delivery. The buyer holds E on a custom progress bar. Common opens quickly with grey light and particles. Rare adds yellow, Epic adds green, and Legendary adds a longer series of slowdowns before its final color. The crate needs delivery, charge and opening feedback. Three saved cards rise into the air over a blurred world. The player chooses one.

## November 6 latest — one shared repository and exact Roblox identities

The owner requests durable rules in `AGENTS.md` so local, published and shared games are never confused again, and a **public, shared GitHub repository** that a friend can open with Codex and use the same context. Keep the existing `Olivegord/mining-away` repository, include the actual canonical `build/DRONE_GAME.rbxl`, and carry the decisions and remaining work in [project state](PROJECT_STATE.md) and [collaboration instructions](COLLABORATION.md). Do not create a second repository or require a fork.

Creator Hub inspection verified that **DRONEREVOLUTION** (place **124078027733625**, universe **10774898335**) is shared with **MideDibber**, with Playtest and Edit access. **Drone Blower revolution** (place **136098934779395**, universe **10773006567**) is a separate older online experience. The owner's subsequent Publish As question concerned updating the existing DRONEREVOLUTION game with the latest canonical local file. This corrects older claims below that treated the names as interchangeable or 136098934779395 as the sharing destination. The old place remains the provenance of the immutable capture.

The latest local file was verified, but publication to DRONEREVOLUTION has not been verified. Instructions explaining how to publish are not a completed publication or permission to publish automatically. GitHub sharing is authorized; creating/publishing/deleting Roblox experiences is not authorized by this request. Public repository visibility enables reading; direct write access for the friend requires their actual GitHub username, which the owner will provide later.

## November 6 latest — restore the simple buy, sell, upgrade, prestige loop

The owner clarifies: **“the core should be simple. this is a roblox game. buy sell, upgrade, prestige. thsi loop is non existent.”** This supersedes the earlier direction away from progression. Prioritize a connected, understandable loop from the actual one-drone start: mine and collect, sell directly for spendable minerals, buy visible improvements or a permanent miner, then prestige for permanent strength. Keep logistics optional. Do not add complementary-worker dependencies, digging systems or another complicated field mechanic. Studio should start with the actual player economy; preview crews remain explicit developer actions. Retain snap-size cubic rocks, outward currency arcs, one drone type per rock, original assets and accepted feedback. Follow the latest initial-state Studio rule above.

The prices and prestige bonus in this pass are tuning choices, not an owner endorsement or proof of fun. See [core loop and verification](review/CORE_LOOP.md).

## November 6 latest — interacting rocks, snap shrink and visible currency arcs

The owner subsequently supplied [taw's automation-game essay](https://t-a-w.blogspot.com/2026/07/how-to-make-great-automation-game.html), then explicitly rejected our complementary-worker interpretation: **keep this a simple Roblox mining game; only one type of drone may work on a rock at a time**. The proposed Smasher-to-miner handoff is removed. Do not restore that relay, require paired drone types, or turn the loop into factory management. Same-type helpers may use existing boulder slots; different types select different rocks.

Historical close-after-work request: superseded by the latest initial-state Studio rule above.

The owner rejects earlier ore release as a sufficient mining-loop improvement: it changes reward timing. Change the actual interaction between mining jobs and rocks. They explicitly reject rocks animating smaller with a spinning motion: **snap smaller, retaining orientation**. Currency must launch **up and away in a visible arc**, clearing the rock before attraction. This supersedes all older tilted/damped shrink and queued intermediate-stage animation requirements. The selected gameplay candidate makes collapse chunks strike nearby rocks, prepare intact neighbors and trigger bounded cascades through weakened neighbors. Heavy Smasher breaks launch a wider volley. This is an implemented candidate, not an owner endorsement. See [rock interactions and verification](review/ROCK_INTERACTIONS.md).

## November 6 latest — diagnose the underlying mining loop

After trying the installed cube/physics/audio pass, the owner still finds the game unfun and explicitly says the problem is **not lack of player control over mining**. Bee Swarm Simulator is an example of an enjoyable experience, not a request to copy it. Keep the focus on useful consequences and the rhythm of mining/collection rather than another input scheme or progression system. The next candidate releases existing ore at actual rock-layer fractures, retaining a larger final collapse payout, and defaults new profiles to automatic full-storage launches. Existing saved manual preferences remain intact. These are implementation hypotheses, not owner acceptance or proof of fun. See [extraction loop and evidence](review/EXTRACTION_LOOP.md).

## November 5 latest — the basic mining should feel better; cubic rocks

The owner explicitly redirects this pass away from progression: make directing drones, breaking rocks and collecting feel much better and more Roblox-like. They request more physics-based rock effects, more varied satisfying rock noises, and a return to **cubic mineable rocks**. This supersedes the earlier requirement to retain the crystal silhouette for runtime resources; preserve the actual authored crystal asset and all other native geometry. Keep existing consumables, but do not add prospecting, research, crafting or other progression systems for this pass. See [core mining implementation and verification](review/CORE_MINING_FEEL.md).

## November 5 latest — research progression and make discoveries usable equipment

The owner asks for gameplay improvements grounded in research into progression, tycoon and chance-based games. Bee Swarm Simulator is an exemplar, not the only reference. They specifically suggest replacing simple multiplier pickups with better consumable rock drops, such as an orbital laser stored in a new backpack slot and placed deliberately in the world. Preserve the existing game, fleet, assets, logistics and server authority. See [research and implemented consumable loop](PROGRESSION_AND_CONSUMABLES_RESEARCH.md); its exact drop rates, pocket sizes and balance values are implementation proposals requiring playtesting.

## November 4 latest — physical mining and a cohesive small world

The owner requests a substantial game-feel improvement: Bubbler visibly subtracts portions of rocks, Smasher leaves progressively larger/deeper dents, rocks never turn fully black, and shrinking has visible material-loss feedback. Improve spawning, pickup physics, gameplay readability, the grey ground and mismatched sky. Study Roblox game/UI examples and actively fix visible inconsistencies. Preserve the same canonical native document, authored assets, permanent progression and server authority. See [physical mining integration](review/PHYSICAL_MINING.md), [damage](review/PHYSICAL_ROCK_DAMAGE.md), [geometry recovery](review/CRYSTAL_GEOMETRY_RECOVERY.md), [world](review/PHYSICAL_WORLD.md) and [pickups/UI](review/PHYSICAL_PICKUPS_UI.md).

## November 4 latest — much less grating laser audio

The owner asks for a much less grating laser noise. Use a softer, lower-pitched charge and ignition with restrained upper frequencies and a quieter sustained cutting bed. Preserve visual/gameplay timing and unrelated crystal, impact and UI audio.

## November 4 latest — original flash, hard color cuts and overlapping ignition

Restore the color pop to its original appearance and timing before the pulse revisions, keeping every other accepted change. Colors must remain distinct and switch sharply, never interpolate smoothly. Bring back the tiny dark/violet swirling shapes shown in the owner screenshot with more organic inward motion. Start the beam and its release effects before the final color switches finish, removing the gap. The brief overlap supersedes the earlier requirement that the lens completely disappear before ignition. Preserve the longer inward charge, blue smoke, moving planar ring and electric dust aftermath, fine lasers, sounds, tiny shake and removed firing hop.

## November 4 latest — restore the original color pop's purpose and give the sequence time

Consult the original supplied video: the owner says the color pop has lost its point. Restore its sharp black-and-saturated distortion contrast and clear collapses/resets, instead of an unreadable blended glow. The overall animation should be much longer, starting with the inward swirl. The expanding circle and downward radial particles should linger while continuing to move. Dust must contain the colors visibly present in the pop, while smoke stays beam-blue. Replace the earlier short generic sound layers with fitting laser charging/ignition sounds. Preserve the thin lasers and tiny screen shake, and keep firing hop removed.

## November 4 latest — fast blue pressure burst, shrink-only pulses and sound

The owner finds the aftermath too floaty. The expanding disk must launch much faster, brake much faster and remain closer to the emitter. Tiny electric fragments must spread in a broad radial cone with a fast initial impulse, jitter and strong braking, with no gravity or continued falling. Match fragment and pulse colors; smoke and related regular-laser effects must match the blue beam. Replace the swell/collapse pulses with more iterations that only shrink, instantly resetting to a progressively smaller full size each time. Add tiny screen shake and synchronized sounds. This supersedes the preceding purple-smoke, gravity and three-swell choices.

## November 4 latest — persistent launch aftermath and accelerating color pulses

The regular laser's purple cloud must survive the color pop and be pushed outward by release. Keep the color alive with tiny cube/rectangle fragments emitted downward in a cone; reuse the cheap force-based particle motion with electrical jitter. Add a circular expanding radial plane at launch. These tails must fade independently instead of disappearing with the charge lens. The color pop has three swells and collapses: medium, larger, then smaller; progressively shorter collapse times build anticipation. Preserve the thin lasers and removed firing hop.

## November 4 latest — restore the first beam direction, match the clip, thin lasers, remove firing hop

The owner rejected the large spinning sculptures, orbiting parts and spherical release. They identify the other integration chat's first installed beams as the preferred starting point; chat history verifies that installation as `765a107`. Match the supplied video's sequence directly: particles are already swirling inward, accelerate into the emitter, then the laser fires. The release spreads across a plane, not a spherical explosion. All laser bodies and cores should be much finer and skinnier. Remove the little firing jump from both gameplay drones and the home preview. Preserve performance fixes, the canonical game and server-owned timing; do not invent an initial drifting phase.

## November 4 latest — complete regular-beam collapse, repeated stars and home preview

The regular drone's color-distortion circle must visibly collapse into its emitting origin, then produce a large bright launch flash that immediately spawns the beam. Do not cut the collapse off or confuse this with Bubbler's star charge. Use only the first animation in `sailent_sfx_7669407009757777182.mp4` for the repeated flashing-star reference: distinct central flashes during charge, then reuse that star shape at larger scale in the burst. Rework the weak spiral and increase effect scale while retaining bounded rendering cost.

Add fake stationary drones and indestructible display rocks beside the home base, looping their beam/attack animations so the owner can review them without chasing the gameplay fleet. Remove the long gap between one attack ending and the next charge starting. Give the effects stronger physical weight, volume and decisive release instead of hollow outlines. These displays must not affect owned drones, resource health, rewards or progression. Keep all prior integrations and the one canonical native game.

## November 4 latest — integrate remaining cloud work and fire on release

Include all draft PR work and the completed flashing-star cloud task in this same game. The new color-circle charge must hand directly to the released beam: remove the additional two-second active beam width warmup. This supersedes older requirements below to retain that ramp. Keep the server's charge/card timing, immediate full-width release, and existing stop fade. Integrate cloud effects against the current architecture and canonical native file rather than restoring its outdated prototype build.

## November 4 latest — reference-timed lasers, higher crew and lean starting loadout

Use the supplied `sailent_sfx_7681643165253717261.mp4` as the motion reference, not an unordered collection of effects. The clear Glass distortion and color-distortion circle are the priority. They belong at the laser's emitting origin, briefly during charge; they must not remain around the impact during firing. Analyze the combination and handoff before modifying it. Include gameplay particles and provide a video of the completed lasers.

Raise most drones so more beam is visible. Remove the assistant-added Starforge, Frostbite and Resonator from the default preview crew while keeping the owner's Bubbler, Halver, Gridcutter and Singularity ideas. Preserve permanent ownership and purchased drones. Verify performance, including repeated activation and cleanup. Routine native installation, saving and recording remain confined to `build/DRONE_GAME.rbxl`; no publishing.


## November 3 latest — install PR #3 and name the one game DRONE_GAME

Install PR #3 into the existing editable native game, remove its verified generated duplicate, and rename the retained local file to `build/DRONE_GAME.rbxl`. Preserve the map, original assets and all unrelated/backup scripts. Update future build/install/release paths to that name; the existing Roblox place identity remains `136098934779395`. Leave Play stopped.

## Latest — exactly one canonical game forever

The owner reports two competing Mining Away instances: the editable workspace and the other generated build. Keep **only** `build/Drone Blower revolution - editable workspace.rbxl` as the working/playable game for place `136098934779395`. Consolidate any unique edits into that native document before closing and deleting the redundant generated copy. All future source installs, saves and release packages must use the same canonical file; fix tooling that regenerates alternative game files. Do not recreate the editable map from an older capture or silently substitute another file if the real native document is unavailable. Immutable source assets remain references. This authorizes removal of the redundant game copy; it does not authorize deleting the Roblox experience or publishing a new one.

## November 3 latest — specialist balance, animation and identity

Rework all seven new specialist miners: Bubbler, Halver, Gridcutter, Singularity, Starforge, Frostbite and Resonator. Their fixed-duration whole-rock deletion is overpowered; they must remove bounded chunks and respect resource hardness. Repeated strikes should show persistent progress before a final earned break. Research animation principles and apply readable anticipation, decisive contact, continuous motion, overlapping tool action and controlled recovery. Give every unique specialist a recognizable mechanical silhouette, beyond a color swap or small accessories on the same body. Preserve the authored base drone, original travel and overhead mining station. Server timing/damage remains authoritative; clients render the shared animation each frame. See [rework and research](review/SPECIALIST_REWORK.md).

## November 3 latest — smooth animation on every client

Move remaining cosmetic animation off the server. The server publishes authoritative effect intent/timing and gameplay state; every observer renders its own smooth animation, including ongoing effects for late joiners. Remove stepped special-miner motion without undoing the earlier query, replication and cleanup optimizations. Keep damage, rewards, reservations and persistence on the server. Do not start Play for this work.

## November 3 latest — optimize the full crew without running Play

The owner reports severe lag with the all-type test crew and requests optimization of the actual game code. Keep the simple native assets and all drone options; remove unnecessary computation, replication, rendering work and accumulation. Do not start or run the game during this pass. Complete offline verification and saved builds, leaving Play stopped for the owner to test.

## November 3 latest — smaller varied particles, smoky fracture and orbital afterglow

The owner requests smaller particles, smoky rock-breaking feedback that is visually distinct from the collectible drops, and varied simple shapes rather than circles for every effect. Orbital should show its physical beam Part alongside the Beam element, with a larger color-ramp scale and a dense residual vertical particle cylinder. Remove coherent sideways wind; most energy stays localized or uses irregular turbulence. The owner also requests pictures of most effects. Coordinate with the active particle chat, preserve the performance improvements and do not start Play for this pass. See [particle refinement review](review/PARTICLE_SHAPES.md) when available.

## November 3 latest — all drone types and useful testing defaults

For testing, start with all new drone options, automatic rock selection and maximum backpack capacity. Every mining-capable drone must receive field work. Fix the misleading mining fraction: support drones do not belong in its denominator, and warmup, breaker phases and special jobs must retain their assignment status. These are isolated Studio/preview defaults; production still starts with one permanent drone and earned automation. Preserve the distinct support jobs.

## November 3 latest — special miners, carriers and orbital storage

Add Bubbler (Roblox Glass bubbles absorb a whole rock, float up, fall and shatter into money), Halver (levitate, stretch and recursively split a rock, then slowly grind the pieces in a fast ring), a laser grid cutter (scan, cut into cubes, then nudge them into a spill), and a very strong tiny black-hole miner. Add three more distinctive mining ideas. These are regular permanent mining drones and must coexist with the existing roles, original world, colorful UI, cards, shops and audio.

Add a separate carrier class with four miner bays. Select a carrier in the toolbar and dispatch it to a whole patch; its deployed miners continue working when the owner leaves the patch. Add a flying backpack that collects a full backpack and takes the cargo home. Add a storage building whose full cargo is launched into space to earn currency. Preserve mineral-specific balances, authoritative ownership, saved fleet/loadouts, and cargo during full-capacity transfers.

After these systems, the owner authorizes useful surprise additions grounded in research. Current choices are an optional automatic launch setting after the first manual shipment, clear full-storage indicators and automatic resumption of waiting carrier work. See [source-backed research](DRONES_AND_LOGISTICS_RESEARCH.md). Engine rendering, multiplayer, streaming and fun still require actual playtesting; automated checks do not establish those outcomes.

## November 3 latest — moderate particle tails, localized motion and screenshots

Studio is available again. The owner requests screenshots of the finished running game. Their request for longer particles was followed by a correction: **not that much longer, and most particles should not travel so far**. Keep ordinary energy close to its contact with modest persistence; reserve the longer, more turbulent trail for the orbital. Preserve the verified plain circle texture and visible bloom. Check actual rendering and complete particle tails rather than only extending Lifetime values. See [final tuning and native captures](review/PARTICLE_TUNING.md).

## November 2 latest — particles must actually load and show bloom

The owner reports that the requested blooming particles are not visible. Diagnose actual runtime asset fetch, emitter settings and ordinary-distance rendering; fixing property values or passing API doubles does not establish visibility. The previous energy texture returned AssetFetchStatus.Failure in Studio. Replace it with a verified plain circle, remove inherited slow emitter settings, and preserve the existing game and other integrated refinements. See [particle visibility diagnosis and validation limits](review/PARTICLE_VISIBILITY.md).

## November 2 latest — physical animation, contacts and complete refinement pass

The owner requests currency drops that cannot be stockpiled: finite server lifetime, visible fade, weighted falls and smooth collection. Rework energy into plain glowing circles with substantially more bloom and distinct gravity, turbulence, scale and persistence by drone role; stronger rock fracture feedback. Orbital must continue above the view and include a monochrome fast downward white/clear transparency pattern. Smasher must strike the actual surface, hold roughly one second, then damage. The owner subsequently identified that its visible descent still eases out: accelerate down into a sharp landing instead, and give both physical landing and delayed fracture their own synchronized shake and sound. Review force, easing, inertia, contact and feedback as a connected animation rather than checking phase presence alone. Actively find comparable inconsistencies without waiting for the owner to list them.

Automation must use the same world interaction: highlight one rock before the upgrade, the field after, with no additional unlock UI. Walking beyond a padded field footprint silently recalls orders, with a little drone hop and following instead of a message. Remove the timing/QTE interface. Add a max-backpack button and named drone additions to development controls, isolated from permanent ownership. Preserve the current game, original assets, compact colorful UI, audio fixes and server authority. See [complete refinement review](review/MINING_REFINEMENTS.md).

## November 2 latest — audible gameplay effects, music off

The owner cannot hear the added gameplay sounds and asks to disable music for now. Diagnose the running audio path, make drone charge/work and rock-contact sounds audible at ordinary play distances and camera zoom, preserve the sound events and mix limits, and default music to off. Loading assets or passing muted lifecycle checks alone does not establish audible playback. Keep this in the existing game and preserve the unified UI.

## November 2 latest — shared UI style, flicker and fading rays

The owner approves the general start and requests fixing flicker, feathered edges on the rotating glow, and applying the same super-simple, textured, colorful treatment to all UI, with interaction where useful. Preserve the approved 3D card movement and object outlines. Extend the skin through the compact HUD, commands/gadgets, shops, fleet/run menus, pack and prestige; keep saved choices and server authority. The owner explicitly authorizes coordinating the gameplay-audio and UI chats and requests recording chat coordination in AGENTS.md. See [unified UI and native checks](review/UNIFIED_TEXTURED_UI.md).

## November 2 latest — refine the finish, preserve movement and outlines

The owner says the card movement and object outlines work well but rejects the finish as sloppy compared with the supplied reference. Preserve those approved behaviors and refine the gradient continuity, smooth rounded edges, lighting and surface quality. See [gradient refinement and native screenshot](review/REFINED_PACK_GRADIENTS.md).

## November 2 latest — glossy interactive egg-window reference

The owner supplies a screenshot of a dark rounded egg shop and explicitly asks for its bright glossy colors, real stud texture, thick black outlines on the 3D objects, meaningful text, mouse-responsive tilt/highlights, light flashes, rotating rays behind the artwork, and gradient card edges. This supersedes earlier removal of highlights and flashes. Keep the earned-currency three-choice selection and original drone/mining art, with real 3D card perspective. Do not copy the reference game's branding, eggs, prices or microtransactions. Include actual screenshots with UI work. See [native glossy-card review](review/GLOSSY_PACK_CARDS.md).

## November 2 latest — simple textured cards

The owner approves the new original card images but rejects the surrounding complexity: no texture, too many lines and outlines. Match the actual Catch a Brainrot UI's simple textured surface and appealing rounded border. Keep at most three main content elements: the approved artwork, benefit, and target/terms. Remove nested artwork/footer panels, separator lines, fasteners and decorative edge strips. Retain readable text, the 3D card effect and saved server choices. Include one or two actual screenshots with UI updates so the owner can judge quickly.

## November 2 latest — inspect the colorful UI reference and apply it

The owner requests actual Catch a Brainrot UI image study after the cloud task's videos failed to load, then applying the useful lessons to this game's colorful pack UI while retaining its 3D card effect. The owner rejects the first follow-up preview (flat colored rectangles with weak miniature artwork). Rework the actual production cards, not only their palette: emphasize clear original drone/mining artwork, readable benefits, physical depth and purposeful colorful feedback. Preserve saved server-generated choices, original assets, compact UI and the same game; no publishing or main merge. See [reference study and native UI review](review/COLORFUL_PACK_REFERENCE.md).

## November 1 latest — stop asking about Play and investigate long-session lag

In response to the repeated stop-Play confirmation, the owner says “stop asking this ever again”. Routine Studio stop/install/save/restart work for this same game is authorized without another confirmation. This supersedes earlier instructions to ask before stopping the test session; publishing, a new experience and main merge remain unauthorized. The owner reports it became very laggy after being open a long time. Capture long-session evidence where available, investigate accumulation and per-frame work, and distinguish measured findings from possible Studio/editor overhead.

## November 1 latest — particles, useful grower and readable commands

The owner asks for a polish pass: orbital lasers shrink when finishing and leave noisy fading particles along their entire height; replace the ineffective scout with a drone that grows rocks; simplify sending drones using object highlights and clear outcomes; make collectible mineral currencies glow and feel satisfying to collect. Keep effects simple and purposeful. See [polish and Cultivator review](review/POLISH_CULTIVATOR.md). The existing Play session must remain running unless the owner permits stopping it; saved builds do not automatically hot-load already-running controllers.

## November 1 latest — mining impact and testing while playing

The owner requests stronger default mining feedback; rocks turn black before each size reduction; some much larger rocks have more shrink stages. Orbital charge uses a very thin translucent red cylinder sight, followed by sustained melting damage and screen shake throughout the active burn. Breakers need a harsher powered fall, rocket particles and a heavier hit effect. Drones keep mining with a full backpack; pickup waits for space. Add an always-unlocked field beside Quartz with tenfold rock health.

The owner subsequently says: “make sure you can edit and save WHILE i am playing. i want to test right now”. This permits starting their immediate Play session, superseding the earlier no-new-Play restriction for that session. Keep editing/saving the same project alongside their test, leave their session running, and ask before stopping it again. Distinguish saved source/build updates from code actually loaded into a running session. No Roblox publishing or new experience is authorized. See [mining impact review](review/MINING_IMPACT.md).


## November 1 latest — collectible mining and gentler feedback

Rocks must drop collectible rock fragments with stronger attraction to the player. Improve laser contacts with sparks; drones linger about a second after finishing and accelerate/decelerate smoothly. Replace grating money/break sounds with gentler feedback and add proximity mining audio. Make drone jobs visibly and mechanically distinct, including a red orbital target sight followed by a strike from above, rather than another ordinary beam. Improve grounded rock presentation while preserving original assets. Every mineral shop needs upgrades for specific drone roles, including Ruby granting backpack emptiers four times their parcel capacity. Increase rock work to about three times the previous health to slow progression. Add restrained screen feedback/polish. Existing no-publishing and no-new-Play-session restrictions remain.

## November 1 latest — distinguish every drone job

The owner reports that healer movement looks good but other drones all appear to mine alike. Give every unique type a mechanically distinct job and preserve the current healer behavior. For their test, start Studio players with one miner, two backpack emptiers, one healer and one of every other unique type. This eight-drone preview crew is separate from saved permanent ownership; the production new-profile invariant remains one permanent drone. See [distinct drone jobs](review/DRONE_ROLES.md).

## November 1 latest — apply the map in editable Workspace

The owner supplied an Edit-mode screenshot and clarified that they stopped the work because the changes were not visible in Workspace. Apply the requested shops, central Quartz and adjacent spawn directly to the open editable Studio map. Runtime-only generation does not satisfy this request. Preserve the original capture, assets, unrelated content and backup scripts; no publishing or new Play session. Keep a local native editable copy and a reproducible Edit-mode layout application.

## November 1 latest — spawn beside central Quartz

The owner requests spawn next to Quartz, with Quartz the closest field on the central approach rather than at the map edge. Preserve the same field model and later progression.

## November 1 correction — visible shops and standalone upgrades

The owner could not find the shops and clarified: **standalone upgrades only; N-Gon is inspiration**, not a request for explicit upgrade combinations. Make the separate mineral shops discoverable and keep each upgrade useful on its own. The previous interpretation that requested combos was incorrect. The owner authorized stopping their existing Play session after applying the visibility fix, to save and verify corrected Studio sources; this does not authorize starting another Play session.

## November 1 latest — mineral shops, tutorial UI and creative automation

The owner requests simpler Leaf Blower Revolution style progression in this same game. New players begin with Quartz only; the Quartz shop sells access to Ruby and its shop, continuing through the existing minerals. Each shop spends its own mineral currency. Keep the Packs stand and its server-generated three-choice, choose-one upgrades. Shop upgrades should mostly remove friction or unlock automation, including faster pack reveal animations. Use Roblox UI tutorials as concrete structure: compact equal-sized upgrade cells, a short description, Buy, and a separate Info action for full terms.

The owner explicitly requests a subagent for new drone types, smoother movement and drones separating/pushing past each other. Mining upgrades should create interesting actions rather than rely on generic money/damage multipliers: examples include an orbital laser that instantly breaks the biggest rock and a cute miniature scrap-bot swarm lasting ten seconds. The owner additionally names **N-Gon**, the web platformer, as a major inspiration for creative upgrades. Adapt these mechanics to authoritative Roblox mining; preserve original models and the permanent fleet. Do not copy another game's branding or artwork.

Current implementation choices (not additional verbatim requirements): sold ore deposits one unit of its matching currency; the Packs stand spends Quartz; shop access/upgrades and currency balances reset at prestige, while permanent drones and previously earned guard clearances stay. Orbiter/Scrapper roles also unlock their respective abilities. See [mineral shops](review/MINERAL_SHOPS.md) and [drone gadgets](review/DRONE_GADGETS.md). Prices, ability timings and progression still need owner playtesting. The standing restriction against new Studio Play sessions and publishing remains.

## October 31 latest — spheres, Part lasers and flight

The owner corrected the effect design: **three spheres of different sizes, oscillating in size with sine waves**, not rings. Mining lasers must be **transparent cylinder Parts**, always straight down, with smooth transitions. Every drone needs trails and a flying effect. The owner explicitly authorized one Play verification session after a renderer crash; this permits inspecting and replacing the client renderer within that same session, not publishing or claiming multiplayer/visual approval.

## October 31 latest — effects must communicate work

The owner requests substantially stronger effects and anticipation: visible charge-up, holding, release and recovery. Mining needs a wider outer beam, a thinner inner beam, particles, and the old three-circle style at the beam origin. Restore available original mining particle/contact assets from preserved backups. Courier/supply work must be understandable through motion, parcel transfer and beam/particle effects rather than explanatory UI. All effects follow authoritative work phases; visuals cannot invent mining hits, completed pickups, healing or sales. Preserve the existing game and standing no-publishing/no-new-Play-session instruction. See [work effects](review/WORK_EFFECTS.md).

## October 31 latest — Toolbox sound and Roblox presentation

Add varied background music and sound effects from the Toolbox to the same Drone Blower revolution game. Improve lighting and make the presentation feel more Roblox-like, preserving the original models, map identity, crystal audio and current backpack/swarm/card work. The owner authorized coordination between the audio/visual chat and “Update map, drones, and UI” to prevent overwrites; that chat owns the combined Source integration, commit, build and review PR update. No Roblox publishing or new Play/test sessions are authorized by this request. See [audio and lighting review](review/AUDIO_LIGHTING.md).

## October 31 latest — backpack, moving swarm and simple 3D cards

The owner's newest request supersedes the individual-drone cargo and elaborate card directions below. Apply this to **Drone Blower revolution**, place **136098934779395**, in the existing connected Studio instance and the source-only review build.

- Easiest plots are closest to spawn and selling, with increasing distance as difficulty rises.
- Reduce shine and use native Roblox material/surface variety, including metal and studs.
- Miners have no storage. Ore enters a backpack carried by the player, who brings it back to sell. A dedicated courier takes a small batch from the backpack, physically flies to sell it, and returns. A tiny slow healer follows and repairs other drones with an attached beam. Keep the designs simple, mechanical and unpersonified.
- Restore the preview random-loadout button with **2–5 drones**. It must not replace permanent saved ownership.
- Movement is central: uniformly regroup around the owner; jobs produce visible interactions, separation, passing and floating swarm behavior. Idle workers follow the player. Keep damage, healing, ore and sales authoritative.
- Cards have **two visible text elements maximum**, native Roblox-like fonts, and lead with the actual effect. The owner requested 3D SurfaceGui/ViewportFrame cards. Roblox does not render nested GUI objects inside a ViewportFrame, so use supported camera-local card Parts with SurfaceGui faces containing ViewportFrame visuals.

The prior instruction against test runs and starting Studio play sessions still applies. Edit-time integration, static source review, syntax compilation and reproducible builds do not establish visual or multiplayer acceptance. See [backpack and swarm review](review/BACKPACK_SWARM.md).

## October 31 latest direction — earn the automation

The owner rejected cosmetic mining changes and clarified the actual loop: start by clicking individual ores for drones to mine. Upgrade cards then remove specific chores: first permit drones to choose stones after a plot command, then automatically return each individually full drone to unload. Automation is earned progression, not the starting behavior. Keep individual drone cargo and make manual delivery available before the automation upgrade. These instructions supersede older unconditional plot selection/shared-cargo behavior.

The swarm should use smaller original drones working closer to the minerals, with the world visible behind a much smaller HUD. Reduce neon without treating effects as the gameplay fix. No test runs or new Studio play sessions; the owner will test.

Integration must also preserve the newer active Studio permanent plot-unlock implementation. Clearing guards unlocks that plot across prestige; the older timed-expedition and closed-roster descriptions below are historical.

## October 31 target correction — Drone Blower revolution

The owner clarified that the game is the existing **Drone Blower revolution**, Roblox place **136098934779395**. The older local Mining Away build was the wrong artifact. Continue in this same repository and existing experience; preserve the live map, assets, card UI, tactical HUD, role drones, crystal audio and discovery systems. The active Studio capture takes precedence over conflicting historical presentation/build instructions below.

The immutable native backup is `assets/drone-blower-revolution-base.rbxl`, SHA-256 `b08036b400c77451e609f5fa3a4f7f04cd5dcc2030f35a76de12ecc278f532cd`. Build it to `build/Drone Blower revolution.rbxl` by changing only the exact live controller/module Source allowlist. Preserve all other binary chunks, script enablement, backup copies, geometry, terrain, lighting and assets. Never rebuild the active game from the old `assets/mining-away-base.rbxl`; retain that file as historical reference. Do not create or publish another experience.

The owner's latest direction is to finish the implementation and let them test it themselves: stop additional test runs and Studio play sessions for this pass. Describe the resulting validation limits honestly; historical test results do not validate the newly integrated live-target build.

## October 31 mining gameplay priority

The owner wants mining to be substantially more fun and asks for research into the appeal of bouncing/merging-ball videos and rock-paper-scissors particle simulations. The highest priority is the gameplay loop: understandable rules, anticipation, meaningful choices, visible consequences and satisfying progression. Sound and visual feedback should communicate those mechanics. Presentation alone does not establish that the game is enjoyable.

Actively identify and fix mechanics that make play unsatisfying whenever working on this game. In particular, fields need meaningful crystal-hardness progression, including genuinely harder later resources, and permanent drone types need different mining behaviors rather than identical beams with cosmetic changes. Preserve quick early mining, the original overhead flight/mining feel and assets, server authority, permanent fleet identity, and the existing card/prestige loop. Evaluate difficulty together with rewards, travel, downtime and build choices so harder resources do not merely add waiting.

See [mining satisfaction research and candidate criteria](MINING_SATISFACTION.md). Its tuning and behavioral designs are implementation proposals, not additional verbatim owner requirements or proven retention results. Research informs the work; real playtests must establish whether it is satisfying. Existing final-build visual/multiplayer gates and the prohibition on Roblox publishing remain in force.

## October 28 owner rejection — visual rework required

The owner explicitly rejected actual 1c22606 screenshots: “this is so bad. bro.” This is a rejection of the presentation, not a near-finished visual pass. Preserve the existing game, source, original assets, server authority, progression and safety rules. Keep the PR draft and do not publish.

The card offer must closely adapt the selected Balatro physical-card hierarchy using original mechanic-specific artwork: identifiable laser lens or drone emitter, splitting prism and drone battle formation. Art should dominate, with concise readable name, target and benefit, full exact terms on focus, a clear focus/press state and an appropriate choose action. Lead with actual benefit and place penalties second; Battle Formation must show its combat benefit, and Long Lens is combat range rather than flight. Rarity is subordinate to card identity. Avoid repetitive rounded cream dashboards, generic icons, balloon tutorial panels, oversized padding and indiscriminate gradients. Keep native 16–18 px legibility. Use a recognizable lit original drone thumbnail and a compact utilitarian HUD/roster. Hide contextual controls behind menus and never offer mining when cargo is full.

Remove imported global depth of field, excessive bloom and exposure. Create sharp readable daytime, matte paths, distinct mineral shapes, a purposeful depot-to-first-field sightline and legible original pyramid landmark. Preserve grounded structures and validated collision fixes. Rework the spawn canopy so it does not block the initial view. Avoid empty mint planes, huge monotonous faces, white paving, bright point-light blobs, blank station faces, random clutter and indiscriminate tree placement.

Actual final-build Studio comparison at matching camera angles, in motion, at desktop/phone and low/high graphics remains mandatory. The independent art director has non-waivable veto; no passing tests, attractive source or old screenshots establish approval. The 1c build was rejected and the final visual gate is NOT VERIFIED until new evidence is reviewed.

## October 27 current direction and visual veto

The owner's newest instructions supersede conflicting older visual choices: keep this same game and source repository, but make the map intentionally retro Roblox and **parts-built**, with legible connected fields, grounded structures, landmarks and a coherent authored alien identity. Avoid the current low-poly/faceted filler terrain. Bee Swarm Simulator is a reference for field/route readability, not an asset or theme source. Preserve the original drone, crystal and segmented construct pyramid assets, original overhead mining and eased flight, real server authority, durable pending offers, free reprints and prestige.

Gameplay is the priority and the pack/card UI is the highest-priority visual concern. Adapt the concrete structure of the [official Balatro Celestial Pack screen](https://www.playbalatro.com/press-kit/Screenshots/Celestial%20Pack.png): three distinct small portrait cards in a spaced lower-center row, focused details just above the focused card, and a separate small choice control. Keep the world visible; do not copy copyrighted art, branding, poker HUD or background. Consult the [official Arcana Pack wrappers](https://www.playbalatro.com/press-kit/Screenshots/Arcana%20Packs.png) for tactile package reference, not color/illustration copying. The earned-currency pack should reveal exactly three already-saved server choices, choose exactly one, and feel compact, tactile and responsive; benefits, tradeoffs, named/type targets and this-run duration remain clear. Show a short opening and stagger, restrained hover/tap/focus lift, immediate press response, server-confirmed choice pulse and collapse, with a reduced-motion equivalent. These timings are implementation proposals, not measured claims about the reference. No fake near miss, paid Robux RNG or cosmetic reroll. Beam cores/halos, impacts, turret telegraphs, fractures and reprint transitions must remain readable, attached, bounded and clean for every observer.

An independent art director has veto authority and may not approve without **actual final-candidate Roblox engine motion evidence**. Reject clipped or detached beam layers/muzzle/impact, opaque square/noisy particles, effects through surfaces, snapping/jittering/clipping animations or broken transitions, floating/buried trees and props (including slopes), bad road joins, generic empty platforms, faceted filler, random clutter, giant dashboard UI or generic rainbow/gradient rarity piles. Inspect normal and close player viewpoints in motion, low/high graphics, desktop/phone and busy multiplayer; fix defects and obtain fresh evidence. If final evidence is unavailable the verdict is NOT VERIFIED and the full visual goal remains incomplete. Do not infer authorship from pixels or claim these patterns characterize most AI games.

See [independent visual quality gate](VISUAL_QUALITY_GATE.md), [visual acceptance](review/VISUAL_ACCEPTANCE.md), [art director report](review/ART_DIRECTOR_GATE.md), [negative prompt and positive alternatives](review/NEGATIVE_PROMPT.md), [exemplar research](EXEMPLAR_RESEARCH.md) and [public prompting research](ROBLOX_PROMPT_RESEARCH.md). Published suggestions and mockups are references, not proof of a polished game. No Roblox publishing or main merge.

## October 25 foundation

These instructions supersede earlier concepts and the rejected first cloud build.

## Restore what made the original good

Restore near parity with original smooth eased/capped drone travel, hover and yaw. Drones mine directly ABOVE a crystal, with the original three visible fracture stages. Restore random crystal positions inside fields, health/size variation, and crystals growing into place over about two seconds. Preserve the original feel while correcting frame-rate dependence, cleanup, server authority, and replication. Server authority does not require jerky visual movement. Retain geodes but integrate them with the original mining presentation.

## Authoritative multiplayer and turret progression

All players see all drones, mining, combat, and regrowth, including late joiners. Enemy turrets actually fight drones and block mining in guarded fields until defeated. Reuse the original segmented pyramid model (`Workspace.construct`, segments `bottemseg`, `lowerseg`, `upperseg`, `topseg`, with `eye`/`eyecase`/`spawnEye`) as one turret type after verifying its actual geometry. Destroyed drones reprint for free at home without losing permanent drones or owned base traits. Weak fleets cannot brute-force stronger patches through indefinite reprint reinforcements or persistent chip damage.

## Card-run and prestige loop

1. New profile starts with ONE permanent drone.
2. Mine minerals and earn run currency. Mineral fields differ in value, respawn rate, maximum crystal population, and defenses.
3. Buy packs using earned in-game currency. Each pack offers THREE random cards and the player chooses ONE.
4. Cards create temporary run modifiers. Some target all drones of a built-in type (example: blue drones move twice as fast). Others target one server-selected random eligible drone (example: that drone's laser starts up twice as fast, meaning half warmup duration, not double damage).
5. Drones have permanent built-in identities, types, and base attributes; chosen temporary card modifiers must be represented separately. Persist pending offers/selected target IDs so reconnecting cannot reroll them.
6. Combat and mining cards compete for choices. Skill comes from which fleet build and route can reach profitable turret-guarded fields.
7. At a clear earned milestone, the player may prestige: lose all run-only cards/modifiers and run progression, gain ONE new permanent drone, keep the existing permanent fleet. Show exactly what resets and what persists before the action.
8. Repeat. A larger permanent fleet accelerates subsequent runs and allows deeper field progression. Balance permanent growth against pack/prestige costs, meaningful choices, encounter difficulty, visual/performance limits, and runaway modifier stacking.

Prestige and fleet/card state must survive real server restarts and reconnects. Add robust server persistence with migration, session locking/UpdateAsync, autosave and shutdown handling. In an unpublished/offline Studio session, use an isolated clearly labeled preview adapter, never silently treating temporary memory as durable saving. No real-money purchases are requested.

## Map and presentation

Keep the alien-world concept with super-simple shapes and parts-built trees. Take inspiration from Bee Swarm Simulator's readable fields and progression, while retaining this game's assets and identity. Rework the map into an intentional connected route: home/printing/cards/prestige, safe initial field, guarded progressively valuable fields, clear vistas/landmarks, good traversal, legible hazards. Keep original geometry as a preserved reference and integrate assets thoughtfully. No unrelated elevated test map laid over the original.

Replace the rejected cluttered UI with a small coherent HUD and deliberate, attractive three-card selection. Minimize permanent panels, debug text, billboard spam, and obstruction of the drones/world. Make card target, benefit, tradeoff, and stacking behavior readable.

## Quality and overnight work

Work in the existing cloud implementation chat and the single GitHub project; avoid another disconnected prototype. Produce a reproducible high-quality review build, readable source, meaningful tests and visual evidence where possible. Do not stop useful work if GitHub access, modeling, file opening or another integration blocks: continue independent code, math/simulation, models, documentation, review, and available playtests. A blocker must be stated accurately; passing automated checks is not evidence of polished visuals. Do not publish to Roblox without a separate request.


## Latest overnight acceptance refinements

The top visual priority is a compact, legible three-card selection using the spatial hierarchy of the owner-selected Balatro Arcana choice reference, with original Mining Away content. Essential targets and effects should aim for 18 px and supporting text 16 px at a 720p desktop baseline; compactness must not rely on 8–11 px microcopy. Compare all choices on touch, with focus and explicit confirmation. Individual owned-drone resource selection must show available slots and pending, accepted, rejected and canceled outcomes; repeat commands must preserve an existing job. Autosave must not discard reservations or warmup while saving, and must retain safe transaction isolation.

Retain the original inner beam's two-second width ramp and 0.2-second hide. Any charging cue must reflect authoritative warmup without changing that ramp. The independent art director has a non-waivable real-engine gate: clipped or detached beams, ugly or opaque particles, snapping animation, and floating or buried props are hard failures. Normal-speed final-build inspection must cover ordinary and busy scenes, low and high graphics, multiple viewports and camera angles. Without exact final-build evidence the verdict is NOT VERIFIED, not approval.

## Bounded multiplayer beam visibility

Beam surface verification must share the bounded per-frame ray budget fairly across eligible contacts, preserve primary readability while guaranteeing bounded fair service to gameplay fork and chain branches, stop consuming queries after an inactive beam's original 0.2-second fade, and expire unverified contacts so an obstruction cannot leave a ghost beam indefinitely. Test actual Presentation logic under changing populations at 30, 60 and 144 FPS, including inactive predecessors, secondary branches and new obstructions. Preserve the original two-second active ramp and 0.2-second hide. A finite budget can require explicit graceful overload degradation; do not silently starve a stable subset or claim API-double checks are Studio visual evidence.

Native Studio font metrics have also demonstrated context, objective, and 430px modal-title overflow. Reflow those areas without tiny text, and inspect actual production feedback and all three offer controls in the Studio harness. Final motion and interaction evidence for the exact build is still required.
