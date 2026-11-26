-- A lens flare when you look at the sun (owner, Nov 26: "get a lens flare
-- going when you look at the sun"). Client only, bundled as
-- Presentation.Flare. Drawn in a ScreenGui under the HUD: a soft glow on the
-- sun (stacked discs for a smooth falloff), a thin warm streak through it,
-- and a few faint ghosts along the line from the sun through the middle of
-- the screen. It fades in as you face the sun, out when something blocks it
-- or the air is thick, never shows at night, and warms toward the sunset.
local RunService=game:GetService('RunService')
local Lighting=game:GetService('Lighting')
local Flare={}
Flare.CIRCLE='rbxasset://textures/ui/VR/circleWhite.png'
Flare.FULL=math.cos(math.rad(7)) -- looking this close at the sun: full flare
Flare.EDGE=math.cos(math.rad(42)) -- beyond this: none
-- The glow: {diameter in px at 1080p, opacity}
Flare.GLOW={{56,.5},{100,.3},{160,.18},{240,.11},{340,.07},{460,.045}}
-- Ghosts: t along sun -> centre (1 = centre, 2 = the mirror point)
Flare.GHOSTS={{t=.42,size=34,alpha=.09},{t=.7,size=86,alpha=.05},{t=1.12,size=22,alpha=.11},
 {t=1.42,size=130,alpha=.035},{t=1.75,size=54,alpha=.06},{t=2.05,size=18,alpha=.09}}

local function smooth(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end

function Flare.new(player)
 local self={player=player,shown=0,clear=1}
 local gui=Instance.new('ScreenGui');gui.Name='SunFlare';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.DisplayOrder=1;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 local root=Instance.new('Frame');root.Name='Flare';root.BackgroundTransparency=1;root.Size=UDim2.fromScale(1,1);root.Parent=gui
 local function disc(size,alpha)
  local image=Instance.new('ImageLabel');image.BackgroundTransparency=1;image.Image=Flare.CIRCLE
  image.AnchorPoint=Vector2.new(.5,.5);image.ImageTransparency=1;image.Size=UDim2.fromOffset(size,size);image.Parent=root
  return {gui=image,size=size,alpha=alpha}
 end
 self.glow={};for _,g in ipairs(Flare.GLOW) do table.insert(self.glow,disc(g[1],g[2])) end
 self.ghosts={};for _,g in ipairs(Flare.GHOSTS) do local d=disc(g.size,g.alpha);d.t=g.t;table.insert(self.ghosts,d) end
 local streak=Instance.new('Frame');streak.Name='Streak';streak.BorderSizePixel=0;streak.AnchorPoint=Vector2.new(.5,.5)
 streak.BackgroundColor3=Color3.new(1,1,1);streak.BackgroundTransparency=1;streak.Parent=root
 local fade=Instance.new('UIGradient')
 fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)})
 fade.Parent=streak
 self.streak=streak
 self.root=root
 gui.Parent=player:WaitForChild('PlayerGui')
 self.params=RaycastParams.new();self.params.FilterType=Enum.RaycastFilterType.Exclude
 RunService.RenderStepped:Connect(function(dt) Flare.step(self,dt) end)
 return self
end

function Flare.step(self,dt)
 local camera=workspace.CurrentCamera;if not camera then return end
 local sun=Lighting:GetSunDirection()
 local look=camera.CFrame.LookVector
 local facing=smooth((look:Dot(sun)-Flare.EDGE)/(Flare.FULL-Flare.EDGE))
 local up=smooth((sun.Y+.02)/.08) -- gone once the sun is down
 -- Blocked: a ray toward the sun (a few times a second), eased.
 self.rayAt=(self.rayAt or 0)-dt
 if self.rayAt<=0 and facing>0 and up>0 then
  self.rayAt=.12
  local skip={}
  if self.player.Character then table.insert(skip,self.player.Character) end
  local fx=workspace:FindFirstChild('MiningAwayPresentation')
  if fx then table.insert(skip,fx) end
  self.params.FilterDescendantsInstances=skip
  local hit=workspace:Raycast(camera.CFrame.Position,sun*1500,self.params)
  self.blocked=hit~=nil and hit.Instance.Transparency<.6
 end
 self.clear+=(((self.blocked and 0) or 1)-self.clear)*math.clamp(dt*8,0,1)
 -- Thick air (a storm, a haze) hides the sun's disc.
 local air=Lighting:FindFirstChildOfClass('Atmosphere')
 local thin=air and math.clamp(1-(air.Haze-1.3)*.45-(air.Density-.35)*1.2,.15,1) or 1
 local target=facing*up*self.clear*thin
 self.shown+=(target-self.shown)*math.clamp(dt*6,0,1)
 local f=self.shown
 if f<.005 then
  if self.root.Visible then self.root.Visible=false end
  return
 end
 self.root.Visible=true
 local point,onScreen=camera:WorldToViewportPoint(camera.CFrame.Position+sun*1000)
 local view=camera.ViewportSize
 local scale=math.clamp(view.Y/1080,.55,1.6)
 local sunAt=Vector2.new(point.X,point.Y)
 local centre=view/2
 -- Warmer as the sun gets low.
 local warm=1-smooth((sun.Y-.05)/.45)
 local tint=Color3.fromRGB(255,244,226):Lerp(Color3.fromRGB(255,178,118),warm)
 for _,g in ipairs(self.glow) do
  g.gui.Position=UDim2.fromOffset(sunAt.X,sunAt.Y);g.gui.Size=UDim2.fromOffset(g.size*scale,g.size*scale)
  g.gui.ImageColor3=tint;g.gui.ImageTransparency=1-g.alpha*f*(onScreen and 1 or 0)
 end
 for i,g in ipairs(self.ghosts) do
  local at=sunAt+(centre-sunAt)*g.t
  g.gui.Position=UDim2.fromOffset(at.X,at.Y);g.gui.Size=UDim2.fromOffset(g.size*scale,g.size*scale)
  g.gui.ImageColor3=tint:Lerp(i%2==0 and Color3.fromRGB(190,214,255) or Color3.fromRGB(255,214,190),.5)
  g.gui.ImageTransparency=1-g.alpha*f
 end
 local s=self.streak
 s.Position=UDim2.fromOffset(sunAt.X,sunAt.Y);s.Size=UDim2.fromOffset(view.X*.55,math.max(2,3*scale))
 s.BackgroundColor3=tint;s.BackgroundTransparency=1-.28*f*(onScreen and 1 or 0)
end

return Flare
