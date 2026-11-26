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
 end)
end

function B.stand(self)
 if not self.seat then return end
 self.seat=nil
 pcall(function() RunService:UnbindFromRenderStep(BIND) end)
 self.player:SetAttribute('MA_OnBench',nil)
 local camera=workspace.CurrentCamera
 if camera then
  camera.CameraType=Enum.CameraType.Custom
  if self.fov then camera.FieldOfView=self.fov end
 end
end

return B
