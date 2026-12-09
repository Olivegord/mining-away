# Monetization spots, December 9

Owner, Dec 9: "if not, fix things, and find spots for gamepasses / monetization" (asked with "is this game ready for release?").

This is a map of where Robux purchases could fit, read from the code on `main` at `2da3df1`. **Nothing here is built.** Building any of it needs the owner to pick the passes and products and to create each one on the Creator Dashboard for universe 10774898335; the game then takes the ids. Until now the rules said "No paid random packs or Robux purchasing is in scope" (`AGENTS.md`), so this note is a proposal for the owner, not a change to that rule.

## Ground rules for every spot

- **Cozy, not pay-to-win.** A pass makes the loop smoother or your plot prettier. It never opens a zone, skips the drone-count gates (`Shops` store `drones=`, the Shield Shop's cores) or sells a drone, because the drone count is the game's main progression number.
- **No paid random packs** (standing rule). Geode pulls, Deco Shop rolls and shell stock stay free; Robux can buy a sure thing, never a roll.
- **Ask once, quietly.** A pass shows where its thing already is (a row in a shop, a card in a list) as one small gold chip. At most one pop-up a session, at the moment it would help (the bag is full), never on join.
- **Server owns it.** `MarketplaceService.ProcessReceipt` on the server; a developer product is granted through `transact` with the purchase id as the receipt id, so it is granted once even if Roblox retries (`profile.receipts` already holds such a ledger). Passes are checked with `UserOwnsGamePassAsync` on join and on `PromptGamePassPurchaseFinished`.
- **UI** in the soft kit (`src/Flat.lua`): a gold `Flat.chip` with the Robux mark and price. Gold already means cash and luck (`Flat.VIVID`).

## Game passes (one-time)

| Pass | What it does | Where it is offered | Why it fits | Code it hangs on |
| --- | --- | --- | --- | --- |
| **Auto Sell** | When the bag is full it sells itself wherever you are, at the usual prices. | The bag bar's "full" moment (once a session) and a row in the Gear Shop. | Already built and unreachable: the `autosell` upgrade is paid in Stars and nothing grants Stars (release audit). Seller drones stay the free way. | `Workshop.starLevel(profile,'autosell')`, `scene.autoSellReady` |
| **Twice the Bag** | Your bag holds twice as much. | A gold row beside Big Backpack in the Gear Shop. | The bag is what ends a trip; this is the most-bought kind of pass in mining sims. Still pays nothing extra, only fewer walks. | `scene.bagCapacity`, `Ca.capacity` |
| **Lucky Clover** | One extra clover on every geode pull. | A chip on the geode pull screen. | Luck is a sure, small edge; no random purchase. | `GeodeRope` clovers |
| **Magnetic Boots** | You walk 25% faster. | A row in the Gear Shop (Vacuum tab). | Future tech by name and shape (owner, Dec 6). The world is big (rock folk at 150 to 700 studs out). | character `WalkSpeed` on spawn |
| **Big Plot** | 80 decorations instead of 40 on your plot. | The build mode's "plot is full" line and the Deco Shop. | Purely for the plot. | `Decor.MAX_PLACED` |
| **Plot Glow Set** | Three decorations only this pass gives (for example a neon arch, a crystal lamp, a drone fountain), each Mythic sized. | Pinned at the start of the Deco Shop, shown even out of the rotation. | Cosmetic; visitors see it, which is the ad. | `Decor` catalog, `DecorView` |
| **VIP** | A gold name tag, a "VIP" glass tag over you, 10% more at the sell counter. | A small square in the HUD's column (folded by default, per "HUD stays small"). | Common Roblox expectation; the sale bonus matches the Appraiser's 10% a level, so it is one Appraiser level, not a jump. | `Pro.sell` prices, `Flat.tag` |

## Developer products (bought again)

| Product | What it does | Where it is offered | Why it fits |
| --- | --- | --- | --- |
| **Restock now** | Rolls the Shell Stock (every 600 s) or the Deco Shop (every 300 s) at once, for you. | The restock timer on each shop screen. | Grow a Garden's main product, and both shops already roll on a timer (`Shops.STOCK_EVERY`, `Decor.shelf`). But what comes in is still random, so **owner's call**: if it counts as a paid random pack, leave it out and keep "Buy it now". |
| **Buy it now** | Buys one out-of-stock shell or decoration you can already afford in cash, at its cash price plus Robux. | The NO STOCK card in the Shell Stock and the Deco Shop. | A sure thing. Respects the core gates: only shells your cores already open. |
| **Server Luck** | 15 minutes of double geode luck for **everyone** on the server, announced with your name. | A sign at the hub and a chip on the geode screen. | Bee Swarm and Grow a Garden both sell server-wide boosts; it is social and solo-complete (owner: friend features never need a partner). Stacks the time, not the strength. |
| **Quick Reprint** | Your drones print again at once after you die. | The "reprinting" line on your plot after a death. | Small, only at a sore moment. |
| **Cash pack** | Cash scaled to your next drone's price (like the rock folk's pay, `Shops.Daily.base`). | Only in the cash figure's press (never a pop-up). | Common, but it buys progress: **owner's call**. |

## Order to build, if wanted

1. Auto Sell, Twice the Bag, Magnetic Boots: each a few lines on systems that exist.
2. VIP, Big Plot, Plot Glow Set.
3. Buy it now, Server Luck, Quick Reprint.
4. Restock now and Cash pack only if the owner wants them.

## What the owner has to do

- Pick which of these to have and their prices.
- Create the passes and products on the Creator Dashboard for **DRONEREVOLUTION** (universe 10774898335) and give their ids. The game cannot create them.
- Say whether the old rule "no Robux purchasing" is lifted for these.
