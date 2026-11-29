-- The item loop's things in the world (Items; docs/ITEM_LOOP.md), drawn from
-- the parts the server keeps in workspace.ItemDrops (Server scene.itemRoll,
-- scene.itemUse, scene.itemBoom):
--   * a loose item pops out of the rock it came from (From), then bobs and
--     turns where it landed, a lit fuse on top, until someone walks over it
--     (TakenAt): then it flies into their hands;
--   * a thrown bomb (Bomb) arcs from the hand (From, ThrowAt) to where it
--     sticks (To, LandAt), squashes, and blinks faster and faster, ticking,
--     until it goes off (BoomAt / BoomedAt): a burst the size of its reach,
--     square bits flying, a bang and a short shake if you stand near.
-- Only local changes: the server parts stay where the server put them.
local Players=game:GetService('Players')
local V={};V.__index=V
local SOOT=Color3.fromRGB(70,66,66)
local SPARK=Color3.fromRGB(255,176,64)
local WHITE=Color3.new(1,1,1)
local POP=.45 -- seconds a loose item takes to pop out of its rock
local TAKE=.35 -- seconds it takes to fly into your hands

local function ease(t) t=math.clamp(t,0,1);return 1-(1-t)^3 end
local function piece(parent,name,size,color,shape)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CastShadow=false;p.Size=size;p.Color=color;p.Material=Enum.Material.SmoothPlastic
 if shape then p.Shape=shape end
 p.Parent=parent
 return p
end
local function arc(from,to,u)
 local height=3+.24*Vector3.new(to.X-from.X,0,to.Z-from.Z).Magnitude
 return from:Lerp(to,u)+Vector3.yAxis*height*4*u*(1-u)
end

function V.new(ctx)
 local self=setmetatable({ctx=ctx,views={},bursts={},shake=0,offset=Vector3.zero},V)
 local fx=Instance.new('Folder');fx.Name='ItemFX';fx.Parent=ctx.parent or workspace
 self.fx=fx
 return self
end
function V:reduced() return self.ctx.reduced~=nil and self.ctx.reduced()==true end
function V:play(name,at,opts) if self.ctx.audio then self.ctx.audio:play(name,at,opts) end end
function V:item(part)
 local Items=self.ctx.items
 return Items and Items.ITEMS[part:GetAttribute('ItemKind') or ''] or nil
end

function V:track(part)
 local item=self:item(part)
 local v={part=part,bomb=part:GetAttribute('Bomb')==true,home=part.Position,color=part.Color,size=part.Size,
  radius=part:GetAttribute('Radius') or (item and item.radius) or 6}
 -- The fuse: a short dark stub with a lit tip.
 v.stub=piece(self.fx,'Fuse',Vector3.new(.16,.45,.16),SOOT)
 v.tip=piece(self.fx,'Spark',Vector3.one*.24,SPARK,Enum.PartType.Ball);v.tip.Material=Enum.Material.Neon
 local glow=Instance.new('PointLight');glow.Color=v.color;glow.Range=8;glow.Brightness=.8;glow.Shadows=false;glow.Parent=v.tip
 v.glow=glow
 self.views[part]=v
 return v
end
function V:untrack(part,v)
 v.stub:Destroy();v.tip:Destroy()
 self.views[part]=nil
end
-- Puts the item (and its fuse, pointing `up`) at `cf`.
function V:place(v,cf,scale)
 local part=v.part
 part.Size=v.size*scale
 part.CFrame=cf
 local r=v.size.Y*scale*.5
 v.stub.Size=Vector3.new(.16,.45,.16)*math.max(scale,.05)
 v.stub.CFrame=cf*CFrame.new(0,r+.15*scale,0)
 v.tip.Size=Vector3.one*.24*math.max(scale,.05)
 v.tip.CFrame=cf*CFrame.new(0,r+.42*scale,0)
end

