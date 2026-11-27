-- Keeps retired rock drawn on this client until what replaces it is here
-- (owner, Nov 27: "when doing the first hit, an old issue where rocks would
-- flicker and sometimes reveal the skybox below is STILL happening").
--
-- The place streams instances, so the server's replacement for a piece of
-- ground or rock (a chunk's new rock, a column's layer blocks, a fresh cut)
-- can reach this client after the old piece is gone, and for that moment
-- the sky shows through the ground. The server (scene.rockSwap) moves each
-- retired part into workspace.RockRetired with RetireKey and RetireNeed,
-- and tags every replacement with the key in Replaces ("3" or "3,7"). Here
-- a local copy of the retired part stays until RetireNeed replacements with
-- its key have arrived (plus two frames for them to draw), or MAX seconds.
local RunService=game:GetService('RunService')
local G={}
G.MAX=3 -- seconds a copy may wait at most
G.SETTLE=2 -- frames after the last replacement arrives
G.FORGET=12 -- seconds an arrival count is kept

local started=false
function G.start()
 if started then return end
 started=true
 local holder=Instance.new('Folder');holder.Name='RockGhosts';holder.Parent=workspace
 local arrived={} -- key -> {n=count,at=clock}
 local waiting={} -- key -> {need=,ghosts={},until=,doneFrames=}
 local function count(key)
  local a=arrived[key]
  if not a then a={n=0,at=os.clock()};arrived[key]=a end
  a.n+=1;a.at=os.clock()
 end
 workspace.DescendantAdded:Connect(function(v)
  if not v:IsA('BasePart') then return end
  local r=v:GetAttribute('Replaces')
  if type(r)~='string' or r=='' then return end
  -- A replacement never moves here, even for a frame before the server's
  -- Anchored reaches this client.
  if not v.Anchored then v.Anchored=true end
  for key in string.gmatch(r,'[^,]+') do count(key) end
 end)
 local function retire(part)
  if not part:IsA('BasePart') then return end
  local key=part:GetAttribute('RetireKey')
  local need=part:GetAttribute('RetireNeed')
  if type(key)~='string' or type(need)~='number' or need<=0 then return end
  local a=arrived[key]
  if a and a.n>=need then return end -- already here: nothing to cover
  local frame=part.CFrame
  local ok,ghost=pcall(function()
   part.Archivable=true
   return part:Clone()
  end)
  if not ok or not ghost then return end
  ghost.Anchored=true;ghost.CFrame=frame -- (anchored where it stood, before it is in the world)
  ghost.Name='RockGhost';ghost.CanCollide=false;ghost.CanQuery=false;ghost.CanTouch=false
  ghost.Parent=holder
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
   if done then w.doneFrames=(w.doneFrames or 0)+1 end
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
return G
