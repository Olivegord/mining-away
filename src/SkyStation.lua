-- The sky station's way down and back up (owner, Dec 3: "the hub will now be
-- a spacestation in the upper atmosphere ... the middle is a hollow hole
-- where you drop down and land. you can then get extracted back up").
-- The station itself is authored (Map.SkyStation; the hub pad, the plot ring
-- and the stands lifted DigCube.STATION.y). This module is the two trips:
--  * down: walk into the hole and fall. While you fall your own client caps
--    the speed and lets you steer (owner's pick: "Steer while falling"), and
--    eases off near the ground so you land soft (nobody gets hurt anyway).
--  * up: extraction pads on the ground (DigCube.EXTRACT, owner's pick). Stand
--    on one for `hold` seconds; its light column brightens, then you are set
--    down on the deck by the hole. Your crew catches up with you either way.
-- Server: S.mount (the pads), S.step (the lift), S.catchUp (the crew).
-- Client: S.fall (the steering), S.padGlow (the column brightening).
local RunService=game:GetService('RunService')
local Players=game:GetService('Players')
local S={}
S.FALL=110        -- studs/s: top fall speed in the sky
S.LAND=42         -- studs/s: top fall speed over the last LAND_OVER studs
S.LAND_OVER=70
S.STEER=55        -- studs/s across while falling
S.STEER_RESPONSE=3 -- how fast the steering catches up (1/s)
S.CATCH_UP=260    -- a following drone farther than this from its player jumps to them
local MINT=Color3.fromRGB(120,232,164) -- go (Flat.VIVID green)
local PAD=Color3.fromRGB(150,152,156)

local function part(parent,name,size,cf,color,material)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent
 return p
end

-- Server: build the pads (a grey disc, a mint ring, a faint light column up
-- to the station so you can see them from the deck). Map.ExtractPads.
function S.mount(D,map)
 local folder=map:FindFirstChild('ExtractPads')
 if folder then folder:Destroy() end
 folder=Instance.new('Folder');folder.Name='ExtractPads'
 local E=D.EXTRACT
 local top=D.GROUND
 for i,site in ipairs(E.sites) do
  local x,z=site[1],site[2]
  local m=Instance.new('Model');m.Name='Pad'..i
  m:SetAttribute('PadIndex',i)
  local disc=part(m,'Disc',Vector3.new(.44,E.r*2,E.r*2),CFrame.new(x,top+.2,z)*CFrame.Angles(0,0,math.pi/2),PAD)
  disc.Shape=Enum.PartType.Cylinder;disc.CanCollide=true
  local ring=part(m,'Ring',Vector3.new(.08,E.r*2+1.6,E.r*2+1.6),CFrame.new(x,top+.36,z)*CFrame.Angles(0,0,math.pi/2),MINT,Enum.Material.Neon)
  ring.Shape=Enum.PartType.Cylinder;ring.CanCollide=false;ring.CanQuery=false;ring.CanTouch=false
  -- (the disc covers the ring's middle: only a mint edge shows)
  local h=D.STATION.y-top-8
  local beam=part(m,'Column',Vector3.new(h,E.r*1.2,E.r*1.2),CFrame.new(x,top+h/2,z)*CFrame.Angles(0,0,math.pi/2),MINT,Enum.Material.Neon)
  beam.Shape=Enum.PartType.Cylinder;beam.Transparency=.93;beam.CanCollide=false;beam.CanQuery=false;beam.CanTouch=false;beam.CastShadow=false
  m.PrimaryPart=disc
  m.Parent=folder
 end
 folder.Parent=map
 return folder
end

-- Where a lift sets you down: on the deck by the hole, facing out.
function S.arrival(D,R)
 local a=R and R:NextNumber(0,math.pi*2) or math.random()*math.pi*2
 local r=D.STATION.arrive
 local at=Vector3.new(math.cos(a)*r,D.STATION.y+3,math.sin(a)*r)
 return CFrame.lookAt(at,at+Vector3.new(math.cos(a),0,math.sin(a)))
end

-- Server, every zone tick: count each player's time on a pad; at `hold`,
-- lift them. ctx.root(p) is the character root, ctx.onLift(p, from, to).
-- Published: MA_Lift (0..1, rounded), MA_LiftPad (the pad index).
local R=Random.new()
function S.step(D,ctx,players,dt)
 local E=D.EXTRACT
 for _,p in pairs(players) do
  local hr=ctx.root(p)
  local on=nil
  if hr and not p.leaving then
   local pos=hr.Position
   if math.abs(pos.Y-D.GROUND)<9 then
    for i,s in ipairs(E.sites) do
     local dx,dz=pos.X-s[1],pos.Z-s[2]
     if dx*dx+dz*dz<E.r*E.r then on=i;break end
    end
   end
  end
  if on and on==p.liftPad then p.liftHeld=(p.liftHeld or 0)+dt else p.liftHeld=0 end
  p.liftPad=on
  local share=on and math.clamp(p.liftHeld/E.hold,0,1) or 0
  if share>=1 and hr then
   local from=hr.Position
   local to=S.arrival(D,R)
   p.player.Character:PivotTo(to)
   hr.AssemblyLinearVelocity=Vector3.zero
   p.liftHeld=0;p.liftPad=nil;share=0
   p.player:SetAttribute('MA_LiftedAt',workspace:GetServerTimeNow())
   if ctx.onLift then ctx.onLift(p,from,to.Position) end
  end
  local shown=math.floor(share*10+.5)/10
  if p.player:GetAttribute('MA_Lift')~=shown then p.player:SetAttribute('MA_Lift',shown) end
  if p.player:GetAttribute('MA_LiftPad')~=p.liftPad then p.player:SetAttribute('MA_LiftPad',p.liftPad) end
 end
end

-- Server: following drones a long way from their player (after a lift or a
-- drop, 700 studs up or down) jump to them instead of crawling the gap.
-- warp(d, pos) moves a drone (the caller resets its motion).
function S.catchUp(p,hr,warp)
 for _,d in ipairs(p.drones or {}) do
  if d.state=='Follow' and d.pos and (d.pos-hr.Position).Magnitude>S.CATCH_UP then
   local a=(d.slot or d.id or 0)*2.39996
   warp(d,hr.Position+Vector3.new(math.cos(a)*6,6,math.sin(a)*6))
  end
 end
end

-- Client: the fall. In the air below the deck and above the ground, the
-- speed is capped (more gently near the ground) and the move keys steer.
function S.fall(D,player)
 local steer=Vector3.zero
 RunService.RenderStepped:Connect(function(dt)
  local ch=player.Character
  local hr=ch and ch:FindFirstChild('HumanoidRootPart') :: BasePart?
  local hum=ch and ch:FindFirstChildOfClass('Humanoid')
  if not (hr and hum) then return end
  local y=hr.Position.Y
  local v=hr.AssemblyLinearVelocity
  local falling=hum:GetState()==Enum.HumanoidStateType.Freefall and v.Y<-1
   and y<D.STATION.y-6 and y>D.GROUND+3 and not hum.SeatPart
  if not falling then steer=Vector3.zero;return end
  local above=y-D.GROUND
  local cap=above<S.LAND_OVER and S.LAND or S.FALL
  local want=hum.MoveDirection*S.STEER
  steer=steer:Lerp(Vector3.new(want.X,0,want.Z),math.clamp(dt*S.STEER_RESPONSE,0,1))
  -- (only the long sky fall steers: a hop off a ledge on the ground does not)
  if above<S.LAND_OVER and v.Y>-S.LAND then return end
  local vy=math.max(v.Y,-cap)
  if above<S.LAND_OVER then vy=math.max(vy,v.Y+(-cap-v.Y)*math.clamp(dt*6,0,1)) end
  hr.AssemblyLinearVelocity=Vector3.new(steer.X,vy,steer.Z)
 end)
end

-- Client: your pad's column brightens as you are lifted (MA_Lift).
function S.padGlow(map,player)
 local function update()
  local pads=map:FindFirstChild('ExtractPads')
  if not pads then return end
  local on=player:GetAttribute('MA_LiftPad')
  local share=player:GetAttribute('MA_Lift') or 0
  for _,m in ipairs(pads:GetChildren()) do
   local col=m:FindFirstChild('Column')
   local mine=m:GetAttribute('PadIndex')==on
   -- (a local change: only you see your column light up)
   if col and col:IsA('BasePart') then col.Transparency=mine and .93-.6*share or .93 end
  end
 end
 player:GetAttributeChangedSignal('MA_Lift'):Connect(update)
 player:GetAttributeChangedSignal('MA_LiftPad'):Connect(update)
end

return S