function V:stepLoose(v,serverNow,clock)
 local part=v.part
 -- (A formula from a geode is a glowing vial standing up: no fuse.)
 if part:GetAttribute('Source') then v.stub.Transparency=1;v.tip.Transparency=1 end
 local born=part:GetAttribute('BornAt') or serverNow
 local from=part:GetAttribute('From')
 local age=serverNow-born
 local taken=part:GetAttribute('TakenAt')
 local pos
 if typeof(from)=='Vector3' and age<POP then
  pos=arc(from,v.home,ease(age/POP))
 else
  local bob=self:reduced() and 0 or .22*math.sin(clock*3+v.home.X)
  pos=v.home+Vector3.yAxis*(.15+bob)
 end
 local scale=math.clamp(age/.2,.3,1)
 if taken then
  -- Into the taker's hands, shrinking.
  local u=math.clamp((serverNow-taken)/TAKE,0,1)
  local who=Players:GetPlayerByUserId(part:GetAttribute('TakenBy') or 0)
  local character=who and who.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  if root then pos=pos:Lerp(root.Position+Vector3.yAxis*.5,ease(u)) end
  scale*=1-.8*u
  if not v.tookSound and part:GetAttribute('Source') then
   self:play('upgrade',pos,{level=who==Players.LocalPlayer and .8 or .3,pitch=1.1})
  end
  if not v.tookSound then
   v.tookSound=true
   local mine=who==Players.LocalPlayer
   self:play('crystal_release_tink',pos,{level=mine and .7 or .25,pitch=1.5})
  end
 end
 local spin=self:reduced() and 0 or clock*1.6
 self:place(v,CFrame.new(pos)*CFrame.Angles(0,spin,0),scale)
 if part:GetAttribute('Source') then return end
 v.tip.Transparency=.5*(1+math.sin(clock*9))*.4
end

function V:stepBomb(v,serverNow,clock)
 local part=v.part
 local item=self:item(part)
 local throwAt=part:GetAttribute('ThrowAt') or serverNow
 local landAt=part:GetAttribute('LandAt') or serverNow
 local boomAt=part:GetAttribute('BoomAt') or serverNow
 local from=part:GetAttribute('From')
 local to=part:GetAttribute('To') or v.home
 if part:GetAttribute('BoomedAt') or serverNow>=boomAt then
  if not v.boomed then v.boomed=true;self:burst(to,v.radius,v.color) end
  part.Transparency=1;v.stub.Transparency=1;v.tip.Transparency=1;v.glow.Enabled=false
  return
 end
 if not v.thrown then
  v.thrown=true
  self:play('jav_whoosh',typeof(from)=='Vector3' and from or to,{level=.5,pitch=1.6})
 end
 if serverNow<landAt and typeof(from)=='Vector3' then
  local u=math.clamp((serverNow-throwAt)/math.max(.05,landAt-throwAt),0,1)
  local spin=clock*14
  self:place(v,CFrame.new(arc(from,to,u))*CFrame.Angles(spin,spin*.6,0),1)
  return
 end
 if not v.landed then
  v.landed=true;v.landedAt=clock
  self:play('jav_stick',to,{level=.6,pitch=1.4})
 end
 -- Stuck: a squash on landing, then a blink that quickens to the bang.
 local since=clock-v.landedAt
 local squash=1-.3*math.exp(-since*9)*math.cos(since*30)
 local fuse=item and item.fuse or math.max(.1,boomAt-landAt)
 local k=math.clamp(1-(boomAt-serverNow)/fuse,0,1)
 local rate=2.5+9*k*k
 v.phase=(v.phase or 0)+rate*(clock-(v.lastClock or clock))
 v.lastClock=clock
 local lit=(v.phase%1)<.45
 if lit and not v.wasLit then
  self:play('click',to,{level=.35+.4*k,pitch=1.1+.9*k})
 end
 v.wasLit=lit
 part.Color=lit and v.color:Lerp(WHITE,.65) or v.color
 v.glow.Brightness=lit and 2.5 or .4
 local cf=CFrame.new(to)*CFrame.new(0,v.size.Y*.5*squash-.15,0)
 v.part.Size=Vector3.new(v.size.X*(2-squash),v.size.Y*squash,v.size.Z*(2-squash))
 v.part.CFrame=cf
 local r=v.size.Y*squash*.5
 v.stub.CFrame=cf*CFrame.new(0,r+.15,0)
 v.tip.CFrame=cf*CFrame.new(0,r+.42,0)
 v.tip.Transparency=lit and 0 or .4
