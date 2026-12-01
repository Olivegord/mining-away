-- The server's item shapes (Server scene.itemPlan) on a real generated
-- chunk (DigCube.buildChunk): run with `python3 tools/test_items.py`.
local D=DigCube
local fails={}
local function check(ok,msg) if not ok then table.insert(fails,msg) end end
local cube=D.buildChunk(4242,0,0)
local x0,z0=D.chunkCorner(0,0)
local origin=Vector3.new(x0,D.CENTER[2],z0)
local ch={i=0,j=0,cube=cube,ready=true,origin=origin,geodes={}}
scene.digField={chunks={[D.chunkKey(0,0)]=ch}}
local mid=origin+Vector3.new(D.WIDTH/2,0,D.WIDTH/2)
local top=origin.Y+cube.layers[1].y1
local point=Vector3.new(mid.X,top,mid.Z)
local function plan(kind,b)
 b=b or {}
 b.kind=kind;b.point=b.point or point
 return scene.itemPlan(b)
end
-- Every cell's top-down order holds: a cell goes no earlier than all
-- cells over it, and each over it is gone already or goes in the plan.
local function ordered(cells,name)
 local at={}
 for _,c in ipairs(cells) do at[c.id]=c.t end
 for _,c in ipairs(cells) do
  for _,u in ipairs(D.above(cube,c.id)) do
   if not cube.removed[u] then
    check(at[u]~=nil,name..': cell under unbroken rock')
    if at[u] then check(at[u]<=c.t+1e-6,name..': lower before upper') end
   end
  end
 end
end
local function layers(cells)
 local most=0
 for _,c in ipairs(cells) do most=math.max(most,cube.cells[c.id].layer) end
 return most
end
local results={}
for _,kind in ipairs({'Sticky','Quake','Gravity','Orbital'}) do
 local cells=plan(kind)
 local item=Items.ITEMS[kind]
 check(#cells>0,kind..' broke nothing')
 ordered(cells,kind)
 local far=0
 for _,c in ipairs(cells) do
  local cell=cube.cells[c.id]
  local d=math.sqrt((cell.cx+origin.X-point.X)^2+(cell.cz+origin.Z-point.Z)^2)
  far=math.max(far,d)
 end
 check(far<=item.radius+(kind=='Orbital' and 22 or 12),kind..' far outside its reach ('..far..')')
 results[kind]={n=#cells,deep=layers(cells),far=far}
end
check(results.Quake.deep==1,'quake only the top layer')
check(results.Orbital.deep==#cube.layers,'orbital to the bottom ('..results.Orbital.deep..')')
check(results.Sticky.deep<=2,'sticky two deep')
check(results.Quake.n>results.Sticky.n,'quake wider than sticky')
-- Quake: later the farther out (the wave).
do
 local cells=plan('Quake')
 local ok=true
 for _,c in ipairs(cells) do
  local cell=cube.cells[c.id]
  local d=math.sqrt((cell.cx+origin.X-point.X)^2+(cell.cz+origin.Z-point.Z)^2)
  if math.abs(c.t-d/Items.ITEMS.Quake.speed)>1e-6 then ok=false end
 end
 check(ok,'quake wave timing')
end
-- Gravity: the edge goes first, all within the pull.
do
 local cells=plan('Gravity')
 local item=Items.ITEMS.Gravity
 local edge,heart=0,1e9
 for _,c in ipairs(cells) do
  check(c.t<=item.pull+1e-6 or cube.cells[c.id].layer>1,'gravity after the pop')
  local cell=cube.cells[c.id]
  if cell.layer==1 then
   local d=math.sqrt((cell.cx+origin.X-point.X)^2+(cell.cz+origin.Z-point.Z)^2)
   if d>item.radius*.8 and d<=item.radius then edge=math.max(edge,c.t) end
   if d<item.radius*.3 then heart=math.min(heart,c.t) end
  end
 end
 check(edge<heart,'gravity edge before heart')
end
-- Ramiel: a long straight trench from Start along Dir, timed by distance.
do
 local item=Items.ITEMS.Ramiel
 local dir=Vector3.new(1,0,.3).Unit
 local start=Vector3.new(x0+8,top,z0+20)
 local cells=plan('Ramiel',{start=start,dir=dir,point=start})
 check(#cells>0,'ramiel broke nothing')
 ordered(cells,'Ramiel')
 local along,ok=0,true
 for _,c in ipairs(cells) do
  local cell=cube.cells[c.id]
  local rel=Vector3.new(cell.cx+origin.X-start.X,0,cell.cz+origin.Z-start.Z)
  local t=rel:Dot(dir)
  local perp=(rel-dir*t).Magnitude
  if perp>item.width+12 then ok=false end
  along=math.max(along,t)
 end
 check(ok,'ramiel outside its trench')
 check(along>40,'ramiel trench long ('..along..')')
 results.Ramiel={n=#cells,deep=layers(cells),far=along}
end
-- Tesla: hops on open rock, never the same twice, each within reach of the last.
do
 local item=Items.ITEMS.Tesla
 local cells,hops=plan('Tesla')
 check(#hops>=6,'tesla hops '..#hops)
 local seen={}
 for _,c in ipairs(cells) do check(not seen[c.id],'tesla hit a cell twice');seen[c.id]=true end
 for i=2,#hops do
  local d=(hops[i]-hops[i-1]).Magnitude
  check(d>=4-1e-6 and d<=item.hop+1e-6,'tesla hop length '..d)
 end
 results.Tesla={n=#cells,deep=layers(cells),far=#hops}
end
local lines={}
for k,r in pairs(results) do table.insert(lines,string.format('%s cells=%d layers=%d reach=%.1f',k,r.n,r.deep,r.far)) end
table.sort(lines)
if #fails==0 then return 'PASS item shapes\n'..table.concat(lines,'\n') end
return 'FAIL\n'..table.concat(fails,'\n')..'\n'..table.concat(lines,'\n')
