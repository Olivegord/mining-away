-- Flat: the game's one UI language. Roblox, minimal (owner, Nov 25, last:
-- "the design language turned into bauhaus?????? no. this is roblox for
-- kids. fix that", then "i do like the grid pattern and the whites, just
-- make it less.......like that", and "i dont want bauhaus, it needs to be
-- roblox and minimal").
--
-- Kept from the flat pass: the whites (warm bone and paper), things laid out
-- on a grid (the shop's cells, the bag's squares, an 8 px unit), very few
-- words, and a faint grid pattern on the big white panels.
-- Roblox: rounded corners, Builder Sans (Roblox's own face) heavy for names
-- and numbers, buttons you press down onto a darker lip, soft shadows, and
-- friendly colour by meaning only:
--   green  buy, go, ready          gold  cash
--   blue   progress, what you own   red   a full bag, close, a warning
-- Gone: the colour blocks and band (Mondrian/Bauhaus), pure 255,0,0
-- primaries, square-cornered slabs, the film grain on blocks, mono caps.
--
-- Bundled into the client as Shops.Flat (the client script has no local
-- register to spare); TacticalHUD receives it through Interface.flat.
local F={}
F.U=8
F.C={
 white=Color3.new(1,1,1),
 bone=Color3.fromRGB(246,244,243),
 paper=Color3.fromRGB(232,227,226),
 stone=Color3.fromRGB(208,201,200),
 taupe=Color3.fromRGB(168,160,159),
 ash=Color3.fromRGB(128,121,119),
 soot=Color3.fromRGB(78,73,72),
 coal=Color3.fromRGB(46,43,43),
 -- Meaning colours: bright and friendly, never pure primaries.
 green=Color3.fromRGB(52,199,89),
 gold=Color3.fromRGB(255,193,37),
 blue=Color3.fromRGB(41,148,255),
 red=Color3.fromRGB(255,82,82),
}
local C=F.C
-- Older names some screens still read.
C.yellow=C.gold
F.PRIMARY={C.red,C.gold,C.blue}
-- Text on a colour: coal on gold and the whites, white on the rest.
function F.ink(color)
 local l=color.R*.2126+color.G*.7152+color.B*.0722
 return l>.62 and C.coal or C.white
end
-- The darker lip under a button or tile.
function F.lip(color)
 return color:Lerp(Color3.new(0,0,0),.22)
end
F.SANS=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
F.SANS_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
F.HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
F.MONO=F.SANS
F.MONO_BOLD=F.SANS_BOLD
-- Corner radii.
F.R={chip=8,button=10,cell=12,panel=18}
local TS=game:GetService('TweenService')
function F.tween(o,t,props,style,dir)
 local x=TS:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quint,dir or Enum.EasingDirection.Out),props);x:Play();return x
end
-- A soft pop: grows from `from` (default .9) with a little overshoot.
function F.pop(o,t,from,delay)
 local s=o:FindFirstChild('Pop') or Instance.new('UIScale')
 s.Name='Pop';s.Scale=from or .9;s.Parent=o
 task.delay(delay or 0,function() if s.Parent then F.tween(s,t or .35,{Scale=1},Enum.EasingStyle.Back) end end)
 return s
end
-- A block grows from one edge (axis 'x' or 'y'; from 0..1 is the side it
-- grows from), keeping its final size. Used for bars filling in.
function F.extend(o,axis,from,t,delay)
 local size,pos,anchor=o.Size,o.Position,o.AnchorPoint
 local a=axis=='x' and Vector2.new(from,anchor.Y) or Vector2.new(anchor.X,from)
 local d=a-anchor
 o.AnchorPoint=a
 o.Position=pos+UDim2.new(size.X.Scale*d.X,size.X.Offset*d.X,size.Y.Scale*d.Y,size.Y.Offset*d.Y)
 o.Size=axis=='x' and UDim2.new(0,0,size.Y.Scale,size.Y.Offset) or UDim2.new(size.X.Scale,size.X.Offset,0,0)
 task.delay(delay or 0,function() if o.Parent then F.tween(o,t or .55,{Size=size},Enum.EasingStyle.Exponential) end end)
end
-- (Kept for old callers: a wipe is now a fade-in, a turn-in a pop.)
function F.wipe(o,_color,t,delay)
 o.BackgroundTransparency=1
 task.delay(delay or 0,function() if o.Parent then F.tween(o,t or .4,{BackgroundTransparency=0}) end end)
