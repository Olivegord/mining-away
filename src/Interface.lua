-- Shared native skin, in the Flat language (Shops.Flat; owner, Nov 25:
-- "make all the ui super flat and grid based with barely any text"): warm
-- greys, no studs, gradients or outlines; softly rounded since Dec 7.
local U={}
local TweenService=game:GetService('TweenService')
local GuiService=game:GetService('GuiService')
local F=Shops.Flat
U.flat=F
U.palette={ink=F.C.coal,panel=F.C.soot,paper=Color3.fromRGB(104,98,96),
 text=F.C.bone,muted=Color3.fromRGB(196,189,188),accent=F.C.paper,
 mineral=F.C.bone,line=F.C.coal,danger=F.C.ash,white=Color3.fromRGB(255,255,255)}
local C=U.palette
local bases=setmetatable({},{__mode='k'});local tweens=setmetatable({},{__mode='k'});local enabledStates=setmetatable({},{__mode='k'})
local function buttonText(color)
 local brightness=color.R*.2126+color.G*.7152+color.B*.0722
 return brightness>.6 and C.ink or C.text
end
local function layer(parent) return parent:IsA('GuiObject') and parent.ZIndex+1 or 2 end
-- (Soft, Dec 7: corners round again, gently: what the old code asked for,
-- never more than 14 px, so nothing turns bubbly.)
function U.corner(parent,radius)
 local c=parent:FindFirstChildOfClass('UICorner') or Instance.new('UICorner');c.CornerRadius=UDim.new(0,math.clamp(radius or 0,0,14));c.Parent=parent;return c
end
function U.stroke(parent,color,width)
 local s=parent:FindFirstChildOfClass('UIStroke') or Instance.new('UIStroke');s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Color=color or C.line;s.Thickness=math.min(width or 1.5,1.5);s.Parent=parent;return s
end
function U.frame(parent,pos,size,color)
 local f=Instance.new('Frame');f.Position=pos;f.Size=size;f.BackgroundColor3=color or C.panel;f.BorderSizePixel=0;f.ZIndex=layer(parent);f.Parent=parent;return f
end
-- Flat: a gradient that shades nothing (kept so old code can find one).
function U.gradient(parent,_color)
 local g=parent:FindFirstChildOfClass('UIGradient') or Instance.new('UIGradient');g.Name='SurfaceGradient';g.Rotation=90
 g.Color=ColorSequence.new(Color3.new(1,1,1));g.Enabled=false;g.Parent=parent;return g
end
function U.unskin(root)
 local texture=root:FindFirstChild('StudSurface');if texture then texture:Destroy() end
 local gradient=root:FindFirstChildOfClass('UIGradient');if gradient then gradient:Destroy() end
end
function U.skin(root,color,radius,_textureOpacity)
 color=color or C.panel
 root.BackgroundColor3=color;root.BackgroundTransparency=0;root.BorderSizePixel=0;U.corner(root,radius or 10)
 local edge=root:FindFirstChildOfClass('UIStroke');if edge then edge:Destroy() end
 local texture=root:FindFirstChild('StudSurface');if texture then texture:Destroy() end
 U.gradient(root,color)
 if root:IsA('GuiButton') then root:SetAttribute('EnabledColor',color);bases[root]=color end
 return root
end
function U.panel(parent,pos,size,color,radius)
 local tint=color or C.panel
 local f=U.frame(parent,pos,size,tint);U.skin(f,tint,radius or 0);f.Active=true;return f
end
function U.text(parent,pos,size,text,sizePx,color,bold)
 local t=Instance.new('TextLabel');t.Position=pos;t.Size=size;t.BackgroundTransparency=1;t.BorderSizePixel=0
 t.Text=text or '';t.TextColor3=color or C.text;t.TextSize=sizePx or 16;t.TextXAlignment=Enum.TextXAlignment.Left
 t.TextYAlignment=Enum.TextYAlignment.Center;t.FontFace=bold and F.SANS_BOLD or F.SANS
 t.TextWrapped=true;t.ZIndex=layer(parent)+1;t.Parent=parent;return t
