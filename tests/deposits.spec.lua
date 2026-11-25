-- Ore deposits (Nov 25 ore pass): a few per chunk from the world seed, each a
-- column of ore under an outcrop you can see; the dig's prices on the shop's
-- scale.
local D=require('../src/DigCube')
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end

-- Deterministic, 1-3 per chunk, inside the margins, apart, clear of the hub.
local seed=123456789
local total,bySize,byTier=0,{0,0,0},{0,0,0,0,0}
for i=-4,4 do for j=-4,4 do
 local a,b=D.chunkDeposits(seed,i,j,1),D.chunkDeposits(seed,i,j,1)
 eq(#a,#b)
 assert(#a<=3)
 for k,dep in ipairs(a) do
  eq(dep.x,b[k].x);eq(dep.tier,b[k].tier);eq(dep.size,b[k].size)
  assert(dep.lx>=D.DEPOSIT.margin and dep.lx<=D.WIDTH-D.DEPOSIT.margin)
  assert(dep.x*dep.x+dep.z*dep.z>D.DEPOSIT.hubClear^2)
  for m=k+1,#a do assert((a[m].lx-dep.lx)^2+(a[m].lz-dep.lz)^2>=D.DEPOSIT.spread^2) end
  total+=1;bySize[dep.size]+=1;byTier[dep.tier]+=1
 end
 -- A regrown chunk gets its own deposits.
 local regrown=D.chunkDeposits(seed,i,j,2)
 if #regrown>0 and #a>0 then assert(regrown[1].x~=a[1].x or regrown[1].z~=a[1].z) end
end end
assert(total>=60,'too few deposits: '..total) -- 81 chunks, about 1.6 each (minus the hub)
assert(bySize[1]>bySize[3] and byTier[1]>byTier[5])

-- A built chunk: every deposit has ore cells, an outcrop on top, a heart if a motherlode.
local built=0
for i=1,3 do
 local cube=D.buildChunk(seed,i,2,1)
 eq(#cube.deposits,#D.chunkDeposits(seed,i,2,1))
 local gems=D.placeGems(cube,(function() local s=0;return function() s=(s*16807+7)%2147483647;return s/2147483647 end end)())
 for k,dep in ipairs(cube.deposits) do
  built+=1
  assert(#cube.depositTop[k]>=1,'deposit '..k..' has no outcrop')
  local cells,paid=0,0
  for id,c in ipairs(cube.cells) do
   if c.deposit==k then
    cells+=1;eq(c.ore,dep.tier);assert(c.layer<=dep.layers)
    assert(gems[id] and gems[id].count>=1,'a deposit cell came up empty')
    paid+=gems[id].count
   end
  end
  assert(cells>=dep.layers,'hollow deposit')
  local size=D.DEPOSIT.sizes[dep.size]
  local hearts=0;for id,h in pairs(cube.hearts) do if h==k then hearts+=1;eq(gems[id].count,size.heart);eq(gems[id].tier,math.min(#D.ORES,dep.tier+1)) end end
  eq(hearts,size.heart and 1 or 0)
  assert(paid<=cells+(size.heart or 0))
 end
 -- The same cube with no deposits has no ore (the noise veins are off).
 local plain=D.build(cube.seed,{thick=D.fieldThickness(seed)})
 for _,c in ipairs(plain.cells) do eq(c.ore,0) end
 -- Deposits never change the cells' shapes.
 eq(#plain.cells,#cube.cells)
end
assert(built>=2)

-- Prices: gems by ore on the shop's scale, rock by layer.
eq(D.gemPrice(1,D.GEM_VOL),12);eq(D.gemPrice(5,D.GEM_VOL),80)
assert(D.gemPrice(3,1000)>D.gemPrice(3,10))
eq(D.gemPrice(2,D.GEM_VOL,2),40)
eq(D.rockPrice(1),1);eq(D.rockPrice(4),5);eq(D.rockPrice(9),5)
return 'deposits ok: '..total..' deposits in 81 chunks'
