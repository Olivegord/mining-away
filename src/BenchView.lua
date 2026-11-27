-- Sitting on a cozy bench (owner, Nov 26: "perhaps add some benches you can
-- sit on that just locks your camera forward"). Client only, bundled as
-- Presentation.Bench. The benches are authored in the map
-- (Map.CozyBenches, tools/studio_cozy_benches.lua); each seat has the
-- attribute CozyBench. While you sit on one the camera eases to a fixed
-- view just behind and above you, looking out where the bench faces (west,
-- into the sunset), and stays there with a slow breathing drift. Jump to
-- stand up; the normal camera comes back.
--
-- The benches are drones (owner, Nov 26: "when you sit on a bench it
-- transforms a bit, revealing its a drones a flying up"). The two legs of
-- every bench are grey cube drones asleep. When someone sits, the server
-- marks the bench MA_UpAt (a server time, src/Server.lua); every client then
-- plays the same lift from it: the legs wake with the drones' beep, turn and
-- fold into plain grey cubes, the back leans a little, and the cubes carry
-- the bench up B.LIFT.HEIGHT studs, where it hovers and sways. When the last
-- one stands up (MA_DownAt) it sets down and the cubes stretch back into
-- legs. Only the clients move the parts: the people sitting ride along on
-- their seat welds, and the server's bench stays on the floor with its empty
-- seats switched off while it flies.
local RunService=game:GetService('RunService')
local B={}
B.BACK=5.4 -- studs behind the seat (the lamp posts stay out of the view)
B.UP=4.4 -- studs above the seat
B.FOV=58
B.EASE=1.3 -- seconds to settle into the view
local BIND='CozyBenchCamera'
-- Once the view has settled the HUD steps aside, so a seat is a clean
-- look at the sky (the touch controls stay, so a phone can still jump up);
-- a small flat hint says how to get up, then fades.
B.HUD_AFTER=1.1 -- seconds after sitting
B.HIDE={MiningAwayHUD=true,WeatherHUD=true}
local INK=Color3.fromRGB(78,73,72)
local BONE=Color3.fromRGB(246,244,243)
local FONT=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)

local function smooth(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end

-- (WAKE and LAND+FOLD are mirrored in src/Server.lua's bench lifts.)
B.LIFT={WAKE=.9,RISE=2.6,HEIGHT=7,LAND=2.4,FOLD=.5,BOB=.2,HEAR=60}
local DRONE=Color3.fromRGB(174,170,165) -- HelperView's drone grey
local CUBE=Vector3.one*1.2
local LIFT_BIND='CozyBenchLift'

function B.new(player,audio)
 local self={player=player,audio=audio,benches={},scanAt=0}
 -- Before the bench camera, so it reads the seat where it is this frame.
 RunService:BindToRenderStep(LIFT_BIND,Enum.RenderPriority.Camera.Value-1,function() B.stepLifts(self) end)
 local function watch(character)
  local humanoid=character:WaitForChild('Humanoid',10)
  if not humanoid or character~=player.Character then return end
  humanoid.Seated:Connect(function(active,seat)
   if active and seat and seat:GetAttribute('CozyBench')==true then B.sit(self,seat) else B.stand(self) end
  end)
  humanoid.Died:Connect(function() B.stand(self) end)
 end
 player.CharacterAdded:Connect(watch)
 player.CharacterRemoving:Connect(function() B.stand(self) end)
 if player.Character then task.spawn(watch,player.Character) end
 return self
end

function B.sit(self,seat)
 local camera=workspace.CurrentCamera;if not camera then return end
 B.stand(self)
 self.seat=seat;self.from=camera.CFrame;self.fov=camera.FieldOfView;self.at=os.clock()
 self.type=camera.CameraType
 self.player:SetAttribute('MA_OnBench',true)
 camera.CameraType=Enum.CameraType.Scriptable
 RunService:BindToRenderStep(BIND,Enum.RenderPriority.Camera.Value+1,function()
  local cam=workspace.CurrentCamera
  if not cam or not self.seat or not self.seat.Parent then B.stand(self);return end
  local frame=self.seat.CFrame
  local look=Vector3.new(frame.LookVector.X,0,frame.LookVector.Z)
  look=look.Magnitude>.01 and look.Unit or Vector3.new(-1,0,0)
  local t=os.clock()-self.at
  -- A slow breathing drift so the view feels alive, never a hard lock.
  local drift=Vector3.new(0,math.sin(t*.7)*.12,0)+frame.RightVector*math.sin(t*.43)*.18
  local eye=frame.Position+Vector3.yAxis*B.UP-look*B.BACK+drift
  local target=frame.Position+look*70+Vector3.yAxis*6
  local view=CFrame.lookAt(eye,target)*CFrame.Angles(0,0,math.sin(t*.31)*.006)
  local k=smooth(t/B.EASE)
  cam.CameraType=Enum.CameraType.Scriptable
  cam.CFrame=self.from:Lerp(view,k)
  cam.FieldOfView=self.fov+(B.FOV-self.fov)*k
  if t>=B.HUD_AFTER and not self.hidden then B.rest(self) end
  if self.hint then
   -- In over .4 s, held, out by 4.5 s.
   local a=math.clamp((t-B.HUD_AFTER)/.4,0,1)*(1-math.clamp((t-B.HUD_AFTER-3.6)/.9,0,1))
   self.hint.block.BackgroundTransparency=1-.92*a
   if self.hint.mesh then self.hint.mesh.ImageTransparency=1-.92*a end
   self.hint.label.TextTransparency=1-a
  end
 end)
end

-- The HUD steps aside and the hint comes up.
function B.rest(self)
 self.hidden={}
 local gui=self.player:FindFirstChildOfClass('PlayerGui')
 if not gui then return end
 for _,g in ipairs(gui:GetChildren()) do
  if g:IsA('ScreenGui') and B.HIDE[g.Name] and g.Enabled then g.Enabled=false;self.hidden[g]=true end
 end
 local screen=Instance.new('ScreenGui');screen.Name='BenchHint';screen.ResetOnSpawn=false;screen.DisplayOrder=13
 screen.IgnoreGuiInset=false;screen.Parent=gui
 local block=Instance.new('Frame');block.Name='Hint';block.BorderSizePixel=0;block.BackgroundColor3=INK;block.BackgroundTransparency=1
 block.AnchorPoint=Vector2.new(.5,1);block.Position=UDim2.new(.5,0,1,-40);block.Size=UDim2.fromOffset(176,40);block.Parent=screen
 local label=Instance.new('TextLabel');label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1);label.FontFace=FONT
 label.TextSize=17;label.TextColor3=BONE;label.TextTransparency=1;label.Parent=block
 -- A dusk mesh gradient under the words (Nov 26 gradients).
 local flat=Shops and Shops.Flat
 local mesh=flat and flat.mesh(block,'dusk',{ImageTransparency=1}) or nil
 label.ZIndex=block.ZIndex+2
 local UIS=game:GetService('UserInputService')
 label.Text=UIS.TouchEnabled and not UIS.KeyboardEnabled and 'Jump to stand' or (UIS.GamepadEnabled and not UIS.KeyboardEnabled and 'A to stand' or 'Space to stand')
 self.hint={screen=screen,block=block,label=label,mesh=mesh}
end

function B.stand(self)
 if not self.seat then return end
 self.seat=nil
 pcall(function() RunService:UnbindFromRenderStep(BIND) end)
 for g in pairs(self.hidden or {}) do if g.Parent then g.Enabled=true end end
 self.hidden=nil
 if self.hint then self.hint.screen:Destroy();self.hint=nil end
 self.player:SetAttribute('MA_OnBench',nil)
 local camera=workspace.CurrentCamera
 if camera then
  camera.CameraType=Enum.CameraType.Custom
  if self.fov then camera.FieldOfView=self.fov end
 end
end

------------------------------------------------------------------ lifts
function B.scanLifts(self)
 local root=workspace:FindFirstChild('MiningAway')
 local map=root and root:FindFirstChild('Map')
 local folder=map and map:FindFirstChild('CozyBenches')
 for _,bench in ipairs(folder and folder:GetChildren() or {}) do
  local back=bench:IsA('Model') and bench:FindFirstChild('Back')
  if not back or not back:IsA('BasePart') or self.benches[bench] then continue end
  -- The bench's own frame (tools/studio_cozy_benches.lua): its middle on
  -- the floor, -Z where you look, the back at +Z.
  local frame=back.CFrame*CFrame.new(0,-2.65,-1.33)
  local b={model=bench,frame=frame,parts={},seen={up=bench:GetAttribute('MA_UpAt'),down=bench:GetAttribute('MA_DownAt')}}
  for _,p in ipairs(bench:GetChildren()) do
   if p:IsA('BasePart') then
    table.insert(b.parts,{part=p,rest=p.CFrame,offset=frame:ToObjectSpace(p.CFrame),size=p.Size,
     color=p.Color,material=p.Material,leg=p.Name=='Leg',back=p.Name=='Back'})
   end
  end
  self.benches[bench]=b
 end
end
-- Where a bench is at server time `now`: its height, how awake its legs are
-- (0..1) and the time since it woke, or nil when it rests on the floor.
function B.pose(b,now)
 local L=B.LIFT
 local up=b.model:GetAttribute('MA_UpAt');local down=b.model:GetAttribute('MA_DownAt')
 if type(up)~='number' then return nil end
 local function air(t)
  local h=L.HEIGHT*smooth((t-L.WAKE)/L.RISE)
  h+=math.sin(t*1.1)*L.BOB*smooth((t-L.WAKE-L.RISE*.6)/1.2)
  return math.max(0,h),smooth(t/L.WAKE)
 end
 if type(down)=='number' and down>=up then
  local t=now-down
  if t>=L.LAND+L.FOLD then return nil end
  local h0,w0=air(down-up)
  return h0*(1-smooth(t/L.LAND)),w0*(1-smooth((t-L.LAND)/L.FOLD)),now-up,t
 end
 local h,wake=air(now-up)
 return h,wake,now-up,nil
end
function B.place(b,h,wake,t)
 local lift=math.clamp(h/B.LIFT.HEIGHT,0,1)
 local sway=CFrame.Angles(math.sin(t*.53)*.016*lift,math.sin(t*.37)*.02*lift,math.sin(t*.71)*.024*lift)
 local body=b.frame*CFrame.new(0,h,0)*sway
 for _,r in ipairs(b.parts) do
  local p=r.part
  if r.leg then
   -- A leg folds into a cube drone: a quarter turn, a 1.2 cube, a little
   -- gap under the seat, drone grey, bobbing on its own under its corner.
   local side=r.offset.Position.X>=0 and 1 or -1
   local size=r.size:Lerp(CUBE,wake)
   local top=r.offset.Position.Y+r.size.Y/2-.14*wake
   local bob=math.sin(t*2.3+side)*.06*wake*lift
   p.Size=size
   p.CFrame=body*CFrame.new(r.offset.Position.X+side*.12*wake,top-size.Y/2+bob,r.offset.Position.Z)
    *CFrame.Angles(0,side*wake*math.pi/2,0)*(r.offset-r.offset.Position)
   p.Color=r.color:Lerp(DRONE,wake)
   p.Material=wake>.5 and Enum.Material.SmoothPlastic or r.material
  elseif r.back then
   -- The back leans a little, for the sky.
   local hinge=r.offset.Position-Vector3.new(0,r.size.Y/2,0)
   p.CFrame=body*CFrame.new(hinge)*CFrame.Angles(.13*wake,0,0)*CFrame.new(0,r.size.Y/2,0)*(r.offset-r.offset.Position)
  else
   p.CFrame=body*r.offset
  end
 end
end
function B.settle(b)
 for _,r in ipairs(b.parts) do
  r.part.CFrame=r.rest;r.part.Size=r.size;r.part.Color=r.color;r.part.Material=r.material
 end
end
function B.stepLifts(self)
 local clock=os.clock()
 if clock>=self.scanAt then self.scanAt=clock+4;B.scanLifts(self) end
 local now=workspace:GetServerTimeNow()
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position
 for model,b in pairs(self.benches) do
  if not model.Parent then self.benches[model]=nil;continue end
  local h,wake,t,landing=B.pose(b,now)
  -- The drones' beeps: up as it wakes, down as it sets off home; a soft
  -- thump when it touches the floor.
  local near=eye~=nil and (b.frame.Position-eye).Magnitude<B.LIFT.HEAR
  local up=model:GetAttribute('MA_UpAt');local down=model:GetAttribute('MA_DownAt')
  if up~=b.seen.up then
   if near and h and not landing then B.beep(self,b,{{1.5,0},{2,.08},{2.5,.16}}) end
   b.seen.up=up
  end
  if down~=b.seen.down then
   if near and landing then B.beep(self,b,{{2.5,0},{2,.08},{1.5,.16}}) end
   b.seen.down=down
  end
  if landing and landing>=B.LIFT.LAND and not b.thumped then
   b.thumped=true
   if near and self.audio and b.moving then self.audio:play('gravel_clink',b.frame.Position,{level=.4,pitch=.8}) end
  elseif not landing then b.thumped=nil end
  if h then
   B.place(b,h,wake,t);b.moving=true
  elseif b.moving then
   B.settle(b);b.moving=false
  end
 end
end
function B.beep(self,b,notes)
 if self.audio and self.audio.beeps then self.audio:beeps(b.frame.Position+Vector3.yAxis,notes,.8,.45) end
end

return B
