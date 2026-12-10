# Monetization: Robux prices on shop items, and money packs

Owner, Dec 9:
- "game passes should be buying upgrades. not skummy permanent stuff. for example, deco and shells should be able to be bought with robux IF IN STOCK"
- "additionally, all stuff in shops too shoudl have robux equivilants, and there should be a shop ui square where you can buy money with robux"

This replaces the first proposal of the same day (VIP, 2x bag, auto sell and other permanent passes), which the owner turned down.

## What is built

- **A Robux price on every shop thing** (`src/Robux.lua`, bound as `Shops.Robux`): the Gear Shops (one level a press), the Shell Shop, the Deco Shop. A gold button with Roblox's mark and the price sits beside or over the cash price:
  - Gear Shop: right of BUY.
  - Shell Shop: under BUY and NO in the confirm box. The box now opens when you are short of money too, with BUY greyed.
  - Deco Shop: over the price on each card.
- **Same rules as cash**: in stock, the shop's drone cores, the right level, a recipe's dust, standing at the shop. Only the money is not taken. Nothing random is sold; nothing permanent is added beyond the thing bought.
- **The SHOP square** (HUD, right column, gold, a stack of coins; hidden in the intro) opens `src/RobuxView.lua`: four money packs. Each gives a share of your next Drone's price (`Shops.Daily.base`, as the daily reward and the rock folk pay), so a pack keeps its worth as you go:

  | Pack | Robux | Money |
  | --- | --- | --- |
  | Pouch | 25 | 1 Drone's price |
  | Sack | 100 | 5 |
  | Crate | 400 | 25 |
  | Vault | 1000 | 75 |

## How a purchase runs (server, `Server.lua` `scene.robuxAsk`, `scene.robuxTry`, `ProcessReceipt`)

1. The gold button sends `RobuxBuy` {kind, id, round, store}.
2. The server tries the buy on a copy of the save with the same shop function (`Shops.buyGear`, `Shops.buyStock`, `Decor.buy` with `robux=true`). If it would fail, the player is told why and nothing happens.
3. What was asked for is saved on the profile (`robuxAsk`), then Roblox's prompt goes up for the product of that price.
4. `ProcessReceipt` does the buy for real under the purchase's own id (`robux:<PurchaseId>`), so a receipt Roblox sends twice buys once. A restock while paying does not refuse it: the round is the one the prompt went up in.
5. If the thing can no longer be had (bought with cash meanwhile, a full bay), the player gets its cash price instead, and is told so.

## Prices

Roblox needs one developer product per price, so a product is only a price; what it buys is the saved request. A cash price maps to a Robux price by about 0.9 × cash^0.42, rounded up to the next tier (`Robux.CURVE`, `Robux.TIERS`):

| Cash | Robux |
| --- | --- |
| $15 | 5 |
| $300 | 10 |
| $1,200 | 25 |
| $12,000 | 60 |
| $1,000,000 | 400 |
| top | 1000 |

Tiers: 5, 10, 15, 25, 40, 60, 100, 150, 250, 400, 600, 1000. Tune the curve or the tiers in `src/Robux.lua`.

## What the owner has to do

1. On the Creator Dashboard for **DRONEREVOLUTION** (universe 10774898335), create twelve developer products, one at each tier price above. Name them by price, for example "Robux 25".
2. Put each product's id in `Robux.TIERS` (`product=`). Until then every Robux button and the SHOP square are hidden, so the game is safe to publish as it is. A pack or item shows only once its price's product is made.

## Not tested

Nothing here has been played. A real purchase needs the products to exist; Studio's test purchases then work in Play without spending Robux.
