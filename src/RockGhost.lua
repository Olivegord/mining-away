-- Keeps retired rock drawn on this client until what replaces it is here
-- (owner, Nov 27: "when doing the first hit, an old issue where rocks would
-- flicker and sometimes reveal the skybox below is STILL happening").
--
-- The place streams instances, so the server's replacement for a piece of
-- ground or rock (a chunk's new rock, a column's layer blocks, a fresh cut)
-- can reach this client after the old piece is gone, and for that moment
-- the sky shows through the ground. The server (scene.rockSwap) moves each
-- retired part into workspace.RockRetired with RetireKey and RetireNeed,
-- and tags every replacement with the key in Replaces ("3" or "3,7").
--
-- Owner, Nov 28: "fix the persisting issue of visual glitches when first
-- mining. every time, there is either a flash, disruption, z fighting". Read
-- from a recorded muted Play of a first hit: (1) the server shrank each
-- retired part a tenth of a stud so it would not z-fight its replacement,
-- but while it waited alone that opened a gap along every edge and thin
-- dark lines ran over the ground; (2) a chunk's first render tore down and
-- relaid every biome region it touched. So now:
--  * the server leaves a retired part its exact shape. Here it is hidden at
--    once and an exact copy stands in its place until RetireNeed distinct
--    replacements with its key have arrived; then the copy is tucked a
--    tenth of a stud behind the new faces for SETTLE frames and goes. A
--    retired part whose replacements are already here is just hidden.
--  * G.ground: the biome slabs are laid once and never rebuilt; this client
--    takes them off a rendered chunk itself, in one frame, once that chunk's
--    rock has arrived (see below).
local RunService=game:GetService('RunService')
local G={}
G.MAX=3 -- seconds a copy may wait at most
G.SETTLE=3 -- frames a copy stays, tucked behind, once its replacements are here
G.TUCK=.1 -- studs a copy shrinks by (about its middle) for those frames
G.FORGET=12 -- seconds an arrival count is kept

-- Hidden on this client only (the server removes the part a moment later).
local function hide(part: BasePart)
 part.Transparency=1
 for _,child in ipairs(part:GetChildren()) do
  if child:IsA('Decal') or child:IsA('Texture') then child.Transparency=1 end
 end
end
G.hide=hide

local started=false
local arrived={} -- key -> {n=count,at=clock,seen=set}
-- Distinct parts that have arrived tagged with `key` (a part moved within the
-- world is added again; it counts once).
local function count(key: string,part: Instance)
 local a=arrived[key]
 -- (Strong keys: a table weak on Instances loses them when Luau collects
 -- their wrappers, though the parts are still in the world.)
 if not a then a={n=0,at=os.clock(),seen={}};arrived[key]=a end
 if a.seen[part] then return end
 a.seen[part]=true;a.n+=1;a.at=os.clock()
end
local function noteReplacement(v: Instance)
 if not v:IsA('BasePart') then return end
 local r=v:GetAttribute('Replaces')
 if type(r)~='string' or r=='' then return end
 -- A replacement never moves here, even for a frame before the server's
 -- Anchored reaches this client.
 if not v.Anchored then v.Anchored=true end
 for key in string.gmatch(r,'[^,]+') do count(key,v) end
end
function G.arrivedCount(key: any): number
 local a=type(key)=='string' and arrived[key]
 return a and a.n or 0
end

function G.start()
 if started then return end
 started=true
 local holder=Instance.new('Folder');holder.Name='RockGhosts';holder.Parent=workspace
 local waiting={} -- key -> {need=,ghosts={},untilAt=,doneFrames=,tucked=}
 workspace.DescendantAdded:Connect(noteReplacement)
 local function retire(part: Instance)
  if not part:IsA('BasePart') then return end
  local key=part:GetAttribute('RetireKey')
  local need=part:GetAttribute('RetireNeed')
  if type(key)~='string' or type(need)~='number' or need<=0 then return end
  local a=arrived[key]
  if a and a.n>=need then hide(part);return end -- its replacements are here
  local frame=part.CFrame
  local ok,ghost=pcall(function()
   part.Archivable=true
   return part:Clone()
  end)
  if not ok or not ghost then return end -- (the part itself stays until the server removes it)
  -- (The copy must not count as anything's replacement, nor be retired.)
  ghost:SetAttribute('Replaces',nil);ghost:SetAttribute('RetireKey',nil);ghost:SetAttribute('RetireNeed',nil)
  ghost.Anchored=true;ghost.CFrame=frame -- (anchored where it stood, before it is in the world)
  ghost.Name='RockGhost';ghost.CanCollide=false;ghost.CanQuery=false;ghost.CanTouch=false
  ghost.Parent=holder
  hide(part)
  local w=waiting[key]
  if not w then w={need=need,ghosts={},untilAt=os.clock()+G.MAX};waiting[key]=w end
  table.insert(w.ghosts,ghost)
 end
 task.spawn(function()
  local folder=workspace:WaitForChild('RockRetired',600)
  if not folder then return end
  for _,v in ipairs(folder:GetChildren()) do retire(v) end
  folder.ChildAdded:Connect(retire)
 end)
 RunService.Heartbeat:Connect(function()
  local clock=os.clock()
  for key,w in pairs(waiting) do
   local a=arrived[key]
   local done=a~=nil and a.n>=w.need
   if done and not w.tucked then
    -- The new faces are here: the copy steps just behind them, so the two
    -- never fight over the same plane for the frames it still stays.
    w.tucked=true;w.doneFrames=0
    for _,g in ipairs(w.ghosts) do
     local s=g.Size
     if s.X>G.TUCK*2 and s.Y>G.TUCK*2 and s.Z>G.TUCK*2 then
      local cf=g.CFrame
      pcall(function() g.Size=s-Vector3.one*G.TUCK;g.CFrame=cf end)
     end
    end
   end
   if done then w.doneFrames+=1 end
   if (done and w.doneFrames>G.SETTLE) or clock>w.untilAt then
    for _,g in ipairs(w.ghosts) do g:Destroy() end
    waiting[key]=nil
   end
  end
  for key,a in pairs(arrived) do
   if not waiting[key] and clock-a.at>G.FORGET then arrived[key]=nil end
  end
 end)
end

-- The biome ground over rendered chunks. The server lays the biome slabs
-- once (each wedge tagged BiomeK, BiomePatch) and never rebuilds them. A
-- rendered chunk's own rock carries the same look (its columns' tops in the
-- patch colours, skins where a column crosses patches), so once all that
-- rock has arrived here (RockNeed parts tagged Replaces=RockKey), every
-- patch touching the chunk is hidden and the rest of it is drawn here, cut
-- at the chunk squares, all in one frame: nothing on screen changes. When
-- the chunk goes, those patches come back whole in the frame its rock goes.
-- ctx: dig (DigCube, its biomes made from the WorldSeed), field (DigField).
G.WAIT=2 -- seconds: a rendered chunk whose rock never adds up (joined late) is taken anyway
function G.ground(ctx: any)
 local D=ctx.dig
 local field=ctx.field
 if not D or not field or not D.BIOME_SEEDS or not D.GROUND_GRADIENT then return end
 G.start() -- (it counts the arrivals this waits on)
 local slabs=field.Parent and field.Parent:WaitForChild('BiomeGround',120)
 if not slabs then return end
 local W=D.WIDTH
 local localFolder=Instance.new('Folder');localFolder.Name='BiomeGroundHere';localFolder.Parent=workspace
 local byPatch={} -- 'k:n' -> {[part]=true}: the server's wedges of a patch
 local hidden={} -- 'k:n' -> true while this client draws it in pieces
 local fills={} -- 'k:n' -> {parts}
 local covered={} -- chunk key -> {i=,j=,holder=}
 local watch={} -- holder -> {seen=set,n=,since=,conn=}
 local function pid(k: number,n: number): string return k..':'..n end
 local function track(part: Instance)
  if not part:IsA('BasePart') then return end
  local k,n=part:GetAttribute('BiomeK'),part:GetAttribute('BiomePatch')
  if type(k)~='number' or type(n)~='number' then return end
  local id=pid(k,n)
  -- (Strong keys: see count above. A part leaving is taken out below.)
  local set=byPatch[id];if not set then set={};byPatch[id]=set end
  set[part]=true
  if hidden[id] then part.Transparency=1 end
 end
 slabs.DescendantAdded:Connect(track)
 slabs.DescendantRemoving:Connect(function(part)
  if not part:IsA('BasePart') then return end
  local k,n=part:GetAttribute('BiomeK'),part:GetAttribute('BiomePatch')
  local set=type(k)=='number' and type(n)=='number' and byPatch[pid(k,n)]
  if set then set[part]=nil end
 end)
 task.spawn(function()
  for i,v in ipairs(slabs:GetDescendants()) do
   track(v)
   if i%4000==0 then task.wait() end
  end
 end)
 local function polyBox(poly: {{number}}): (number,number,number,number)
  local x0,z0,x1,z1=math.huge,math.huge,-math.huge,-math.huge
  for _,v in ipairs(poly) do x0=math.min(x0,v[1]);z0=math.min(z0,v[2]);x1=math.max(x1,v[1]);z1=math.max(z1,v[2]) end
  return x0,z0,x1,z1
 end
 local function piece(poly: {{number}},x0: number,z0: number,x1: number,z1: number): {{number}}?
  local c=D.clipRect(poly,x0,z0,x1,z1)
  if #c<3 or D.polyArea(c)<1e-3 then return nil end
  return c
 end
 -- The same wedges the server makes (scene.biomeSlab), for one piece.
 local function slab(poly: {{number}},color: Color3,top: number,sheen: number,out: {BasePart})
  for _,w in ipairs(D.polyWedges(poly,top-D.SKIN_THICK,top)) do
   local p=Instance.new('WedgePart');p.Name='BiomeGround';p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
   p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Color=color;p.Reflectance=sheen
   p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
   p.Size=Vector3.new(w.size[1],w.size[2],w.size[3])
   p.CFrame=CFrame.fromMatrix(Vector3.new(w.pos[1],w.pos[2],w.pos[3]),Vector3.new(w.right[1],w.right[2],w.right[3]),
    Vector3.new(w.up[1],w.up[2],w.up[3]),Vector3.new(w.back[1],w.back[2],w.back[3]))
   D.groundLook(p,D.groundKind(w.pos[1],w.pos[3])) -- glass, salt, wood ground
   table.insert(out,p)
  end
 end
 -- Patch k:n drawn by the server (no covered chunk on it) or here in
 -- chunk-square pieces round the covered ones.
 local function refresh(k: number,n: number,pt: any)
  local id=pid(k,n)
  local x0,z0,x1,z1=polyBox(pt.poly)
  local i0,j0=D.chunkAt(x0,z0)
  local i1,j1=D.chunkAt(x1,z1)
  local any=false
  for i=i0,i1 do for j=j0,j1 do if covered[D.chunkKey(i,j)] then any=true end end end
  local old=fills[id];fills[id]=nil
  if any then
   local parts={}
   local seed=(D.BIOME_SEEDS :: {{number}})[k]
   local sheen=D.BIOMES[seed[3]].reflect or 0
   local color=Color3.fromRGB(pt.color[1],pt.color[2],pt.color[3])
   local top=D.GROUND+D.SKIN_LIFT+(pt.lift or 0)
   for i=i0,i1 do
    for j=j0,j1 do
     if not covered[D.chunkKey(i,j)] then
      local a,b=D.chunkCorner(i,j)
      local c=piece(pt.poly,a,b,a+W,b+W)
      if c then slab(c,color,top,sheen,parts) end
     end
    end
   end
   for _,p in ipairs(parts) do p.Parent=localFolder end
   fills[id]=parts
   hidden[id]=true
   for part in pairs(byPatch[id] or {}) do part.Transparency=1 end
  else
   hidden[id]=nil
   for part in pairs(byPatch[id] or {}) do part.Transparency=D.solidT(part) end
  end
  if old then for _,p in ipairs(old) do p:Destroy() end end
 end
 -- Every patch touching chunk i,j, redrawn (one frame, no yield).
 local function redraw(i: number,j: number)
  local a,b=D.chunkCorner(i,j)
  for k=1,#(D.BIOME_SEEDS :: {{number}}) do
   local _,box=D.biomePoly(k)
   if box[1]<a+W and box[3]>a and box[2]<b+W and box[4]>b then
    for n,pt in ipairs(D.biomePatches(k)) do
     if piece(pt.poly,a,b,a+W,b+W) then refresh(k,n,pt) end
    end
   end
  end
 end
 local function setCovered(holder: Instance,on: boolean)
  local key=holder:GetAttribute('Chunk')
  local i,j=D.parseChunkKey(key)
  if not i or not j then return end
  local was=covered[key]
  if on then
   if was and was.holder==holder then return end
   covered[key]={i=i,j=j,holder=holder}
  else
   if not was or was.holder~=holder then return end
   covered[key]=nil
  end
  redraw(i,j)
 end
 -- A rendered chunk waiting for its rock. (Its rock is counted wherever it
 -- lands, G.arrivedCount: a column the first cut splits in the same server
 -- step reaches this client already retired, never under the chunk.)
 local function watchRock(holder: Instance)
  local w=watch[holder]
  if not w then w={since=os.clock()};watch[holder]=w end
  return w
 end
 local function unwatch(holder: Instance) watch[holder]=nil end
 RunService.Heartbeat:Connect(function()
  local clock=os.clock()
  -- A chunk dropped (its holder gone) or no longer rendered: the ground
  -- comes back over it in the frame its rock goes.
  for key,c in pairs(covered) do
   if not c.holder.Parent or c.holder:GetAttribute('Rendered')~=true then setCovered(c.holder,false) end
  end
  for holder in pairs(watch) do
   if not holder.Parent or holder:GetAttribute('Rendered')~=true then unwatch(holder) end
  end
  for _,holder in ipairs(field:GetChildren()) do
   if holder:GetAttribute('Rendered')==true then
    local key=holder:GetAttribute('Chunk')
    local c=type(key)=='string' and covered[key]
    if not (c and c.holder==holder) then
     local w=watchRock(holder)
     local need=holder:GetAttribute('RockNeed')
     local rock=holder:FindFirstChild('Rock')
     -- All of it here, or (joined after it was cut about) some of it and a wait.
     if (type(need)=='number' and G.arrivedCount(holder:GetAttribute('RockKey'))>=need) or (rock and #rock:GetChildren()>0 and clock-w.since>G.WAIT) then
      setCovered(holder,true);unwatch(holder)
     end
    end
   end
  end
 end)
end
return G