end
function U.badge(parent,pos,size,text,color)
 local b=U.panel(parent,pos,size,(color or C.mineral):Lerp(C.panel,.35),8)
 local t=U.text(b,UDim2.fromOffset(6,2),UDim2.new(1,-12,1,-4),text,12,C.text,true);t.TextXAlignment=Enum.TextXAlignment.Center;t.FontFace=F.MONO_BOLD
 return b
end
local function quiet()
 local reduced=false;pcall(function() reduced=GuiService.ReducedMotionEnabled end)
 local player=game:GetService('Players').LocalPlayer
 return reduced or (player and (player:GetAttribute('ReducedMotion')==true or player:GetAttribute('MA_ReducedMotion')==true))
end
local function paint(button,color,scale)
 if tweens[button] then for _,t in ipairs(tweens[button]) do t:Cancel() end end
 local a=TweenService:Create(button,TweenInfo.new(.13,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundColor3=color})
 local uiScale=button:FindFirstChild('ButtonScale');local b=uiScale and TweenService:Create(uiScale,TweenInfo.new(.13),{Scale=quiet() and 1 or scale or 1})
 tweens[button]={a,b};a:Play();if b then b:Play() end
end
function U.button(parent,pos,size,text,callback,color)
 local b=Instance.new('TextButton');b.Position=pos;b.Size=size;b.BackgroundColor3=color or C.mineral;b.BorderSizePixel=0
 b.Text=text;b.TextColor3=buttonText(b.BackgroundColor3);b.TextSize=15;b.FontFace=F.MONO_BOLD;b.TextWrapped=true;b.AutoButtonColor=false
 b.TextStrokeColor3=C.ink;b.TextStrokeTransparency=1;b.ZIndex=layer(parent);b.Parent=parent;U.skin(b,b.BackgroundColor3,0)
 local scale=Instance.new('UIScale');scale.Name='ButtonScale';scale.Parent=b
 local function base() return b:GetAttribute('EnabledColor') or bases[b] or C.mineral end
 local function focus() if b.Active then paint(b,base():Lerp(C.white,.12),1) end end
 local function rest() if b.Active then paint(b,base(),1) end end
 b.MouseEnter:Connect(focus);b.MouseLeave:Connect(rest);b.SelectionGained:Connect(focus);b.SelectionLost:Connect(rest)
 b.MouseButton1Down:Connect(function() if b.Active then paint(b,base():Lerp(C.ink,.25),1) end end)
 b.MouseButton1Up:Connect(focus)
 b.Activated:Connect(function() if b.Active and callback then callback() end end)
 b.Destroying:Connect(function() if tweens[b] then for _,t in ipairs(tweens[b]) do t:Cancel() end end;tweens[b]=nil;bases[b]=nil;enabledStates[b]=nil end)
 return b
end
function U.setEnabled(b,enabled)
 enabled=enabled==true
 local color=b:GetAttribute('EnabledColor') or bases[b] or C.mineral
 local state=enabledStates[b]
 if state and state.enabled==enabled and state.color==color then return end
 enabledStates[b]={enabled=enabled,color=color}
 if tweens[b] then for _,t in ipairs(tweens[b]) do t:Cancel() end end
 b.Active=enabled;b.Selectable=enabled;b.BackgroundColor3=enabled and color or C.paper
 b.TextColor3=enabled and buttonText(color) or C.muted
 local s=b:FindFirstChild('ButtonScale');if s then s.Scale=1 end
end
-- No pictograms (owner, Nov 25: "no stupid prompts or icons for
-- everything"): an icon slot shows one small flat square in its tint.
function U.icon(parent,kind,pos,size,color)
 local root=U.frame(parent,pos,size,C.white);root.BackgroundTransparency=1;root.Name='Icon_'..tostring(kind)
 local tint=(color or C.mineral):Lerp(F.C.stone,.35)
 local mark=U.frame(root,UDim2.fromScale(.3,.3),UDim2.fromScale(.4,.4),tint);mark.Name='Mark'
 return root
end
return U