end

-- The bang: a ball of light the size of its reach that swells and fades,
-- square bits flung out, a bang, and a short shake when you are close.
function V:burst(at,radius,color)
 local ball=piece(self.fx,'Burst',Vector3.one,color:Lerp(WHITE,.4),Enum.PartType.Ball)
 ball.Material=Enum.Material.Neon;ball.Position=at
 local light=Instance.new('PointLight');light.Color=color;light.Range=radius*3;light.Brightness=4;light.Shadows=false;light.Parent=ball
 local b={ball=ball,light=light,at=os.clock(),pos=at,radius=radius,bits={}}
 local n=self:reduced() and 0 or 10
 for i=1,n do
  local a=(i/n)*math.pi*2+math.random()*.5
  local bit=piece(self.fx,'Bit',Vector3.one*(.35+math.random()*.35),i%2==0 and color or SOOT)
  local dir=Vector3.new(math.cos(a),1.1+math.random()*.8,math.sin(a))
  table.insert(b.bits,{part=bit,vel=dir*(10+math.random()*8),pos=at+Vector3.yAxis*.5,spin=math.random()*8})
 end
 table.insert(self.bursts,b)
 self:play('geode_break',at,{level=1,pitch=.85})
 self:play('rock_clack',at,{level=.8,pitch=.7})
 local me=Players.LocalPlayer
 local root=me and me.Character and me.Character:FindFirstChild('HumanoidRootPart')
 if root and not self:reduced() then
  local d=(root.Position-at).Magnitude
  self.shake=math.max(self.shake,math.clamp(1-d/(radius*4),0,1))
 end
end
function V:stepBursts(clock,dt)
 for i=#self.bursts,1,-1 do
  local b=self.bursts[i]
  local age=clock-b.at
  local u=math.clamp(age/.32,0,1)
  b.ball.Size=Vector3.one*(1+(b.radius*2-1)*ease(u))
  b.ball.Transparency=.15+.85*u
  b.light.Brightness=4*(1-u)
  for _,bit in ipairs(b.bits) do
   bit.vel+=Vector3.new(0,-60,0)*dt
   bit.pos+=bit.vel*dt
   bit.part.CFrame=CFrame.new(bit.pos)*CFrame.Angles(age*bit.spin,age*bit.spin*.7,0)
   bit.part.Transparency=math.clamp((age-.5)/.3,0,1)
  end
  if age>.85 then
   b.ball:Destroy()
   for _,bit in ipairs(b.bits) do bit.part:Destroy() end
   table.remove(self.bursts,i)
  end
 end
 -- The shake, as a difference on the camera offset (other code moves it too).
 local me=Players.LocalPlayer
 local humanoid=me and me.Character and me.Character:FindFirstChildOfClass('Humanoid')
 local want=Vector3.zero
 if self.shake>.01 then
  local k=self.shake*.45
  want=Vector3.new(math.sin(clock*61)*k,math.sin(clock*53+1)*k,math.sin(clock*47+2)*k*.5)
  self.shake*=math.exp(-dt*7)
 else self.shake=0 end
 if humanoid then
  if self.shook and self.shook~=humanoid then self.offset=Vector3.zero end
  humanoid.CameraOffset+=want-self.offset
  self.offset=want;self.shook=humanoid
 end
end

function V:update()
 local clock=os.clock()
 local dt=math.clamp(clock-(self.clock or clock),0,1/20);self.clock=clock
 local folder=self.folder
 if not folder or not folder.Parent then folder=workspace:FindFirstChild('ItemDrops');self.folder=folder end
 local serverNow=workspace:GetServerTimeNow()
 local seen={}
 if folder then
  for _,part in ipairs(folder:GetChildren()) do
   if part:IsA('BasePart') then
    seen[part]=true
    local v=self.views[part] or self:track(part)
    if v.bomb then self:stepBomb(v,serverNow,clock) else self:stepLoose(v,serverNow,clock) end
   end
  end
 end
 for part,v in pairs(self.views) do if not seen[part] then self:untrack(part,v) end end
 self:stepBursts(clock,dt)
end
return V