end
function F.turnIn(o,t,delay) return F.pop(o,t,.6,delay) end
-- The world behind a screen goes soft.
function F.blur(on,t)
 local cam=workspace.CurrentCamera
 if not cam then return end
 local b=cam:FindFirstChild('FlatBlur')
 if not b then b=Instance.new('BlurEffect');b.Name='FlatBlur';b.Size=0;b.Parent=cam end
 F.tween(b,t or .4,{Size=on and 16 or 0})
end

function F.new(class,parent,props)
 local o=Instance.new(class)
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 for k,v in pairs(props or {}) do o[k]=v end
 o.Parent=parent
 return o
end
local new=F.new
local function z(parent,k) return (parent and parent:IsA('GuiObject') and parent.ZIndex or 1)+(k or 1) end

-- Round an object's corners (px, or 'pill' for fully round ends).
function F.round(o,r)
 local c=o:FindFirstChildOfClass('UICorner') or Instance.new('UICorner')
 c.CornerRadius=r=='pill' and UDim.new(.5,0) or UDim.new(0,r or F.R.button);c.Parent=o
 return o
end
-- A block: one colour, rounded (radius r; 0 keeps it square).
function F.block(parent,color,props,r)
 local f=new('Frame',parent,{BackgroundColor3=color or C.bone,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do f[k]=v end
 if r~=0 then F.round(f,r or F.R.chip) end
 return f
end
function F.pill(parent,color,props) return F.block(parent,color,props,'pill') end
-- A soft shadow behind `o`: a sibling that follows it, a few px lower.
function F.shadow(o,depth,alpha,r)
 local corner=o:FindFirstChildOfClass('UICorner')
 local s=new('Frame',o.Parent,{Name=o.Name..'Shadow',BackgroundColor3=C.coal,BackgroundTransparency=alpha or .82,ZIndex=math.max(0,o.ZIndex-1),Active=false})
 local c=Instance.new('UICorner');c.CornerRadius=r and UDim.new(0,r) or (corner and corner.CornerRadius) or UDim.new(0,F.R.panel);c.Parent=s
 local function follow()
  s.AnchorPoint=o.AnchorPoint;s.Size=o.Size;s.Position=o.Position+UDim2.fromOffset(0,depth or 5);s.Visible=o.Visible
 end
 follow()
 for _,p in ipairs({'Size','Position','AnchorPoint','Visible'}) do o:GetPropertyChangedSignal(p):Connect(follow) end
 o.Destroying:Connect(function() s:Destroy() end)
 return s
end
function F.text(parent,text,size,color,props)
 local t=new('TextLabel',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text=text or '',TextSize=size or 14,
  FontFace=F.SANS_BOLD,TextColor3=color or C.coal,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do t[k]=v end
 return t
end
-- A coin: a gold disc with a lighter middle. Returns the disc.
function F.coin(parent,size,props)
 local d=F.pill(parent,C.gold,{Name='Coin',Size=UDim2.fromOffset(size or 20,size or 20)})
 for k,v in pairs(props or {}) do d[k]=v end
 local rim=F.pill(d,Color3.fromRGB(226,156,12),{Name='Rim',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.62,.62)})
 F.pill(rim,Color3.fromRGB(255,214,92),{Name='Face',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,-3,1,-3)})
 return d
end
-- The faint grid pattern on a big white surface (owner: "i do like the grid
-- pattern"): hairlines every `step` px, redrawn when the surface resizes.
function F.gridPattern(parent,step,color,alpha,zindex)
 step=step or 24
 local holder=new('Frame',parent,{Name='GridPattern',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ClipsDescendants=true,ZIndex=zindex or z(parent),Active=false})
 local lines={}
 local function draw()
  local s=holder.AbsoluteSize
  local nx,ny=math.floor(s.X/step),math.floor(s.Y/step)
  local want=nx+ny
  for i=#lines+1,want do lines[i]=new('Frame',holder,{BackgroundColor3=color or C.paper,BackgroundTransparency=alpha or 0,ZIndex=holder.ZIndex,Active=false}) end
  for i,l in ipairs(lines) do
   l.Visible=i<=want
   if i<=nx then l.Position=UDim2.fromOffset(i*step,0);l.Size=UDim2.new(0,1,1,0)
   elseif i<=want then l.Position=UDim2.fromOffset(0,(i-nx)*step);l.Size=UDim2.new(1,0,0,1) end
  end
 end
 holder:GetPropertyChangedSignal('AbsoluteSize'):Connect(draw)
 task.defer(draw)
 return holder
end

------------------------------------------------------------------ grain
-- Film grain was the flat pass's texture; it is no longer drawn on the UI.
-- (Kept so any older caller still gets an invisible layer.)
function F.grain(parent,_alpha,zindex)
 local clip=new('Frame',parent,{Name='Grain',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=zindex or z(parent),Active=false,Visible=false})
 local img=new('ImageLabel',clip,{Name='Noise',BackgroundTransparency=1,ImageTransparency=1,Active=false})
 return clip,img
end
function F.grainBlock(parent,color,_alpha,props) return F.block(parent,color or C.taupe,props) end
-- (The colour band is gone; old callers get one rounded blue bar.)
function F.band(parent,_alpha,props)
 local holder=F.pill(parent,C.blue,{Name='Band'})
 for k,v in pairs(props or {}) do holder[k]=v end
 return holder,{holder}
end

------------------------------------------------------------------ pieces
-- Strip decoration left by older kits (studs, rims, gloss, gradients,
-- outlines). Corners are kept: rounded is the look now.
function F.flatten(o)
 for _,c in ipairs(o:GetChildren()) do
  if c:IsA('UIStroke') or c:IsA('UIGradient') or c.Name=='StudSurface' or c.Name=='KitRim' or c.Name=='KitGloss' then c:Destroy() end
 end
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 return o
end
-- A button you press down: a face on a darker lip.
-- o: {text, size, pos, color, textColor, textSize, font, onClick, depth, radius}
-- Returns {root, face, lip, label, set(text,color,textColor,enabled), paint}.
function F.button(parent,o)
 o=o or {}
 local depth=o.depth or 4
 local color=o.color or C.green
 local b=new('TextButton',parent,{Text='',AutoButtonColor=false,BackgroundTransparency=1,Size=o.size or UDim2.fromOffset(64,36),
  Position=o.pos or UDim2.new(),ZIndex=z(parent),Selectable=true})
 local lip=F.block(b,F.lip(color),{Name='Lip',Position=UDim2.fromOffset(0,depth),Size=UDim2.new(1,0,1,-depth),ZIndex=b.ZIndex},o.radius or F.R.button)
 local face=F.block(b,color,{Name='Face',Size=UDim2.new(1,0,1,-depth),ZIndex=b.ZIndex+1},o.radius or F.R.button)
 local label=F.text(face,o.text or '',o.textSize or 16,o.textColor or F.ink(color),{FontFace=o.font or F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=face.ZIndex+1})
 local self={root=b,face=face,lip=lip,label=label,color=color,enabled=true}
 local hovering,pressed=false,false
 local function paint()
  local c=self.color
  face.BackgroundColor3=(hovering and self.enabled and not pressed) and c:Lerp(C.white,.12) or c
  lip.BackgroundColor3=F.lip(c)
  face.Position=UDim2.fromOffset(0,(pressed and self.enabled) and depth-1 or 0)
 end
 self.paint=paint
 b.MouseEnter:Connect(function() hovering=true;paint() end)
 b.MouseLeave:Connect(function() hovering=false;pressed=false;paint() end)
 b.SelectionGained:Connect(function() hovering=true;paint() end)
 b.SelectionLost:Connect(function() hovering=false;paint() end)
 b.MouseButton1Down:Connect(function() pressed=true;paint() end)
 b.MouseButton1Up:Connect(function() pressed=false;paint() end)
 b.Activated:Connect(function() pressed=false;paint();if o.onClick then o.onClick(self) end end)
 function self.set(text,col,textColor,enabled)
  if text then label.Text=text end
  if col then self.color=col end
  if textColor then label.TextColor3=textColor end
  if enabled~=nil then self.enabled=enabled end
  paint()
 end
 return self
end
-- ×: two rounded bars crossed.
function F.cross(parent,color,thick)
 local holder=new('Frame',parent,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.4,.4),ZIndex=z(parent,2)})
 for _,r in ipairs({45,-45}) do
  F.pill(holder,color or C.white,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1.35,0,0,thick or 3),Rotation=r,ZIndex=holder.ZIndex})
 end
 return holder
