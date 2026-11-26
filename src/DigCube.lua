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
D.HEIGHT=44*D.LAYERS/9 -- every cube is this deep; its layers vary in thickness inside it
-- Bottom center in world space. The cube is sunk into a pit in the ground
-- east of the hub, its top flush with the ground, so drones mine down into it.
-- It fills Plot 1 of the plot ring (Map.PlotRing, centers 160 studs from the hub;
-- tools/studio_flat_plots.lua builds the matching Map.PlotPit around it).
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
-- The ground is one huge mesh gradient (owner, Nov 26: "the ground itself
-- should be a MASSIVE gradient of colors that is basically impossible to see
-- in a single plot, but looking everywhere it is a huge rainbow of ground
-- signifying different ores and toughness of ground!").
-- A real mesh gradient (SwiftUI MeshGradient, 10 x 10 colour points over the
-- 2048-stud field: tools/mesh_gradients.swift) is drawn twice: as the ground
-- texture (GROUND_IMAGE, on the plates) and as the 64 x 64 samples below,
-- which colour the rock's top layer the same everywhere (server blocks,
-- client pieces and rubble). What the colour means:
--  * hue = the ore the ground leans to: red Ruby, orange Amber, blue Quartz,
--    purple Violet (yellow, green and pink are plain ground). A gem dug there
--    is likelier to be that ore (groundOre, Server scene.digGem).
--  * depth of colour = toughness: the light pastels by the hub dig fast and
--    pay little; deep, darker colour out at the edges takes longer to break
--    (groundHardMul on every cell's HP, extra shovel scoops) and its rock
--    pays more (groundPriceMul). Toughness is read from the colour's
--    lightness, so what you see is what you dig.
D.GROUND_GRADIENT=true
D.GROUND_IMAGE='rbxassetid://91345305850262'
D.GROUND_HALF=1024 -- the field's plates run -1024..1024 in x and z
D.GROUND_N=64
D.GROUND_DEEP=.24 -- how far the deeper layers lean toward the ground's colour
D.GROUND_MESH='5Fa341i25Fez5Fax5Feu5Far41ao5FWm41Wh41Sd5FWa41aX41aS5FOO41OM41WH41SC41J+5FV55FN141Jw41Jr41Nm41Jf41JZ41JV41NT41JS41NR41dQ5FpQ415N42JN42ZL42lK421J43FJ5HVK4nhJ5HtJ439K44NK5IVJ4opL441K45BJ45JK45ZK45pJ4p1K46BJ4qJK46VJ4qdL4qtK4q1K4q9K4rJL4rVK4rhK4rxK4sFI48NK4sZH5Fa35Fa241e041ez41ix41iv41er5Fep41io41ij5Feg5Fed5FeY5FiU41aQ5VeO5FaJ5FWF5FWB5FV85FR341Ry5FRu41Nn5FRi5FJd5FNZ5FNW41ZW5FZV5FhT5FxR5GFQ42VN42lL42tM43BK43VK43ZJ5HpK44BL44JK5IVL5IhK5IxL5I9L45JK5JZL45pL451L4qBL46NL4qZL4qhL46pN4q1L4rBM47NL47VL47hK4r5K4sBK4sRK4sdH5Fe441e441i441u441u34ly341y141ux41qv5Fus5Fyo41um41ui5Fyd5Fua5VyX41qS5VmO5ViL5ViH5VaC5VZ+5lN45Vdz5FVu5FRp41Ri5FVf5FRf41db5Fpb41xX5F9V5GRT5GdS42tQ425O4nJO5HVN5HpM43xM5YBN5IVN5IZN5ItM5I5N5JFN5JZO45hN5JxN4p9O5KJO5KRN46hP5KlO5K1P469O47JO47VN47lM5L9M48JK48VL4shI5Fm64lq841u94129412/41+/41++41+841+642C35GCz5GCw5WGt5V+p5GCk5F+h5V+d5l6a5VuW51qS5liO5leL5liG5leA5VZ75lh15Vhw5Fdt5Vdo5FZm5Vpj5V1g5F9d5GJb5GdX42pU5WxT5G9T5HNR5HZQ5HpR5H5R5YFQ5YVQ5YhR5YxQ5I9Q5JJR5JdR45tR455R5J9S46JR5KRS46hS5KpR461S5LBR5LVR47lR479M48NL4shK48lK5Fi+41q/413B41/F42HG42PI42TJ42PI42PG42TB5GS/5GS85GS45Wa05Wax5WSu5mOp52Km52Cj51+e6F6b6FuX6FqT6FqO51qK5lqD51l+5lp45lp15lly5lpv5Vxq5GBn5GFi5WRf5Gdc5GtZ5G5W5HFV5XNV5nZU5ntT5X1U5YBT5YVT5IlS5YxT5JFT5ZVT5ZdU5JtU5J5T5aFV5aRU5aVV5qhW5atV5bBT5bZR5LtQ5MFO48VM48lL48tI5FjB41vD41/G41/L4WTP4mXR42bT42jS42fR42bN5WbL5mXI5WfE5mfA5mi+5Wq45mm26Gaz52Wv52Kr6GCn6F2k6Vue6F2Z6F2V6FyQ512L512F5lyB5V585V145l905WBw5WFr5WVm5GZi42pg5Wpd5W5b5XBZ5nNX5ndW5npX5n1V5oFV54VV5olW5Y9W5ZNX5pZX5JhX5JtX5J5X5Z9a5qFY5aZY5qlX5q9X5bZV5LtT48FP48dN48pL5M1J5FjE41vG42DL42LQ4mbV42ja4mnb42nb42nZ5GjW5GfV5WnS5WrQ52rL52vI52vF52rB52m96Ge66Ga26GSy6WKv6mCq6F+m6V+g6V+c52CW6F+R516N51+H5mCD52B95WF552F05mVv5mZq5Whk5Wli5mtf5m5d5nBb5nNa5nVa53pZ5X9Z54JY5ohY5oxa5ZBY5pNY5pZa5phb5ppb5p1c56Bc5qVb5qhZ56xZ5bVW5bxT5cJS5MlN481M5c9J5FnG41zJ4l/O42PU4mja4Wrf4mvj42ri42vh42rg5Wrc52rb52nY52vV52vR523O52zL52vI6GvF6GjA6Ge96WS56WS16WOw6mOs6GKn6GOi6GKd6GKX52GT52ON52KI52OC52R85mR252Rx52ds5mho52ll52ti525g5nFe6HNc6Hda53ta54Ba5oZa54lb549c5pFc55Nc5pZc55lc55pd559d56Jd56dc5q5Z5rZX5r1V5cRS5MlQ489L4tJJ5FrJ413L4l/Q42XW4Wjc4Wvh4m3l4mvl5Grl5Gjj5mjj52jg6Gje6Grb6Gra6GzW6GvU6GvR6GvN6GrJ6GnG6GfC6Ge+6Ge56Ge16Gax52ar52am6GWi52Wd52SX52SS6GOL6GOF52N+52R552Rz52Zv6Ghq52lk52ti521e6HFe6HRc53pb539b6IRd5old6Ixd55Fd5pJe6JVd55de55pe6J5e56Jd5qlc57Bb5bZW5cBU5MdS481P49FM4tNI41vM413P41/S4WTX4mfc4Wvh4Wrk4Wrl4mjl42jl5Wjl5Wjj5mfj6Gjh52ff52nd52va52zX5mzU52zR52vM5mzJ52vG52vD52u+52u56Wm06Giw6Gmq6Wil6Gef6GaZ6GWS6WWO6GSG6GSA6WR66GZ052du6Glp52pl6G1g6XFe6HRc6Hlc6X5c54Nc6Ihe6Ite6I5e55Fe6JNe6JVe55lf551f56Nd56lc5rFb5rhY5cBV5MlS4s5N4dNL4dVI5FvR413S4mDW4mHa32be3mni3Wvl3mvl3mjm3mjm32jn4Gjm4mnm4Wnl4Wvl4Gzi4G/g4XDd4nHb4nHX43HU5HLR5HHO5XDK52/F527B6G286m246muy62qu62uo62qi62ma6meU62aO62SH6WeB6Wd86Gh26mpw6Gxr6Gxl53Bh53Vf6Xdf6Hxf6IFf6INf6Ylg6Ixg6I9g6JJf6JRf6Jhe6Jtf56Bd56dd5rBb5bdX48BW4shS4c9P39VM4NdJ41zW417W4GDY32Tc3WXf22ni2Wrk2Wzl2Gzn2Gvo2Gzp2G3p2G3o2G/o2HLn2Hbm2HXl2Xbi23fg3Xfe3nfb4Hfa43bW5XXS53PO6XHJ63HF7W+/7W+77G+17G6w7G2p7Guj7Gqd7GqV7GmO62mJ62qD62p+62t36W5z629u6nFp6XRn6Hdk6Xpj6n5i6oJj6oRk6Ylj6Ytj6ZBi6JNi6JZh6Jtg56Be56Ze5q1b5bZZ48BV4sdS4NBN3tZL3NlI5FvZ413a32Db3WLd2mXf12fj1Gnk02rl0mzn0W/nz2/pz3LpznPqzXjqzXnqzXvp0Hzp1H3n2Hvl2nzk3Hvh4Xng5Hne53fa6nbW7HTR7nPN73PJ7nTD73O+7XO47XKw7W+q7W+k7G6d7G2Y7G6R62+N7G6F626A629763J163Jx63Ru63Zs63pr6nxq6oBp6oNp6odo6Ylm6Y1l6ZFj6ZVj6Jpi559g56Vf5qtd5bRZ471X4MdT4NBP3NVL29pJ5Frb41vb3l7e3GHf12Xg02jj0GjkzmrlzG3nym/oxnPqxXbqxXjqwn3rw37sxn/qy4Dr0X/p137p2n7p3n3n4nzm5Hzj6Hng7Hjd7njY7njU8HjQ8HnL7nfF7ne/7ne47nWx7nWr7XSm7HOf7XSa7HOV7HOO7HKK7HKE7HN/63V763V37Hd063ly63xx6n5u6oFv64Rs64Zt7Itr649o65Rn6Jtk559h56Vg6Kpd5bVb5L5X4cdV3dFP2thM2dxJ4lnd31ve3V3e2WHg1GTh0WfjzGnkymvlx23nxm/ownPqwHfqvnvru37svIDrwIHsxoDtzIHs1H/t2X7t3H7r4Xzq5nzo6Xzm7Hvi7nzf7nza737W7n7Q7n7L733E7nu/7nq47Xmx7nis7nen7nah7nic7naV7naR7nWM73WH7XeD7Xh/7Xh87Xl67Hp37Xx17H9164Fy7IVx64dw641s65Fq65hn6p9l6KVi6Kpg5rFd5L1X4MZU3tFQ2tlL2NxJ31rf3Vre2V7g1WHhz2Tiy2fjx2rlxWrmw23nwG7ovnPpvXbqunjqtn3rtYHsuIPsvIPtwoPuyIPuz4Lu1ILu2IHu3YHt4YHr5IDp54Hn6oLk6oPg7ILb7ILV7YLP74DJ7n3D736873638H2w73yq73uk8Huf7nqZ8HmT73mP7nqK73qG7nqC7nqA7Xx873177n547n927oJ274Rz7olx7o9v7JZs655p6qNk6Kth57Jf5Lpb4sRV3M9P2thN2d1J3Vnf2Vzf1l7g0mDgzGXjxmfkw2nlwGrlvmzlvW7ou3HpuHXqtXnqs3vrsYDssIHtsoPttobuu4XuwIjuxIjvyojvzojv04fu2obu3obr4obp5ofo54jl6Ybg6ofb7IbV74TP74PJ8ILC8IK88IK274Gw8ICq73+l8H6c8H2Y8H2T73+P73+J736F8H+C735+8IB774F574N274h07o1y7pVw7Zts7KNo66tl6bJg57de5L9Z4slV3NBS2dhM191J2Vrg1Vzg0V7gzGHhxWXjwGnlvmnlu2vlumzmuG7ot3HptHPps3XqsHnrq37qq4HsqoPtq4furojusIrutIvwuY3wvY7wwo3wyY3v0Y3v1ozu24vs4Ivq44vp5Yrl6ong7Yna74jV8ofO8YfI8IjD8Yi98Ya28IWw8YSq8oOl8YOe8YSY8YOR8ISL74WF74WA74V78Id474p27o907pZx7Z5u7aZr665n6rVh6Lxe5MBb4sdV3c9S2dRO1dlM1dxI1Frg0lvhzV7hxmTjwWXjvGjkuGnlt2rmtWvmtGzosm/nr3HprXXqrXfqqnvrpn7rpIPtoobuo4nupYzuqI7wqo/vrZLwspLxuZLwwZPxx5Lxz5Hw1ZDu24/u4I/r5Y7p6o3l7o3f8IzY8ozT8o7M843G8ozB8ou684my8oit84mm8ome8YuX8YqP8oyI8Ix/8I5674937pN07ply7qFw7als7LJn6rlk58Be5cVa4clX3c9U19RN1NhN0dtKzt1L0FrgzlzgyGDhw2HivGbkt2fls2rlsWvlsWvmrm3nrm7orHHpqXPqp3bqpHrqoH3snoLtnYXtnofunYzuoI3wopDwp5HxqZTxrZXxtJbwupXywpbyyJXyz5Xx1ZTw3JPu45Lr6ZLn7pHh8pDb85HW85LQ85LI85HC84+6846y846s8pCj8pGZ8ZKP8ZSG7pV875Z37Zl07J5x7aZv7a1u7bVo671j6MRg5Mhc4stX3M9U2NRS0tZOztlMy9tKyd1Kzlrhy1zhx17hwGLjuWXjtGjlr2nlrmnmrGvlqm3nqW3pp3DppHXqonbqn3rrm37smYLtmIXumorunYzvoI7wo5Hwp5PyrJTysJfytJjyu5jywZjyyJjyzpjy0pfy2pfw4pbu6ZXp7pTj85Xf9JXZ85fT8pfL85TE9JO78pSz9JKs85Oj85aZ8peN8ZqD8Jx57Z507KJz7Klx7rFu7blp68Fl6clg5cxc4c9Y29JU19VS0NdOzdpMyNtLxN1Lwt1Iy1vhyFviwl/ivGHitmXksGjkrGjlq2nlqGvmpmzopW3no2/pn3PqnHbrlnvrk4HskYTtlIbtl4rumozwoJDxpJPyqJXxrJbysJfytJn0uZn0wJr0xZv1ypv00prz2pjx45nt6Zfp75jl85bd9JjY9JnR9JjJ9ZfA85a385Ww9ZWn85ai8pia8pqP8Z6G8aB97qR17aZy7Kxx7LNv7bxs68Rn6Mth5NFc4NNY2dZV1NhSztlOx9tNwtxLvt1Ivd1Ix1rhxFrhwF/huWHis2TjrWflqWjkpWnlpGrmomvnoGznnW/pmXLqlXfqjnvrjH/si4XtjonulIzvmY/wn5PvpZTyqZfyrJjzr5v0s5zzuJz2vZ32w5z2ypz005zz3Zrw5pns7Zjn8pjh95jc9ZrW9JvP9JrF85m785ix85ep85ei85id85qX8Z6N8aGH8aR/7ql47axz7bBx7Ldv7L5r6cZn6c1k5tJg4dZa3NhW1NpUzdtPxttNvt1Kud1KuN1Iw1nhwVvhvF3htmLjr2TjqmbkpGjloWnloGrnnmnmnGvol2/qlHLqj3fqh33shYHshYXuiYrukZDvl5LwnpXxpJjxp5zzq5zyrZ71sZ/1tKD2uqD2v6D2yaD11J3z357u6Jvr8Znl9Zrg9pzb9JzS9ZzJ9Jy+85u19Jmr85ii85mc8pqZ852T8qCM8aWH8Kl/76x57bF07LVy6rxv6sJs6Mpn5tBl5dZg4dpf39xZ1d1Vz91Txd5Qvt5Ntd1Lsd5JwVrhvFzhuV3ismDirGTjpWfkoGflnmjlm2jmmWnmlmvok2/qjXLqhnjqf37rfITsgInuho7vkJPwmJjxnprwo53ypJ/zpqL1qaP2raP2saT3t6X2v6T2yqP016Ly4p7t7J7p8p3k9p3d9p7W9p/P9p/F9J649Jyt9Jyl85uc8pmW8pyU8p6Q8aOL8KiG8KyB77F77rV27Llz679w6sVt58xp5tFm5Ndj4txg395d2d9a0d9Vx99Sut5Mst1Mrt1KvFnhuVzhtV3hrmDhqGPiombjnGjlmWjllmnllGvmkmvojm7qiXLqf3nrd3/sdofteo3ugpTujZnvlZ7wm6HxnaTynqbzoKf0oan2pqr2qqr2s6n2vqr1zafy2qXu56Pp76Ll9qHg96HY9qPR9qLI9aO+9KKx9KGm85+c86CV8p6R86CP86KM8aaL8auG8bCC8LV97rp47r9068Nw6slt585p5tRl49li4d1h3+Fg3OJd1eBayuBWvOBPrd1Mp91JuljhtlvhsV7hq2HipWTjnmXjmGjklmjlk2nmkWjnkGroi23phXLqfHrqcoLtb4vtdpTuf5rviaDwkabxkKnxkqzykq7zlLD2l7D2nLH2pbH2sLH1wLDyz63w3azr66nn86jh96fb96rV96nM9qrC9ai29Kiq9aWf86WV86KP86SN86SM8qeL8qyI8bCG77WA77t97r967cR17Mhy6cxt6NBo5tVm4ttj395h3uFf3uNe2+Jd0OJYv99Trt5MpN1LtVjgs1rhr1zip2DioGTjmmXjlWfkkmflj2nmjmnnjGroiW3phHPqenvrcoTsbYztb5budp3vfqXwhKvwiK/yiLPyibXzibbzjbj1kLj0lrnzpLrysrjxxLbu1bTq47Pl7rDg9q/a+bDW+LDL97DC9q639q2r9aue9aqW9amO9KiL86mL866J8rGH8raE8byA78F87cV57Ml06s1v6tJr5ddo5Ntk4t1i3uFh3eFe2+Jd1+NayuFXu95Tq95Nnt1KsVjhrlrhqF7ho2Hhm2TjlWbkj2fljGjmimjmiWnmiGzohm7pg3Tqe3zrcYTsbY3tbZjuc6DveajwgK/xg7Xyg7jyg7vygr3yg8DyhcHyjcHxmMLwqMLtusHqzb/m3bzi6rvd9LnZ+LnR+LrL+LnB+Le39bWs9bOg9LGV9LCN9a+K9LGK9LSI87iG8r2D8MJ/78h77c1369Bz69Rv6ddq5dpn4t5j3uBi3OJf2eNe2OJd0OFaweFVs99Sp95Mm9xJr1nhq1rhpl3hnmHhl2TjjmfjimjlhmjlhWjmhmnnhWvohHDqgXbqfX7rc4frbpDtbZrvcaXvdKzxerPyfLryfr/ygMLyf8Xxfsjwgcjuh8vujszrnczpscvlxMri1sjf5cba8MTU98TO+MPI+cO/98K197+s972h97mX97eP+LWK97eK9ruI9cGF8sSC8cl/78577dR169Zy6tlu5dxo4t5m4OBi2uFg1+Jf0+FdzuFcxOFYuN9Uq95Pnt5MltxLq1jhp1rhoV/hmWHikGbkiWfkgmjlgWjmgWjngWrogG/of3TpfnvqeoLqc4zscJTubZ7vcKjxdbHxe7fzfb/yfsTygMjxgMzwf8/tgNHrgtPpitXll9bkqNbgvNXcztPZ39HT7M/P9s7K+c3E+M69+cy098mq+Mah+MKZ97+Q+L6L98CJ9sOJ9caF8syD8NF+7tV77Np36txx6N5s5OBo3uJl2eFi1uNh0uJezOJcxOFZu+FVrd9So95Ol91Lj91KqFrhpVvhnF7hlGHhi2Xjg2bifGjle2fme2nmfGznfXHofXjqfH/qeofrdZDscJnucKHuc6vwdLTyebzyfMT0gMrygs/xgdTvgtbsgtnphdrlit7gkt/dod/btd/Wx97S2tzO6dnJ8tjD+Ne++da3+dWv+dOn+M+f98yW+MiR+cWM+ceK98qI9c6G8tSB8Nl97d156uB06eJw5eNr4ONo2uRj0+RhzeRgyuFexOJbvOBYsd9Vpt9SnN5QkNxLit1Jo1nhn1vhmV/hj2LihmXjfWfkdmjmdmfmd2nneG7oeXTpeXzqeYTqeYvqdZPscpvtcqXudK/xeLjyesDzgMjzgs3zhdTyhdjuhtzqheDmiOLiieTdkObYnOjTsOfPwefL0uXH4+PC7uG99uC3+N+x+N6r99qk+Nid+NOX99CR+c2N98+L9dKI9NWF8NqC7t996+N46OVz6Ods4+Zp3eVl1eRjy+RhxOJeweFcueFbsuBYpuBUnN5Qk95MjN1Lht1KoVnhm1vhk17hiWLif2XjdmjjcWflc2jmc2vndHHodnjpdX/peIbqdZDrdJjqdKDtdanvd7LwebvyfcPzgcvzhdHyidfziNzuiuHrieTljOjgjenak+zUmu3Oqe7Ju+7Dzey/3um76ei18uaw9+as9+Wl9uKf+N+b99yX9teS99WP9tWL9NeH8tyF7uCA7eV86ud36Odx5eht3+Zo1+ZlzeRixONgvOFduOFcr+FYpuBUnd5Rk99OjN1Nht1Lgd1JnFjhl1zhkF/ihWPiemXicGfkbmfmb2nmb2vmcnHocXvpcoPqdIvqdZPqdJ3sdqXudqzuerXve7/ygMfzhM30htXzitryjOHwjOXrjOjljuvej+7Xk/DRmfHLo/PFsfK+xPG61u+25eyw8eqt9umn9umi9+ed9uSZ8+CW892T89yQ8tuM8N6H79+F7eOB7Od86eh36Ohx4+hs3eZo0+VmyeRiv+NguOJdseFbqOBYn99Ult9Rjd5Oh91Mgd1LfN1Jmljhk1zhi2DhgGPhdmbjbWjlamjla2nmbW7obXXob33ocYbqc5DrdJjrdKDrdqfsebDuebnvfcDxgsnyhdHyidfzi93yj+Pvjefrjuzlj+3fjvDYlPHQl/LIoPPCrvS8wvK20vGx4u6t7eyn9eqj9uqf9OmZ8ueW8uOV8OGS7t+P7t+M7uGI7OOE6uWA6Od96Od35+lx4udu3eZq0+Vly+RkwONhtuJdr+Bcp+FXneBUlN9TjN5Ogd1LfN5Ked1Kl1jgkFvgiGDhfWPic2bia2jkamnlbGnnbG/obHjoboDqborqcZPqcZ3qc6Trda3seLXtfL3ufsXwg8/whtbxh93xjOLvj+ftj+roju3gj+/ZkvHRlfPJnPPCpPS8tPO1xvOw1u+r5O6m7euk8+ud8uua8eqX7+eW7uST7eSR6+KP6eSL6eSI6OaF6OeC5uh95ul35ehy4ehv2+dp0uZnyeVkweNit+JgruJepuBYm99Vk99Tid9Qf91Med1LdtxJk1jhj1nhhl7hfWLhc2XjbGfkamjma2znanLna3robYPqb47qb5jqc6HqdKnsdbPreLvufsPugMzuf9buhtzuiOLui+fsjevnj+3hjfDbkPHTkfPKlfPCm/O7qPO1uvOwyPCs1u+m4u6h6+ue7Oya7eqX7eqV6+mT6OeR6OaQ5+aO5uaL5+aH5+eF5OiB4ul84ul54uh13ehv1+hrz+dnx+RlveNiteNgreFdpeFbm+BXkd9Th95Rfd5Mdt1Jct1Jj1fhjFjhhV3hfWHidWTibmfjaGrlaG3manTnan3pbIXqbZHqb57scqXrdK7rdrfseMHsf8nrgNLsg9rsh+LriebqjOroje3jju/bkPDVj/LLlPLDl/K7nvO0q/Owu/KqyPCm1u6h4O2d5uya5u2V5uyU5euS5eqR5umQ5eiP4umO4+iL4umI4uiF4emB4Ol93el43ehz2ehw1edtzuZoxOVmveNks+NhreJfpeFcm+BWkd9Vhd5Re95Lc95LbtxIi1fgiFnhglzhe2DhdGTibGnjZ2vlaG/maHfoaIHpbIrpbpXrb6Drc6rrc7Prd7zqesfqfc/qgdfphN7oiubni+nljO3jje/cj+/WjfHNkvLFlPK8mPK0oPKwrPKpu/Gmx++f0e+c2OyZ3eyV3u2T3uyR4OyR4euR4euQ4euP4OuM4eyK4eqI3+uF3eqB3Op92ep52Oh01ulx0OZuyedpwuVnu+RksuNhq+Jgo+FcmuBYj99Vhd5Sd91PcN1Lad1Jh1fhhVnhf1zheWHhcmTibGnkZ23kZXHmaHjnZoLoaY3qa5jrbqTrca/sdLjsdcLqe8vqf9TogtznhOTlh+njjO3hjO/cjvDWjvHPkPDGkPG9k/K1l/GvoPGprPClt++gwe+czO6Y0eyV1O6T1u2S1+2Q2+yP3OyO3+yP3uyN3uyO3uyL3uuI3OuF2+uC2Op+1ul60ul10Ohyy+huxeZsvuZoueVlseRiqeJgo+FfmOBZjt9Wg99Sdt5NbdxLaNxKg1fhgVnhfVzhd2HhcmXhbWrjZm7jZHTlZHznZYfpaJHqbJ7rb6ntcbTscr3qdsjpetHnf9nlhOHjiOfgi+zfjO7bje7Yju/Rj/DJkPC/kfC3kvCwmPGqoPGlqvCftO6bu+6Xw+6VyO6Syu6Qz+2P0u2P1uyO2eyN3OyO3e2O3u2N3O2K3OyJ2uyG1uuB1Ot90ul6zul1yuhxx+dvw+Zsu+VqteRmsONlquNiouJfmeBcjd9Wgt9Sdd5NaN1KYtxJgFfgfVjhelzhdmDicGXia2vjZXHkZHflYn7mY4rpZJXqaKLrbq/ucrjscsLqdszne9blgd3ihObgiOvdi+/bjO/XivDSjO/Lje/Dju+5j++wkO+slfCmne+hpe+drO6Yte6Uuu2Sv+6Qwu2PyO6OzO6N0u2O1++O2+2N3O2N2+6N2+6K2u2J1+yG1OuD0ep9zel6yel3x+h0wuhwv+ZuueZqsOZmrONkp+Nin+JgmeFdjeBbgd9UdN1Rad1MYN1Kelfheljhd1vhc2Hib2bia2vjZXHkY3jlYIDmY4zpY5nqZ6XtbrLtcb7tdMbqeNLmftrkgeLghujciu7aiu/Yie/Vi/DOjPDGjO++je60je6uju+nk+6imO6cnu6Zpu6Uq+2Ssu2Pt+2Nve6NxO2NyO6Mz+6N1u6N2O6O3O6O3O6N2u+L2O2I1eyG0uuCz+t+y+l8xul2wuhzwOdwuuZvtOZsr+ZpqeRlo+Rjn+FgmOFejuBZgN9Vc95QZt1NXN1KeFbhd1nhdFzhcWDhbmfhaGzjZXPjYXrkX4LmXo7mY5rqaKjsbLXucsLtdMvqedXlgN3ig+bdiOvZiu7Yi+7Wiu7SjO7LjO3DjO66iu2yiu2si+6njO6gku+cmO2Ynu6Tpe2Qqu6NsO2Lt+2Mvu6LxO6Mze6L0u6L1u6M2u+M2u6N2O2L1uyI0+yG0OyCyup9x+l6w+l3v+hzuudwteZtsOZrq+VnpONlnuNil+FfkeFdiOBaet5Ubd5RYd1NWd1KdFXhclrgcF7ibGPiaGriZXHkY3jkX3/mXofmX5PoY6HrZ67sbbntccbtcc/qd9blf9/jguXeherbie7Zi+/Xi+7ViO/Oie3Giu7Aiu23h+2wh+2qiO2mjOygj+2ble2WmuyRn+6Mpe2Mq+2Ksu6JvO2Kwu2Ky+6Jz+6J1e6J1e6K1O6I0uyGz+yDy+yBx+p7w+p5wOh1uudzt+dxsuZureVspuVnn+JjmeJhk+FeiuFbgt9ZdN5VZd1RXN1NUtxLbVbhbFrhamDhZ2fhZm7jY3jkX3/kXobmXZDmYZvpYKrrabbta8Hub8ztcdPqd9nneuDlf+bggurdhezbiO7XiO7Wh+3Rhu3Lhu3EiOu+hOy2heuvg+yphOykiOydjOyYkOuTk+yOmOyLn+uJqOuHsO2Gt+2FwOyGxu2GzO2Gzu2Gy+2Fy+2EyeyBxup9xOp7v+l4uul0t+hzs+dxr+ZtpuVqo+NmmuNkkuJgjeBeg99bed5Wbt5TZN1RVt1NT9xMZlbhZlzhZWPhZGrjX3TjX33jXYflXI/mXZvnX6bqYbPqaL3tbMjtb9Htcdnqd97neuLleubggOrehOzbhO7Zhu7Xg+3Tg+7OhOzHg+zBguy6fuyzgeuugOyng+uhg+ych+uWiuuQj+uNkeyJmeuGoeyDrOuDseyDt+2AvuyBweyAxOyBwut+wet+v+t7vet4u+l2uOh1tuhzsedwrOZupeVrneRmleNijOFehOFdfeBacd9WZd1TWt1QT9xNStxNYFfhYFzhYGXiYW/hXnvjXYXlXo3lXZfmYKLnYa7qZrnraMXtas/tb9bsctvqdd/oduTleufjfOjgfuzdf+3bf+3Zfu3Wf+zRfuzMf+vFfuu/fuu4f+qyfeqtfuunfuufgOqZg+qThuqNiuqJj+qGk+uCnOqAoet+q+p7r+t8tOt6tut7tut6uOp5uOt4uOh3t+l1tOh1sudzrudwp+ZuoeVql+Nlj+Fhh+FfgOBcd+BXbt9WZN5TW91ST91PRtxOXVfhXV/hXWjhXHPiW4LkXI3lXpbmXKDmYKjoYrXqZsDraMrsa9PtcNrsc97qc+LpdOXmeOfkeenheurge+vdfOzbeezXd+zVd+zPeezKduvDd+q8eOq3d+mwduqqeemle+mdfOqXf+mQf+mLgumGh+qBjel+k+l8nep5oep4pOp3qOp2rep3rul2rup1sul1seh0seh1ruhyqeZwouVumuVpkeRjieFhgeFde+Bccd5aaN5UXN5TVN1SSNxQRNxPWlfhW1/iWWziWnrkWojjXZTlXp3lYafnYbDoZbnqaMbqa87sa9ftcNvsc+Hrc+PpdObndubldujkdurhdurgdevcdevZc+vWderRdOvMcurHderBdOq7dem2dOmvdOmqcumid+idduiVeOmOeOmIfOmDgel/hul7i+l3kOl2lulzmulznulzo+h0pulzquhzrel0rud1rOZzpuZwnuVtlORmiuRigeFfe+Bcc+BbbN9ZZN5WWN1TUd1SS9xQRNxRWVfhWl7hWWzhW3riWofkXZXlX6HlY6rnZLPoZ73qasjra9Hrbdjsb97scuLrc+PpdOXocufmcuflcejjcOjhcOnfb+nbburZcOnUbunPbujLburFb+jAcOi7cOm0cemvceioc+ehc+eac+iSdeaOceiHdeiBduh9fOh5geh2ied1i+hzkehymehzn+hzo+hzp+h0qeh0p+dyoeZvmeVsj+NnheFhfOFedeBbbuBZZN5YXt5WVN1UT91TRNxRQdxRWVjhV2DhWGvhWXvjWojkW5TlW6DlX6rmYrPnY7zoZcTqZ87qa9brbdrrb97qb+DpcOLobePncOXlb+bjbufgbOfeaOjcaOjXbunVZ+nQaujKaejGbei/aui7aei2buevbeeobOeibOaabuaUa+eOaOiIa+eDbud/cud7ded5fOZ4guZ2ied2jud0luZ0nOZ0oOd0ouZ0oOdyneZwleVrjONnguNieuFecuFdbN9bZd9YXd1WUt5UTN1UQ9xUQtxSVVrhVGHiVW7iVXviWIjkW5blW6DlXarlYbHlYrnnZsDnZMjpZs7qadPqbNjpbNvpad3ma9/laeHlaeLjZuThaOXgZubbY+fYZObUaOjRZOjLZ+fGaefBZOi8Zee2ZuexZOeoZuaiZuadZOaUZOWPZeaLZeWGbeWEbuV/ceV+duV6eeV6f+Z5h+V3juZ1k+Z1leZzmeVymOVxk+Vvj+RrhuRnguNieeJfcuBdbeBdZd9aXd5ZVN1ZR91WQ91XQtxXUl3gUmPhUm7iVHrjVYjjVpPlWZ7lXKnlX7HlYLflYb3mYsPnYsnnZcznZdDoZNTnY9jmY9rlZd3lZeDkYuHhYOPgY+TdY+XZY+bWYubRZObNZOfIZ+bEY+a9Yea4ZOaxYeaqYOWkY+WdYuSYX+WSX+WPY+SKZOSHaeSEbOSBbeR9cuR8euR6f+R3guR2ieR0iuVyjeVxjeVviuVsh+RoguNnfeJjd+FgcOFebOBcZd9cXd9bVt1bT91aR91aQ91aTWDhT2XhT2/hTnvjUYfkVJPkWJ7lWqflX6/mXbXlX7rlXr3mYMHmYMTlYMjmYM3mXtDmYNTlX9nlXdzkW9/jXuHgYOPeYOPbYeXXYuXSX+bOYuXLYuXGYObBXea6X+W0YeSuX+SoYOOhXuSdXuOYZOKTXeSPY+SMZOOJZ+KEbOOBbeN/ceN7dON3eOR2fORzfeNxfuRvf+Rsf+Nre+NoeuNkd+JicuJfbuJebOFcZuBdX99dVt5fUd1eRN1fQt1fS2PhSmnhTHLiTXzjUInkVJTlVp/lWqblXK3lXLPlXbblXbnlXLrlXL3lW8DlWsTlWsrlWc7mWNPmW9jmWNvkWt7jW9/gWuLdXOLZXuPUXOTRXeTMXOTHXeTCW+S9XOO3XeSxWOOrW+OnXOKiX+OeXOKZXeKUW+KPXuKMYuKHYOKEYuKBZeJ9aON6a+J3buJ0buJxcOJucOJtb+Nqb+JnbuNkcOFhbuFgbOFea+FdZeBfX99eW95gTd1gR91iQtxkSWXhSW3hS3ThSn/iTYrjU5XkVJ/lWablW6zlXbDlXLLlWrXlW7blWrjlV7vlWb/lU8TlV8nlV83nVdLmVtblVdjlWNziWd3fWd/bWeHXVuHTVuHPUePLVuPGUuLAVeK6VeK2VuKxWOGqV+KnV+KhVuKdV+KZWuGUVeKQWOKLWeGIXeGEXeCAXOJ9XeF5X+F2XuFyYOJvYOJsYuFpZOJmY+FlZeFhZeFfY+FeZeFeYuFdX99gV99hVN5lR91nQt1nSGjhSG3hSnfhSn/iTYnkU5LjU53kVqPlV6fkWqnkWKzkWK/kV6/kVrHkVbXlVLjkU77lVMLmVMbmVcnnUs7mVdHlU9TjVdjhVdneV9vbU97XUN7UUODQTuDMU+HGUeLDUOK+T+K5UeK1TeKwTeKsUuCnUeOiTuKeUOGYUOGTUeGPUeGLUOCHUOGCTeF+TeB5UeF2UOBzUeFvU+FsUuFpV+FmXeFjW+JhXuFgYOFfXuJeXuBgW99iUt5nRt5pQ91sSGvgSW7hS3biS37iS4fjUY/jUZfjVZzjU6DkVKTkVabkVKbjU6rjUqvjUa7jUrDkUrXkT7rlTb/lTsLlUMbmUsrlUM3kTtDhUtPhT9XeT9jbTdrXTdzVTt3SS97PSuDLS+DGTeHDTOG/TOG7S+G4TOCyS+CtT+CoTOGkSeGfSeCaR+CVSOGRQeCNSeCJQ+CFQ+CARN9+QeF5R+B1SeFyUOFwUeBtU+BqVuBpWeBnW+BmV+BnVd5pTN1sS91tQ91vSG3hSXDhSnfhS33hS4XiTYziT5LjUJbjUJnjUZziUZ/iTqDjUKHiT6TjTqfjS6rjTK/kTLPkTbbkS7rlS7/lTcHkSsXkScnjTczhSs/gS9LeS9TcT9bZSdrXSdvUSN3RRt/PSt/MS+DITODGSt/CSOC/SOC6Q+C0R+CwQeGqRt+nR+CjR96eRt+aP+CWQ9+RPeCOOuCKPeCHPuCDR9+ASd98S996TN93UuB0UuBzVN9yVN9yTd5xSN5yQ91yQNxzSm/hSXLhTHbhS3vhTYPhTInhTY3iTpDhTpHiTpXhTpfhT5jiTJvhT57hTKDhS6ThTKfjS6viSK/jSbLjSbXjSbrkSbziRsDiTMPiR8fhSsrhRs3gSNDdRtPcRtbaPdnYRtvXRN3URt/SReDQSd/NQN/KRt/GPODAQt+8Qt+3Rd6yQ9+vQN+qRN+nQN6hQN6ePd6bPd+WOt6TRN+PQN6MP9+JR9+FSd+DSN+BTN5+Sd99St58Rt16Rt15QN54Qtx5SnDgSnLhS3fhS3vhSYHhS4XhS4jhS4rhTozhSo/hS5LhTJThTZbhSpjhSpzhSp7hS6HiSabiSqnhSavhR6/hSLPhQ7XhRrniRrzhScDhSMPhRcfgQ8rgQc7fQdDeQtTdRtfbRdrZRN3ZSN7XQuDXQt/UQ9/QQd/MQN/HQt7CQt+9Q965Rd61Q96wQ96sP9+oP96lQt6hQt6dO92ZQN6VQN6SQt2PR92ORt2JSt2IRt2FRt6CRNyAQt1+Q9x9Qtx8S3LhTHPhSnbgSnrhSn/hS4LgSYXgSojhSYrhSI3hSo/hS5HhSpPgSpfhSprhSpzhSJ7hR6PhQ6XhRKjhRavhRq/gR7HhQ7XhRLjhRrzhRr7hRcLhQsbhQsnhR8vhQc/fR9PfQ9fdQdrcQtzbQt7bRd7ZQ97YQ9/UPt/ORt/KQ97FRd3AQt27Rt24Q96yQt6vQ92qQt6mRdyjQ92eQ96dQt2XRN2TRN2RQtyPRt2MP92KQNyGQNyEQ9yBPdx/QNx9'
local groundData: {number}?=nil
local function groundSamples(): {number}
 if groundData then return groundData end
 local map={}
 for i=1,64 do map[string.byte(ALPHA,i)]=i-1 end
 local s=D.GROUND_MESH
 local out=table.create(#s//4*3)
 for i=1,#s-3,4 do
  local a,b,c,d=string.byte(s,i,i+3)
  local v=map[a]*262144+map[b]*4096+map[c]*64+map[d]
  out[#out+1]=v//65536;out[#out+1]=(v//256)%256;out[#out+1]=v%256
 end
 groundData=out
 return out
end
-- The ground colour at world x,z (0..255 each). The texture's first pixel is
-- at the field's +x,+z corner (how Roblox lays a Texture on a Top face), so
-- the samples are read the same way.
function D.groundAt(x: number,z: number): (number,number,number)
 local g=groundSamples()
 local N=D.GROUND_N
 local fx=math.clamp((D.GROUND_HALF-x)/(2*D.GROUND_HALF)*N-.5,0,N-1)
 local fz=math.clamp((D.GROUND_HALF-z)/(2*D.GROUND_HALF)*N-.5,0,N-1)
 local i0,j0=math.floor(fx),math.floor(fz)
 local i1,j1=math.min(N-1,i0+1),math.min(N-1,j0+1)
 local tx,tz=fx-i0,fz-j0
 local a,b,c,d=(j0*N+i0)*3,(j0*N+i1)*3,(j1*N+i0)*3,(j1*N+i1)*3
 local out={0,0,0}
 for k=1,3 do
  local top=g[a+k]+(g[b+k]-g[a+k])*tx
  local bottom=g[c+k]+(g[d+k]-g[c+k])*tx
  out[k]=top+(bottom-top)*tz
 end
 return out[1],out[2],out[3]
end
-- Toughness 0 (light pastel, by the hub) .. 1 (deep colour, the far field),
-- from the colour's lightness.
local function toughOf(r: number,g: number,b: number): number
 local light=(math.max(r,g,b)+math.min(r,g,b))/510
 return math.clamp((.8-light)/.22,0,1)
end
function D.groundTough(x: number,z: number): number
 return toughOf(D.groundAt(x,z))
end
function D.groundHardMul(x: number,z: number): number
 if not D.GROUND_GRADIENT then return 1 end
 return .8+.9*D.groundTough(x,z)
end
function D.groundPriceMul(x: number,z: number): number
 if not D.GROUND_GRADIENT then return 1 end
 return .75+1.25*D.groundTough(x,z)
end
-- The ore the ground leans to, and how strongly (0..1): its hue against the
-- ore colours, stronger the deeper the colour.
D.GROUND_ORE_HUES={{tier=1,hue=35},{tier=2,hue=355},{tier=3,hue=205},{tier=4,hue=280}}
function D.groundOre(x: number,z: number): (number?,number)
 if not D.GROUND_GRADIENT then return nil,0 end
 local r,g,b=D.groundAt(x,z)
 local hi,lo=math.max(r,g,b),math.min(r,g,b)
 if hi-lo<4 then return nil,0 end
 local h
 if hi==r then h=60*(((g-b)/(hi-lo))%6) elseif hi==g then h=60*((b-r)/(hi-lo)+2) else h=60*((r-g)/(hi-lo)+4) end
 local best,bestD=nil,math.huge
 for _,o in ipairs(D.GROUND_ORE_HUES) do
  local d=math.abs(((h-o.hue+180)%360)-180)
  if d<bestD then best,bestD=o.tier,d end
 end
 if bestD>40 then return nil,0 end
 return best,(1-bestD/40)*(.25+.75*toughOf(r,g,b))
end
-- A gem's ore after the ground's pull: `u` and `v` are two uniform rolls.
function D.groundGemTier(x: number,z: number,tier: number,u: number,v: number): number
 local ore,strength=D.groundOre(x,z)
 if ore and u<.6*strength then tier=ore end
 if D.GROUND_GRADIENT and v<.08 and D.groundTough(x,z)>.85 then tier=#D.ORES end
 return tier
end
function D.layerColor(cube: any,L: number,x: number,z: number): {number}
 if D.GROUND_GRADIENT then
  local wx,wz=x+(cube and cube.offsetX or 0),z+(cube and cube.offsetZ or 0)
  local r,g,b=D.groundAt(wx,wz)
  if L==1 then return {r,g,b} end
  local c=D.strataColor(cube,L,x,z)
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
D.SHOVEL={reach=11,drop=12,cooldown=.22,pickup=8,hits=4,maxHits=7,forget=8,stick=4.5}
function D.shovelHits(cube: any,id: number): number
 local c=cube.cells[id]
 -- Deep-coloured ground takes up to 3 more scoops (D.groundTough).
 local tough=D.GROUND_GRADIENT and math.floor(D.groundTough(c.cx+(cube.offsetX or 0),c.cz+(cube.offsetZ or 0))*3+.5) or 0
 return math.min(D.SHOVEL.maxHits+3,D.SHOVEL.hits+(c.layer-1)+tough)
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
 EXTENT=1024, -- the ground plates' half-extent; chunks lie wholly inside it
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
function D.markFixed(cube: any,rects: {{number}}): number
 local fixed: {[number]:boolean}=cube.fixed or {}
 local n=0
 for id,c in ipairs(cube.cells) do
  for _,r in ipairs(rects) do
   if c.maxX>r[1] and c.minX<r[3] and c.maxZ>r[2] and c.minZ<r[4] then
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
