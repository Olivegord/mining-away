--!strict
-- Dig Cube: one huge block made of stacked layers of 2D Voronoi cells
-- (vertical prisms). Every layer has its own cell pattern, so cracks never
-- line up between layers. Pure and deterministic from a seed: the server and
-- every client build the same cube; only cut chunks replicate.
--
-- Each cut takes out one chunk, marked on the rock before it goes: a seed
-- cell plus its nearest cuttable neighbors in the same layer, grown to the
-- drone's chunk size. Drones differ: some cut tiny chunks fast, others big
-- slabs that drop more rock (D.chunkScale), and cut-size upgrades scale it
-- further. Ore is hidden inside: the server places secret gems per cell
-- (D.placeGems) that come out when their cell breaks. Each worker role digs
-- its own way (D.STYLES); breaks replicate as ops (D.formatOp/D.parseOp).
--
-- The rendered rock is real solid geometry carved on the server: each chunk's
-- cell prisms (D.prismWedges) are subtracted from solid blocks.
--
-- Digging (server): a cell can be cut only when the cells above its core are
-- gone, so pits open as stepped craters instead of drill shafts. Drones pick
-- seeds at random, weighted toward depth, toward the player, away from each
-- other and toward recent cuts: organic pits that deepen and merge.
local D={}
local halfPlaneOf: (poly: {{number}},cx: number,cz: number,nx: number,nz: number) -> {{number}}
D.WIDTH=88
-- Owner, Nov 22: "the map is getting really hard to navigate while digging!
-- make it so that each layer is overall thinner". Same 44-stud cube (the
-- authored pit is lined to that depth), 14 layers instead of 10: about 3.1
-- studs each (was 4.4), so each step down is a short hop and, with the same
-- RUN, the crater walls slope about 30 degrees (were about 40). The per-layer
-- rules below are scaled by depth so the bottom is as hard and as rich as before.
-- Owner, Nov 23: "make evvvvvvvvery cell bigger and deeper so the map is
-- more navigatible": 9 layers (about 4.9 studs each, was 14 at 3.1) and
-- cells about 1.4x wider (CELL_SCALE). HP_SCALE and BASE_CUT_AREA follow so
-- a cell is about 1.4x the old work for about 3x the rock, and a chunk at
-- cut size 1 is still about one cell.
-- Owner, Nov 23 (test): "add just 3 layers of rock for testing purposes":
-- 3 layers of the same thickness (about 4.9 studs), so the field is about
-- 14.7 studs deep (HEIGHT scales with LAYERS). Set back to 9 for the full dig.
-- Owner, Nov 23 (latest): "ok make it 4 layers" (about 19.6 studs deep).
D.LAYERS=4
-- Owner, Nov 23 (later): "make every single voronoi cell break bigger in
-- width so its easier to navigate": CELL_SCALE 1.4 -> 2.0 (each cell about
-- 2x the area; layers keep their depth). HP_SCALE .23 -> .16 so a cell is
-- about 1.4x the work for about 2x the rock; BASE_CUT_AREA 94 -> 192 so a
-- chunk at cut size 1 is still about one cell; gem chance per volume kept
-- (the per-cell clamp and GEM_MAX_PER_CELL rise with the bigger cells).
D.CELL_SCALE=2.0
D.GAP=0 -- seamless: no crack lines until a drone cuts
D.CORE=.7 -- share of a cell (about its centroid) that must be open above before it can be cut
D.DEPTH_PULL=2^(9/(D.LAYERS-1)) -- per-layer preference for going deeper (2 per old 4.4-stud layer)
D.FOCUS_FALLOFF=15 -- studs; drones favor cells near the player or a tapped spot
-- Owner, Nov 22 (latest): the crew sank narrow shafts that swallowed the
-- player and the camera. A broad bowl instead: gentler walls (about 40
-- degrees) and a floor that steps down one layer at a time.
D.RUN=5.5 -- studs the crater widens per layer
D.LEAD=1 -- the crater aims this many layers below its current floor
D.APEX_RADIUS=9 -- studs around the focus that set the current floor
D.CROWD_RADIUS=7
D.RECENT_TIME=20
D.GROUND=3.8 -- top of the ground plate around the cube
-- The biome ground's slabs (Server scene.biomeSlab, and the client's own
-- copies of them round rendered chunks, RockGhost.ground): this thick, their
-- top this far over GROUND (plus a piece's lift).
D.SKIN_LIFT,D.SKIN_THICK=.03,.2
D.HEIGHT=44*D.LAYERS/9 -- every cube is this deep; its layers vary in thickness inside it
-- Bottom center in world space. The cube is sunk into a pit in the ground
-- east of the hub, its top flush with the ground, so drones mine down into it.
-- It filled Plot 1 of the old plot ring (160 studs out; Map.PlotPit is the
-- plates round it). Since Nov 26 the plots are a grid 104 studs out and
-- never dug (Server: the plot ring's footprint is blocked), so this chunk
-- only anchors the field's grid.
D.CENTER={160,D.GROUND-D.HEIGHT,0}
-- Owner, Nov 22: "the first layer should be a lot hardier, and the others
-- too. it should not melt through them super fast": 2.5x the old first layer
-- (was .2), and steeper with depth (was .4).
D.HP_SCALE=.16
D.HARDNESS_PER_LAYER=.55*9/(D.LAYERS-1) -- the bottom layer takes about 6x the work of the top (per stud of rock)
D.MINE_RADIUS=16 -- studs: drones only cut chunks this close to their player, so you move to keep digging
D.BASE_CUT_AREA=192 -- square studs of top face in a chunk at cutSize 1 (about 16 studs across)
D.MAX_CHUNK=40
D.PAUSE=1.1 -- seconds between the split and the gem-or-nothing reveal
D.TILE=11 -- intact stretches render as one block per tile
-- The dig rock's look, shared by the server blocks and the client pieces,
-- rubble and sealed gem pieces so they always match. Owner, Nov 22: no rock
-- texture, but keep the surface relief and shine: the authored MaterialVariant
-- ROCK_VARIANT (no color map; a normal and a roughness map) when the place
-- has it, else plain SmoothPlastic.
-- Owner, after the relief variant: "the lighting and textures are very ugly.
-- it looked better in pastel". No variant: clean matte rock in the pastel
-- strata below (set ROCK_VARIANT to an authored MaterialVariant name to
-- bring a surface back).
D.ROCK_VARIANT=''
D.ROCK_SHADOWS=true -- the dig rock casts shadows (off before Nov 23 night)
function D.rockLook(): (Enum.Material,string)
 if D.ROCK_VARIANT=='' then return Enum.Material.SmoothPlastic,'' end
 local ok,material,variant=pcall(function()
  local v=game:GetService('MaterialService'):FindFirstChild(D.ROCK_VARIANT)
  if v and v:IsA('MaterialVariant') then return v.BaseMaterial,v.Name end
  return Enum.Material.SmoothPlastic,''
 end)
 if ok then return material,variant end
 return Enum.Material.SmoothPlastic,''
end
D.GEM_CHANCE_ORE=.5 -- per hidden ore cell in a chunk
D.GEM_CHANCE_STONE=.05 -- per plain cell: a lucky find anywhere
D.ROCK_PER_UNIT=150 -- cubic studs of rock per rock drop (bigger chunks drop more)
D.MAX_ROCK_DROPS=4
-- Owner, Nov 28: "there is lag if you just run around breaking pieces. make
-- it so all rock parts slowly shrink over time with a curve that gets
-- faster". A pile of rubble lives RUBBLE_LIFE seconds from its break
-- (server time, the dust part's Born): its pieces shrink by rubbleScale,
-- slowly at first and then faster and faster (1-u^RUBBLE_CURVE), and the
-- server drops the pile as the last of them goes. Rock not vacuumed by then
-- is lost. (Supersedes Nov 23's "picked up when you touch it instead of
-- fading overtime", which kept a pile 900 s.)
-- (Owner, Dec 6: "rock drops should not shrink the way they do, they should
-- wait a while, and then shrink. each rock should have a random lifespan in
-- a LARGE range so that some go after like 5 seconds, while others go way
-- longer. also remove and shrink old ones if you are mining super fast and
-- making too many". A piece now lies full size for its own life and only
-- then shrinks away, over RUBBLE_SHRINK seconds. The server gives each pile
-- a life (pileLife, its part's Life attribute: when its rock is lost); each
-- of its pieces picks its own (pieceLife, RUBBLE_LIFE_MIN up to the pile's)
-- and one piece stays to the pile's end. A player with more than
-- RUBBLE_PILES piles lying has the oldest go now.)
-- (Owner, Dec 6, later: "rework rock piece fading. it happens too fast!
-- find a better solution". A piece no longer shrinks to nothing in a second
-- and a half: over RUBBLE_SHRINK seconds it settles into the ground, eased in
-- and out, shrinking a little (to 1-RUBBLE_SHRINK_BY of its size) and
-- sinking the rest of its height (rubbleSink), so its top meets the rock just
-- as its life ends. It goes the way a stone sinks into mud, not a pop.)
-- (Owner, Dec 8: "rocks shrinking SUCKS. they go away too fast and all at
-- the same time. find a better solution where there is actually
-- permanance. let rocks pile up and stuff". RUBBLE_KEEP: a pile lies until
-- it is vacuumed, with no life of its own (pileLife gives RUBBLE_FOREVER).
-- Only a player with more than RUBBLE_PILES piles lying loses one, the
-- oldest, and its pieces go one after another over RUBBLE_SPREAD seconds,
-- each settling in over RUBBLE_SHRINK. Resting pieces are solid to falling
-- ones (DigCubeView V.PILE_UP), so new rubble lands on old and heaps up.
-- The lives below are the Dec 6 rule, used only with RUBBLE_KEEP off.)
D.RUBBLE_KEEP=true
D.RUBBLE_FOREVER=1e6 -- a kept pile's Life, seconds (about eleven days)
D.RUBBLE_SPREAD=8 -- seconds over which a retired pile's pieces start to go
D.RUBBLE_LIFE=90 -- the longest a pile lies
D.RUBBLE_LIFE_MIN=8 -- the shortest a piece lies (its last RUBBLE_SHRINK settling in)
D.RUBBLE_PILE_MIN=14 -- the shortest a pile lies
D.RUBBLE_SHRINK=4.5 -- seconds a piece takes to settle into the ground at the end of its life
D.RUBBLE_SHRINK_BY=.45 -- how much of its size a piece loses as it settles in (the rest sinks)
D.RUBBLE_PILES=160 -- piles one player can have lying (Dec 8: was 60, when piles went on their own)
-- (Seen in play, Dec 7: 1,270 pieces of rock sank away against 18 vacuumed,
-- most of it cut by a miner while nobody vacuumed. Rock goes into the bag
-- only by a vacuum, yours or a vacuum drone's (owner, Nov 24), so with this
-- many piles of yours lying the crew follows you instead of cutting more,
-- and goes back to work as soon as some are taken: Server scene.digPick.)
-- (Dec 8: piles now lie until vacuumed, so the crew waits on you or a
-- vacuum drone; 40 lets a good heap build first.)
D.RUBBLE_WAIT=40
-- How far through settling in a piece is: 0 at rest, 1 gone (eased in and out).
function D.rubbleSettle(age: number,life: number?): number
 local l=life or D.RUBBLE_LIFE
 local u=math.clamp((age-(l-D.RUBBLE_SHRINK))/D.RUBBLE_SHRINK,0,1)
 return u*u*(3-2*u)
end
function D.rubbleScale(age: number,life: number?): number
 local e=D.rubbleSettle(age,life)
 if e>=1 then return 0 end
 return 1-D.RUBBLE_SHRINK_BY*e
end
-- The part of its full height a settling piece has sunk into the rock.
function D.rubbleSink(age: number,life: number?): number
 return (1-D.RUBBLE_SHRINK_BY)*D.rubbleSettle(age,life)
end
-- u: a random 0..1. Most piles and pieces go early, a few lie a long time.
function D.pileLife(u: number): number
 if D.RUBBLE_KEEP then return D.RUBBLE_FOREVER end
 return D.RUBBLE_PILE_MIN+(D.RUBBLE_LIFE-D.RUBBLE_PILE_MIN)*u^1.5
end
function D.pieceLife(pile: number,u: number): number
 return math.min(pile,D.RUBBLE_LIFE_MIN+math.max(0,pile-D.RUBBLE_LIFE_MIN)*u^1.7)
end
-- The vacuum streak (owner, Dec 6: "no text next to the vacuum other than a
-- counter for like 1x 2x etc. and then it changes colors and gets new
-- particles as you get more of a streak so like yellow red, blue, then
-- white for 200x! this thing should have a bar under it that when it runs
-- out your strreak goes away, and then you get a bonus in your bar"). Every
-- piece the vacuum takes is one more in the streak and fills its bar again;
-- VAC_KEEP seconds without one and it ends. Its tier (VAC_TIERS: yellow,
-- red, blue, white) sets the counter's colour and particles and the share
-- of the streak paid again into the bag when it ends (VAC_BONUS, by tier
-- from 0). Shared: the client shows it, the server bounds what it pays.
-- (Owner, Dec 8: "bonus timer should by like 3x faster decay and also it
-- should take a LOT more sucking ot get to the higher tiers. add mroe tiers
-- too". The bar ran 2.5 s; the tiers were 10, 40, 100, 200.)
D.VAC_KEEP=.85
D.VAC_TIERS={25,100,250,500,1000,2000,4000}
-- (Dec 6: .1/.2/.3/.5, raised by an agent to .3/.5/.75/1 so it could be
-- seen in the bar. Owner, Dec 8: "make the bonus thingy from vacuuming much
-- less": a tenth to a quarter. A 16x streak gives 1, 40x 6, 100x 20, 200x
-- 50; the "+N" flying into the bar is what makes even 1 readable.)
-- (Seven tiers since Dec 8: still a tenth to a quarter, in finer steps, so
-- a 100x streak gives 12, 500x 80, 4000x 1000.)
D.VAC_BONUS={0,.1,.12,.14,.16,.19,.22,.25}
function D.vacTier(n: number): number
 local tier=0
 for i,at in ipairs(D.VAC_TIERS) do if n>=at then tier=i end end
 return tier
end
function D.vacBonus(n: number): number
 return math.floor(math.max(0,n)*D.VAC_BONUS[D.vacTier(n)+1])
end
D.TREASURES=1 -- hidden jackpot cells per cube (6, then 3, then 2; Nov 25: "a lot more rare")
D.TREASURE_GEMS=3
-- Ore tiers follow the existing crystal tiers (Workshop.CRYSTAL_TIERS).
D.ORES={
 {material='Amber',name='Amber',color={255,153,20}},
 {material='RunRuby',name='Ruby',color={226,62,78}},
 {material='RunQuartz',name='Quartz',color={97,177,224}},
 {material='RunViolet',name='Violet',color={152,98,222}},
 {material='Diamond',name='Diamond',color={236,226,246}},
}
-- Sand at the top to slate at the bottom: each layer reads as its own stratum.
D.STRATA={
 {222,198,158},{210,184,146},{196,170,136},{182,158,128},{166,147,124},
 {150,136,120},{133,124,116},{116,110,108},{99,96,100},{84,83,92},
}
local ALPHA='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'

-- Rock color: every layer has its own hue (no darkening with depth, so deep
-- pits stay readable), and each layer shifts across its face toward a second
-- tone, so a single layer reads as a gradient rather than a flat slab. The
-- hues are muted toward stone and lowered in value (LAYER_MUTE, LAYER_VALUE):
-- at full strength the rock was brighter than the effects on top of it.
-- Owner, Nov 22: everything read as one tan-and-gold mush (tan rock, gold
-- beams, amber gems). The strata are now one cool pastel family, pale
-- lilac at the top deepening through periwinkle and powder blue to slate
-- violet at the bottom: depth reads at a glance, the palette stays calm
-- (not candyland), and the warm beams and ores pop against it.
-- Owner, Nov 23 (night): "make teh rock layers more pastel like that
-- reference you found, while keeping lighting dark" (docs/review/media/
-- pastel-dim/pit.png: the pastel rainbow of d74413c). Sand, peach, coral,
-- rose, orchid, periwinkle, sky, teal (then mint and lemon for a full
-- 9-layer dig), mixed with pale stone so they stay pastel. A shallow
-- dig runs sand to teal (LAYER_SPAN), as in the picture; every layer is a
-- different hue from its neighbours, and LAYER_DEEPEN dims the bottom a
-- little, so depth still reads. Earlier the same evening this was a steep
-- lilac-to-slate ramp: {190,196,222} {176,188,218} {164,180,212}
-- {150,170,206} {134,150,194} {118,130,182} {104,112,170} {90,96,152}
-- {76,78,132} {62,62,112}, mute .14, value .86, stone {150,150,166}.
D.LAYER_HUES={
 {238,208,142},{242,170,92},{228,122,86},{216,106,130},{180,110,192},
 {122,126,216},{88,162,216},{80,184,168},{126,198,114},{204,208,98},
}
D.LAYER_SPAN=D.LAYERS>=9 and 10 or 8 -- how much of the ramp the dig's layers run through
D.LAYER_DEEPEN=.28 -- the bottom layer is this much dimmer than the top (evenly in between)
D.LAYER_SHIFT=.22 -- how far a layer's second tone leans toward the next hue (.5 before the pastel ramp: its hues are far apart, and half-mixing them went grey)
D.LAYER_MUTE=.26 -- share of pale stone mixed into every hue (pastel; .14 with the lilac ramp, .5 of a darker stone in d74413c)
D.LAYER_VALUE=1 -- overall brightness of the rock: light, so it stays pastel under the dark lighting (.76 in d74413c)
-- Owner, Nov 22 (after the 14 thinner layers): "there should still be ...
-- color differences between layers!" The depth ramp alone changes too little
-- from one thin layer to the next, so every other layer is a band a step
-- darker and a touch warmer: neighbors read apart at a glance.
D.LAYER_BAND=D.LAYERS>=7 and .14 or 0 -- (only a deep dig needs the banding: its steps are small)
local STONE_TONE={214,206,200} -- pale warm stone (d74413c mixed a dark {132,124,120}, which reads muddy in dim light)
local function mix(a: {number},b: {number},t: number): {number}
 return {a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t}
end
-- The hue ramp sampled by depth, so any layer count spans sand to slate.
local function hueAt(L: number): {number}
 local n=math.min(#D.LAYER_HUES,D.LAYER_SPAN)
 local f=1+math.clamp((L-1)/math.max(1,D.LAYERS-1),0,1)*(n-1)
 local i=math.min(n-1,math.floor(f))
 return mix(D.LAYER_HUES[i],D.LAYER_HUES[i+1],f-i)
end
-- Color of layer L at cube-local x,z.
-- The top layer looks like the ground it replaces (owner, Nov 23: chunks
-- must not turn blue when they load). The server sets this from the ground
-- plate and publishes it (DigField TopColor); nil keeps the strata color.
D.TOP_LOOK=nil :: {color:{number}}?
------------------------------------------------------------------ ground
-- The ground is cut into biomes (owner, Nov 26: "there should be BIOMES so
-- you know what you are mining. so there should still be distinct cells";
-- "biomes should NOT line up with the plots"; then "biomes should overall
-- be larger"). 81 regions about 228 studs across, each one flat colour,
-- borders running through plots at any angle; the earlier smooth
-- mesh-gradient wash (same day) is gone.
--  * kind (hue) = what the ground holds: grass over dirt (warm or cool
--    green) round the hub, then Amber (orange), Ruby (red), Quartz (blue)
--    and Violet (purple) by direction, Diamond on one far side and a
--    placeholder Rock on the other (the layout, BIOME_GREEN below; rings
--    until Dec 3). In an ore biome most gems are its ore (groundGemTier);
--    plain ground gives any ore.
--  * tier (depth of colour) = toughness: soft (pale, by the hub), firm, hard
--    (deep, the far field). Tough ground has more HP and more shovel scoops
--    (groundHardMul, shovelHits) and its rock pays more (groundPriceMul);
--    hard ground can hold Diamond.
-- Owner, Nov 26: "NO VORONOI GIANT TEXTURE PLEASE. IT SHOULD BE COLORED IN
-- GAME WITH PARTS", "each server should be unique". The biomes are made
-- here from the server's WorldSeed (DigField attribute), so the server and
-- every client make the same map with nothing sent; the server lays the
-- ground in parts (Server.lua, biome ground).
D.GROUND_GRADIENT=true -- (the name stays: false turns the biomes off)
-- Owner, Dec 3: "shrink the map a good amount ... by just removing the
-- entire middle hub area ... everything is then much more condensed"; the
-- hub is a sky station now (D.STATION). 1400 across (2048 before).
-- (Owner, Dec 4: "make the map 60% bigger. also instead of having you be able to
-- fall off the world, have it extend forever, but after the last biomes the wall
-- just says far lands and there is nothing there except for like lots of dust
-- particles. this means the actual map is more of a circle from the biome
-- generator and not a perfect square". The map is a circle MAP_R out (700 * 1.6),
-- a little wobbly; every cell past it, and the whole rim of the square, is the
-- Far Lands (BIOMES kind BIOME_FAR): bare dust, always locked, behind a wall that
-- says FAR LANDS, with flat dust ground running on past the plates (Server). The
-- square of plates and cells is wider than the circle so the circle is whole.)
D.MAP_R=1120
D.GROUND_HALF=1344 -- the field's plates run -1344..1344 in x and z
D.GROUND_DEEP=.24 -- (before Dec 1: how far the deeper layers leaned toward the biome's colour)
-- Owner, Dec 1: "think about the little things! for example the colors of
-- rock layers and what they should look like in different biomes". Under
-- its top every ore biome showed the same three layers (dusty rose, muted
-- purple, grey teal: the pastel ramp with a 24% lean), so a Quartz pit and
-- a Ruby pit looked alike one layer down. Each kind's rock now runs from
-- its own ground colour toward its own deep tone, layer by layer, and
-- keeps a little of the pastel ramp so neighbouring layers still differ.
D.BIOME_DEEP={
 {104,36,82}, -- Ruby: wine
 {140,62,38}, -- Amber: rust
 false,false, -- Meadow: grass over dirt (DIRT)
 {28,60,138}, -- Quartz: deep sea
 {60,36,130}, -- Violet: indigo
 {88,94,112}, -- Stone: cool slate
 {40,48,120}, -- Diamond: deep crystal (midnight until Dec 3)
 {44,58,112}, -- Rock (Moonglass): night blue (dark basalt until Dec 8)
}
D.BIOME_DEPTH=.72 -- how far the bottom layer runs to its deep tone
D.BIOME_STRATA=.18 -- share of the pastel ramp kept in every layer
-- name: the key code matches on (RockFolk grounds, colour blends); label:
-- what a player reads (owner, Dec 8: "the first zone can be slate moss,
-- amber zone can be copperleaf, blue is quartzite, red can be cindrite,
-- purple is prismium, diamond / star rocks can be starsteel and the current
-- placeholder area with nothing can be moonglass and be like blueish").
D.BIOMES={
 {name='Ruby',label='Cindrite',ore=2},{name='Amber',label='Copperleaf',ore=1,ground='wood'},{name='Meadow',label='Slate Moss',grass=true},{name='Meadow',label='Slate Moss',grass=true},{name='Quartz',label='Quartzite',ore=3,ground='salt'},{name='Violet',label='Prismium',ore=4},
 {name='Stone'}, -- 7: the hub ground only (HUB_K)
 {name='Diamond',label='Starsteel',ore=5,reflect=.08,ground='glass'}, -- 8: the far rim on one side (owner, Nov 27: a Diamond area; "make the entire diamond area ground a little reflective"; Dec 3: glass, below)
 {name='Rock',label='Moonglass',reflect=.04,placeholder=true}, -- 9: the far rim opposite Diamond, still no ore of its own (owner, Dec 3); Moonglass and blueish since Dec 8
 {name='Far Lands',far=true,placeholder=true}, -- 10: everything past the map's circle (owner, Dec 4): nothing there
}
-- An ore area's ground, as a player reads it: D.ORES[2].ground is 'Cindrite'.
-- (Release playtest, Dec 9: the Shield Shop, its notices and the teleporters
-- said Ruby while the ground's sign and the quests said Cindrite: two names
-- for one zone. A zone is named by its ground; the gem, its pick and its
-- dust keep the ore's name.)
for _,b in ipairs(D.BIOMES) do
 if b.ore and b.label and D.ORES[b.ore] and not D.ORES[b.ore].ground then D.ORES[b.ore].ground=b.label end
end
-- What a player reads for biome key `name` ('Ruby' -> 'Cindrite').
function D.biomeLabel(name: string): string
 for _,b in ipairs(D.BIOMES) do if b.name==name then return b.label or b.name end end
 return name
end
-- Ground kinds (owner, Dec 3): a biome's `ground` says what its rock is
-- made of, top to bottom: how it looks (material, see-through share, shine)
-- and which sounds its hits and breaks make (Soundscape GROUND_SOUNDS).
--  glass: the Diamond edge ("instead of rock. it will be glassy crystals.
--    so it should be a little translucent, and make glass breaking noises").
--  salt: the blue Quartz ring ("i really like salt. for the blue areas make
--    it salt"): Roblox's Salt material, dry grainy crunches.
--  wood: the Amber ring ("for amber i like wood and sort of deep earthy
--    noises"): Wood, wood breaks over deep thuds in dirt.
-- Biomes without one (Ruby, Violet, the meadows, the hub) stay rock.
-- The ground slabs, every layer of dug rock, the breaking cell, its pieces
-- and the chips all take the look (Server rockBlock/skinSlab, RockGhost,
-- DigCubeView.groundPiece).
D.GROUNDS={
-- (Owner, Dec 6: "make sure that the diamond area rocks are reflective and
-- have a glass break sound"; "quartz should have the transparent rocks":
-- Diamond glass is mostly mirror, Quartz salt is see-through.)
 glass={material=Enum.Material.Glass,t=.12,sheen=.22}, -- (Dec 6: "a bit less reflective ... halfway": .45 to .22)
 salt={material=Enum.Material.Salt,t=.35,sheen=.05},
 wood={material=Enum.Material.Wood,t=0,sheen=0},
}
-- The ground kind here (world x, z), or nil for plain rock. (Was also
-- named groundAt until Dec 6, when the owner asked again for glassy,
-- glass-breaking Diamond: the colour groundAt further down shadowed it, so
-- no glass, salt or wood look or sound had shown since Dec 3.)
function D.groundKind(x: number,z: number): string?
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then return nil end
 return D.BIOMES[D.biomeAt(x,z)[3]].ground
end
function D.glassAt(x: number,z: number): boolean return D.groundKind(x,z)=='glass' end
-- Dress a part as ground kind `kind` (server parts: Transparency itself).
-- Its see-through share is kept in the GlassT attribute, so code that shows
-- a hidden part again restores it (D.solidT) instead of making it opaque.
function D.groundLook(part: BasePart,kind: string?)
 local g=kind and D.GROUNDS[kind]
 if not g then return end
 part.Material=g.material;part.MaterialVariant=''
 part.Reflectance=math.max(part.Reflectance,g.sheen)
 if g.t>0 then part.Transparency=g.t;part:SetAttribute('GlassT',g.t) end
end
-- A part's shown transparency: 0, or its glass share.
function D.solidT(part: Instance): number
 local t=part:GetAttribute('GlassT')
 return type(t)=='number' and t or 0
end
-- Grass over dirt (owner, Nov 26: "the start area should be grass, not
-- stone, with dirt underneath"): a grass biome's top layer is its green,
-- the layers under it warm dirt, deepening, with a little of the strata.
D.DIRT={{164,116,76},{142,100,68},{118,86,64}}
D.DIRT_SHARE=.82
-- lean: the share of an ore biome's gems that are its ore.
D.BIOME_TIERS={{name='soft',tough=0,lean=.5},{name='firm',tough=.5,lean=.65},{name='hard',tough=1,lean=.8}}
D.BIOME_N=16 -- seeds per side: regions about 170 studs across (8 over 1400 before Dec 4)
D.BIOME_JITTER=.42 -- seed jitter, a share of a cell (biomeAt searches 5 x 5)
-- The layout (owner, Dec 3: "first there is the main area. then there is
-- green all around for some ways. then it splits into orange, red, blue,
-- and purple. these should not be exact quadrants and have some ringed
-- influence ... then on one side of the map there will be the
-- diamond/black formations, and then on the other side a placeholder
-- rock"). It was rings (Amber, Ruby, Quartz, Violet, Diamond corners).
--  * green: a wobbly belt round the hub out to about BIOME_GREEN.
--  * past it the four ores by direction, in order round the hub (Amber,
--    Ruby, Quartz, Violet), each centred on its own spoke. The borders twist
--    with distance (BIOME_TWIST) and wobble, so the regions are not
--    quadrants. Since
--    Dec 6 the ores also come in rings (BIOME_RING): Amber all round the
--    green, Violet only far out.
--  * the far rim on one side (BIOME_EDGE out, BIOME_EDGE_ARC either side of
--    a spoke between Quartz and Violet) is Diamond, the star spires' ground;
--    the far rim opposite (between Amber and Ruby) is Rock, a placeholder.
-- The spoke the Diamond side faces turns with the world seed.
-- (Owner, Dec 4: "change the map so that the green starter area is not
-- huge": 250 made the green up to a dozen cells, 500 studs and more across.
-- At 130 it is the one to four cells at the very middle; the cell nearest
-- the middle is always green, so you still land on grass.)
-- (Owner, Dec 4 later: "when i said make the green area smaller you made it
-- TOO small": 200, between the two, a ring of a few cells round the landing.)
-- (Owner, Dec 4 night: "the green area should be larger in ONE direction so
-- there is a nice starter area": round the landing the green is BIOME_GREEN
-- out, and on one side it runs out to BIOME_GREEN+BIOME_MEADOW, a meadow
-- BIOME_MEADOW_ARC wide at its root that narrows as it goes. It points at the
-- spoke between Amber and Ruby (the first two ores, opposite the Diamond
-- side), so the starter ground has the first ores along both its flanks.)
D.BIOME_GREEN=170 -- green from the very middle now (the hub is in the sky)
D.BIOME_MEADOW=330
D.BIOME_MEADOW_ARC=math.rad(70)
-- How far out the green runs toward angle `a` (`to`: the meadow's direction).
function D.greenReach(a: number,to: number): number
 local off=math.abs((a-to+math.pi)%(math.pi*2)-math.pi)
 local k=math.clamp(1-off/D.BIOME_MEADOW_ARC,0,1)
 return D.BIOME_GREEN+D.BIOME_MEADOW*k*k*(3-2*k)
end
D.BIOME_ORES={2,1,5,6} -- Amber, Ruby, Quartz, Violet, round the hub
D.BIOME_TWIST=.45 -- radians the borders turn per 1000 studs out
D.BIOME_RING={470,750} -- Amber all round out to the first; Violet only past the second (useBiomes)
D.BIOME_EDGE=750 -- (470 on the 1400 map)
D.BIOME_FAR=10
D.BIOME_EDGE_ARC=math.rad(52)
D.BIOME_ROCK=9 -- the placeholder rock kind
D.BIOME_PLAIN={3,4}
D.BIOME_SOFT,D.BIOME_FIRM=370,720 -- toughness by distance: firm, then hard
-- Colour per kind and tier (soft, firm, hard). The plain ground round the
-- hub is grass now, warm or cool (owner, Nov 26: "make the world more
-- vibrant! the start area should be grass, not stone"; it was pale
-- neutral stone, and Sand before that read yellow). The ores are a step
-- more saturated than the first palette for the same reason; their soft
-- tier stays a clear colour (paler tints read white under the day haze).
D.BIOME_COLORS={
 {{244,134,152},{228,92,116},{192,54,84}},
 {{250,170,94},{238,132,52},{208,98,32}},
 {{142,204,98},{118,184,80},{96,160,66}},
 {{112,196,112},{92,174,98},{74,148,84}},
 {{118,190,246},{76,150,228},{44,106,196}},
 {{184,148,246},{144,102,230},{106,64,196}},
 {{174,176,178},{150,152,156},{124,126,130}},
 {{214,236,242},{180,218,232},{140,190,214}}, -- Diamond: clear near-white crystal (night slate until Dec 3: too dark to read as glass; not blue, so it never reads as the Quartz salt)
 {{184,198,232},{152,170,214},{120,140,192}}, -- Rock (Moonglass): pale moon blue, greyer and softer than the Quartzite blue (warm grey-brown until Dec 8)
 {{206,194,174},{206,194,174},{206,194,174}}, -- Far Lands: pale dust, one tone
}
D.BIOME_SEEDS=nil :: {{number}}? -- {x, z, kind, tier, r, g, b} per seed, row by row from -x,-z
D.biomeSeed=nil :: number?
-- The hub ground (owner, Nov 27: the plots "should also just have the same
-- ground as the middle"; then "radial plots should be grey, as should the
-- entire circular base"): one round region over the hub and the plot ring,
-- kind 7, flat (no wave or patches): grey plots and pad over stone, green
-- walkways over dirt (HUB_GREEN, hubGreyAt below). It is the last entry of BIOME_SEEDS (index HUB_K, flag 1
-- in slot 8); every other region is cut round it.
-- 0 since Dec 3: no hub on the ground (the plots and the pad are on the sky
-- station, D.STATION); the field is green right to the middle.
D.HUB_GROUND_R=0 -- (204 before: the plots' outer corners are 196 out)
D.HUB_COLOR={174,176,178} -- grey; the hub pad's top (Server HubLawn) uses it too
-- The walkways stay green (owner, Nov 27: "the walkways should still be
-- green"): only the plots and the pad are grey; the lanes between plots and
-- the ring round the pad are the old lawn, grass over dirt.
D.HUB_GREEN={126,196,96}
-- The sky station (owner, Dec 3: "the hub will now be a spacestation in the
-- upper atmosphere. all you see is the distant ground ... the middle is a
-- hollow hole where you drop down and land. you can then get extracted back
-- up"). The hub pad, the plot ring and the stands stand on a deck STATION.y
-- over the middle of the field, round a hole STATION.hole across; walk into
-- the hole and you fall, steering (SkyStation, client), and land soft. Pads
-- on the ground (EXTRACT) lift you back up. Above SKY_OVER over the ground
-- a player is on the station: no locked-ground strain, no digging there.
D.STATION={y=700,deck=699.9,hole=8,arrive=30} -- the pad's top, the plot decks' top, the hole's radius (inside its lip; 21 before Dec 8, "the circle is too big"), where a lift sets you down (radius: on the glass)
D.SKY_OVER=200
function D.inSky(y: number): boolean return y>D.GROUND+D.SKY_OVER end
-- Extraction pads (owner's pick, Dec 3: "Extraction pads on the ground"):
-- one under the hole, a ring in the green, a ring out in the ores; the same
-- spots on every server. Stand on one for `hold` seconds to be lifted.
-- (hold 3 -> 1.5, owner Dec 4 later: "rework the charging for teleporting"; SkyStation.padGlow draws it)
-- (Owner, Dec 8: "make sure that you unlock the teleport stations in the shop
-- for each zone one by one. more upgrades". The ten pads on two fixed rings
-- (340 and 770 out) are gone: none stood in Ruby or Quartz, and any could be
-- used from the start. Now the middle pad, always open, and one pad in the
-- heart of each ore zone, placed from the world seed when the biomes are
-- made (D.placePads, from useBiomes): site {x, z, ore}. Each is bought at a
-- shop in zone order (Shops THINGS tele1..tele5, MA_Pads) and only lifts
-- whoever owns it (SkyStation.step; the others see it dark).)
D.EXTRACT={r=9,hold=1.5,clear=16,sites={{0,0}}}
-- A zone's pad: in the zone's cell whose distance from the hub is the
-- median of the zone's cells (its heart, not its doorstep), PULL studs from
-- that cell's seed toward the hub (the seed itself keeps the zone's ore
-- spires), with FIT studs round it all the zone's ground, inside the map.
D.PADS={PULL=44,FIT=26,EDGE=90}
function D.placePads()
 local sites={{0,0}}
 local seeds=D.BIOME_SEEDS
 if seeds then
  for ore=1,#D.ORES do
   local kind
   for k,b in ipairs(D.BIOMES) do if b.ore==ore then kind=k;break end end
   local cells={}
   for k,s in ipairs(seeds) do
    if s[3]==kind and k~=D.HUB_K then table.insert(cells,{k=k,d=math.sqrt(s[1]*s[1]+s[2]*s[2])}) end
   end
   table.sort(cells,function(a,b) return a.d<b.d end)
   local target=#cells>0 and cells[math.max(1,math.floor((#cells+1)/2))].d or 0
   table.sort(cells,function(a,b)
    local da,db=math.abs(a.d-target),math.abs(b.d-target)
    if da~=db then return da<db end
    return a.k<b.k
   end)
   local placed=false
   for _,c in ipairs(cells) do
    local s=seeds[c.k]
    local d=math.max(1,c.d)
    for _,pull in ipairs({D.PADS.PULL,D.PADS.PULL*.5,D.PADS.PULL*1.5,0}) do
     local x,z=s[1]-s[1]/d*pull,s[2]-s[2]/d*pull
     local _,at=D.biomeAt(x,z)
     local ok=math.sqrt(x*x+z*z)<D.MAP_R-D.PADS.EDGE and seeds[at][3]==kind
     for i=0,7 do
      if not ok then break end
      local a=i*math.pi/4
      ok=D.biomeAt(x+math.cos(a)*D.PADS.FIT,z+math.sin(a)*D.PADS.FIT)[3]==kind
     end
     if ok then table.insert(sites,{x,z,ore});placed=true;break end
    end
    if placed then break end
   end
  end
 end
 D.EXTRACT.sites=sites
end
-- The ground sell station (owner, Dec 4: "add a sell station at the very middle
-- of the map where selling drones will go"): beside the middle pad, where you
-- land. Its ground is never dug (Server F.blocked).
D.SELL={x=0,z=-30,clear=14}
-- The landing plot (owner, Dec 4: "make the area around the main teleporter
-- unminable stone plot. so that is where the sell station and teleporter are so
-- you cant mine under them"): a round stone slab under the middle pad and the
-- sell station. Never dug (Server F.blocked); no grass, decor or spires on it.
-- (Owner, Dec 4 later: "make the ground pad area larger": 52 -> 80.)
D.LANDING={r=80,color={150,152,156}}
function D.inExtract(x: number,z: number,margin: number?): boolean
 local r=D.EXTRACT.r+(margin or 0)
 for _,s in ipairs(D.EXTRACT.sites) do
  local dx,dz=x-s[1],z-s[2]
  if dx*dx+dz*dz<r*r then return true end
 end
 return false
end
-- Square plots on the ring (owner, Nov 29: "do the ring, with square
-- plots"; they were wedges 80..176 out): `count` squares `size` studs a side,
-- centres `radius` out, each squared to its spoke and facing the hub, so a
-- base can be built on a plain grid. 80 at 152 is the biggest square that
-- leaves a 12-stud lane between neighbours at their inner corners; they run
-- 112 out to 196 (corners). Map.PlotRing (tools/studio_square_plots.lua)
-- matches these numbers.
D.HUB_PLOTS={radius=152,size=80,count=8}
-- Point x,z in plot k's own frame (k from 0; plot k's centre on the spoke at
-- k*360/count degrees): u out along its spoke from the hub, v across it.
local function plotFrame(x: number,z: number,k: number): (number,number)
 local th=k*math.pi*2/D.HUB_PLOTS.count
 local c,s=math.cos(th),math.sin(th)
 return x*c+z*s,-x*s+z*c
end
-- Grey here (a plot or the pad) rather than a green walkway?
function D.hubGreyAt(x: number,z: number): boolean
 if x*x+z*z<68*68 then return true end
 local P=D.HUB_PLOTS
 local step=math.pi*2/P.count
 local k=math.floor(math.atan2(z,x)/step+.5)%P.count -- the nearest spoke
 local u,v=plotFrame(x,z,k)
 local h=P.size/2
 return math.abs(u-P.radius)<=h and math.abs(v)<=h
end
-- The plots as convex pieces (one square each, corners in world x,z).
function D.hubPlotPieces(): {{{number}}}
 local P=D.HUB_PLOTS
 local out={}
 local h=P.size/2
 for k=0,P.count-1 do
  local th=k*math.pi*2/P.count
  local c,s=math.cos(th),math.sin(th)
  local q={}
  for _,uv in ipairs({{P.radius-h,-h},{P.radius+h,-h},{P.radius+h,h},{P.radius-h,h}}) do
   table.insert(q,{uv[1]*c-uv[2]*s,uv[1]*s+uv[2]*c})
  end
  table.insert(out,q)
 end
 return out
end
-- Landmarks (owner, Nov 27: "the map is super duper flat rn. lets add some
-- structures ... in a far out field"; then "that arch woudl look cool in
-- ruby. so that is now the ruby area decoration and it spawns on a random
-- ruby" area). Each is authored once in Map.Landmarks (Edit shows it at its
-- authored spot, `at`); every server picks one biome of its `kind` from the
-- world seed and the server moves the model to that biome's middle, turned
-- to the nearest quarter facing the hub. Server and clients get the same
-- site with nothing sent. No ore spire (OreSpires) or grass bit
-- (BiomeDecor) lands on the footprint. (Owner, Dec 6: "all structures
-- should extend underground ... remove any flat bases ... EXTEND the models
-- to go down like 5 layers! so you can mine under and even around them
-- without it looking funky": every model reaches LANDMARK_ROOT under the
-- ground, below the dig's floor, and the footprint digs like anywhere else;
-- only the landing is never dug, D.neverDug.)
--  kind: the biome kind it stands in, or kinds: any of these (one landmark
--  per biome either way).
--  at: the authored base point (x, z); local frame -Z faces the hub.
--  w: half the footprint across (local X); front, back: how far it reaches
--  toward the hub and away (local -Z and +Z).
D.LANDMARKS={
 -- (Owner, Dec 6: "these will be in the ruby area. the purple area will hold
 -- the arches currently in ruby": the leaning pillars are Ruby's, the arches
 -- Violet's.)
 {name='Pillars',kind=1,at={-700,500},w=150,front=56,back=70}, -- two leaning notched pillars, fallen slabs, small ruins, a Ruby biome (tools/studio_pillars.lua)
 {name='Lancets',kind=5,at={-450,-450},w=80,front=56,back=42}, -- a gothic window frame and its smaller twin, a Quartz biome (tools/studio_lancets.lua)
 {name='Colonnade',kind=6,at={-700,120},w=140,front=84,back=38}, -- the ruined arches, a Violet biome (tools/studio_colonnade.lua)
 -- (Owner, Dec 6: "rework locations. move one of the big structures to
 -- ruby": the aqueduct goes back to Ruby, next to the pillars, so the
 -- ground open for testing has a big one too; Violet keeps the colonnade.)
 {name='Aqueduct',kind=1,at={-700,-300},w=180,front=34,back=34}, -- a broken arcade of banded columns, another Ruby biome (tools/studio_aqueduct.lua)
 {name='StarSpires',kind=8,at={850,-850},w=110,front=110,back=110}, -- black spires and glowing stars, a Diamond biome (tools/studio_star_spires.lua)
 -- (Owner, Dec 6: "for diamond add more of those structures in different
 -- 'islands' around": copies of the same model, `model`, each in another
 -- Diamond biome at least `apart` studs from any other of that model, with
-- `within` of the footprint on Diamond ground (not spilling onto Quartz). They
 -- are `extra`: placed where the Diamond ground has room, else left out.)
 {name='StarSpires2',model='StarSpires',extra=true,apart=300,within=.9,kind=8,at={850,-850},w=110,front=110,back=110},
 {name='StarSpires3',model='StarSpires',extra=true,apart=300,within=.9,kind=8,at={850,-850},w=110,front=110,back=110},
 {name='StarSpires4',model='StarSpires',extra=true,apart=300,within=.9,kind=8,at={850,-850},w=110,front=110,back=110},
 -- (Owner, Dec 6, of the broken arch: "this can also be used anywhere
 -- really": last, so it takes whatever biome the others left.)
 {name='Span',kinds={2,3,4,9,1,5,6},at={-450,300},w=130,front=40,back=40}, -- a broken arch on one ringed leg, any biome (tools/studio_span.lua)
}
D.LANDMARK_ROOT=24 -- studs every landmark reaches under D.GROUND (the dig is D.HEIGHT, about 19.6, deep)
D.LANDMARK_SALT=27112026
local landmarkCache: {any}?=nil
local landmarkFor: number?=nil
-- This server's landmark sites: {name, x, z, face {x, z} (unit, toward the
-- hub), rect {x0, z0, x1, z1}}. Empty until the biomes are made.
function D.landmarkSites(): {any}
 if not D.BIOME_SEEDS then return {} end
 if landmarkCache and landmarkFor==D.biomeSeed then return landmarkCache end
 local out={}
 local half=D.GROUND_HALF-12
 local clear=math.max(D.HUB_GROUND_R+40,D.STATION.arrive+80) -- (the landing middle stays open)
 for li,l in ipairs(D.LANDMARKS) do
  local R=D.rng(math.floor(math.abs(D.biomeSeed or 0))%2147483000+D.LANDMARK_SALT+li*7919)
  local picks={}
  local kinds={}
  for _,kd in ipairs(l.kinds or {l.kind}) do kinds[kd]=true end
  for k,seed in ipairs(D.BIOME_SEEDS) do if kinds[seed[3]] and k~=D.HUB_K then table.insert(picks,k) end end
  -- shuffle, then take the first that fits
  for i=#picks,2,-1 do local j=math.floor(R(1,i+.999));picks[i],picks[j]=picks[j],picks[i] end
  local placed=false
  for _,k in ipairs(picks) do
   -- from the biome's seed, slid toward the hub (staying in the biome) until it fits
   local sx,sz=D.BIOME_SEEDS[k][1],D.BIOME_SEEDS[k][2]
   local sd=math.sqrt(sx*sx+sz*sz)
   for slide=0,240,20 do
   local x,z=sx-sx/sd*slide,sz-sz/sd*slide
   local fx,fz
   if math.abs(x)>=math.abs(z) then fx,fz=(x>0 and -1 or 1),0 else fx,fz=0,(z>0 and -1 or 1) end
   -- local -Z is the face; local X is face x up = (-fz, fx)
   local rx,rz=-fz,fx
   local xs,zs={},{}
   for _,c in ipairs({{-l.w,-l.front},{l.w,-l.front},{-l.w,l.back},{l.w,l.back}}) do
    -- local (a, b) -> world: a along local X, -b along the face
    table.insert(xs,x+rx*c[1]-fx*c[2]);table.insert(zs,z+rz*c[1]-fz*c[2])
   end
   local x0,x1,z0,z1=math.min(table.unpack(xs)),math.max(table.unpack(xs)),math.min(table.unpack(zs)),math.max(table.unpack(zs))
   local nx,nz=math.clamp(0,x0,x1),math.clamp(0,z0,z1)
   local overlaps=false
   for _,s in ipairs(out) do
    if x0<s.rect[3] and x1>s.rect[1] and z0<s.rect[4] and z1>s.rect[2] then overlaps=true end
   end
   for _,s in ipairs(out) do if s.biome==k then overlaps=true end end -- one landmark per biome
   if l.apart then -- copies of one model stand apart, each on its own island
    for _,s in ipairs(out) do
     if s.model==(l.model or l.name) and (s.x-x)^2+(s.z-z)^2<l.apart*l.apart then overlaps=true end
    end
   end
   for _,e in ipairs(D.EXTRACT.sites) do -- never over an extraction pad
    local m=D.EXTRACT.clear
    if e[1]>x0-m and e[1]<x1+m and e[2]>z0-m and e[2]<z1+m then overlaps=true end
   end
   -- (`within`: the share of the footprint that must be the landmark's own
   -- ground, so a Diamond island does not stand half on Quartz.)
   if l.within and not overlaps then
    local hit=0
    for i=0,6 do for j=0,6 do
     if kinds[D.biomeAt(x0+(x1-x0)*i/6,z0+(z1-z0)*j/6)[3]] then hit+=1 end
    end end
    if hit/49<l.within then overlaps=true end
   end
   if x0>-half and x1<half and z0>-half and z1<half and nx*nx+nz*nz>clear*clear and not overlaps
    and kinds[D.biomeAt(x,z)[3]] then
    table.insert(out,{name=l.name,model=l.model or l.name,x=x,z=z,face={fx,fz},rect={x0,z0,x1,z1},biome=k})
    placed=true
    break
   end
   end
   if placed then break end
  end
 end
 landmarkCache,landmarkFor=out,D.biomeSeed
 return out
end
-- The frame a landmark's authored model moves by: authored base -> site.
function D.landmarkMove(name: string): CFrame?
 for _,l in ipairs(D.LANDMARKS) do
  if l.name==name then
   for _,s in ipairs(D.landmarkSites()) do
    if s.name==name then
     local from=Vector3.new(l.at[1],D.GROUND,l.at[2])
     local to=Vector3.new(s.x,D.GROUND,s.z)
     -- authored: facing +X (the hub was east of the authored spot)
     local a=CFrame.lookAt(from,from+Vector3.xAxis)
     local b=CFrame.lookAt(to,to+Vector3.new(s.face[1],0,s.face[2]))
     return b*a:Inverse()
    end
   end
  end
 end
 return nil
end
-- Ground that is never dug: the landing plot alone (landmarks dig, above).
function D.neverDug(x: number,z: number,margin: number?): boolean
 local m=margin or 0
 return D.LANDING~=nil and D.HUB_GROUND_R<=0 and x*x+z*z<(D.LANDING.r+m)^2
end
-- On the landing or a landmark's footprint (what decor and spires keep off).
function D.inLandmark(x: number,z: number,margin: number?): boolean
 local m=margin or 0
 if D.LANDING and D.HUB_GROUND_R<=0 and x*x+z*z<(D.LANDING.r+m)^2 then return true end
 for _,s in ipairs(D.landmarkSites()) do
  local r=s.rect
  if x>r[1]-m and x<r[3]+m and z>r[2]-m and z<r[4]+m then return true end
 end
 return false
end
-- A biome's ground sheen (BIOMES[k].reflect): the ground slabs and the top
-- layer of dug rock take it.
function D.groundReflect(x: number,z: number): number
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then return 0 end
 return D.BIOMES[D.biomeAt(x,z)[3]].reflect or 0
end
D.HUB_SIDES=64
-- Every kind in one piece (owner, Dec 6: "everything should be connected"):
-- on the seed grid (N a side, row by row) a kind's largest connected group
-- stays; a cell or clump cut off from it becomes the kind most of its
-- neighbours are. The two greens count as one kind; the Far Lands are left.
function D.connectBiomes(out: {{number}},N: number)
 local function group(kind: number): number return kind==D.BIOME_PLAIN[2] and D.BIOME_PLAIN[1] or kind end
 local STEPS={{1,0},{-1,0},{0,1},{0,-1}}
 for _=1,16 do
  local comp,size={},{}
  local n=0
  for k=1,#out do
   if not comp[k] then
    n+=1
    local g=group(out[k][3])
    local stack={k};comp[k]=n
    local count=0
    while #stack>0 do
     local c=table.remove(stack) :: number
     count+=1
     local ci,cj=(c-1)%N,math.floor((c-1)/N)
     for _,o in ipairs(STEPS) do
      local i2,j2=ci+o[1],cj+o[2]
      if i2>=0 and i2<N and j2>=0 and j2<N then
       local q=j2*N+i2+1
       if not comp[q] and group(out[q][3])==g then comp[q]=n;table.insert(stack,q) end
      end
     end
    end
    size[n]=count
   end
  end
  local main={}
  for k=1,#out do
   local g=group(out[k][3])
   if not main[g] or size[comp[k]]>size[main[g]] then main[g]=comp[k] end
  end
  local changes={}
  for k=1,#out do
   local g=group(out[k][3])
   if g~=D.BIOME_FAR and comp[k]~=main[g] then
    local ci,cj=(k-1)%N,math.floor((k-1)/N)
    local tally,best,bestN={},nil,0
    for _,o in ipairs(STEPS) do
     local i2,j2=ci+o[1],cj+o[2]
     if i2>=0 and i2<N and j2>=0 and j2<N then
      local q=j2*N+i2+1
      local h=group(out[q][3])
      if h~=D.BIOME_FAR and comp[q]==main[h] then
       tally[h]=(tally[h] or 0)+1
       if tally[h]>bestN then best,bestN=h,tally[h] end
      end
     end
    end
    if best then changes[k]=best end
   end
  end
  if next(changes)==nil then break end
  for k,kind in pairs(changes) do
   local sd=out[k]
   local c=D.BIOME_COLORS[kind][sd[4]]
   sd[3]=kind;sd[5],sd[6],sd[7]=c[1],c[2],c[3]
  end
 end
end
D.HUB_K=nil :: number?
-- Make this server's biomes from its world seed (again only if it changed).
function D.useBiomes(seed: number)
 if D.biomeSeed==seed and D.BIOME_SEEDS then return end
 local R=D.rng(math.floor(math.abs(seed))%2147483000*3+911)
 local N,H,J=D.BIOME_N,D.GROUND_HALF,D.BIOME_JITTER
 local cs=2*H/N
 local phase=R(0,math.pi*2)
 local out={}
 for j=0,N-1 do
  for i=0,N-1 do
   local x=-H+(i+.5+R(-J,J))*cs
   local z=-H+(j+.5+R(-J,J))*cs
   local d=math.sqrt(x*x+z*z)
   local a=math.atan2(z,x)
   local r=d+40*math.sin(3*a+phase)+R(-22,22)
   local kind
   if i==0 or j==0 or i==N-1 or j==N-1 or d+30*math.sin(5*a+phase*2)>D.MAP_R then
    kind=D.BIOME_FAR
   elseif r<D.greenReach(a,phase+math.pi) then
    kind=D.BIOME_PLAIN[R()<.5 and 1 or 2]
   else
    -- the Diamond spoke is `phase`; Rock faces it across the hub
    local function off(to: number): number return math.abs((a-to+math.pi)%(math.pi*2)-math.pi) end
    local arc=D.BIOME_EDGE_ARC+R(-.08,.08)
    if r>=D.BIOME_EDGE and off(phase)<arc then
     kind=8
    elseif r>=D.BIOME_EDGE and off(phase+math.pi)<arc then
     kind=D.BIOME_ROCK
    else
     -- spokes: Amber at Rock-45 deg, Ruby Rock+45, Quartz Diamond-45,
     -- Violet Diamond+45 (so Diamond sits between Quartz and Violet)
     local t=(a-(phase+math.pi)+math.pi*.5-D.BIOME_TWIST*(d/1000)+R(-.1,.1))%(math.pi*2)
     local slot=math.floor(t/(math.pi/2))
     -- (Owner, Dec 6: "purple should not be RIGHT NEXT to the start area, and
     -- there is currently no amber". The four spokes met at the green, so
     -- Violet touched the landing on its side, and the meadow lobe with the
     -- Rock rim behind it covered most of Amber's own spoke. Now the ores
     -- also come in rings: all round the green it is Amber out to
     -- BIOME_RING[1]; from there to BIOME_RING[2] Amber, Ruby and Quartz hold
     -- their spokes and Ruby holds Violet's as well; only past that is there
     -- Violet. The rings wobble a little with `r`.)
     -- (Same day, of a preview: "get a LITTLE less randomness"; "i dont like
     -- the tiny one cell islands. everything should be connected": the
     -- random patches are gone, the wobbles about half, and after the
     -- layout every kind is made one piece (below).)
     local ring=r<D.BIOME_RING[1]+R(-14,14) and 1 or r<D.BIOME_RING[2]+R(-18,18) and 2 or 3
     if ring==1 then slot=0
     elseif ring==2 and slot==3 then slot=1 end
     kind=D.BIOME_ORES[slot+1]
    end
   end
   local tier=d<D.BIOME_SOFT and 1 or d<D.BIOME_FIRM and 2 or 3
   -- A faint shade apart, so two of one kind side by side still read as two.
   local shade=1+R(-.025,.025)
   if kind==D.BIOME_FAR then tier=3;shade=1 end
   local c=D.BIOME_COLORS[kind][tier]
   local function ch(v: number): number return math.clamp(math.floor(v*shade+.5),0,255) end
   table.insert(out,{x,z,kind,tier,ch(c[1]),ch(c[2]),ch(c[3])})
  end
 end
 -- Where you land is grass: the seed nearest the middle is always green.
 do
  local best,bestD=nil,math.huge
  for _,s in ipairs(out) do
   local d=s[1]*s[1]+s[2]*s[2]
   if d<bestD then best,bestD=s,d end
  end
  if best and not D.BIOMES[best[3]].grass then
   local c=D.BIOME_COLORS[D.BIOME_PLAIN[1]][1]
   best[3]=D.BIOME_PLAIN[1];best[4]=1;best[5],best[6],best[7]=c[1],c[2],c[3]
  end
 end
 D.connectBiomes(out,N)
 D.HUB_K=nil
 if D.HUB_GROUND_R>0 then
  local g=D.HUB_GREEN
  table.insert(out,{0,0,7,1,g[1],g[2],g[3],1})
  D.HUB_K=#out
 end
 D.BIOME_SEEDS=out;D.biomeSeed=seed;D.biomePolys={}
 D.placePads()
end
-- Keep the side of the line nx*x+nz*z=c where the value is <= c.
function D.clipHalf(poly: {{number}},nx: number,nz: number,c: number): {{number}}
 local out={}
 local n=#poly
 for i=1,n do
  local a,b=poly[i],poly[i%n+1]
  local da,db=nx*a[1]+nz*a[2]-c,nx*b[1]+nz*b[2]-c
  if da<=0 then table.insert(out,a) end
  if (da<0 and db>0) or (da>0 and db<0) then
   local t=da/(da-db)
   table.insert(out,{a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t})
  end
 end
 return out
end
-- A convex polygon cut to the rectangle x0..x1, z0..z1.
function D.clipRect(poly: {{number}},x0: number,z0: number,x1: number,z1: number): {{number}}
 poly=D.clipHalf(poly,-1,0,-x0);if #poly<3 then return poly end
 poly=D.clipHalf(poly,1,0,x1);if #poly<3 then return poly end
 poly=D.clipHalf(poly,0,-1,-z0);if #poly<3 then return poly end
 return D.clipHalf(poly,0,1,z1)
end
-- Biome k's region (its Voronoi cell inside the field), with its box.
-- The hub ground's outline: a HUB_SIDES-gon round HUB_GROUND_R (vertices
-- on the circle, so a point inside the polygon is inside the circle).
function D.hubPoly(): {{number}}
 local out={}
 local R,n=D.HUB_GROUND_R,D.HUB_SIDES
 for i=0,n-1 do
  local a=(i/n)*math.pi*2
  table.insert(out,{math.cos(a)*R,math.sin(a)*R})
 end
 return out
end
-- Convex polygon `poly` minus the hub polygon, as convex pieces: the part
-- outside edge 1, then of the rest the part outside edge 2, and so on.
function D.cutHub(poly: {{number}}): {{{number}}}
 local R,n=D.HUB_GROUND_R,D.HUB_SIDES
 if R<=0 then return {poly} end
 -- (Fast path: a piece whose box clears the circle.)
 local lo,hi={math.huge,math.huge},{-math.huge,-math.huge}
 for _,v in ipairs(poly) do lo={math.min(lo[1],v[1]),math.min(lo[2],v[2])};hi={math.max(hi[1],v[1]),math.max(hi[2],v[2])} end
 if lo[1]>R or hi[1]<-R or lo[2]>R or hi[2]<-R then return {poly} end
 local out={}
 local rest=poly
 local c=R*math.cos(math.pi/n)
 for i=0,n-1 do
  local a=(i+.5)/n*math.pi*2
  local nx,nz=math.cos(a),math.sin(a)
  local piece=D.clipHalf(rest,-nx,-nz,-c)
  if #piece>=3 then table.insert(out,piece) end
  rest=D.clipHalf(rest,nx,nz,c)
  if #rest<3 then break end
 end
 return out
end
function D.biomePoly(k: number): ({{number}},{number})
 local cache=D.biomePolys and D.biomePolys[k]
 if cache then return cache.poly,cache.box end
 local seeds=D.BIOME_SEEDS :: {{number}}
 local N,H=D.BIOME_N,D.GROUND_HALF
 local s=seeds[k]
 if k==D.HUB_K then
  local poly=D.hubPoly()
  local R=D.HUB_GROUND_R
  D.biomePolys=D.biomePolys or {}
  D.biomePolys[k]={poly=poly,box={-R,-R,R,R}}
  return poly,D.biomePolys[k].box
 end
 local i,j=(k-1)%N,(k-1)//N
 local poly={{-H,-H},{H,-H},{H,H},{-H,H}}
 for jj=math.max(0,j-2),math.min(N-1,j+2) do
  for ii=math.max(0,i-2),math.min(N-1,i+2) do
   local o=seeds[jj*N+ii+1]
   if o~=s and #poly>=3 then
    local nx,nz=o[1]-s[1],o[2]-s[2]
    poly=D.clipHalf(poly,nx,nz,(o[1]*o[1]+o[2]*o[2]-s[1]*s[1]-s[2]*s[2])*.5)
   end
  end
 end
 local box={math.huge,math.huge,-math.huge,-math.huge}
 for _,v in ipairs(poly) do
  box[1]=math.min(box[1],v[1]);box[2]=math.min(box[2],v[2]);box[3]=math.max(box[3],v[1]);box[4]=math.max(box[4],v[2])
 end
 D.biomePolys=D.biomePolys or {}
 D.biomePolys[k]={poly=poly,box=box}
 return poly,box
end
-- The pieces of the biome map inside a rectangle: {poly, k} each.
function D.biomePieces(x0: number,z0: number,x1: number,z1: number): {any}
 local out={}
 if not D.BIOME_SEEDS then return out end
 for k=1,#(D.BIOME_SEEDS :: {{number}}) do
  local poly,box=D.biomePoly(k)
  if box[1]<x1 and box[3]>x0 and box[2]<z1 and box[4]>z0 then
   local piece=D.clipRect(poly,x0,z0,x1,z1)
   if #piece>=3 then table.insert(out,{poly=piece,k=k}) end
  end
 end
 return out
end
-- The biome at world x,z: its seed entry {x,z,kind,tier,r,g,b} and index.
-- Seeds sit on a jittered grid (under half a cell), so the nearest is
-- always within two cells of the point's own.
local NO_BIOME={0,0,3,1,232,222,100}
function D.biomeAt(x: number,z: number): ({number},number)
 if not D.BIOME_SEEDS then return NO_BIOME,0 end
 local hub=D.HUB_K
 if hub and x*x+z*z<D.HUB_GROUND_R*D.HUB_GROUND_R then return (D.BIOME_SEEDS :: {{number}})[hub],hub end
 local N=D.BIOME_N
 local cs=2*D.GROUND_HALF/N
 local gi=math.clamp(math.floor((x+D.GROUND_HALF)/cs),0,N-1)
 local gj=math.clamp(math.floor((z+D.GROUND_HALF)/cs),0,N-1)
 local seeds=D.BIOME_SEEDS :: {{number}}
 local best,bestD=gj*N+gi+1,math.huge
 for j=math.max(0,gj-2),math.min(N-1,gj+2) do
  for i=math.max(0,gi-2),math.min(N-1,gi+2) do
   local k=j*N+i+1
   local s=seeds[k]
   local dx,dz=s[1]-x,s[2]-z
   local d=dx*dx+dz*dz
   if d<bestD then best,bestD=k,d end
  end
 end
 return seeds[best],best
end
-- Locked ground (owner, Nov 27: "there is no solution for fog. instead,
-- just have it damage the player when you are in the biome you have not
-- unlocked yet ... render forcefield walls at each of the borders"): an ore
-- biome whose ore is past UNLOCKED_ORE (1 Amber, 2 Ruby, 3 Quartz, 4 Violet,
-- 5 Diamond). Grass and the hub are never locked. The server drains health
-- there (Server.lua, scene.zoneStep); clients draw the borders
-- (BorderField.lua). One number for everyone for now (testing: up to Ruby).
D.UNLOCKED_ORE=1
-- Owner, Dec 1: "you should add the system for drone amount unlocks
-- areas!". Each ore ring opens at a number of drones (every body counts:
-- miners and helpers). RING_DRONES[ore] is that number; Amber is open from
-- the start. The server works out each player's ring (ringsFor, published
-- as MA_Rings with the count as MA_Drones) and checks with it; a client
-- sets its own UNLOCKED_ORE from MA_Rings, so its veils and walls
-- (BorderField) are its player's.
-- (Dec 3, the endless ladder: spread out like Bee Swarm's bee gates, 5 to
-- 35 bees. A new player has 7 drones; the crew ladder runs to 26 more.)
-- (Dec 3, later: the rings no longer open by themselves. The count is your
-- drone cores, and RING_DRONES[ore] is the cores it takes to extend your
-- shield over that ore's area at the Shield Shop: Shops.unlockArea, saved as
-- profile.areas, still published as MA_Rings. ringsFor is no longer used by
-- the server.)
-- (Dec 6, the progression rework, Shops.STORES: 8, 12, 20, 30; was 10, 16,
-- 24, 32. The shops open between them: 5, 15, 25.)
D.RING_DRONES={0,8,12,20,30}
-- Rock pays more the farther out its ring (Amber 1x .. Diamond 16x), on top
-- of layer and toughness, so a new ring is a jump in income, as a new field
-- is in Bee Swarm. Gems already pay by their ore (GEM_PRICE). Meadows and
-- the hub pay 1x.
D.RING_PAY={1,2,4,8,16}
function D.ringPayMul(x: number,z: number): number
 local ore=D.groundOre(x,z)
 return ore and D.RING_PAY[ore] or 1
end
function D.ringsFor(drones: number): number
 local open=1
 for ore,need in ipairs(D.RING_DRONES) do if drones>=need then open=ore end end
 return open
end
-- In the Far Lands (past the map's circle; anywhere off the plates too).
function D.farAt(x: number,z: number): boolean
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then return false end
 return D.BIOMES[D.biomeAt(x,z)[3]].far==true
end
function D.lockedAt(x: number,z: number,unlocked: number?): boolean
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then return false end
 local b=D.BIOMES[D.biomeAt(x,z)[3]]
 return b~=nil and (b.far==true or (b.ore~=nil and b.ore>(unlocked or D.UNLOCKED_ORE)))
end
-- The straight edges between locked and open ground: {x1,z1,x2,z2,k} with
-- k the locked biome behind the edge. Each Voronoi edge belongs to one
-- locked cell; the field's own rim is left out.
function D.lockedBorders(): {{number}}
 local out={}
 if not D.GROUND_GRADIENT or not D.BIOME_SEEDS then return out end
 local seeds=D.BIOME_SEEDS :: {{number}}
 local H=D.GROUND_HALF-1
 for k=1,#seeds do
  if k~=D.HUB_K then
   local s=seeds[k]
   local b=D.BIOMES[s[3]]
   if b and (b.far or (b.ore and b.ore>D.UNLOCKED_ORE)) then
    local poly=D.biomePoly(k)
    for i=1,#poly do
     local a,c=poly[i],poly[i%#poly+1]
     local mx,mz=(a[1]+c[1])/2,(a[2]+c[2])/2
     local ex,ez=c[1]-a[1],c[2]-a[2]
     local len=math.sqrt(ex*ex+ez*ez)
     if len>.5 then
      local nx,nz=ez/len,-ex/len
      if nx*(mx-s[1])+nz*(mz-s[2])<0 then nx,nz=-nx,-nz end
      local ox,oz=mx+nx*3,mz+nz*3
      if math.abs(ox)<H and math.abs(oz)<H and not D.lockedAt(ox,oz) then
       table.insert(out,{a[1],a[2],c[1],c[2],k})
      end
     end
    end
   end
  end
 end
 return out
end
-- What a player reads off the ground: 'Ruby', 'hard', its colour.
function D.biomeInfo(x: number,z: number): (string,string,Color3,number)
 local s,k=D.biomeAt(x,z)
 return D.BIOMES[s[3]].name,D.BIOME_TIERS[s[4]].name,Color3.fromRGB(s[5],s[6],s[7]),k
end
-- The ground colour at world x,z (0..255 each): its biome's.
-- Colour within a biome (owner, Nov 26: "add color variation within each
-- area", "slight recolors", "not like super noisy, there should be larger
-- but unique gradient patterns across each biome, not just random colors",
-- "make sure these colors dont line up with cells"). One slow colour wave
-- runs over the whole map, through the biome borders: each place's biome
-- colour is turned a little in hue, saturation and value by it. It is laid
-- as broad stripes (STRIPE studs, one direction for the whole server, cut
-- where they meet a biome: convex pieces, so they build as wedges), each
-- piece the wave's colour at its middle.
D.STRIPE=32 -- (40 until Dec 5: smaller squares carry the gradients more finely)
D.WAVE=280 -- studs: the size of the wave's swells
D.WAVE_HUE=.035 -- up to this much of the colour wheel either way (13 degrees)
D.WAVE_SAT=.12
D.WAVE_VAL=.07
local function wave(): (number,number,number)
 local R=D.rng(math.floor(math.abs(D.biomeSeed or 1))%2147000*11+17)
 local a=R(0,math.pi)
 return math.cos(a),math.sin(a),math.floor(R(1,99999))
end
-- The wave's recolour of base colour {r,g,b} at x,z.
local function recolour(r: number,g: number,b: number,x: number,z: number): {number}
 local _,_,seed=wave()
 local function at(o: number): number
  return math.clamp((D.noise3(x/D.WAVE,o,z/D.WAVE,seed)-.5)*2.4,-1,1)
 end
 local h,sat,val=Color3.fromRGB(r,g,b):ToHSV()
 local c=Color3.fromHSV((h+at(1.3)*D.WAVE_HUE)%1,math.clamp(sat*(1+at(5.1)*D.WAVE_SAT),0,1),math.clamp(val*(1+at(9.7)*D.WAVE_VAL),0,1))
 return {math.floor(c.R*255+.5),math.floor(c.G*255+.5),math.floor(c.B*255+.5)}
end
-- Owner, Nov 27: "there should be more color variation in plots. i know
-- there are big picture gradients, but we need more variation". Each
-- stripe is cut across into patches of uneven length (PATCH_MIN..MAX
-- studs, the cuts different in every stripe, so it reads as a patchwork,
-- not a grid), and each patch is turned a little more on top of the wave
-- (PATCH_HUE, PATCH_SAT, PATCH_VAL). The cuts run on through biome
-- borders; only the base colour changes there.
-- (Owner, Dec 5: "instead of the large per cell coloring ON TOP of the
-- square shaped colors, just have the square shaped colors. use them to
-- create larger more natural gradients across larger distances. make them
-- smaller if its cheap enough ... less grainy noise, and more nice
-- coloring". A patch no longer starts from its region's one flat colour:
-- its colour is the regions' colours blended at its middle (BLEND studs,
-- `blended` below), so a region's edge and the step from soft to hard are
-- runs of squares from one colour to the next, and the random turn of each
-- patch is a trace of what it was (hue .022, sat .14, val .085) so the
-- squares still read as squares. Patches were 22 to 62 studs.)
D.PATCH_MIN,D.PATCH_MAX=22,44
-- (Owner, Dec 5 later: "you made it TOO smooth. find an inbetween.
-- furthermore, make sure that there are still sharp color divisions between
-- zones. so it is clear where the border is": the turn is back to about
-- half of what it was (.004, .03, .018 in the smooth try), the blend
-- reaches 220 not 300, and only regions of the same zone blend (Amber with
-- Amber, meadow with meadow): where one zone meets another the colour
-- changes on the line.)
D.PATCH_HUE=.011
D.PATCH_SAT=.07
D.PATCH_VAL=.045
D.BLEND=220 -- studs: a region's colour reaches this far, fading (regions are about 170 across)
-- The regions' colours blended at x,z: each seed within BLEND weighs
-- (1-d/BLEND)^3. Only seeds of `own`'s zone (the same BIOMES name) take
-- part, so zones keep a sharp line between them.
local function blended(x: number,z: number,own: {number}): {number}
 local seeds=D.BIOME_SEEDS :: {{number}}
 local N=D.BIOME_N
 local cs=2*D.GROUND_HALF/N
 local gi=math.clamp(math.floor((x+D.GROUND_HALF)/cs),0,N-1)
 local gj=math.clamp(math.floor((z+D.GROUND_HALF)/cs),0,N-1)
 local reach=math.ceil(D.BLEND/cs)+1
 local zone=D.BIOMES[own[3]].name
 local R,G,B,W=0,0,0,0
 for j=math.max(0,gj-reach),math.min(N-1,gj+reach) do
  for i=math.max(0,gi-reach),math.min(N-1,gi+reach) do
   local o=seeds[j*N+i+1]
   if D.BIOMES[o[3]].name==zone then
    local dx,dz=o[1]-x,o[2]-z
    local d=math.sqrt(dx*dx+dz*dz)
    if d<D.BLEND then
     local w=(1-d/D.BLEND)^3
     -- (blended as light, squared, so a run from one hue to another does not dip to mud)
     R+=o[5]*o[5]*w;G+=o[6]*o[6]*w;B+=o[7]*o[7]*w;W+=w
    end
   end
  end
 end
 if W<=0 then return {own[5],own[6],own[7]} end
 return {math.sqrt(R/W),math.sqrt(G/W),math.sqrt(B/W)}
end
local bandCuts: {[number]:{number}}={}
local cutsSeed: number?=nil
-- Stripe i's cut positions across the stripe, sorted.
local function cutsFor(i: number): {number}
 if cutsSeed~=D.biomeSeed then bandCuts={};cutsSeed=D.biomeSeed end
 local c=bandCuts[i]
 if c then return c end
 local R=D.rng(math.floor(math.abs(D.biomeSeed or 1))%2147000*13+i*7919+101)
 c={}
 local u=-2000-R(0,D.PATCH_MAX)
 while u<2000+D.PATCH_MAX do table.insert(c,u);u+=R(D.PATCH_MIN,D.PATCH_MAX) end
 bandCuts[i]=c
 return c
end
-- The patch index holding position u across a stripe (cuts[s] <= u < cuts[s+1]).
local function patchIndex(cuts: {number},u: number): number
 local lo,hi=1,#cuts
 while hi-lo>1 do
  local mid=(lo+hi)//2
  if cuts[mid]<=u then lo=mid else hi=mid end
 end
 return lo
end
local function jitter(c: {number},i: number,s: number): {number}
 local R=D.rng(math.floor(math.abs(D.biomeSeed or 1))%2147000*17+i*104729+s*7907+3)
 local h,sat,val=Color3.fromRGB(c[1],c[2],c[3]):ToHSV()
 local out=Color3.fromHSV((h+R(-1,1)*D.PATCH_HUE)%1,math.clamp(sat*(1+R(-1,1)*D.PATCH_SAT),0,1),math.clamp(val*(1+R(-1,1)*D.PATCH_VAL),0,1))
 return {math.floor(out.R*255+.5),math.floor(out.G*255+.5),math.floor(out.B*255+.5)}
end
local function stripes(k: number): any
 D.biomePoly(k)
 local cache=D.biomePolys[k]
 if cache.grad then return cache.grad end
 local poly=cache.poly
 local s=(D.BIOME_SEEDS :: {{number}})[k]
 if k==D.HUB_K then
  -- The hub ground: one flat green piece, the grey plots laid a hair over it.
  local list={{poly=poly,color={s[5],s[6],s[7]}}}
  -- (Lifted .12, was .04: owner, Nov 30, "fix z fighting in the main
  -- world"; at .04 the grey and green shimmered across the plots from afar.)
  for _,q in ipairs(D.hubPlotPieces()) do table.insert(list,{poly=q,color=D.HUB_COLOR,lift=.12}) end
  cache.grad={dx=1,dz=0,px=0,pz=1,bands={},list=list}
  return cache.grad
 end
 if D.BIOMES[s[3]].far then
  -- The Far Lands: one flat piece a cell, no stripes or patches.
  cache.grad={dx=1,dz=0,px=0,pz=1,bands={},list={{poly=poly,color={s[5],s[6],s[7]}}}}
  return cache.grad
 end
 local dx,dz=wave()
 local px,pz=-dz,dx -- across the stripes
 local W=D.STRIPE
 local lo,hi=math.huge,-math.huge
 for _,v in ipairs(poly) do local t=v[1]*dx+v[2]*dz;lo=math.min(lo,t);hi=math.max(hi,t) end
 local bands={}
 local list={}
 for i=math.floor(lo/W),math.floor(hi/W) do
  local piece=D.clipHalf(poly,dx,dz,(i+1)*W)
  if #piece>=3 then piece=D.clipHalf(piece,-dx,-dz,-i*W) end
  if #piece>=3 then
   local cx,cz=0,0
   local ulo,uhi=math.huge,-math.huge
   for _,v in ipairs(piece) do
    cx+=v[1];cz+=v[2]
    local u=v[1]*px+v[2]*pz;ulo=math.min(ulo,u);uhi=math.max(uhi,u)
   end
   cx/=#piece;cz/=#piece
   local cuts=cutsFor(i)
   local bc=blended(cx,cz,s)
   local band={cuts=cuts,segs={},color=recolour(bc[1],bc[2],bc[3],cx,cz)}
   for si=patchIndex(cuts,ulo),math.min(#cuts-1,patchIndex(cuts,uhi)) do
    local seg=D.clipHalf(piece,px,pz,cuts[si+1])
    if #seg>=3 then seg=D.clipHalf(seg,-px,-pz,-cuts[si]) end
    if #seg>=3 then
     local sx,sz=0,0
     for _,v in ipairs(seg) do sx+=v[1];sz+=v[2] end
     sx/=#seg;sz/=#seg
     local pc=blended(sx,sz,s)
     local patch={poly=seg,color=jitter(recolour(pc[1],pc[2],pc[3],sx,sz),i,si)}
     band.segs[si]=patch
     -- (Drawn round the hub ground, which lies over every region near it.)
     for _,cut in ipairs(D.cutHub(seg)) do table.insert(list,{poly=cut,color=patch.color}) end
    end
   end
   bands[i]=band
  end
 end
 cache.grad={dx=dx,dz=dz,px=px,pz=pz,bands=bands,list=list}
 return cache.grad
end
-- Biome k's patches: {poly, color} each.
function D.biomePatches(k: number): {any}
 return stripes(k).list
end
function D.groundAt(x: number,z: number): (number,number,number)
 local s,k=D.biomeAt(x,z)
 if k==D.HUB_K and D.hubGreyAt(x,z) then local g=D.HUB_COLOR;return g[1],g[2],g[3] end
 if k==0 or k==D.HUB_K then return s[5],s[6],s[7] end
 local g=stripes(k)
 local band=g.bands[math.floor((x*g.dx+z*g.dz)/D.STRIPE)]
 local c={s[5],s[6],s[7]}
 if band then
  local seg=band.segs[patchIndex(band.cuts,x*g.px+z*g.pz)]
  c=seg and seg.color or band.color
 end
 return c[1],c[2],c[3]
end
-- The ground's patches inside a rectangle: {poly, color} each.
function D.groundPieces(x0: number,z0: number,x1: number,z1: number): {any}
 local out={}
 for _,b in ipairs(D.biomePieces(x0,z0,x1,z1)) do
  for _,p in ipairs(D.biomePatches(b.k)) do
   local piece=D.clipRect(p.poly,x0,z0,x1,z1)
   -- (lift too: the grey plots lie a hair over the hub's green; without it
   -- the two were coplanar on chunk columns and z-fought.)
   if #piece>=3 then table.insert(out,{poly=piece,color=p.color,lift=p.lift}) end
  end
 end
 return out
end
-- Toughness 0 (soft) .. 1 (hard).
function D.groundTough(x: number,z: number): number
 if not D.GROUND_GRADIENT then return 0 end
 return D.BIOME_TIERS[D.biomeAt(x,z)[4]].tough
end
function D.groundHardMul(x: number,z: number): number
 if not D.GROUND_GRADIENT then return 1 end
 return .8+.9*D.groundTough(x,z)
end
function D.groundPriceMul(x: number,z: number): number
 if not D.GROUND_GRADIENT then return 1 end
 return .75+1.25*D.groundTough(x,z)
end
-- The ore the ground holds and the share of gems that are it (nil, 0 on
-- plain ground).
function D.groundOre(x: number,z: number): (number?,number)
 if not D.GROUND_GRADIENT then return nil,0 end
 local s=D.biomeAt(x,z)
 local ore=D.BIOMES[s[3]].ore
 if not ore then return nil,0 end
 return ore,D.BIOME_TIERS[s[4]].lean
end
-- A gem's ore after the biome's: `u` and `v` are two uniform rolls.
function D.groundGemTier(x: number,z: number,tier: number,u: number,v: number): number
 local ore,lean=D.groundOre(x,z)
 if ore and u<lean then tier=ore end
 if D.GROUND_GRADIENT and v<.08 and D.groundTough(x,z)>.85 then tier=#D.ORES end
 return tier
end
function D.layerColor(cube: any,L: number,x: number,z: number): {number}
 if D.GROUND_GRADIENT then
  local wx,wz=x+(cube and cube.offsetX or 0),z+(cube and cube.offsetZ or 0)
  local r,g,b=D.groundAt(wx,wz)
  if L==1 then return {r,g,b} end
  local c=D.strataColor(cube,L,x,z)
  local _,bk=D.biomeAt(wx,wz)
  if D.BIOMES[D.biomeAt(wx,wz)[3]].grass or (bk==D.HUB_K and not D.hubGreyAt(wx,wz)) then
   local dirt=D.DIRT[math.min(L-1,#D.DIRT)]
   return mix(c,dirt,D.DIRT_SHARE)
  end
  local deep=D.BIOME_DEEP[D.biomeAt(wx,wz)[3]]
  if deep then
   local base=mix({r,g,b},deep,D.BIOME_DEPTH*math.clamp((L-1)/math.max(1,D.LAYERS-1),0,1))
   return mix(base,c,D.BIOME_STRATA)
  end
  local k=D.GROUND_DEEP*(1-.35*math.clamp((L-2)/math.max(1,D.LAYERS-2),0,1))
  return {c[1]+(r-c[1])*k,c[2]+(g-c[2])*k,c[3]+(b-c[3])*k}
 end
 local top=D.TOP_LOOK
 if L==1 and top then return {top.color[1],top.color[2],top.color[3]} end
 return D.strataColor(cube,L,x,z)
end
-- The layer's own stratum colour (the pastel ramp), before the ground.
function D.strataColor(cube: any,L: number,x: number,z: number): {number}
 local a=hueAt(L)
 local b=mix(a,hueAt(L+1.5),D.LAYER_SHIFT) -- about one hue step deeper
 b=mix(b,{255,250,236},.08)
 local t=D.noise3((x+(cube and cube.offsetX or 0))/22,L*5.7,(z+(cube and cube.offsetZ or 0))/22,(cube and (cube.colorSeed or cube.seed) or 1)%100000)
 t=math.clamp((t-.2)/.6,0,1)
 local c=mix(mix(a,b,t),STONE_TONE,D.LAYER_MUTE)
 local v=D.LAYER_VALUE*(1-D.LAYER_DEEPEN*math.clamp((L-1)/math.max(1,D.LAYERS-1),0,1))
 if L%2==0 then v*=1-D.LAYER_BAND;c=mix(c,{c[1]*1.06,c[2],c[3]*.94},1) end
 return {c[1]*v,c[2]*v,c[3]*v}
end
-- Layer index holding height y (cube-local).
function D.layerAt(cube: any,y: number): number
 for L,layer in ipairs(cube.layers) do if y>=layer.y0-1e-6 then return L end end
 return #cube.layers
end
function D.colorAt(cube: any,x: number,y: number,z: number): {number}
 return D.layerColor(cube,D.layerAt(cube,y),x,z)
end
-- How big a chunk each drone takes (times BASE_CUT_AREA, squared). Tiny
-- chunks break fast; big ones take longer but drop more rock per break.
D.CHUNK_SIZES={tiny=.6,small=.85,medium=1,large=1.4,huge=1.9}
D.ROLE_CHUNK={Charger='huge',Singularity='huge',Bubbler='large',Starforge='large',Gridcutter='large',Ramiel='medium',
 Halver='medium',Nomad='large',Frostbite='small',Resonator='medium',Needler='tiny',Ballcaster='small'}
-- Starter Strikers spread across sizes by fleet slot so every crew shows them.
D.STRIKER_CHUNKS={'tiny','medium','large','huge'}
local function stringHash(s: string): number
 local h=7
 for i=1,#s do h=(h*31+string.byte(s,i))%1000003 end
 return h
end
function D.chunkSize(role: string?,droneId: string?,slot: number?): string
 local named=role and D.ROLE_CHUNK[role]
 if named then return named end
 if slot then return D.STRIKER_CHUNKS[(slot-1)%#D.STRIKER_CHUNKS+1] end
 return D.STRIKER_CHUNKS[stringHash(droneId or '')%#D.STRIKER_CHUNKS+1]
end
function D.chunkScale(role: string?,droneId: string?,slot: number?): number
 return D.CHUNK_SIZES[D.chunkSize(role,droneId,slot)]
end

-- Dig roles, shared by the server, the client view and the tests: how each
-- worker attacks the rock, what it picks, what it breaks and its color.
-- color = primary attack RGB (beam, projectile, flash, ring, light, role particles, cube belly glow).
-- beam = BeamVFX style published as MiningStyle while digging (nil = no laser).
-- kernel: 'beam' | 'shot' | 'slam' | 'volley' | 'pulse'. size: CHUNK_SIZES key | nil (Striker slot) | 'cell' | 'line' | 'cluster'.
-- pieces: 'terrace' (D.pieces today) | 'none' (one final piece). rockCarry nil = true.
-- pieces: 'terrace' (the Striker's classic stepped pit) or 'none' (the
-- chunk is worked as one piece). early: the cells are cut as soon as the
-- drone is on station, so its own way of breaking the rock (DigCubeView
-- SIG: sinking, chipping, splitting, spiralling...) shows the hole under
-- the piece instead of solid rock (owner, Nov 22: every drone did the same
-- progression of damage).
D.STYLES={
-- Owner, Nov 23 (a test toward the old field rocks: "there is still
-- somethign compelling about hte old rocks"): starter Strikers break one
-- cell at a time (size 'cell', still in terrace stages) from higher up
-- (hover 11 studs over the contact, beam styles default 6.5). Power stays
-- 1: one-cell cuts spend more of their time charging (.7-1.1 s a cut) and
-- moving, so a Striker moves about 20% less rock a minute than with medium
-- chunks; more power would make its stages too short for the carve to run
-- ahead of the break (rubble flying out of solid rock).
 Striker={code='L',kernel='beam',pick='cone',size='cell',pieces='terrace',power=1,color={255,159,24},beam='Cutter',rockCarry=false,hover=11},
 Charger={code='C',kernel='slam',pick='cone',size='huge',pieces='none',early=true,power=1,color={255,92,40},rockCarry=false,
  slam={hover=7,lift=13.5,windup=1.1,dive=.2,hold=.32,recover=.5,clear=1.05},quake={share=.08,radius=10,every=.5}},
 Ballcaster={code='B',kernel='shot',pick='small',size='cell',pieces='none',power=1,color={150,84,255},shape='Ball',carveAhead=true,hintBias=4,
  shot={hover=7,chargeMin=.35,chargeMax=2,chargeDiv=1.4,rested=.4,flight=.26,recover=.15}},
 Needler={code='N',kernel='shot',pick='near',size='cell',pieces='none',power=1,color={255,195,94},shape='Dart',carveAhead=true,
  shot={hover=4.5,first=.25,rested=.6,interval=.2,windup=.05,flight=.04,adjacent=.25,deepPower=1.25,deepLayer=4,maxLive=2},
  near={radius=10,falloff=7,adjacent=6,exposed=2},hints={radius=9,max=12,life=8}}, -- (radii x1.43 with the Nov 23 wider cells)
 Bubbler={code='U',kernel='beam',pick='cone',size='large',pieces='none',early=true,power=.95,color={60,232,212},beam='Repair',collect={ready=.25,range=1e6}},
 Halver={code='H',kernel='beam',pick='wall',size='medium',pieces='none',early=true,power=.8,color={80,100,255},beam='Lance',rockMul=1.5,wall={edge=4,other=.3}},
 -- Owner references, Nov 22: three painted attacks (StrikeArt) in the
 -- slots of dormant types (saved fleets keep the kind names).
 -- Crescent (Gridcutter slot): angled crescent slashes, each one shears a
 -- piece of the chunk loose.
 Gridcutter={code='G',kernel='pulse',pick='cone',size='medium',pieces='none',early=true,power=.9,color={196,150,255},
  pulse={charge=.55,interval=.8,bite=.3,hover=8}},
 Singularity={code='Y',kernel='beam',pick='deep',size='huge',pieces='none',early=true,power=1,color={205,60,255},beam='Singularity',depthPow=2,lead=3},
 -- Starfall (Starforge slot): charges a star that meanders down on a
 -- feathery trail and lands in a small blue pressure strike; it can still
 -- raise a gem a tier.
 Starforge={code='M',kernel='shot',pick='cone',size='small',pieces='none',power=.9,color={110,150,255},shape='Star',carveAhead=true,forge=.4,hintBias=3,
  shot={hover=9,chargeMin=.45,chargeMax=1.8,chargeDiv=1.3,rested=.4,flight=.72,recover=.2}},
 Frostbite={code='I',kernel='beam',pick='cone',size='small',pieces='none',early=true,power=1,color={150,230,255},beam='Sentry',brittle={life=10,mul=.6,max=48}},
 -- Stormcaller (Resonator slot): living lightning strikes; each break
 -- still arcs on into a few small neighbours.
 Resonator={code='V',kernel='pulse',pick='cone',size='medium',pieces='none',early=true,power=.85,color={170,90,255},chain={links=3,budget=.4,maxArea=22,gap=.15},
  pulse={charge=.6,interval=1.05,bite=.38,hover=10}},
 -- Ramiel charges on its original 4.94 s clock (the glass rig's filmed beats);
 -- the bigger budget keeps its rate (cycle 3.7 s -> 6.0 s).
 Ramiel={code='P',kernel='volley',pick='ore',size='cluster',pieces='none',power=1,color={249,22,60},shape='Prism',carveAhead=true,oreBias=6,
  volley={hover=10,charge=4.94,flight=.06,beamHold=.42,breakDelay=.4,recover=.5,budget=5.4,radius=13,maxCells=8,preferOre=true}}, -- (radius 9 -> 13 with the Nov 23 wider cells)
 Nomad={code='A',kernel='volley',pick='cone',size='cluster',pieces='none',power=1,color={70,160,255},shape='Nomad',carveAhead=true,
  volley={hover=16,charge=2.2,flight=.95,breakDelay=0,recover=.4,budget=3.4,radius=8,maxCells=7,preferOre=false,blastRadius=6}}, -- (5.5 -> 8, blast 4 -> 6 with the wider cells)
 -- Pulse laser (owner's reference video): short punchy pulses, each bites a big piece out.
 -- The player's shovel (owner, Nov 26: "the starter shovel should NOT one
 -- shot rocks ... much slower than drones ... unique break effects"). Never
 -- a drone's role; only scene.digShovel breaks with it.
 Shovel={code='S',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={176,160,138},rockCarry=false},
 -- A thrown item's bang (owner, Nov 29: "sticky grenades have a depressing
 -- animation. they should always explode something, or at least launch
 -- parts somewhat with force and have unique flashes for rock breaks").
 -- Never a drone's role; only Server scene.itemBoom breaks with it, and its
 -- rubble is blown up and out of the crater (DigCubeView ROLE_FX.J).
 Blast={code='J',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={120,220,90},rockCarry=false},
 -- The newer items' breaks (Items; Nov 30), each its own rubble
 -- (DigCubeView ROLE_FX K, T, W, R, O): the Quake Stake's wave heaves the top
 -- off, the Tesla Coil's strike jolts it apart, the Gravity Well's ground
 -- falls in, Ramiel's trench and the Orbital's shaft are blown out burning.
 Quake={code='K',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={255,140,56},rockCarry=false},
 Tesla={code='T',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={96,220,255},rockCarry=false},
 Well={code='W',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={214,96,255},rockCarry=false},
 Trench={code='R',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={255,35,72},rockCarry=false},
 Shaft={code='O',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={255,84,217},rockCarry=false},
 -- A meteor's crater (Server scene.meteorImpact, Meteors; Dec 6). Never a
 -- drone's role. A Meteor's rock is blown out burning (DigCubeView
 -- ROLE_FX.F); a Nebula's or Comet's is held in the air first (Q: no rubble
 -- at the break, noRock: no piles until it falls, scene.meteorFall).
 Meteor={code='F',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={255,120,48},rockCarry=false},
 MeteorHold={code='Q',kernel='shot',pick='cone',size='cell',pieces='none',power=1,color={80,210,255},rockCarry=false,noRock=true},
 Lancer={code='Z',kernel='pulse',pick='cone',size='medium',pieces='none',early=true,power=1,color={255,236,170},pulse={charge=.45,interval=.7,bite=.36,hover=7}},
} :: {[string]:any}
D.STYLES_BY_CODE={} :: {[string]:any} -- code -> style; each style also gets .role=<key>
for role,style in pairs(D.STYLES) do
 style.role=role
 D.STYLES_BY_CODE[style.code]=style
end
-- The style for a role name or a one-letter code; unknown roles dig like a Striker.
function D.style(roleOrCode: string?): any
 return roleOrCode and (D.STYLES[roleOrCode] or D.STYLES_BY_CODE[roleOrCode]) or D.STYLES.Striker
end
D.BRITTLE_BIAS=3;D.DEPTH_BITE=.35;D.SEAL_PER_BREAK=3;D.SEAL_LIVE=4
-- A little rarer (owner, Nov 22): x.75, about 0.95 per 1000 cubic studs.
-- Owner, Nov 23 (latest): "the game is FAR too cluttered rn. first of all
-- make gems rarer". About six times rarer: ore veins are 5% of cells (were
-- 17%) and hold one gem (two in a big cell; were up to three), a lucky gem
-- in plain rock is about 1 cell in 120 (was 1 in 9), three treasure
-- pockets a chunk (were six). About 6 gems in a 40-stud plot of 4 layers
-- (was about 30). A gem is worth about three times as much (GEM_VALUE_K 4,
-- was 1.4), so it is an event, not confetti. Before: .30/.026/3, noise
-- .75-.12t, 6 treasures.
-- Later the same day ("ores dotn feel rare"): halved again. Veins under 3%
-- of cells (1% at the surface), a lucky gem about 1 cell in 250, two
-- treasure pockets a chunk: 2 or 3 gems in a 48-stud pit.
D.GEM_P_ORE=.2;D.GEM_P_STONE=.001;D.GEM_VOL=77;D.GEM_VALUE_K=4;D.GEM_MAX_PER_CELL=2
-- Dig prices (Nov 25 ore pass). The dig used the old field's crystal values
-- (x4 per tier, 1/4/16/64/256), which made a Diamond gem about $11,000 and a
-- unit of bottom-layer rock $128 against $20 packs and a first drone at 160
-- sold. Gems by ore (x the cell-size factor, gemSize/GEM_VALUE_K, .75-1.35)
-- and rock by layer now sit on the shop's scale: a seam is a pack, a vein a
-- few, a motherlode a drone.
-- Owner, Nov 25 (later): gems "should be a lot more rare" and hidden; rock in
-- the backpack is the living, a gem is a find worth a trip.
D.GEM_PRICE={30,50,80,130,200} -- Amber, Ruby, Quartz, Violet, Diamond
-- Gem rolls (Nov 26, after the chart research: "every find rolls"). Each
-- gem the crew breaks out rolls a weight and, now and then, a trait, on the
-- server, the moment it flies. The weight is the price (GEM_PRICE per kg)
-- and the size you see: a long tail, so most gems are about a kilo, one in
-- ten is over 1.5 kg and one in a hundred over 4. Mean about 1 kg, so the
-- economy holds; the spread is the point. Big, Massive and Titan name the
-- heavy ones (and add their small bonus); a trait is its own look and pay.
D.GEM_WEIGHT={min=.55,tail=.45,max=6} -- kg = min*(1-u)^-tail, capped
D.GEM_SIZE_KG={1.5,2.5,4} -- Big, Massive, Titan from these weights
-- Modifier bits (the same as Mining.ROCK_MODIFIERS; this module stands alone).
D.GEM_BITS={Big=8,Massive=1,Titan=16,Charged=2,Flawless=1024,Prismatic=2048}
D.GEM_TRAITS={ -- tried in order; chance x (.7+.15*tier): richer ore, likelier
 {name='Prismatic',p=.006},
 {name='Flawless',p=.03},
 {name='Charged',p=.06},
}
function D.gemWeight(u: number): number
 local w=D.GEM_WEIGHT
 return math.min(w.max,w.min*(1-math.clamp(u,0,.999999))^(-w.tail))
end
-- One gem's roll: {kg (tenths), mask (size bits and trait bits)}.
function D.rollGem(tier: number,random: () -> number): {kg: number,mask: number}
 local kg=math.max(.1,math.floor(D.gemWeight(random())*10+.5)/10)
 local bits=D.GEM_BITS
 local mask=0
 local sizes={bits.Big,bits.Massive,bits.Titan}
 for i=#D.GEM_SIZE_KG,1,-1 do
  if kg>=D.GEM_SIZE_KG[i] then mask=sizes[i];break end
 end
 local luck=.7+.15*math.clamp(tier,1,#D.GEM_PRICE)
 for _,trait in ipairs(D.GEM_TRAITS) do
  if random()<trait.p*luck then mask=bit32.bor(mask,bits[trait.name]);break end
 end
 return {kg=kg,mask=mask}
end
-- Price of a rolled gem: ore price per kg, times `mult` (the catch streak).
function D.gemValue(tier: number,kg: number,mult: number?): number
 local base=D.GEM_PRICE[math.clamp(tier,1,#D.GEM_PRICE)]
 return math.clamp(math.floor(base*kg*(mult or 1)+.5),1,1000000)
end
-- How big a gem of `kg` draws (size goes with the cube root of its weight).
function D.gemScale(kg: number): number
 return math.clamp(kg^(1/3),.8,1.85)
end
-- The first break into each new layer paid a guaranteed gem (Nov 22). Off:
-- gems only where the seed hid them (treasure pockets, the odd lucky cell).
D.LAYER_GEM=false
D.ROCK_PRICE={1,2,3,5} -- per unit of rock, layer 1..4
-- Ore veins: a cell is ore where the vein noise passes ORE_NOISE (less by
-- ORE_NOISE_DEPTH at the bottom layer). Off since the deposits (2 never
-- passes): scattered single veins were too rare to see and too many to read.
D.ORE_NOISE=2;D.ORE_NOISE_DEPTH=0
-- Deposits (owner, Nov 25: "a lot of this is in the ores system"). Ore comes
-- in a few deposits per chunk instead of scattered veins: each is a column
-- of ore cells under an outcrop of its crystals on the surface, so you can
-- see it from across the field, choose it, and throw your plot on it. The
-- kind (which ore) and the size (how deep and how many gems) are drawn from
-- the world seed, so every client draws the same ones before the chunk is
-- even built. A plot thrown at random still finds rock and the odd lucky
-- gem; a plot on a deposit pays.
-- count: chances of 1, 2 or 3 deposits in an 88-stud chunk. kinds: ore tier
-- and weight. sizes: radius at the top (studs; narrows with depth), layers
-- it reaches down, gems per ore cell, and whether it ends in a heart (one
-- cell of rich gems, one tier up, at its bottom).
-- Owner, Nov 25 (later): "i dont liek the vien idea or frankly seeing any
-- rocks above ground, as they shoudl be a lot more rare". Deposits are off
-- (DEPOSITS=false: no ore columns, no outcrops, no glints); the code stays.
D.DEPOSITS=false
D.DEPOSIT={
 count={.6,.33,.07},margin=13,hubClear=74,spread=34,
 kinds={{tier=1,w=40},{tier=2,w=27},{tier=3,w=18},{tier=4,w=10},{tier=5,w=5}},
 sizes={
  {name='Seam',r=8,layers=2,gems=1,w=52,scale=1},
  {name='Vein',r=10.5,layers=3,gems=1,w=36,scale=1.3},
  {name='Motherlode',r=12,layers=4,gems=1,w=12,scale=1.7,heart=3},
 },
 narrow=.16, -- the radius loses this share per layer down
 lean=.3, -- per layer, how far the column drifts sideways (share of its radius)
 -- Richer ore lies farther out (where storms hurt more): from `near` to `far` studs from the hub the rarer kinds and
 -- the motherlode grow by up to `rich` times their weight.
 distance={near=120,far=520,rich={0,.6,2,4.5,7},motherlode=1.5},
}
-- Owner, Nov 23: jumping on ore to open it "is sort of anithetical to the
-- whole drone automation idea". Drones break ore open themselves: a gem
-- cell bursts when its rock breaks and the gems fly out for you to catch.
-- SEAL_GEMS=true restores the sealed cells you jump on (Nov 22).
D.SEAL_GEMS=false
-- Ore veins show in the rock before they are mined (DigCubeView veins), so
-- a vein cell always holds at least one gem, and the crew takes ore near
-- its focus first: walking to a vein is how you send the crew at it.
D.ORE_PULL=3
-- Catch streak (owner, Nov 23: "jumping streaks dont do anything"). Each gem
-- you catch within STREAK_WINDOW seconds of the last one is worth more:
-- x1, x1.25, x1.5 ... up to STREAK_MAX. While the streak is alive the rock
-- you collect is worth the same multiple. The server counts and pays it;
-- the client's walk speed and pickup pitch follow the count it publishes.
D.STREAK_WINDOW=4;D.STREAK_STEP=.25;D.STREAK_MAX=3
-- Crew strikes in the dig (Server crewAbilityDig). bite: share of the piece
-- a Barrage shot takes at least. Shockwave: reach is how far from the focus
-- the blast may start (to a cell's edge); cell centres within radius of the
-- first cell go with it (cells are about 16 studs across: the cell and its
-- ring), up to maxCells and `seconds` of that drone type's combined mining.
D.STRIKE={bite=.6,reach=10,radius=20,maxCells=7,seconds=16}
-- Plots (owner, Nov 23: "the player chooses a rectnagle plot and the drones
-- just dig the whole thing out ... in the open world, and you press a
-- button to mark the surrounding area with a rectnagle"). One button stamps
-- a size x size square around the player; the crew digs every cell whose
-- centre is inside it, top to bottom, from the middle outward, wherever the
-- player goes meanwhile (size 48 since the pit rule: a pit narrows by about
-- a cell a layer, so a wider square is what reaches deep). only=true: with no plot marked the crew does not
-- dig (false restores digging around the player). gemWait: seconds a gem
-- from a plot waits on the ground (you may be away while it is dug).
D.PLOT={only=true,size=48,gemWait=150,cooldown=.6,centerOut=2.5,throw=48} -- centerOut: studs over which a cell further from the middle is e times less likely to be next; throw: how far the plot marker can be thrown
-- The player's shovel (owner, Nov 26): reach studs to where you dig, drop
-- studs up or down from you, cooldown seconds a scoop, pickup studs to pull
-- out a thrown Javelin Shovel.
-- hits: scoops a surface cell takes (one more per layer down, up to
-- maxHits); a Striker cuts a cell in about a second, a shovel in about 3 s.
-- forget: seconds before a half-dug cell starts over.
-- (Owner, Nov 26 later: "make mining with the shovel a LOT better.
-- currently it is a horrible grating experience": 7 scoops a cell became 4,
-- the cooldown sits well under the swing so no scoop is dropped, and the
-- cell you are digging stays yours while you aim near it: stick studs.)
-- The pickaxe (owner, Nov 27: "completely rework the pickaxe ... does not
-- attack where you click ... more fun"). It hits the cell you clicked, in
-- reach (studs from you to the point); a cell takes `hits` blows plus a
-- little for depth and hard ground; blows landed in rhythm (each within
-- combo.window of the last) grow by combo.step, up to combo.max steps.
-- (Owner, Dec 3: "you can just spam ... it highlights cells far away from
-- you, break is not synced up with hitting": reach 15 -> 10 (the cells next
-- to you), the cooldown follows the slower blow (CrewView SWING .46), and
-- the combo adds nothing (step 0): a blow is the pickaxe's power, the same
-- on the client and here, so the client knows which blow breaks the cell.
-- With no doubled blows a cell takes at most 4.)
D.SHOVEL={reach=10,drop=14,cooldown=.3,pickup=8,hits=2,maxHits=4,forget=8,stick=0,
 combo={window=.8,step=0,max=0}}
-- Blows on top of that by the ore ground the cell is in (Amber .. Diamond;
-- meadow and hub rock none). (Dec 8, the pickaxe audit: a cell took 2 to 4
-- blows everywhere, so a pickaxe's power meant nothing past 4x and three of
-- the ten, the Copper, Cobalt and Prism Picks, broke no cell in fewer blows
-- than the pick before them. The Foreman already says farther ground "is
-- harder and pays better": now it is, by this much, and Shops.PICKS' powers
-- step with it, so every pickaxe breaks its own ground in fewer blows.
-- Amber ground is as it was. All zeros puts every ground back to 2 to 4.)
D.RING_HITS={0,1,2,4,6}
function D.shovelHits(cube: any,id: number): number
 local c=cube.cells[id]
 -- Deep-coloured ground takes up to 2 more blows (D.groundTough).
 local tough=D.GROUND_GRADIENT and math.floor(D.groundTough(c.cx+(cube.offsetX or 0),c.cz+(cube.offsetZ or 0))*2+.5) or 0
 -- (Dec 8, the pickaxe audit: farther ground takes more blows, D.RING_HITS.)
 local ring=D.RING_HITS[D.GROUND_GRADIENT and D.groundOre(c.cx+(cube.offsetX or 0),c.cz+(cube.offsetZ or 0)) or 0] or 0
 return math.min(D.SHOVEL.maxHits,D.SHOVEL.hits+math.floor((c.layer-1)/2)+tough)+ring
end
-- The cell holding a cube-local point: the layer whose slab the point is in
-- (a little slack at its faces), else nil.
function D.cellAtPoint(cube: any,x: number,y: number,z: number): number?
 for L=1,#cube.layers do
  local id=D.cellAt(cube,L,x,z)
  if id and not cube.removed[id] then
   local c=cube.cells[id]
   if y>=c.y0-.8 and y<=c.y1+.8 then return id end
  end
 end
 return nil
end
-- A test (same request): "make different drones do MUCH more damage. better
-- drones should not just be cosmetic". Dig power per type, on top of each
-- style's own power; the starter Striker is 1. TIER_POWER=false puts every
-- type back within about 2x of the Striker.
D.TIER_POWER=true
D.ROLE_POWER={Striker=1,Needler=2,Ballcaster=2.5,Charger=3,Frostbite=4,Bubbler=4,Lancer=5,Gridcutter=6,Halver=7,Resonator=8,Starforge=10,
 Singularity=12,Nomad=12,Ramiel=16}
function D.power(style: any): number
 return style.power*(D.TIER_POWER and D.ROLE_POWER[style.role] or 1)
end
function D.streakMult(n: number): number
 return math.min(D.STREAK_MAX,1+D.STREAK_STEP*(math.max(1,n)-1))
end

-- Park-Miller generator: exact in doubles, identical on server and clients.
function D.rng(seed: number)
 local s=math.floor(math.abs(seed))%2147483646+1
 return function(a: number?,b: number?): number
  s=(s*48271)%2147483647
  local u=(s-1)/2147483646
  if a and b then return a+(b-a)*u end
  return u
 end
end
local function hash(ix: number,iy: number,iz: number,seed: number): number
 local h=bit32.bxor(ix*73856093%4294967296,iy*19349663%4294967296,iz*83492791%4294967296,seed*2654435761%4294967296)
 h=bit32.bxor(h,bit32.rshift(h,15))
 h=(h*2246822519)%4294967296
 h=bit32.bxor(h,bit32.rshift(h,13))
 h=(h*3266489917)%4294967296
 h=bit32.bxor(h,bit32.rshift(h,16))
 return h/4294967295
end
local function smooth(t: number): number return t*t*(3-2*t) end
function D.noise3(x: number,y: number,z: number,seed: number): number
 local ix,iy,iz=math.floor(x),math.floor(y),math.floor(z)
 local fx,fy,fz=smooth(x-ix),smooth(y-iy),smooth(z-iz)
 local function l(a: number,b: number,t: number) return a+(b-a)*t end
 local v=0
 local c000,c100=hash(ix,iy,iz,seed),hash(ix+1,iy,iz,seed)
 local c010,c110=hash(ix,iy+1,iz,seed),hash(ix+1,iy+1,iz,seed)
 local c001,c101=hash(ix,iy,iz+1,seed),hash(ix+1,iy,iz+1,seed)
 local c011,c111=hash(ix,iy+1,iz+1,seed),hash(ix+1,iy+1,iz+1,seed)
 v=l(l(l(c000,c100,fx),l(c010,c110,fx),fy),l(l(c001,c101,fx),l(c011,c111,fx),fy),fz)
 return v
end

-- Variable-radius Poisson disk sampling (Bridson). radius(x,z) sets local cell size.
local function poisson(R: any,W: number,radius: (number,number)->number,rmin: number,rmax: number)
 local bucket=math.max(.5,rmin)
 local reach=math.ceil(rmax/bucket)
 local grid={} :: {[number]:{number}}
 local pts={} :: {{x:number,z:number,r:number}}
 local active={} :: {number}
 local function key(ix: number,iz: number) return ix*4099+iz end
 local function free(x: number,z: number,r: number): boolean
  if x<0 or x>W or z<0 or z>W then return false end
  local ix,iz=math.floor(x/bucket),math.floor(z/bucket)
  for gx=ix-reach,ix+reach do
   for gz=iz-reach,iz+reach do
    local list=grid[key(gx,gz)]
    if list then
     for _,i in ipairs(list) do
      local p=pts[i];local need=(r+p.r)*.5
      if (p.x-x)^2+(p.z-z)^2<need*need then return false end
     end
    end
   end
  end
  return true
 end
 local function add(x: number,z: number,r: number)
  table.insert(pts,{x=x,z=z,r=r})
  local k=key(math.floor(x/bucket),math.floor(z/bucket))
  local list=grid[k];if not list then list={};grid[k]=list end
  table.insert(list,#pts);table.insert(active,#pts)
 end
 local x0,z0=R(0,W),R(0,W)
 add(x0,z0,radius(x0,z0))
 while #active>0 do
  local slot=math.floor(R()*#active)+1
  local p=pts[active[slot]]
  local found=false
  for _=1,18 do
   local angle=R(0,math.pi*2);local distance=R(p.r,p.r*1.9)
   local x,z=p.x+math.cos(angle)*distance,p.z+math.sin(angle)*distance
   local r=radius(math.clamp(x,0,W),math.clamp(z,0,W))
   if free(x,z,r) then add(x,z,r);found=true;break end
  end
  if not found then active[slot]=active[#active];active[#active]=nil end
 end
 return pts
end

-- Keep the half-plane closer to p than q; label the new edge with `lab`.
local function clip(poly: {{number}},labels: {number},px: number,pz: number,qx: number,qz: number,lab: number)
 local mx,mz=(px+qx)*.5,(pz+qz)*.5;local nx,nz=qx-px,qz-pz
 local outV,outL={},{}
 local n=#poly
 for k=1,n do
  local a=poly[k];local b=poly[k%n+1];local L=labels[k]
  local da=(a[1]-mx)*nx+(a[2]-mz)*nz;local db=(b[1]-mx)*nx+(b[2]-mz)*nz
  if da<=0 then
   table.insert(outV,a);table.insert(outL,L)
   if db>0 then
    local t=da/(da-db)
    table.insert(outV,{a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t});table.insert(outL,lab)
   end
  elseif db<=0 then
   local t=da/(da-db)
   table.insert(outV,{a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t});table.insert(outL,L)
  end
 end
 -- Drop near-duplicate vertices left by points exactly on a bisector.
 local i=1
 while i<=#outV and #outV>3 do
  local a=outV[i];local b=outV[i%#outV+1]
  if (a[1]-b[1])^2+(a[2]-b[2])^2<1e-8 then table.remove(outV,i);table.remove(outL,i) else i+=1 end
 end
 return outV,outL
end

local function polygonStats(poly: {{number}})
 local area,cx,cz=0,0,0
 local n=#poly
 for k=1,n do
  local a=poly[k];local b=poly[k%n+1]
  local cross=a[1]*b[2]-b[1]*a[2]
  area+=cross;cx+=(a[1]+b[1])*cross;cz+=(a[2]+b[2])*cross
 end
 area*=.5
 if math.abs(area)<1e-9 then return 0,poly[1][1],poly[1][2] end
 return math.abs(area),cx/(6*area),cz/(6*area)
end

local function voronoi(pts: {{x:number,z:number,r:number}},W: number,rmax: number)
 local bucket=math.max(1,rmax)
 local grid={} :: {[number]:{number}}
 local function key(ix: number,iz: number) return ix*4099+iz end
 for i,p in ipairs(pts) do
  local k=key(math.floor(p.x/bucket),math.floor(p.z/bucket))
  local list=grid[k];if not list then list={};grid[k]=list end
  table.insert(list,i)
 end
 local cells={}
 for i,p in ipairs(pts) do
  local near={}
  local ix,iz=math.floor(p.x/bucket),math.floor(p.z/bucket)
  for gx=ix-3,ix+3 do
   for gz=iz-3,iz+3 do
    local list=grid[key(gx,gz)]
    if list then for _,j in ipairs(list) do if j~=i then table.insert(near,{j=j,d=(pts[j].x-p.x)^2+(pts[j].z-p.z)^2}) end end end
   end
  end
  table.sort(near,function(a,b) return a.d<b.d end)
  -- Boundary edges carry negative labels: -1 south, -2 east, -3 north, -4 west.
  local poly={{0,0},{W,0},{W,W},{0,W}}
  local labels={-1,-2,-3,-4}
  for _,q in ipairs(near) do
   local far=0
   for _,v in ipairs(poly) do far=math.max(far,(v[1]-p.x)^2+(v[2]-p.z)^2) end
   if q.d*.25>far then break end
   poly,labels=clip(poly,labels,p.x,p.z,pts[q.j].x,pts[q.j].z,q.j)
   if #poly<3 then break end
  end
  cells[i]={poly=poly,labels=labels}
 end
 return cells
end

local function bucketKey(ix: number,iz: number) return ix*4099+iz end
local BUCKET=6

-- opts (all optional; a field chunk passes D.chunkOptions):
--  thick: layer thicknesses shared by every chunk, so strata and floors line
--   up across chunk borders (the seed's own draws are still taken, unused)
--  colorSeed, offsetX/offsetZ: the color noise reads world coordinates with
--   one seed for the whole field, so layer tones run on across borders
--  yield(): called between steps; a caller may pause there to spread the
--   build over frames (the result does not depend on it)
function D.build(seed: number,opts: any?)
 local bo=opts or {}
 local yield: (() -> ())?=bo.yield
 local W=D.WIDTH
 local R=D.rng(seed)
 local cube={seed=seed,width=W,layers={},cells={},removedCount=0,colorSeed=bo.colorSeed or seed,offsetX=bo.offsetX or 0,offsetZ=bo.offsetZ or 0}
 local top=0
 local thick={}
 for L=1,D.LAYERS do thick[L]=R(3.6,5.2);top+=thick[L] end
 if bo.thick then
  top=0
  for L=1,D.LAYERS do thick[L]=bo.thick[L];top+=thick[L] end
 end
 -- Scale the layers to the fixed depth so the top always meets the ground.
 for L=1,D.LAYERS do thick[L]*=D.HEIGHT/top end
 top=D.HEIGHT
 cube.height=top
 local oreNoiseSeed=math.floor(R(1,1000000))
 local sizeSeed=math.floor(R(1,1000000))
 for L=1,D.LAYERS do
  local y1=top;local y0=top-thick[L];top=y0
  -- Each layer gets its own cut size: big slabs, medium blocks or small chips,
  -- with a regional swing so one layer mixes large and small cells.
  local size=(L==1 and R(3.1,3.5) or R(2.9,4))*D.CELL_SCALE
  local swing=R(.12,.3)
  local rmin,rmax=size*(1-swing),size*(1+swing)
  local function radius(x: number,z: number)
   local n=D.noise3(x/24,L*3.1,z/24,sizeSeed)
   return size*(1+swing*(n*2-1))
  end
  local pts=poisson(R,W,radius,rmin,rmax)
  if yield then yield() end
  local raw=voronoi(pts,W,rmax)
  if yield then yield() end
  local layer={index=L,y0=y0,y1=y1,thickness=y1-y0,size=size,cells={},grid={},offset=#cube.cells}
  cube.layers[L]=layer
  for i,c in ipairs(raw) do
   if #c.poly>=3 then
    local area,cx,cz=polygonStats(c.poly)
    local radiusMax=0
    local minX,minZ,maxX,maxZ=math.huge,math.huge,-math.huge,-math.huge
    for _,v in ipairs(c.poly) do
     radiusMax=math.max(radiusMax,math.sqrt((v[1]-cx)^2+(v[2]-cz)^2))
     minX=math.min(minX,v[1]);maxX=math.max(maxX,v[1]);minZ=math.min(minZ,v[2]);maxZ=math.max(maxZ,v[2])
    end
    local cell={id=0,layer=L,seedIndex=i,poly=c.poly,labels=c.labels,area=area,cx=cx,cz=cz,radius=radiusMax,
     minX=minX,maxX=maxX,minZ=minZ,maxZ=maxZ,y0=y0,y1=y1,neighbors={},across={},boundary=false,ore=0,hp=0,shade=0,sink=0}
    table.insert(cube.cells,cell);cell.id=#cube.cells
    table.insert(layer.cells,cell.id)
   end
  end
  -- Map seed index -> cell id for same-layer neighbors.
  local bySeed={}
  for _,id in ipairs(layer.cells) do bySeed[cube.cells[id].seedIndex]=id end
  for _,id in ipairs(layer.cells) do
   local cell=cube.cells[id]
   for k,lab in ipairs(cell.labels) do
    cell.across[k]=lab>0 and bySeed[lab] or 0
    if lab<0 then cell.boundary=true
    elseif bySeed[lab] then table.insert(cell.neighbors,bySeed[lab]) end
   end
   for gx=math.floor(cell.minX/BUCKET),math.floor(cell.maxX/BUCKET) do
    for gz=math.floor(cell.minZ/BUCKET),math.floor(cell.maxZ/BUCKET) do
     local k=bucketKey(gx,gz);local list=layer.grid[k];if not list then list={};layer.grid[k]=list end
     table.insert(list,id)
    end
   end
   -- Ore veins: a 3D noise threshold that loosens with depth; deeper veins hold rarer ore.
   local t=(L-1)/math.max(1,D.LAYERS-1)
   local mid=(y0+y1)*.5
   local n=D.noise3(cell.cx/13,mid/7,cell.cz/13,oreNoiseSeed)
   -- (The tier roll is drawn for every cell, so how common ore is never
   -- changes the cube's shape for a seed.)
   local tierRoll=R(-.7,.7)
   if n>D.ORE_NOISE-D.ORE_NOISE_DEPTH*t then
    cell.ore=math.clamp(math.floor(1+t*4.2+tierRoll),1,#D.ORES)
   end
   local hardness=1+D.HARDNESS_PER_LAYER*(L-1)
   -- (Deep-coloured ground is tougher: D.groundHardMul.)
   cell.hp=math.max(2,cell.area*(y1-y0)*D.HP_SCALE*hardness*D.groundHardMul(cell.cx+cube.offsetX,cell.cz+cube.offsetZ))
  end
  if yield then yield() end
 end
 -- Deposits (D.DEPOSIT): ore under its outcrop. Draws nothing from R, so a
 -- seed's shape never changes with them.
 D.markDeposits(cube,bo.deposits)
 -- Treasure pockets: a few cells deep in the rock pay a jackpot. Their
 -- sparkles on the surface above give players something to hunt for.
 cube.treasure={} :: {[number]:boolean}
 local placed=0
 for _=1,400 do
  if placed>=D.TREASURES then break end
  local L=math.floor(R(1+(D.LAYERS-1)*2/9,D.LAYERS+.999)) -- the lower four fifths
  local layer=cube.layers[math.min(D.LAYERS,L)]
  local id=layer.cells[math.floor(R(1,#layer.cells+.999))]
  local c=id and cube.cells[id]
  if c and not cube.treasure[id] and c.cx>8 and c.cx<W-8 and c.cz>8 and c.cz<W-8 then
   local apart=true
   for other in pairs(cube.treasure) do
    local o=cube.cells[other]
    if (o.cx-c.cx)^2+(o.cz-c.cz)^2<18*18 then apart=false;break end
   end
   if apart then cube.treasure[id]=true;placed+=1 end
  end
 end
 cube.removed={} :: {[number]:boolean}
 cube.frontier={} :: {[number]:boolean}
 for _,id in ipairs(cube.layers[1].cells) do cube.frontier[id]=true end
 cube.memo={below={},above={},shoulders={}}
 return cube
end

-- Convex polygon overlap with a small tolerance: touching edges do not count.
local function separated(a: {{number}},b: {{number}}): boolean
 for pass=1,2 do
  local poly=pass==1 and a or b
  local n=#poly
  for k=1,n do
   local p,q=poly[k],poly[k%n+1]
   local nx,nz=q[2]-p[2],p[1]-q[1]
   local len=math.sqrt(nx*nx+nz*nz);if len<1e-9 then continue end
   nx/=len;nz/=len
   local amin,amax,bmin,bmax=math.huge,-math.huge,math.huge,-math.huge
   for _,v in ipairs(a) do local s=v[1]*nx+v[2]*nz;amin=math.min(amin,s);amax=math.max(amax,s) end
   for _,v in ipairs(b) do local s=v[1]*nx+v[2]*nz;bmin=math.min(bmin,s);bmax=math.max(bmax,s) end
   if amax<=bmin+.05 or bmax<=amin+.05 then return true end
  end
 end
 return false
end
local function candidates(cube: any,L: number,minX: number,maxX: number,minZ: number,maxZ: number)
 local layer=cube.layers[L];local seen={};local out={}
 if not layer then return out end
 for gx=math.floor(minX/BUCKET),math.floor(maxX/BUCKET) do
  for gz=math.floor(minZ/BUCKET),math.floor(maxZ/BUCKET) do
   local list=layer.grid[bucketKey(gx,gz)]
   if list then for _,id in ipairs(list) do if not seen[id] then seen[id]=true;table.insert(out,id) end end end
  end
 end
 return out
end
local function overlapping(cube: any,id: number,L: number)
 local cell=cube.cells[id];local out={}
 for _,other in ipairs(candidates(cube,L,cell.minX,cell.maxX,cell.minZ,cell.maxZ)) do
  if not separated(cell.poly,cube.cells[other].poly) then table.insert(out,other) end
 end
 return out
end
function D.below(cube: any,id: number)
 local m=cube.memo.below[id]
 if not m then m=overlapping(cube,id,cube.cells[id].layer+1);cube.memo.below[id]=m end
 return m
end
function D.above(cube: any,id: number)
 local m=cube.memo.above[id]
 if not m then m=overlapping(cube,id,cube.cells[id].layer-1);cube.memo.above[id]=m end
 return m
end
-- Cells of the layer above that must be gone before this one can be cut: the
-- ones over this cell's core (its polygon scaled by D.CORE about the centroid).
-- Cells above the rim may stay as a short overhanging ledge, so each layer
-- down the crater wall steps in by a fraction of a cell: steep stepped walls,
-- but never a one-cell drill shaft (a cut always needs its whole core open).
function D.shoulders(cube: any,id: number)
 local m=cube.memo.shoulders[id]
 if m then return m end
 local cell=cube.cells[id];m={}
 if cell.layer>1 then
  local core={}
  for _,v in ipairs(cell.poly) do table.insert(core,{cell.cx+(v[1]-cell.cx)*D.CORE,cell.cz+(v[2]-cell.cz)*D.CORE}) end
  for _,other in ipairs(D.above(cube,id)) do
   if not separated(core,cube.cells[other].poly) then table.insert(m,other) end
  end
 end
 cube.memo.shoulders[id]=m
 return m
end
-- Would `upper` still rest on rock under its middle once `id` (and the cells
-- in `gone`, a chunk being grown) are removed?
local function supported(cube: any,upper: number,id: number,gone: {[number]:any}?): boolean
 local cell=cube.cells[upper]
 local core={}
 for _,v in ipairs(cell.poly) do table.insert(core,{cell.cx+(v[1]-cell.cx)*D.CORE,cell.cz+(v[2]-cell.cz)*D.CORE}) end
 for _,b in ipairs(D.below(cube,upper)) do
  -- A sealed gem cell may float itself, so it never holds anything up:
  -- otherwise digging under it leaves whole layered stacks hanging on it.
  if b~=id and not cube.removed[b] and not (gone and gone[b]) and not (cube.sealed and cube.sealed[b]) and not separated(core,cube.cells[b].poly) then return true end
 end
 return false
end
D.supported=supported
-- Does this cell rest on anything under its middle (the bottom layer rests
-- on the floor)? A sealed gem cell holds nothing up (it may float itself,
-- owner Nov 22). `gone`: cells treated as removed.
-- Convex clip (Sutherland-Hodgman): the part of `subject` inside `clip`.
local function convexClip(subject: {{number}},clip: {{number}}): {{number}}
 local n=#clip
 local s=0
 for i=1,n do local a,b=clip[i],clip[i%n+1];s+=a[1]*b[2]-b[1]*a[2] end
 local sign=s>=0 and 1 or -1
 local out=subject
 for i=1,n do
  if #out==0 then break end
  local a,b=clip[i],clip[i%n+1]
  local ex,ey=b[1]-a[1],b[2]-a[2]
  local function inside(p: {number}): boolean return sign*(ex*(p[2]-a[2])-ey*(p[1]-a[1]))>=-1e-9 end
  local input=out;out={}
  local prev=input[#input]
  for _,cur in ipairs(input) do
   local ci,pi=inside(cur),inside(prev)
   if ci~=pi then
    local dx,dy=cur[1]-prev[1],cur[2]-prev[2]
    local den=dx*ey-dy*ex
    if math.abs(den)>1e-12 then
     local t=((a[1]-prev[1])*ey-(a[2]-prev[2])*ex)/den
     table.insert(out,{prev[1]+dx*t,prev[2]+dy*t})
    end
   end
   if ci then table.insert(out,cur) end
   prev=cur
  end
 end
 return out
end
-- How much of each cell below lies under this one: {{id,area}}, cached.
function D.overlaps(cube: any,id: number): {any}
 cube.memo.overlap=cube.memo.overlap or {}
 local m=cube.memo.overlap[id]
 if m then return m end
 m={}
 local poly=cube.cells[id].poly
 for _,b in ipairs(D.below(cube,id)) do
  local piece=convexClip(poly,cube.cells[b].poly)
  local area=#piece>=3 and D.polyArea(piece) or 0
  if area>1e-4 then table.insert(m,{b,area}) end
 end
 cube.memo.overlap[id]=m
 return m
end
-- At least this share of a regular cell's footprint must sit on rock, or it
-- reads as floating (owner, Nov 22). The old test passed a cell whose middle
-- touched any rock below, even a sliver.
D.RESTING_SHARE=.45
function D.resting(cube: any,id: number,gone: {[number]:any}?): boolean
 local cell=cube.cells[id]
 if cell.layer>=#cube.layers then return true end
 local need=D.polyArea(cell.poly)*D.RESTING_SHARE
 local held=0
 for _,o in ipairs(D.overlaps(cube,id)) do
  local b=o[1]
  if not cube.removed[b] and not (gone and gone[b]) and not (cube.sealed and cube.sealed[b]) then
   held+=o[2]
   if held>=need then return true end
  end
 end
 return false
end
-- No regular cell floats (owner, Nov 22: "floating rocks/cells cannot exist, they
-- look horrible"; sealed gem cells may). After `seeds` are removed, every
-- regular cell above them left
-- with nothing under its middle falls too, and so on up the stack. Removes
-- them and returns them in order (at most `most`, default 96).
function D.collapse(cube: any,seeds: {number},most: number?): {number}
 local fallen={}
 local queue=table.clone(seeds)
 local i=1
 while i<=#queue and #fallen<(most or 96) do
  local id=queue[i];i+=1
  for _,up in ipairs(D.above(cube,id)) do
   if not cube.removed[up] and not (cube.sealed and cube.sealed[up]) and not (cube.fixed and cube.fixed[up]) and not D.resting(cube,up) then
    D.remove(cube,up);table.insert(fallen,up);table.insert(queue,up)
   end
  end
 end
 return fallen
end
-- A cell can be cut once nothing rests on its middle, and only if no other
-- cell would be left floating with nothing under its middle (owner, Nov 22:
-- regular cells never float). Sealed gem cells (`cube.sealed`, set by the
-- server) may float: they neither block the cells under them nor need them.
function D.diggable(cube: any,id: number,gone: {[number]:any}?): boolean
 if cube.removed[id] or (cube.fixed and cube.fixed[id]) then return false end
 local sealed=cube.sealed
 for _,other in ipairs(D.shoulders(cube,id)) do if not cube.removed[other] and not (sealed and sealed[other]) then return false end end
 for _,upper in ipairs(D.above(cube,id)) do
  if not cube.removed[upper] and not (sealed and sealed[upper]) and not supported(cube,upper,id,gone) then return false end
 end
 return true
end
-- A plot is a pit (owner, Nov 23: "make sure every hole is a hole, so the
-- top layer is the wides, and the bottom is the least wide so there are no
-- outcrops and it looks like a pit"). Its cells in this cube: in the top
-- layer every cell centred in the cube-local rect {x0,z0,x1,z1}; below,
-- a cell centred in the rect only if every cell over any part of it is in
-- the pit too. So nothing is ever cut from under rock: each layer is a
-- terrace narrower than the one above. Fixed cells never. D.pick digs the
-- set with `allow`, and a cell only once all the rock over it is gone
-- (D.open).
function D.plotCells(cube: any,rect: {number}): {[number]:boolean}
 local set: {[number]:boolean}={}
 local fixed=cube.fixed
 for L=1,#cube.layers do
  for _,id in ipairs(cube.layers[L].cells) do
   local c=cube.cells[id]
   if c.cx>=rect[1] and c.cx<=rect[3] and c.cz>=rect[2] and c.cz<=rect[4] and not (fixed and fixed[id]) then
    local open=true
    if L>1 then for _,upper in ipairs(D.above(cube,id)) do if not set[upper] then open=false;break end end end
    if open then set[id]=true end
   end
  end
 end
 return set
end
-- Nothing is left over any part of the cell (its whole top is open air).
function D.open(cube: any,id: number): boolean
 for _,upper in ipairs(D.above(cube,id)) do if not cube.removed[upper] then return false end end
 return true
end
-- A cell needs rendering when air touches it: top layer, or a cut cell beside, above or below it.
function D.visible(cube: any,id: number): boolean
 if cube.removed[id] then return false end
 local cell=cube.cells[id]
 if cell.layer==1 then return true end
 for _,other in ipairs(cell.neighbors) do if cube.removed[other] then return true end end
 for _,other in ipairs(D.above(cube,id)) do if cube.removed[other] then return true end end
 for _,other in ipairs(D.below(cube,id)) do if cube.removed[other] then return true end end
 return false
end
-- Cells whose visibility can change when `id` is removed.
function D.affected(cube: any,id: number)
 local out={}
 for _,other in ipairs(cube.cells[id].neighbors) do table.insert(out,other) end
 for _,other in ipairs(D.below(cube,id)) do table.insert(out,other) end
 for _,other in ipairs(D.above(cube,id)) do table.insert(out,other) end
 return out
end
function D.remove(cube: any,id: number)
 if cube.removed[id] then return false end
 cube.removed[id]=true;cube.removedCount+=1;cube.frontier[id]=nil
 for _,other in ipairs(D.below(cube,id)) do if not cube.removed[other] then cube.frontier[other]=true end end
 return true
end

-- Two sets read as one (live: either may still grow). Cells claimed by other
-- drones count as gone in every support check, so two jobs never jointly
-- leave a cell above them floating (likely with 13 drones at work).
local function union(a: {[number]:any}?,b: {[number]:any}?): {[number]:any}?
 if not a then return b end
 if not b then return a end
 local x,y=a,b
 return setmetatable({},{__index=function(_,k) return x[k] or y[k] end})
end

-- Weighted random choice among cuttable cells. opts:
--  focusX/focusZ: local point the crew should favor (player or tapped spot)
--  taken: {[cellId]=true} claimed by other drones; takenPoints: {{x,z}} of those claims
--   (claimed cells also count as gone when checking what the rest rests on)
--  recent: {[cellId]=time} of removals; now; random: () -> number
--  anchorX/anchorZ: the player's local position; only cells within radius
--  (default D.MINE_RADIUS) of it are cut, so the player has to move along
--  depthPow: depth preference exponent (default 1: weight DEPTH_PULL^((layer-1)*depthPow))
--  lead: layers the crater aims below its floor (default D.LEAD)
--  falloff: studs of the focus preference (default D.FOCUS_FALLOFF)
--  weight(id,cell,apex): an extra weight multiplier (0 rules a cell out)
--  gone: {[cellId]=true} treated as removed (never picked, hold nothing up)
-- Also returns the total weight, so a pick across several field chunks can
-- choose a chunk in proportion to it (the same draw as one big cube).
function D.pick(cube: any,opts: any): (number?,number)
 local total=0
 local choices,weights={},{}
 local random=opts.random or math.random
 local depthPow=opts.depthPow or 1
 local falloff=opts.falloff or D.FOCUS_FALLOFF
 local weight: ((number,any,number) -> number?)?=opts.weight
 local gone=union(opts.gone,opts.taken)
 -- The crew carves toward a cone around the focus whose tip sits D.LEAD layers
 -- below the deepest floor reached there. Cells inside the cone are wanted
 -- (deeper first); the rim widens only as far as going deeper needs. Moving
 -- the focus starts a new crater that later merges with the old ones.
 local apex=1
 if opts.focusX then
  for id in pairs(cube.frontier) do
   local cell=cube.cells[id]
   if cell.layer>apex and (cell.cx-opts.focusX)^2+(cell.cz-opts.focusZ)^2<=D.APEX_RADIUS*D.APEX_RADIUS then apex=cell.layer end
  end
  apex=math.min(D.LAYERS,apex+(opts.lead or D.LEAD))
 end
 for id in pairs(cube.frontier) do
  local cell=cube.cells[id]
  local near=not opts.anchorX or math.sqrt((cell.cx-opts.anchorX)^2+(cell.cz-opts.anchorZ)^2)-cell.radius<=(opts.radius or D.MINE_RADIUS)
  -- A plot (opts.allow, its pit cells): only those, and only once all the
  -- rock over a cell is gone, so the hole is always a pit.
  if opts.allow then near=opts.allow[id]==true and D.open(cube,id) end
  -- (Deep Dig, Shops.GEAR 'depth': no deeper than its owner can dig.)
  if opts.maxLayer and cell.layer>opts.maxLayer then near=false end
  if near and not (opts.taken and opts.taken[id]) and not (opts.gone and opts.gone[id]) and D.diggable(cube,id,gone) then
   local w=D.DEPTH_PULL^((cell.layer-1)*depthPow)
   if opts.centerOut and opts.focusX then
    -- A plot is dug from its middle outward (owner, Nov 23: "make drones
    -- work from the center out from the hole"): the open cell nearest the
    -- centre first, whatever its layer, so the hole starts in the middle
    -- and each terrace widens ring by ring.
    w=math.exp(-math.sqrt((cell.cx-opts.focusX)^2+(cell.cz-opts.focusZ)^2)/opts.centerOut)
   elseif opts.focusX then
    local d=math.sqrt((cell.cx-opts.focusX)^2+(cell.cz-opts.focusZ)^2)
    local wanted=apex-math.max(0,d-cell.radius)/D.RUN
    if cell.layer>wanted+.5 then w*=.004 end
    w*=.05+math.exp(-d/falloff)
   end
   if opts.takenPoints then
    for _,p in ipairs(opts.takenPoints) do
     if (p[1]-cell.cx)^2+(p[2]-cell.cz)^2<D.CROWD_RADIUS*D.CROWD_RADIUS then w*=.2 end
    end
   end
   if opts.recent and opts.now then
    local fresh=false
    for _,other in ipairs(cell.neighbors) do local t=opts.recent[other];if t and opts.now-t<D.RECENT_TIME then fresh=true;break end end
    if not fresh then for _,other in ipairs(D.above(cube,id)) do local t=opts.recent[other];if t and opts.now-t<D.RECENT_TIME then fresh=true;break end end end
    if fresh then w*=2 end
   end
   if weight then w*=weight(id,cell,apex) or 1 end
   w*=.4+random()
   if w>0 then total+=w;table.insert(choices,id);table.insert(weights,w) end
  end
 end
 if total<=0 then return nil,0 end
 local roll=random()*total
 for i,id in ipairs(choices) do roll-=weights[i];if roll<=0 then return id,total end end
 return choices[#choices],total
end

-- A chunk: the seed plus the closest cuttable same-layer neighbors until the
-- top face reaches the drone's cut area. cutSize scales the chunk's width.
-- Depth bite: harder (deeper) layers come away in smaller chunks, area times
-- (1+HARDNESS_PER_LAYER*(L-1))^-DEPTH_BITE (x0.585 at the bottom layer).
-- Cells in `taken` (claimed by other drones) count as gone for support.
function D.chunk(cube: any,seed: number,cutSize: number?,taken: {[number]:any}?,random: (() -> number)?): {number}
 local cut=math.max(.5,cutSize or 1)
 local roll=random and random() or .5
 local s=cube.cells[seed]
 local bite=(1+D.HARDNESS_PER_LAYER*(s.layer-1))^-D.DEPTH_BITE
 local target=D.BASE_CUT_AREA*cut*cut*(.75+.5*roll)*bite
 local ids={seed};local inside={[seed]=true};local area=s.area
 local gone=union(inside,taken)
 local open={}
 local function offer(id: number)
  for _,n in ipairs(cube.cells[id].neighbors) do
   if not inside[n] and not open[n] and not cube.removed[n] and not (taken and taken[n]) and D.diggable(cube,n,gone) then open[n]=true end
  end
 end
 offer(seed)
 while #ids<D.MAX_CHUNK do
  local best,bestD=nil,math.huge
  for id in pairs(open) do
   local c=cube.cells[id];local d=(c.cx-s.cx)^2+(c.cz-s.cz)^2
   if d<bestD then best,bestD=id,d end
  end
  if not best then break end
  -- Re-check against the chunk as it is now: two cells may each hold up the
  -- same cell above alone, but not both go.
  if not D.diggable(cube,best,gone) then open[best]=nil;continue end
  local c=cube.cells[best]
  -- Stop when adding this cell overshoots the target by more than it helps.
  if area+c.area*.5>target then break end
  open[best]=nil;inside[best]=true;table.insert(ids,best);area+=c.area
  offer(best)
 end
 table.sort(ids)
 return ids
end
-- mul(id): an optional per-cell HP multiplier (a brittle cell takes .6).
function D.chunkHp(cube: any,ids: {number},cutSize: number?,mul: ((number) -> number)?): number
 local hp=0
 for _,id in ipairs(ids) do hp+=cube.cells[id].hp*(mul and mul(id) or 1) end
 -- Bigger cuts take longer but move more rock per second than small ones.
 return hp/math.sqrt(math.max(.5,cutSize or 1))
end
-- A volley's cluster (Ramiel, Nomad): the seed plus exposed frontier cells
-- whose centre lies within `radius` (horizontal) of the seed's; ore first
-- when preferOre, then nearest. A cell joins only while it can be cut with
-- the cluster (and the claimed cells) gone, the HP sum stays within `budget`
-- and there are fewer than maxCells. o={radius,maxCells,budget,taken,preferOre,mul}.
-- The seed always comes first; the rest in the order they joined (not sorted).
function D.cluster(cube: any,seed: number,o: any?): {number}
 local opts=o or {}
 local radius=opts.radius or 6
 local maxCells=opts.maxCells or 6
 local budget=opts.budget or math.huge
 local taken=opts.taken
 local mul=opts.mul
 local preferOre=opts.preferOre==true
 local sealed=cube.sealed
 local s=cube.cells[seed]
 local function hpOf(id: number): number return cube.cells[id].hp*(mul and mul(id) or 1) end
 local ids={seed};local inside={[seed]=true}
 local gone=union(inside,taken)
 local hp=hpOf(seed)
 local list: {{id: number,d: number,ore: boolean}}={}
 for id in pairs(cube.frontier) do
  if id~=seed and not cube.removed[id] and not (taken and taken[id]) and not (sealed and sealed[id]) then
   local c=cube.cells[id]
   local d=math.sqrt((c.cx-s.cx)^2+(c.cz-s.cz)^2)
   if d<=radius and D.visible(cube,id) then table.insert(list,{id=id,d=d,ore=c.ore>0}) end
  end
 end
 table.sort(list,function(a: {id: number,d: number,ore: boolean},b: {id: number,d: number,ore: boolean}): boolean
  if preferOre and a.ore~=b.ore then return a.ore end
  if a.d~=b.d then return a.d<b.d end
  return a.id<b.id
 end)
 for _,e in ipairs(list) do
  if #ids>=maxCells then break end
  local h=hpOf(e.id)
  if hp+h<=budget and D.diggable(cube,e.id,gone) then
   table.insert(ids,e.id);inside[e.id]=true;hp+=h
  end
 end
 return ids
end
-- A Gridcutter line: from the seed, walk same-layer neighbours along
-- sign*axis, each step taking the neighbour that advances least while its
-- centre stays within `width` of the axis line through the seed and it can
-- be cut with the line (and the claimed cells) gone. Fewer than `min` cells:
-- also walk back from the seed (prepended, so the list stays contiguous).
-- At most `max` cells, in walk order. o={axis='x'|'z',sign=1|-1,min,max,width,taken}.
function D.line(cube: any,seed: number,o: any?): {number}
 local opts=o or {}
 local alongX=opts.axis~='z'
 local sign=(opts.sign or 1)<0 and -1 or 1
 local minN=opts.min or 3
 local maxN=opts.max or 6
 local width=(opts.width or 2)*D.CELL_SCALE -- studs off the axis, wider with the Nov 23 cells
 local taken=opts.taken
 local sealed=cube.sealed
 local s=cube.cells[seed]
 local ids={seed};local inside={[seed]=true}
 local gone=union(inside,taken)
 local function along(c: any): number return alongX and c.cx or c.cz end
 local function across(c: any): number return alongX and c.cz or c.cx end
 local axisLine=across(s)
 local function walk(dir: number,front: boolean)
  local cur=s
  while #ids<maxN do
   local best,bestAdvance=nil,math.huge
   for _,n in ipairs(cur.neighbors) do
    if not inside[n] and not cube.removed[n] and not (taken and taken[n]) and not (sealed and sealed[n]) then
     local c=cube.cells[n]
     local advance=dir*(along(c)-along(cur))
     if advance>0 and advance<bestAdvance and math.abs(across(c)-axisLine)<=width and D.diggable(cube,n,gone) then
      best,bestAdvance=n,advance
     end
    end
   end
   if not best then break end
   inside[best]=true
   if front then table.insert(ids,1,best) else table.insert(ids,best) end
   cur=cube.cells[best]
  end
 end
 walk(sign,false)
 if #ids<minN then walk(-sign,true) end
 return ids
end
function D.cellVolume(cube: any,id: number): number
 local c=cube.cells[id]
 return c.area*(c.y1-c.y0)
end
-- A chunk breaks in nested stages before its real cells go (owner, Nov 22):
-- first a small Voronoi cell around its middle, then a bigger one turned a
-- little, each shallower than the layer, then the actual cells. A stage cell
-- is the Voronoi cell of the chunk's center among a ring of sites, clipped to
-- the chunk's cells. Each entry is {at, parts={{poly,y0,y1}}, ids}: it breaks
-- once the chunk's damage reaches `at`; the last one (final=true, ids=the
-- chunk) is what is left of the cells once the last stage is out.
D.STAGE_SITES=6
local function hashIds(ids: {number}): number
 local h=0
 for _,id in ipairs(ids) do h=(h*31+id)%1000003 end
 return h
end
-- Keep the part of convex `poly` inside convex `cell` (both counter- or clockwise).
local function clipConvex(poly: {{number}},cell: {{number}}): {{number}}
 local n=#cell
 local mx,mz=0,0
 for _,v in ipairs(cell) do mx+=v[1];mz+=v[2] end
 mx/=n;mz/=n
 local out=poly
 for k=1,n do
  local a,b=cell[k],cell[k%n+1]
  local nx,nz=b[2]-a[2],-(b[1]-a[1])
  if (mx-a[1])*nx+(mz-a[2])*nz>0 then nx,nz=-nx,-nz end
  out=halfPlaneOf(out,a[1],a[2],nx,nz)
  if #out<3 then return {} end
 end
 return out
end
-- The Voronoi cell of (cx,cz) among a ring of sites about 2r away.
local function stageCell(cx: number,cz: number,r: number,angle: number,seed: number): {{number}}
 local R=D.rng(seed)
 local poly={{cx-6*r,cz-6*r},{cx+6*r,cz-6*r},{cx+6*r,cz+6*r},{cx-6*r,cz+6*r}}
 for i=1,D.STAGE_SITES do
  local a=angle+(i-1)*2*math.pi/D.STAGE_SITES+R(-.3,.3)
  local d=2*r*R(.85,1.2)
  local px,pz=cx+math.cos(a)*d,cz+math.sin(a)*d
  local nx,nz=px-cx,pz-cz
  local l=math.sqrt(nx*nx+nz*nz)
  poly=halfPlaneOf(poly,(cx+px)*.5,(cz+pz)*.5,nx/l,nz/l)
 end
 return poly
end
local function polyArea(poly: {{number}}): number
 local a=0
 for k=1,#poly do local p,q=poly[k],poly[k%#poly+1];a+=p[1]*q[2]-q[1]*p[2] end
 return math.abs(a)*.5
end
D.polyArea=polyArea
-- What is left of convex `cell` outside convex `hole`, as convex pieces.
local function outside(cell: {{number}},hole: {{number}}): {{{number}}}
 local n=#hole
 local mx,mz=0,0
 for _,v in ipairs(hole) do mx+=v[1];mz+=v[2] end
 mx/=n;mz/=n
 local rest=cell
 local out={}
 for k=1,n do
  local a,b=hole[k],hole[k%n+1]
  local nx,nz=b[2]-a[2],-(b[1]-a[1])
  if (mx-a[1])*nx+(mz-a[2])*nz>0 then nx,nz=-nx,-nz end
  local piece=halfPlaneOf(rest,a[1],a[2],-nx,-nz)
  if #piece>=3 and polyArea(piece)>.04 then table.insert(out,piece) end
  rest=halfPlaneOf(rest,a[1],a[2],nx,nz)
  if #rest<3 then break end
 end
 return out
end
-- mode: 'terrace' (default: the nested stages above) or 'none' (one final
-- piece of whole cells). Every part carries cell=<id> of the cell it is cut from.
function D.pieces(cube: any,ids: {number},mode: string?): {any}
 if mode=='none' then
  local P={}
  for i,id in ipairs(ids) do local c=cube.cells[id];P[i]={poly=c.poly,y0=c.y0,y1=c.y1,cell=id} end
  return {{stage=1,at=1,parts=P,shell=P,ids=table.clone(ids),final=true}}
 end
 local area=D.chunkArea(cube,ids)
 local cx,cz=D.chunkCenter(cube,ids)
 local first=cube.cells[ids[1]]
 local thick=first.y1-first.y0
 local seed=hashIds(ids)
 local radius=math.sqrt(area/math.pi)
 local stages=area<9 and 1 or 2
 local base=(seed*.6180339887)%1*math.pi*2
 -- Terraces (owner, Nov 22: keep the earlier stages for more depth): each
 -- stage cuts its whole cell one step down AND deepens everything the
 -- earlier stages opened by another step, so the first hole stays as a
 -- deeper pit inside the next. Steps are shallow (owner: a little more
 -- shallow); the middle ends at stages*step.
 local step=thick*(stages==1 and .34 or .22)
 local out={}
 local polys={}
 for k=1,stages do
  local size=stages==1 and .5 or (k==1 and .38 or .66)
  -- Each stage turned a little from the one before.
  local poly=stageCell(cx,cz,radius*size,base+k*.45,seed+k*7919)
  local last=polys[#polys]
  local prev=step*(k-1) -- depth of the earlier stages' middle before this one
  local parts,shell={},{}
  for _,id in ipairs(ids) do
   local c=cube.cells[id]
   local q=clipConvex(poly,c.poly)
   if #q>=3 and polyArea(q)>.04 then
    table.insert(parts,{poly=q,y0=c.y1-step,y1=c.y1,cell=id})
    if last then
     -- The ring this stage opens, and the earlier pit one step deeper.
     for _,r in ipairs(outside(q,last)) do table.insert(shell,{poly=r,y0=c.y1-step,y1=c.y1,cell=id}) end
     local inner=clipConvex(q,last)
     if #inner>=3 and polyArea(inner)>.04 then
      table.insert(parts,{poly=inner,y0=c.y1-prev-step,y1=c.y1,cell=id})
      table.insert(shell,{poly=inner,y0=c.y1-prev-step,y1=c.y1-prev,cell=id})
     end
    else
     table.insert(shell,{poly=q,y0=c.y1-step,y1=c.y1,cell=id})
    end
   end
  end
  if #parts>0 then
   table.insert(out,{stage=k,at=stages==1 and .4 or (k==1 and .25 or .55),parts=parts,shell=shell,ids={},centerDepth=prev+step})
   table.insert(polys,poly)
  end
 end
 -- The actual cells: the rock under and around the terraces.
 local n=#polys
 local deepest=step*n
 local parts={}
 for _,id in ipairs(ids) do
  local c=cube.cells[id]
  if n>0 then
   table.insert(parts,{poly=c.poly,y0=c.y0,y1=c.y1-deepest,cell=id})
   for _,q in ipairs(outside(c.poly,polys[n])) do table.insert(parts,{poly=q,y0=c.y1-deepest,y1=c.y1,cell=id}) end
   -- Each terrace ring: from the bottom up to its own floor.
   for j=n,2,-1 do
    local inside=clipConvex(polys[j],c.poly)
    if #inside>=3 then
     for _,q in ipairs(outside(inside,polys[j-1])) do table.insert(parts,{poly=q,y0=c.y1-deepest,y1=c.y1-step*(n-j+1),cell=id}) end
    end
   end
  else
   table.insert(parts,{poly=c.poly,y0=c.y0,y1=c.y1,cell=id})
  end
 end
 table.insert(out,{stage=#out+1,at=1,parts=parts,shell=parts,ids=table.clone(ids),final=true})
 return out
end
-- A convex polygon cut into about n Voronoi cells (sites placed at random
-- inside it), each convex. For rubble that breaks like the rock it came from.
function D.voronoiSplit(poly: {{number}},n: number,random: () -> number): {{{number}}}
 if n<=1 or polyArea(poly)<1 then return {poly} end
 local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
 for _,v in ipairs(poly) do minX=math.min(minX,v[1]);maxX=math.max(maxX,v[1]);minZ=math.min(minZ,v[2]);maxZ=math.max(maxZ,v[2]) end
 local inside=function(x: number,z: number): boolean
  local sign=0
  for k=1,#poly do
   local a,b=poly[k],poly[k%#poly+1]
   local c=(b[1]-a[1])*(z-a[2])-(b[2]-a[2])*(x-a[1])
   if c~=0 then
    local sg=c>0 and 1 or -1
    if sign==0 then sign=sg elseif sg~=sign then return false end
   end
  end
  return true
 end
 local sites={}
 for _=1,n*12 do
  if #sites>=n then break end
  local x,z=minX+(maxX-minX)*random(),minZ+(maxZ-minZ)*random()
  if inside(x,z) then table.insert(sites,{x,z}) end
 end
 if #sites<2 then return {poly} end
 local out={}
 for i,a in ipairs(sites) do
  local cell=poly
  for j,b in ipairs(sites) do
   if i~=j then
    local nx,nz=b[1]-a[1],b[2]-a[2]
    local l=math.sqrt(nx*nx+nz*nz)
    if l>1e-6 then cell=halfPlaneOf(cell,(a[1]+b[1])*.5,(a[2]+b[2])*.5,nx/l,nz/l) end
    if #cell<3 then break end
   end
  end
  if #cell>=3 and polyArea(cell)>.03 then table.insert(out,cell) end
 end
 return #out>0 and out or {poly}
end
-- Wedges filling a list of {poly,y0,y1} parts, grown a little so neighbors
-- overlap when subtracted (like prismWedges).
function D.partWedges(cube: any,parts: {any}): {any}
 local out={}
 for _,part in ipairs(parts) do
  local y1=part.y1+(part.y1>=cube.height-.01 and .5 or .03)
  for _,w in ipairs(D.polyWedges(D.grown(part.poly,D.CARVE_OVERLAP*.5),part.y0-.03,y1)) do
   w.size[2]+=.16;w.size[3]+=.16
   table.insert(out,w)
  end
 end
 return out
end
function D.volume(cube: any,ids: {number}): number
 local v=0
 for _,id in ipairs(ids) do local c=cube.cells[id];v+=c.area*(c.y1-c.y0) end
 return v
end
-- Rock drops for a chunk of this volume.
function D.rockDrops(volume: number): number
 return math.clamp(math.floor(volume/D.ROCK_PER_UNIT+.5),1,D.MAX_ROCK_DROPS)
end
-- Where the beam hits a chunk: the center of its top, and its floor.
function D.contact(cube: any,ids: {number}): ({number},number)
 local _,cx,cz=D.chunkArea(cube,ids)
 local first=cube.cells[ids[1]]
 return {cx,first.y1,cz},first.y0
end
-- Solid wedges filling each cell of a chunk, for subtracting from the
-- rendered rock. Grown a little so neighbors overlap: wedges that only touch
-- edge to edge leave paper-thin walls along their seams when subtracted.
-- The top layer reaches above the surface so no skin is left on top.
function D.prismWedges(cube: any,ids: {number}): {any}
 local out={}
 for _,id in ipairs(ids) do
  local cell=cube.cells[id]
  local poly=D.grown(cell.poly,D.CARVE_OVERLAP)
  local y1=cell.y1+(cell.layer==1 and .5 or .03)
  for _,w in ipairs(D.polyWedges(poly,cell.y0-.03,y1)) do
   w.size[2]+=.16;w.size[3]+=.16
   table.insert(out,w)
  end
 end
 return out
end
-- The point a chunk is worked from (owner, Nov 22: everything centered under
-- the drone): its area centroid when that lies in one of its cells, else the
-- middle of its cell nearest the centroid. The nested stages grow from here,
-- the drone hovers straight above it and its beam lands on it.
local function inConvex(poly: {{number}},x: number,z: number): boolean
 local sign=0
 for k=1,#poly do
  local a,b=poly[k],poly[k%#poly+1]
  local c=(b[1]-a[1])*(z-a[2])-(b[2]-a[2])*(x-a[1])
  if c~=0 then
   local sg=c>0 and 1 or -1
   if sign==0 then sign=sg elseif sg~=sign then return false end
  end
 end
 return true
end
function D.chunkCenter(cube: any,ids: {number}): (number,number,number)
 local _,cx,cz=D.chunkArea(cube,ids)
 local best,bestD=ids[1],math.huge
 for _,id in ipairs(ids) do
  local c=cube.cells[id]
  if inConvex(c.poly,cx,cz) then return cx,cz,id end
  local d=(c.cx-cx)^2+(c.cz-cz)^2
  if d<bestD then best,bestD=id,d end
 end
 local c=cube.cells[best]
 return c.cx,c.cz,best
end
function D.chunkArea(cube: any,ids: {number}): (number,number,number)
 local area,cx,cz=0,0,0
 for _,id in ipairs(ids) do local c=cube.cells[id];area+=c.area;cx+=c.cx*c.area;cz+=c.cz*c.area end
 if area<=0 then return 0,0,0 end
 return area,cx/area,cz/area
end
-- Gem roll for a chunk. Returns the ore tier (0 = nothing inside).
-- Did this chunk crack a treasure pocket?
function D.hasTreasure(cube: any,ids: {number}): boolean
 for _,id in ipairs(ids) do if cube.treasure[id] then return true end end
 return false
end
-- Gem tier for a layer (deeper layers hold richer ore).
-- Price of a gem of ore `tier` from a cell of `volume`, times `mult`.
function D.gemPrice(tier: number,volume: number?,mult: number?): number
 local base=D.GEM_PRICE[math.clamp(tier,1,#D.GEM_PRICE)]
 return math.clamp(math.floor(base*D.gemSize(volume or D.GEM_VOL)/D.GEM_VALUE_K*(mult or 1)+.5),1,1000000)
end
function D.rockPrice(layer: number): number
 return D.ROCK_PRICE[math.clamp(layer,1,#D.ROCK_PRICE)]
end
function D.layerTier(layer: number): number
 local t=(layer-1)/math.max(1,D.LAYERS-1)
 return math.clamp(math.floor(1+t*4.2),1,#D.ORES)
end
function D.gemRoll(cube: any,ids: {number},random: () -> number): number
 local miss=1;local tier=0;local deepest=1
 for _,id in ipairs(ids) do
  local c=cube.cells[id]
  deepest=math.max(deepest,c.layer)
  if c.ore>0 then miss*=1-D.GEM_CHANCE_ORE;tier=math.max(tier,c.ore) else miss*=1-D.GEM_CHANCE_STONE end
 end
 if random()>=1-miss then return 0 end
 if tier>0 then return tier end
 local t=(deepest-1)/math.max(1,D.LAYERS-1)
 return math.clamp(math.floor(1+t*4.2+(random()*1.4-.7)),1,#D.ORES)
end
-- Secret gems, placed per cell by the server when it builds a cube (never
-- replicated): {[id]={tier,count,treasure}}. A cell's chance grows with its
-- volume (clamped), so gems per volume dug are the same for every drone and
-- every crack size. Ore cells hold their own ore; plain cells a tier by
-- depth. Treasure pockets always hold TREASURE_GEMS gems of a rich tier.
-- About 0.074 per cell, 0.95 per 1000 cubic studs.
function D.placeGems(cube: any,random: () -> number): {[number]:any}
 local gems={}
 local ores=#D.ORES
 for id,c in ipairs(cube.cells) do
  local heart=cube.hearts and cube.hearts[id]
  if heart then
   local dep=cube.deposits[heart]
   gems[id]={tier=math.min(ores,c.ore+1),count=D.DEPOSIT.sizes[dep.size].heart,treasure=true}
  elseif c.deposit then
   -- A deposit cell always pays its size's gems (a promise you could see).
   local dep=cube.deposits[c.deposit]
   gems[id]={tier=c.ore,count=D.DEPOSIT.sizes[dep.size].gems,treasure=false}
  elseif cube.treasure and cube.treasure[id] then
   gems[id]={tier=math.max(3,math.min(ores,D.layerTier(c.layer)+1)),count=D.TREASURE_GEMS,treasure=true}
  else
   local v=c.area*(c.y1-c.y0)
   -- Nov 23 cells hold about 3x the rock: same gems per volume, so a big
   -- cell's expected count can pass 1 (up to GEM_MAX_PER_CELL gems).
   local p=math.clamp(v/D.GEM_VOL,.5,10)*(c.ore>0 and D.GEM_P_ORE or D.GEM_P_STONE)
   local count=math.floor(p)
   if random()<p-count then count+=1 end
   -- A vein shows in the rock, so it never comes up empty.
   if c.ore>0 and count<1 then count=1 end
   if count>0 then
    local tier=c.ore
    if tier<=0 then
     local t=(c.layer-1)/math.max(1,D.LAYERS-1)
     tier=math.clamp(math.floor(1+t*4.2+random()*1.4-.7),1,ores)
    end
    gems[id]={tier=tier,count=math.min(count,D.GEM_MAX_PER_CELL),treasure=false}
   end
  end
 end
 return gems
end
-- Value scale of a gem from the volume of the cell that held it.
function D.gemSize(volume: number): number
 return D.GEM_VALUE_K*math.clamp(volume/D.GEM_VOL,.75,1.35)
end
local function contains(poly: {{number}},x: number,z: number): boolean
 local sign=0
 local n=#poly
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  local c=(b[1]-a[1])*(z-a[2])-(b[2]-a[2])*(x-a[1])
  if c>1e-9 or c<-1e-9 then
   local s=c>0 and 1 or -1
   if sign==0 then sign=s elseif s~=sign then return false end
  end
 end
 return true
end
-- The cell of layer L under local x,z.
function D.cellAt(cube: any,L: number,x: number,z: number): number?
 local layer=cube.layers[L]
 if not layer then return nil end
 local list=layer.grid[bucketKey(math.floor(x/BUCKET),math.floor(z/BUCKET))]
 if list then for _,id in ipairs(list) do if contains(cube.cells[id].poly,x,z) then return id end end end
 return nil
end
-- Top of the remaining rock at local x,z (0 when dug to the bottom), or nil
-- off the cube. Exact from the cube itself, so drops land on the real floor
-- even before the server finishes carving the geometry.
function D.surfaceAt(cube: any,x: number,z: number): number?
 if x<0 or x>cube.width or z<0 or z>cube.width then return nil end
 for L=1,#cube.layers do
  local id=D.cellAt(cube,L,x,z)
  if id and not cube.removed[id] then return cube.cells[id].y1 end
 end
 return 0
end
function D.key(ids: {number}): string
 local out=table.create(#ids)
 for i,id in ipairs(ids) do out[i]=tostring(id) end
 return table.concat(out,'.')
end
function D.parseKey(s: string): {number}
 local ids={}
 for part in string.gmatch(s,'%d+') do table.insert(ids,tonumber(part) :: number) end
 return ids
end
-- Op grammar v2, one parser for the server, the clients and the tests:
-- c<ids>[~<code>]|<tier>[|<flag>[<arg>]], ids dot-separated, code one
-- uppercase letter (STYLES code). Flags and the cells each op removes:
--  ''           final break: all cells
--  S<k>         terrace stage k: none
--  K            crack-seal, the cells became sealed geodes (tier = gem tier): none
--  E<ids>       final break whose listed cells sealed (K ops follow): the cells minus those
--  C<n>         sequence break n (Gridcutter line cell, Resonator chain link; 1 cell): all
--  G / X        geode opened (X = treasure), sent without a code: all
--  T, D<n>, P<k> legacy, still parsed: all
-- The DigOp drone attribute is c<ids>~<code> with no tier (not an op).
D.OP_PATTERN='^c([%d%.]+)~?(%u?)|(%d+)|?(%u?)([%d%.]*)$'
function D.formatOp(ids: {number},code: string?,tier: number?,flag: string?,arg: (string | number)?): string
 return 'c'..D.key(ids)..(code and code~='' and '~'..code or '')..'|'..tostring(math.floor(tier or 0))
  ..(flag and flag~='' and '|'..flag..tostring(arg or '') or '')
end
local FINAL_FLAGS={['']=true,C=true,G=true,X=true,T=true,D=true,P=true}
function D.parseOp(s: string): any?
 if type(s)~='string' then return nil end
 local key,code,tier,flag,arg=string.match(s,D.OP_PATTERN)
 if not key then return nil end
 local cells=D.parseKey(key)
 if #cells==0 then return nil end
 local op={cells=cells,code=code~='' and code or nil,tier=tonumber(tier) or 0,flag=flag,arg=arg,removes={},
  sealed=flag=='K',staged=flag=='S',geode=flag=='G' or flag=='X',treasure=flag=='T' or flag=='X'}
 if flag=='S' then
  op.stage=tonumber(arg)
 elseif flag=='E' then
  local except={}
  for _,id in ipairs(D.parseKey(arg)) do except[id]=true end
  op.except=except
  for _,id in ipairs(cells) do if not except[id] then table.insert(op.removes,id) end end
 elseif FINAL_FLAGS[flag] then
  op.removes=table.clone(cells)
  if flag=='C' then op.seq=tonumber(arg) end
 elseif flag~='K' then
  return nil
 end
 return op
end
-- Remove an op's cells from a cube (a parsed op or its string); returns the
-- ids actually removed.
function D.applyOp(cube: any,op: any): {number}
 local parsed=if type(op)=='string' then D.parseOp(op) else op
 local removed={}
 if not parsed then return removed end
 local removes: {number}=parsed.removes
 for _,id in ipairs(removes) do
  if cube.cells[id] and D.remove(cube,id) then table.insert(removed,id) end
 end
 return removed
end
-- Outer edges of a chunk (between a member and a non-member or the cube side),
-- ordered by angle around the chunk center so a crack can run around it.
function D.outline(cube: any,ids: {number})
 local member={}
 for _,id in ipairs(ids) do member[id]=true end
 local _,cx,cz=D.chunkArea(cube,ids)
 local edges={}
 for _,id in ipairs(ids) do
  local cell=cube.cells[id];local n=#cell.poly
  for k=1,n do
   if not member[cell.across[k] or 0] then
    local a,b=cell.poly[k],cell.poly[k%n+1]
    local len=math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
    if len>.05 then
     local mx,mz=(a[1]+b[1])*.5,(a[2]+b[2])*.5
     table.insert(edges,{ax=a[1],az=a[2],bx=b[1],bz=b[2],len=len,angle=math.atan2(mz-cz,mx-cx)})
    end
   end
  end
 end
 table.sort(edges,function(p,q) return p.angle<q.angle end)
 return edges,cx,cz
end
-- Keep the part of a convex polygon where (v-c).n <= 0.
function halfPlaneOf(poly: {{number}},cx: number,cz: number,nx: number,nz: number): {{number}}
 local out={}
 local n=#poly
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  local da=(a[1]-cx)*nx+(a[2]-cz)*nz;local db=(b[1]-cx)*nx+(b[2]-cz)*nz
  if da<=0 then table.insert(out,a) end
  if (da<0 and db>0) or (da>0 and db<0) then
   local t=da/(da-db)
   table.insert(out,{a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t})
  end
 end
 return out
end
-- Two halves of a chunk along a vertical plane through its center. The angle
-- comes from the chunk itself, so the crack preview and the split agree.
function D.split(cube: any,ids: {number})
 local _,cx,cz=D.chunkArea(cube,ids)
 local h=0
 for _,id in ipairs(ids) do h=(h*31+id)%1000003 end
 local angle=(h*.6180339887)%1*math.pi
 local nx,nz=math.cos(angle),math.sin(angle)
 local first=cube.cells[ids[1]]
 local result={cx=cx,cz=cz,nx=nx,nz=nz,y0=first.y0,y1=first.y1,layer=first.layer,a={},b={},chords={}}
 for _,id in ipairs(ids) do
  local poly=cube.cells[id].poly
  local A=halfPlaneOf(poly,cx,cz,nx,nz);local B=halfPlaneOf(poly,cx,cz,-nx,-nz)
  if #A>=3 then table.insert(result.a,A) end
  if #B>=3 then table.insert(result.b,B) end
  if #A>=3 and #B>=3 then
   local hits={}
   local n=#poly
   for k=1,n do
    local a,b=poly[k],poly[k%n+1]
    local da=(a[1]-cx)*nx+(a[2]-cz)*nz;local db=(b[1]-cx)*nx+(b[2]-cz)*nz
    if (da<0 and db>0) or (da>0 and db<0) then
     local t=da/(da-db);table.insert(hits,{a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t})
    end
   end
   if #hits==2 then table.insert(result.chords,{ax=hits[1][1],az=hits[1][2],bx=hits[2][1],bz=hits[2][2]}) end
  end
 end
 return result
end
-- Intact stretches of the top face and the outer walls render as one block
-- per tile; a tile breaks into its cells once any cell over it is cut or targeted.
function D.tiles(cube: any)
 local W=cube.width;local T=D.TILE
 local n=math.ceil(W/T)
 local tiles,cellTiles={},{}
 for L,layer in ipairs(cube.layers) do
  for gx=0,n-1 do
   for gz=0,n-1 do
    if L==1 or gx==0 or gz==0 or gx==n-1 or gz==n-1 then
     local key=L*10000+gx*100+gz
     tiles[key]={key=key,layer=L,x0=gx*T,x1=math.min(W,(gx+1)*T),z0=gz*T,z1=math.min(W,(gz+1)*T),y0=layer.y0,y1=layer.y1,cells={}}
    end
   end
  end
  for _,id in ipairs(layer.cells) do
   local c=cube.cells[id];local list={}
   for gx=math.max(0,math.floor(c.minX/T)),math.min(n-1,math.floor((c.maxX-1e-6)/T)) do
    for gz=math.max(0,math.floor(c.minZ/T)),math.min(n-1,math.floor((c.maxZ-1e-6)/T)) do
     local tile=tiles[L*10000+gx*100+gz]
     if tile then table.insert(tile.cells,id);table.insert(list,tile.key) end
    end
   end
   cellTiles[id]=list
  end
 end
 return tiles,cellTiles
end

-- Removed set as a compact string: 6 cells per character.
function D.encode(cube: any): string
 local out=table.create(math.ceil(#cube.cells/6))
 for i=1,#cube.cells,6 do
  local v=0
  for b=0,5 do if cube.removed[i+b] then v+=2^b end end
  table.insert(out,string.sub(ALPHA,v+1,v+1))
 end
 return table.concat(out)
end
function D.decode(cube: any,s: string): {[number]:boolean}
 local set={}
 for c=1,#s do
  local v=(string.find(ALPHA,string.sub(s,c,c),1,true) or 1)-1
  for b=0,5 do
   if v%2==1 then local id=(c-1)*6+b+1;if cube.cells[id] then set[id]=true end end
   v=math.floor(v/2)
  end
 end
 return set
end

-- A convex polygon pushed out by d along every edge normal (mitred corners,
-- capped for sharp ones). Carving with these overlaps every neighbor, so no
-- sliver survives at a seam or at a corner where three cells meet: those
-- slivers stood as thin spires once the rock under them was dug away.
D.CARVE_OVERLAP=.3
function D.grown(poly: {{number}},d: number): {{number}}
 local n=#poly
 local signed=0
 for k=1,n do local a,b=poly[k],poly[k%n+1];signed+=a[1]*b[2]-b[1]*a[2] end
 local flip=signed>=0 and 1 or -1
 local normals={}
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  local ex,ez=b[1]-a[1],b[2]-a[2]
  local len=math.sqrt(ex*ex+ez*ez)
  -- Zero-length edges get a zero normal and borrow the neighbor's below.
  if len<1e-9 then normals[k]={0,0} else normals[k]={ez/len*flip,-ex/len*flip} end
 end
 local out={}
 for k=1,n do
  local prev=normals[(k-2)%n+1];local nxt=normals[k]
  local v=poly[k]
  if prev[1]==0 and prev[2]==0 then prev=nxt end
  if nxt[1]==0 and nxt[2]==0 then nxt=prev end
  if nxt[1]==0 and nxt[2]==0 then table.insert(out,{v[1],v[2]})
  else
   local mx,mz=prev[1]+nxt[1],prev[2]+nxt[2]
   local denom=1+prev[1]*nxt[1]+prev[2]*nxt[2]
   local f=denom>.15 and d/denom or d/.15
   table.insert(out,{v[1]+mx*f,v[2]+mz*f})
  end
 end
 return out
end
-- Geometry for rendering. Polygon shrunk toward its centroid to open a crack line.
function D.shrunk(cell: any,gap: number?)
 local g=gap or D.GAP;local out={}
 for _,v in ipairs(cell.poly) do
  local dx,dz=v[1]-cell.cx,v[2]-cell.cz
  local len=math.sqrt(dx*dx+dz*dz)
  local f=(g<0 or len>g*2) and (len-g)/len or .5
  table.insert(out,{cell.cx+dx*f,cell.cz+dz*f})
 end
 return out
end
local function sub(a: {number},b: {number}) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function dot(a: {number},b: {number}) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a: {number},b: {number}) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
local function unit(a: {number}) local l=math.sqrt(dot(a,a));if l<1e-9 then return {0,0,0} end return {a[1]/l,a[2]/l,a[3]/l} end
local function neg(a: {number}) return {-a[1],-a[2],-a[3]} end
-- A horizontal triangle extruded to `thick`, as two right-triangle wedges.
-- Each wedge: {pos, right, up, back, size} with size={X thickness, Y, Z}.
local function triangle(a: {number},b: {number},c: {number},thick: number,out: {any})
 local ab,ac,bc=sub(b,a),sub(c,a),sub(c,b)
 local abd,acd,bcd=dot(ab,ab),dot(ac,ac),dot(bc,bc)
 if abd>acd and abd>bcd then c,a=a,c elseif acd>bcd and acd>abd then a,b=b,a end
 ab,ac,bc=sub(b,a),sub(c,a),sub(c,b)
 local right=unit(cross(ac,ab));local up=unit(cross(bc,right));local back=unit(bc)
 local height=math.abs(dot(ab,up))
 if height<.03 then return end
 local d1,d2=math.abs(dot(ab,back)),math.abs(dot(ac,back))
 if d1>.03 then table.insert(out,{pos={(a[1]+b[1])*.5,(a[2]+b[2])*.5,(a[3]+b[3])*.5},right=right,up=up,back=back,size={thick,height,d1}}) end
 if d2>.03 then table.insert(out,{pos={(a[1]+c[1])*.5,(a[2]+c[2])*.5,(a[3]+c[3])*.5},right=neg(right),up=up,back=neg(back),size={thick,height,d2}}) end
end
-- Wedges for one cell in cube-local coordinates (x,z in [0,W], y up from the bottom).
function D.wedges(cell: any)
 return D.polyWedges(D.shrunk(cell),cell.y0,cell.y1)
end
function D.polyWedges(poly: {{number}},y0: number,y1: number)
 local mid=(y0+y1)*.5;local thick=y1-y0
 local out={}
 local p1={poly[1][1],mid,poly[1][2]}
 for k=2,#poly-1 do
  triangle(p1,{poly[k][1],mid,poly[k][2]},{poly[k+1][1],mid,poly[k+1][2]},thick,out)
 end
 return out
end
-- Flat outer-face panels for a hidden boundary cell (one per boundary edge).
function D.panels(cell: any)
 local out={}
 local n=#cell.poly
 for k=1,n do
  if cell.labels[k]<0 then
   local a,b=cell.poly[k],cell.poly[k%n+1]
   local dx,dz=b[1]-a[1],b[2]-a[2]
   local len=math.sqrt(dx*dx+dz*dz)
   if len>.2 then
    table.insert(out,{mx=(a[1]+b[1])*.5,mz=(a[2]+b[2])*.5,dx=dx/len,dz=dz/len,length=math.max(.05,len-D.GAP*2),side=cell.labels[k]})
   end
  end
 end
 return out
end
-- Outward normal of a boundary side label.
function D.sideNormal(side: number): (number,number)
 if side==-1 then return 0,-1 elseif side==-2 then return 1,0 elseif side==-3 then return 0,1 end
 return -1,0
end

-- The dig field (owner, Nov 23: "the entire map is now a dig cube ... only
-- spawning chunks when they are needed"). The flat ground is tiled into
-- cube-sized chunks; chunk (0,0) is the Plot 1 cube at D.CENTER. A chunk's
-- seed comes from the world seed, its grid coordinates and its generation,
-- so the server and every client build the same chunk. Layer thicknesses are
-- shared by the whole field (strata and floors line up across borders) and
-- the color noise runs in world coordinates (tones carry across borders).
D.FIELD={
 X0=D.CENTER[1]-D.WIDTH*.5,Z0=D.CENTER[3]-D.WIDTH*.5,
 EXTENT=D.GROUND_HALF, -- the ground plates' half-extent; chunks lie wholly inside it
 -- A built chunk is about 13 MB of Lua (6,900 cells) and half a second of
 -- build CPU, so only what a crew can reach soon is built.
 LOAD=36, -- studs: a chunk this close to a player is built (in the background) and simulated
 KEEP=56, -- untouched chunks farther than this from every player are dropped after DROP_AFTER s
 DROP_AFTER=8, -- (a chunk a drone is working in is always kept)
 HEAL_AFTER=300, -- a well-dug chunk nobody comes within KEEP of for this long grows back
 HEAL_MIN=60, -- ... a lightly dug one sooner (scaled by cells dug up to HEAL_CELLS)
 HEAL_CELLS=400,
 MAX_CHUNKS=24, -- over this, the longest-idle chunks (nobody near) go first
 VIEW=64, -- client: effects, beams and gems of rendered chunks this close to the character
 VIEW_IDLE=44, -- client: untouched chunks are built only this close (a crew may start on them)
 HUB=50, -- fallback hub radius when the map has no SimpleFlatTestMap
 PINNED={{0,0}}, -- always loaded and rendered (the Plot 1 cube players know)
}
function D.chunkKey(i: number,j: number): string return i..'_'..j end
function D.parseChunkKey(s: any): (number?,number?)
 if type(s)~='string' then return nil,nil end
 local i,j=string.match(s,'^(%-?%d+)_(%-?%d+)$')
 return tonumber(i),tonumber(j)
end
-- World x,z of a chunk's local origin (its minimum corner).
function D.chunkCorner(i: number,j: number): (number,number)
 return D.FIELD.X0+i*D.WIDTH,D.FIELD.Z0+j*D.WIDTH
end
function D.chunkAt(x: number,z: number): (number,number)
 return math.floor((x-D.FIELD.X0)/D.WIDTH),math.floor((z-D.FIELD.Z0)/D.WIDTH)
end
-- Horizontal distance from a world point to a chunk's square (0 inside it).
function D.chunkDistance(i: number,j: number,x: number,z: number): number
 local x0,z0=D.chunkCorner(i,j)
 local dx=math.max(x0-x,0,x-(x0+D.WIDTH))
 local dz=math.max(z0-z,0,z-(z0+D.WIDTH))
 return math.sqrt(dx*dx+dz*dz)
end
function D.inField(i: number,j: number): boolean
 local x0,z0=D.chunkCorner(i,j)
 local E=D.FIELD.EXTENT
 return x0>=-E-1e-6 and z0>=-E-1e-6 and x0+D.WIDTH<=E+1e-6 and z0+D.WIDTH<=E+1e-6
end
-- Chunks of the field within r studs of a world point, nearest first.
function D.chunksNear(x: number,z: number,r: number): {{number}}
 local out={}
 local i0,j0=D.chunkAt(x-r,z-r)
 local i1,j1=D.chunkAt(x+r,z+r)
 for i=i0,i1 do
  for j=j0,j1 do
   local d=D.chunkDistance(i,j,x,z)
   if d<=r and D.inField(i,j) then table.insert(out,{i,j,d}) end
  end
 end
 table.sort(out,function(a: {number},b: {number}): boolean
  if a[3]~=b[3] then return a[3]<b[3] end
  if a[1]~=b[1] then return a[1]<b[1] end
  return a[2]<b[2]
 end)
 return out
end
-- Deterministic chunk seed in 1..2e9 from the world seed, grid coordinates and generation.
function D.chunkSeed(worldSeed: number,i: number,j: number,generation: number?): number
 local m=2147483647
 local h=math.floor(math.abs(worldSeed))%m
 for _,v in ipairs({i,j,generation or 1}) do
  h=(h*48271+(v*7919+104729)%m)%m
  h=(h*16807+12345)%m
 end
 return math.floor(D.rng(h)(1,2000000000))
end
-- Field-wide layer thicknesses (before scaling to D.HEIGHT).
function D.fieldThickness(worldSeed: number): {number}
 local R=D.rng(math.floor(math.abs(worldSeed))%2147483647+7)
 local t={}
 for L=1,D.LAYERS do t[L]=R(3.6,5.2) end
 return t
end
function D.chunkOptions(worldSeed: number,i: number,j: number,yield: (() -> ())?,generation: number?): any
 local x0,z0=D.chunkCorner(i,j)
 return {thick=D.fieldThickness(worldSeed),colorSeed=math.floor(math.abs(worldSeed))%100000+1,offsetX=x0,offsetZ=z0,yield=yield,
  deposits=D.chunkDeposits(worldSeed,i,j,generation)}
end
-- The deposits of chunk (i,j): a pure function of the world seed, the chunk
-- and its generation (a regrown chunk gets new ones), cheap enough to run
-- for chunks nobody has built. Each: {x,z (world), lx,lz (cube-local),
-- tier, size (index into DEPOSIT.sizes), r, layers, dx,dz (lean per layer)}.
function D.chunkDeposits(worldSeed: number,i: number,j: number,generation: number?): {any}
 if not D.DEPOSITS then return {} end
 local cfg=D.DEPOSIT
 local R=D.rng((D.chunkSeed(worldSeed,i,j,generation or 1)*7+1013)%2147483646+1)
 local x0,z0=D.chunkCorner(i,j)
 local W=D.WIDTH
 local function pick(list,boost)
  local total=0;for k,e in ipairs(list) do total+=e.w*(1+(boost and boost[k] or 0)) end
  local roll=R(0,total)
  for k,e in ipairs(list) do roll-=e.w*(1+(boost and boost[k] or 0));if roll<=0 then return k end end
  return #list
 end
 local dist=cfg.distance
 local roll=R(0,1);local n=1
 if roll>cfg.count[1] then n=roll>cfg.count[1]+cfg.count[2] and 3 or 2 end
 local out={}
 for _=1,n*6 do
  if #out>=n then break end
  local lx,lz=R(cfg.margin,W-cfg.margin),R(cfg.margin,W-cfg.margin)
  local out01=math.clamp((math.sqrt((x0+lx)^2+(z0+lz)^2)-dist.near)/(dist.far-dist.near),0,1)
  local kindBoost,sizeBoost={},{0,0,dist.motherlode*out01}
  for k,b in ipairs(dist.rich) do kindBoost[k]=b*out01 end
  local kind=cfg.kinds[pick(cfg.kinds,kindBoost)]
  local sizeIndex=pick(cfg.sizes,sizeBoost)
  local size=cfg.sizes[sizeIndex]
  local a=R(0,math.pi*2)
  local wx,wz=x0+lx,z0+lz
  local ok=wx*wx+wz*wz>cfg.hubClear*cfg.hubClear
  for _,o in ipairs(out) do
   if (o.lx-lx)^2+(o.lz-lz)^2<cfg.spread*cfg.spread then ok=false;break end
  end
  if ok then
   table.insert(out,{x=wx,z=wz,lx=lx,lz=lz,tier=kind.tier,size=sizeIndex,r=size.r,layers=math.min(size.layers,D.LAYERS),
    dx=math.cos(a)*size.r*cfg.lean,dz=math.sin(a)*size.r*cfg.lean})
  end
 end
 return out
end
-- Mark the ore cells of `deposits` in a built cube: every cell of the
-- top `layers` whose middle lies inside the deposit's (narrowing, leaning)
-- column, and always the cell of each layer straight under its axis, so a
-- deposit is never hollow and its outcrop always shows. cell.deposit is the
-- deposit's index; the deepest cell on the axis of a deposit with a heart
-- is its heart (cube.hearts).
function D.markDeposits(cube: any,deposits: {any}?)
 cube.deposits=deposits or {}
 cube.hearts={}
 cube.depositTop={} -- [k] = its top-layer cells (the outcrop)
 for k,dep in ipairs(cube.deposits) do
  cube.depositTop[k]={}
  for L=1,dep.layers do
   local layer=cube.layers[L]
   if not layer then break end
   local ax,az=dep.lx+dep.dx*(L-1),dep.lz+dep.dz*(L-1)
   local r=dep.r*(1-D.DEPOSIT.narrow*(L-1))
   local axis,best=nil,math.huge
   for _,id in ipairs(layer.cells) do
    local c=cube.cells[id]
    local d=math.sqrt((c.cx-ax)^2+(c.cz-az)^2)
    if d<best then best=d;axis=id end
    if d<=r then c.ore=dep.tier;c.deposit=k;if L==1 then table.insert(cube.depositTop[k],id) end end
   end
   if axis then
    local c=cube.cells[axis]
    if L==1 and c.deposit~=k then table.insert(cube.depositTop[k],axis) end
    c.ore=dep.tier;c.deposit=k
    if L==dep.layers and D.DEPOSIT.sizes[dep.size].heart then cube.hearts[axis]=k end
   end
  end
 end
end
-- Cells under what must never be dug (the hub, old field beds): every cell
-- whose footprint reaches one of the cube-local rects {x0,z0,x1,z1} is
-- fixed: never cut, never falls, and holds up whatever rests on it.
-- Horizontal distance from x,z to a convex polygon (0 inside it).
function D.polyDistance(poly: {{number}},x: number,z: number): number
 local n=#poly
 local inside=true
 local best=math.huge
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  local ex,ez=b[1]-a[1],b[2]-a[2]
  if ex*(z-a[2])-ez*(x-a[1])<0 then inside=false end
  local len=ex*ex+ez*ez
  local t=len>1e-12 and math.clamp(((x-a[1])*ex+(z-a[2])*ez)/len,0,1) or 0
  local dx,dz=a[1]+ex*t-x,a[2]+ez*t-z
  best=math.min(best,dx*dx+dz*dz)
 end
 -- Cells wind counter-clockwise in x,z; test both windings.
 if inside then return 0 end
 local inside2=true
 for k=1,n do
  local a,b=poly[k],poly[k%n+1]
  if (b[1]-a[1])*(z-a[2])-(b[2]-a[2])*(x-a[1])>0 then inside2=false;break end
 end
 if inside2 then return 0 end
 return math.sqrt(best)
end
-- An entry of three numbers {cx,cz,r} is a circle (the round hub): every
-- cell whose footprint comes within r of its middle is fixed.
function D.markFixed(cube: any,rects: {{number}}): number
 local fixed: {[number]:boolean}=cube.fixed or {}
 local n=0
 for id,c in ipairs(cube.cells) do
  for _,r in ipairs(rects) do
   local hit
   if #r==3 then
    hit=c.maxX>r[1]-r[3] and c.minX<r[1]+r[3] and c.maxZ>r[2]-r[3] and c.minZ<r[2]+r[3] and D.polyDistance(c.poly,r[1],r[2])<r[3]
   else
    hit=c.maxX>r[1] and c.minX<r[3] and c.maxZ>r[2] and c.minZ<r[4]
   end
   if hit then
    if not fixed[id] then fixed[id]=true;n+=1 end
    cube.frontier[id]=nil
    break
   end
  end
 end
 cube.fixed=fixed
 return n
end
function D.buildChunk(worldSeed: number,i: number,j: number,generation: number?,yield: (() -> ())?): any
 local cube: any=D.build(D.chunkSeed(worldSeed,i,j,generation),D.chunkOptions(worldSeed,i,j,yield,generation))
 cube.chunkI=i;cube.chunkJ=j
 return cube
end

return D