end
-- A row of n rounded squares (levels, slots). Returns the squares.
function F.squares(parent,n,size,gap,color)
 local out={}
 for i=1,n do
  out[i]=F.block(parent,color or C.stone,{Position=UDim2.fromOffset((i-1)*(size+gap),0),Size=UDim2.fromOffset(size,size)},math.max(3,math.floor(size/4)))
 end
 return out
end
-- Sound on/off: three rounded bars that stand when sound is on and lie
-- down into one line when it is off.
function F.soundMark(parent,color)
 local holder=new('Frame',parent,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(16,14),ZIndex=z(parent,2)})
 local bars={}
 local heights={.55,1,.75}
 for i,h in ipairs(heights) do
  bars[i]=F.pill(holder,color or C.soot,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,(i-1)*6,1,0),Size=UDim2.new(0,4,h,0),ZIndex=holder.ZIndex})
 end
 return function(on)
  for i,b in ipairs(bars) do
   b.Visible=on or i==1
   b.Size=on and UDim2.new(0,4,heights[i],0) or UDim2.new(0,16,0,3)
  end
 end
end
-- Roblox's prompt card becomes a small dark pill: the key on a white chip
-- and one word. Prompts that draw their own look (Style Custom: the gem
-- tether, the pack counter) are left alone.
function F.prompts(player)
 local PPS=game:GetService('ProximityPromptService')
 local function adopt(p)
  if p:IsA('ProximityPrompt') and p.Style==Enum.ProximityPromptStyle.Default then
   p.Style=Enum.ProximityPromptStyle.Custom;p:SetAttribute('FlatPrompt',true)
  end
 end
 for _,d in ipairs(workspace:GetDescendants()) do adopt(d) end
 workspace.DescendantAdded:Connect(adopt)
 local shown={}
 PPS.PromptShown:Connect(function(p,input)
  if not p:GetAttribute('FlatPrompt') or shown[p] then return end
  local anchor=p.Parent
  if not anchor or not (anchor:IsA('BasePart') or anchor:IsA('Attachment')) then return end
  local word=p.ActionText~='' and p.ActionText or 'Use'
  word=word:sub(1,1):upper()..word:sub(2):lower()
  local touch=input==Enum.ProximityPromptInputType.Touch
  local key=input==Enum.ProximityPromptInputType.Gamepad and ((p.GamepadKeyCode.Name:gsub('^Button','')))
   or (p.KeyboardKeyCode.Name)
  local w=(touch and 0 or 34)+16+#word*9+14
  local gui=new('BillboardGui',player:FindFirstChildOfClass('PlayerGui'),{Name='FlatPrompt',Adornee=anchor,AlwaysOnTop=true,LightInfluence=0,
   Size=UDim2.fromOffset(w,40),StudsOffsetWorldSpace=Vector3.new(0,2.4,0),ResetOnSpawn=false,Active=true,ClipsDescendants=false})
  local b=new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=C.coal,BackgroundTransparency=.15,Text='',AutoButtonColor=false})
  F.round(b,'pill')
  if not touch then
   local k=F.block(b,C.white,{AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,5,.5,0),Size=UDim2.fromOffset(30,30),ZIndex=b.ZIndex+2},'pill')
   F.text(k,key,16,C.coal,{FontFace=F.HEAVY,TextXAlignment=Enum.TextXAlignment.Center})
  end
  F.text(b,word,17,C.white,{FontFace=F.HEAVY,Position=UDim2.fromOffset(touch and 14 or 44,0),Size=UDim2.new(1,touch and -28 or -56,1,0),ZIndex=b.ZIndex+2})
  F.pop(b,.25,.8)
  b.Activated:Connect(function() p:InputHoldBegin();task.defer(function() p:InputHoldEnd() end) end)
  shown[p]=gui
 end)
 PPS.PromptHidden:Connect(function(p) local g=shown[p];shown[p]=nil;if g then g:Destroy() end end)
 PPS.PromptTriggered:Connect(function(p)
  local g=shown[p];if not g then return end
  local b=g:FindFirstChildOfClass('TextButton')
  if b then b.BackgroundColor3=C.green;b.BackgroundTransparency=0;task.delay(.15,function() if b.Parent then b.BackgroundColor3=C.coal;b.BackgroundTransparency=.15 end end) end
 end)
end
function F.money(n)
 n=math.floor(tonumber(n) or 0)
 if n>=1e9 then return (string.format('$%.1fB',n/1e9):gsub('%.0B','B')) end
 if n>=1e6 then return (string.format('$%.1fM',n/1e6):gsub('%.0M','M')) end
 if n>=1e5 then return (string.format('$%.0fK',n/1e3)) end
 local r=(tostring(n):reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''));return '$'..r
end
return F
