-- Sitting on a cozy bench (owner, Nov 26: "perhaps add some benches you can
-- sit on that just locks your camera forward"). Client only, bundled as
-- Presentation.Bench. The benches are authored in the map
-- (Map.CozyBenches, tools/studio_cozy_benches.lua); each seat has the
-- attribute CozyBench. While you sit on one the camera eases to a fixed
-- view just behind and above you, looking out where the bench faces (west,
-- into the sunset), and stays there with a slow breathing drift. Jump to
-- stand up; the normal camera comes back.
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

function B.new(player)
 local self={player=player}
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

return B
