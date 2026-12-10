-- Robux prices (owner, Dec 9: "game passes should be buying upgrades. not
-- skummy permanent stuff. for example, deco and shells should be able to be
-- bought with robux IF IN STOCK"; "all stuff in shops too shoudl have robux
-- equivilants, and there should be a shop ui square where you can buy money
-- with robux"). Robux is a second way to pay for the very thing a shop sells:
-- every check the cash price has (stock, the store's cores, the gear level,
-- a recipe's dust) still holds; only the money is not taken. Nothing is
-- permanent beyond what the thing itself is, and nothing random is sold.
--
-- Roblox needs one developer product per price, so a product here is only a
-- price: what it buys is the request the server saved when the prompt went
-- up (profile.robuxAsk). The owner creates each product on the Creator
-- Dashboard for universe 10774898335 at the price beside it and puts its id
-- in `product`. A price whose product is 0 shows no Robux button.
local R={}
R.GLYPH=utf8.char(0xE002) -- Roblox's own Robux mark, in every Roblox font
R.TIERS={
 {robux=5,product=0},{robux=10,product=0},{robux=15,product=0},{robux=25,product=0},
 {robux=40,product=0},{robux=60,product=0},{robux=100,product=0},{robux=150,product=0},
 {robux=250,product=0},{robux=400,product=0},{robux=600,product=0},{robux=1000,product=0},
}
-- A cash price's Robux tier: about .9 x cash^.42, rounded up to a tier
-- ($15 is 5, $300 is 10, $1,200 is 25, $12,000 is 60, $1M is 400; the top is 1000).
R.CURVE={k=.9,power=.42}
function R.tierFor(cash: number): number
 local want=R.CURVE.k*math.max(1,cash)^R.CURVE.power
 for i,t in ipairs(R.TIERS) do if t.robux>=want then return i end end
 return #R.TIERS
end
function R.tierOf(robux: number): number?
 for i,t in ipairs(R.TIERS) do if t.robux==robux then return i end end
 return nil
end
function R.product(i: number?): number
 local t=i and R.TIERS[i]
 return t and t.product or 0
end
function R.robux(i: number?): number
 local t=i and R.TIERS[i]
 return t and t.robux or 0
end
-- Whether a tier can be bought (its product exists).
function R.on(i: number?): boolean return R.product(i)>0 end
-- A tier by its product id (the receipt names the product).
function R.byProduct(id: number): number?
 for i,t in ipairs(R.TIERS) do if t.product>0 and t.product==id then return i end end
 return nil
end
-- The money packs (the HUD's SHOP square): cash as a share of your next
-- Drone's price (Shops.Daily.base, as the rock folk and the daily reward
-- pay), so a pack is worth the same to someone new and to someone far on.
-- Fixed when the prompt goes up.
R.CASH={
 {id='Pouch',robux=25,share=1,title='Pouch'},
 {id='Sack',robux=100,share=5,title='Sack'},
 {id='Crate',robux=400,share=25,title='Crate'},
 {id='Vault',robux=1000,share=75,title='Vault'},
}
R.CASH_BY_ID={};for _,c in ipairs(R.CASH) do R.CASH_BY_ID[c.id]=c end
function R.cashAmount(Shops: any,p: any,pack: any): number
 return Shops.Daily.nice(Shops.Daily.base(p)*pack.share)
end
-- $12,345 (the server has no Flat).
function R.money(n: number): string
 local s=tostring(math.floor(math.max(0,n)+.5))
 local out=s:reverse():gsub('(%d%d%d)','%1,'):reverse()
 return '$'..out:gsub('^,','')
end
-- How a Robux price reads on a button: the mark and the number.
function R.text(i: number?): string return R.GLYPH..' '..tostring(R.robux(i)) end
-- A request kept on the profile until its receipt comes (or the next one
-- replaces it): only what the shops' own buy functions need.
R.KINDS={Gear=true,Stock=true,Decor=true,Cash=true}
function R.validAsk(a: any): boolean
 return type(a)=='table' and R.KINDS[a.kind]==true and type(a.id)=='string' and #a.id<=40
  and type(a.tier)=='number' and R.TIERS[a.tier]~=nil
end
return R
