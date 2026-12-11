-- Flat: the game's one UI language (owner, Nov 25: "UI OVERHAUL ... make all
-- the ui super flat and grid based with barely any text ... based on the
-- textures and shapes of the video, and make sure the grain texture
-- constantly refreshes like in the video ... no stupid prompts or icons for
-- everything"). The reference is a minimalist cube animation
-- (youtube.com/watch?v=EP0BJYhZMDo): warm greys from near-white to a dark
-- taupe, flat squares and bars laid on a grid, no outlines, no rounded
-- corners, and some blocks filled with film grain that changes every frame
-- (since Nov 26 the blocks also carry real mesh gradients: see gradients).
--
-- Everything here is square. Sizes snap to an 8 px unit. Text is Builder
-- Sans, large and rare: a name, a number. (Owner, Nov 25 later: "too much
-- like a sci fi ui. it needs to be more abstract and overall larger ... there
-- should be static elements of ui, not just the bg blur (which should not be
-- static) ... animate in with some of the curves and techniques in the
-- video". So: the grain ("static") lives on the blocks; behind a screen the
-- world is blurred, not grained; screens open the way the film moves:
-- blocks extend like bars, wipes reveal, squares turn in from 45 degrees,
-- all on long, soft exponential ease-outs.)
--
-- Bundled into the client as Shops.Flat (the client script has no local
-- register to spare); TacticalHUD receives it through Interface.flat.
--
-- SOFT (owner, Dec 7, with five pictures: a pale controller-shaped panel
-- covered in blurred neon glows, rainbow rings and thin line drawings; a
-- blue globe ringed by glassy arc sliders and colour dots; isometric
-- outlined cards with frosted gradient blocks and little outlined labels on
-- leader lines; a green-to-yellow-to-pink slab with outlined cards on it;
-- "User Research": big thin numbers over gradient pill bars split by a
-- marker. "here is the vibe of the ui i am going for. work on implementing
-- while keeping elements that make sense, minimal, good vibes, adn still
-- roblox"). What the pictures share, so what the kit now draws:
--  * a pale warm ground and soft colour: the real mesh gradients (kept:
--    they are what the pictures' frosted blocks are), lit softly from
--    above, not a hard rim or a slab's side;
--  * rounded: pills for bars, buttons and chips, soft rounded cards
--    (F.round). The square language of Nov 25 to Dec 6 ends here;
--  * hairlines: a thin near-black line round what is outlined (F.hairline),
--    never a thick ink rim, and filled colour carries no line at all;
--  * calm words: Builder Sans (kept: Roblox's own, close to the pictures'
--    grotesk); big numbers lighter with their unit in grey (F.figure);
--    small words in outlined chips (F.chip), sentence case;
--  * a bar is a gradient pill with a thin marker and a small triangle
--    (F.meter).
-- Kept because they make sense: one colour per meaning (F.VIVID), few
-- words, the blur behind a screen, the core circles, still viewports, a
-- screen's title bar (now a soft pill), the halftone dots (much fainter).
-- "Still roblox": everything stays big enough for a thumb, and words that
-- float on the world keep a thin soft outline so they read on any ground.
-- (Owner on the first look: "i like this. however, the bg shadow is very
-- ugly ... make sure that any important elements are all large. you can
-- have tiny decorative elements, but make sure they are -- tiny". So no
-- glow, halo or shadow sits behind anything, and there are two sizes and
-- nothing between: what you read or press is big (F.SIZE), what decorates
-- is tiny (a marker, a leader line, a dot, a counter).)
local F={}
local RunService=game:GetService('RunService')
F.U=8
F.C={
 bone=Color3.fromRGB(247,246,243),
 paper=Color3.fromRGB(236,234,229),
 stone=Color3.fromRGB(216,213,207),
 taupe=Color3.fromRGB(170,166,160),
 ash=Color3.fromRGB(130,126,121),
 soot=Color3.fromRGB(62,60,58),
 coal=Color3.fromRGB(32,31,31),
 white=Color3.new(1,1,1),
}
local C=F.C
F.MONO=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
F.MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
F.SANS=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
F.SANS_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
-- (Soft: the heavy face is Bold, not ExtraBold; the pictures' words are calm.)
F.HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
F.DISPLAY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
-- Big numbers (the pictures' "83%"): light and large.
F.LIGHT=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Regular)
-- PHONES (owner, Dec 10: "optimize all ui for phone"). A phone on its side
-- is about 840 x 390 with a notch at each end and Roblox's strip across the
-- top: some 750 x 320 to draw a sheet in. The sheets were tall (960 x 640),
-- so they fitted at half size. Two things for every sheet:
-- F.view(gui): the size a centred sheet may fill (the notches taken off
-- both sides), and whether the screen is SHORT, when a sheet lays itself
-- out wide and low instead of shrinking.
F.SHORT=500
local probe
local function notch(): number
 -- (A ScreenGui that keeps to the device's safe area says where it is.)
 if probe==nil then
  probe=false
  local ok,made=pcall(function()
   local me=game:GetService('Players').LocalPlayer
   local pg=me and me:FindFirstChildOfClass('PlayerGui')
   if not pg then return nil end
   local g=Instance.new('ScreenGui');g.Name='SafeProbe';g.ResetOnSpawn=false;g.IgnoreGuiInset=true
   g.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets;g.Parent=pg
   return g
  end)
  if ok and made then probe=made else probe=nil;return 0 end
 end
 if not probe then return 0 end
 local cam=workspace.CurrentCamera
 local full=cam and cam.ViewportSize.X or 0
 local size,at=probe.AbsoluteSize,probe.AbsolutePosition
 if full<2 or size.X<2 then return 0 end
 return math.clamp(math.max(at.X,full-(at.X+size.X)),0,full*.2)
end
function F.view(gui): (Vector2,boolean)
 local v=gui and gui.AbsoluteSize or Vector2.zero
 if v.X<2 then
  local cam=workspace.CurrentCamera
  v=cam and cam.ViewportSize or Vector2.new(1280,720)
 end
 local short=v.Y<F.SHORT and v.X>v.Y
 return Vector2.new(v.X-2*notch(),v.Y),short
end
-- Short at the moment a screen is built (for a sheet whose places are set
-- once: a phone does not become a desk while you play).
function F.short(): boolean
 local cam=workspace.CurrentCamera
 local v=cam and cam.ViewportSize or Vector2.new(1280,720)
 return v.X>2 and v.Y<F.SHORT and v.X>v.Y
end
local TS=game:GetService('TweenService')
-- The film's curve: a long exponential ease-out (fast start, a soft landing).
function F.tween(o,t,props,style,dir)
 local x=TS:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Exponential,dir or Enum.EasingDirection.Out),props);x:Play();return x
end
-- A block extends from one edge like a bar being drawn (axis 'x' or 'y';
-- from 0..1 is the anchor it grows from). Keeps the block's final size.
function F.extend(o,axis,from,t,delay)
 local size,pos,anchor=o.Size,o.Position,o.AnchorPoint
 local a=axis=='x' and Vector2.new(from,anchor.Y) or Vector2.new(anchor.X,from)
 -- Re-anchor without moving: shift the position by the anchor change.
 local d=a-anchor
 o.AnchorPoint=a
 o.Position=pos+UDim2.new(size.X.Scale*d.X,size.X.Offset*d.X,size.Y.Scale*d.Y,size.Y.Offset*d.Y)
 o.Size=axis=='x' and UDim2.new(0,0,size.Y.Scale,size.Y.Offset) or UDim2.new(size.X.Scale,size.X.Offset,0,0)
 task.delay(delay or 0,function() if o.Parent then F.tween(o,t or .55,{Size=size}) end end)
end
-- A wipe: a cover in `color` over the block slides off it (to 'left' or
-- 'right'), revealing it.
function F.wipe(o,color,t,delay,toward)
 local cover=F.new('Frame',o,{Name='Wipe',BackgroundColor3=color or C.bone,Size=UDim2.fromScale(1,1),ZIndex=o.ZIndex+40,
  AnchorPoint=Vector2.new(toward=='left' and 0 or 1,0),Position=UDim2.fromScale(toward=='left' and 0 or 1,0)})
 task.delay(delay or 0,function()
  if not cover.Parent then return end
  F.tween(cover,t or .5,{Size=UDim2.fromScale(0,1)}).Completed:Connect(function() cover:Destroy() end)
 end)
 return cover
end
-- A square turns in from 45 degrees and grows from nothing (the film's
-- opening square).
function F.turnIn(o,t,delay)
 local size=o.Size
 o.Rotation=45;o.Size=UDim2.new(0,0,0,0)
 task.delay(delay or 0,function() if o.Parent then F.tween(o,t or .5,{Rotation=0,Size=size}) end end)
end
-- The world behind a screen goes soft: a camera blur plus a pale veil.
function F.blur(on,t)
 local cam=workspace.CurrentCamera
 if not cam then return end
 local b=cam:FindFirstChild('FlatBlur')
 if not b then b=Instance.new('BlurEffect');b.Name='FlatBlur';b.Size=0;b.Parent=cam end
 F.tween(b,t or .4,{Size=on and 20 or 0})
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

------------------------------------------------------------------ soft
F.LINE=1.5 -- a hairline
F.MUTED=Color3.fromRGB(97,93,104) -- the grey of a unit or a second line
F.GLASS=Color3.fromRGB(250,249,247) -- a pale chip or card over the world
-- The soft dot (tools/soft_dot.py): white in every pixel, solid to 45% of
-- its radius, then a smooth fade. Nine-sliced it is a blurred rounded shape.
F.SOFT_DOT='rbxassetid://76952181097321'
-- Corner radius: 'pill' (or nil) rounds the ends fully; a number is px.
-- The layers drawn inside a surface (its mesh, light, dots) carry the
-- attribute Fill and round with it.
function F.round(o,r)
 if not o then return nil end
 local c=o:FindFirstChild('Round') or new('UICorner',o,{Name='Round'})
 c.CornerRadius=(r==nil or r=='pill') and UDim.new(1,0) or UDim.new(0,r)
 for _,ch in ipairs(o:GetChildren()) do
  if ch:GetAttribute('Fill') then
   local cc=ch:FindFirstChild('Round') or new('UICorner',ch,{Name='Round'});cc.CornerRadius=c.CornerRadius
  end
 end
 return c
end
-- A surface's own radius for its size: a long low thing is a pill, a
-- squarer one a soft rounded block (about a quarter of its short side).
function F.radiusFor(w,h)
 if w<=0 or h<=0 then return 12 end
 if w/h>=1.8 and h<=96 then return 'pill' end
 return math.clamp(math.floor(math.min(w,h)*.26+.5),8,28)
end
local function offsetSize(o)
 if not o:IsA('GuiObject') then return 0,0 end
 local s=o.Size
 return s.X.Scale==0 and s.X.Offset or 0,s.Y.Scale==0 and s.Y.Offset or 0
end
-- A layer that fills `parent` takes its corner.
local function fillCorner(layer,parent)
 layer:SetAttribute('Fill',true)
 local pc=parent and parent:FindFirstChildOfClass('UICorner')
 if pc then new('UICorner',layer,{Name='Round',CornerRadius=pc.CornerRadius}) end
 return layer
end
F.fillCorner=fillCorner
-- A thin near-black line round a box (not its words): drawn on the box's
-- border, round joins.
function F.hairline(o,thick,color,alpha)
 local s=o:FindFirstChild('Hairline') or new('UIStroke',o,{Name='Hairline'})
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.LineJoinMode=Enum.LineJoinMode.Round
 s.Color=color or F.INK;s.Thickness=thick or F.LINE;s.Transparency=alpha or 0
 return s
end
-- Ink or white, whichever reads on `c`.
function F.onColor(c)
 return (c.R*.3+c.G*.59+c.B*.11)>.62 and F.INK or C.white
end
-- Two sizes (owner, Dec 7): the words and numbers you read or press are
-- big; decoration is tiny. Text px.
F.SIZE={title=40,head=30,big=26,body=22,chip=20,tiny=11}
-- A small label in a pill (the pictures' "Goal", "1:03-1:25", "3 Section"):
-- pale with a hairline and near-black words, or o.color for a solid chip
-- with words that read on it. Sizes itself to its words. o: {size (text
-- px: F.SIZE.chip for words that matter, F.SIZE.tiny for a decorative
-- tag), color, textColor, font, line (hairline px)}.
function F.chip(parent,text,o)
 o=o or {}
 local size=o.size or F.SIZE.chip
 -- (Owner, Dec 7 later: "less padding and stupid extra room. make it more
 -- transparent, and no borders on text pills. a little less rounding".)
 local c=new('TextLabel',parent,{Name='Chip',AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,math.floor(size*1.4+.5)),BackgroundColor3=o.color or F.TAG_GLASS,
  BackgroundTransparency=o.color and 0 or F.TAG_ALPHA,Text=text or '',TextSize=size,FontFace=o.font or F.SANS,TextColor3=o.textColor or (o.color and F.onColor(o.color)) or F.INK,
  TextXAlignment=Enum.TextXAlignment.Center,ZIndex=z(parent)})
 local pad=F.tagPad(size)
 new('UIPadding',c,{PaddingLeft=UDim.new(0,pad),PaddingRight=UDim.new(0,pad)})
 F.round(c,F.tagRadius(size))
 if o.line then F.hairline(c,o.line) end
 return c
end
-- Tags (owner, Dec 7 later): words on the world sit on a small see-through
-- glass tag that hugs them: no border, a small corner, little padding.
F.TAG_GLASS=Color3.fromRGB(250,249,247)
F.TAG_ALPHA=.42
-- Words on a tag are dark; a colour that means something is a deeper shade
-- of it, so it still reads on the glass.
F.TAG_INK={ink=Color3.fromRGB(30,29,34),gold=Color3.fromRGB(160,104,0),go=Color3.fromRGB(22,132,66),
 strain=Color3.fromRGB(196,44,44),grey=Color3.fromRGB(118,114,110)}
function F.tagPad(size) return math.max(4,math.floor(size*.22+.5)) end
function F.tagRadius(size) return math.clamp(math.floor(size*.22+.5),4,7) end
-- A big number with its unit in grey, a little smaller (rich text).
function F.figure(value,unit,size)
 if not unit or unit=='' then return tostring(value) end
 return string.format('%s<font color="#8C8883" size="%d">%s</font>',tostring(value),math.floor((size or 40)*.62+.5),unit)
end
-- A gradient pill bar (the pictures' research bars): the whole run of
-- colours pale behind, the part done solid, a small gap, and a thin marker
-- with a triangle over it where it stands. o: {colors, height, marker
-- (false for none), gap}. Returns {root, done, rest, marker, set(t)}.
local function sampleSeq(colors,t)
 local n=#colors
 if n==1 then return colors[1] end
 local f=1+math.clamp(t,0,1)*(n-1)
 local i=math.min(n-1,math.floor(f))
 return colors[i]:Lerp(colors[i+1],f-i)
end
F.sample=sampleSeq
local function span(colors,a,b)
 local keys={}
 for k=0,4 do keys[k+1]=ColorSequenceKeypoint.new(k/4,sampleSeq(colors,a+(b-a)*k/4)) end
 return ColorSequence.new(keys)
end
function F.meter(parent,props,o)
 o=o or {}
 local h=o.height or 20
 local root=new('Frame',parent,{Name='Meter',BackgroundTransparency=1,Size=UDim2.fromOffset(240,h),ZIndex=z(parent)})
 for k,v in pairs(props or {}) do root[k]=v end
 local self={root=root,colors=o.colors or {F.VIVID.go,F.VIVID.cash},t=0}
 local gap=o.gap or 3
 local function pill(name,zz)
  local f=new('Frame',root,{Name=name,BackgroundColor3=C.white,ZIndex=root.ZIndex+zz,Active=false})
  F.round(f,'pill')
  return f,new('UIGradient',f,{Name='Linear'})
 end
 local rest,rg=pill('Rest',0)
 rest.BackgroundTransparency=o.restAlpha or .55
 local done,dg=pill('Done',1)
 local marker=new('Frame',root,{Name='Marker',BackgroundColor3=F.INK,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.new(0,2,1,6),ZIndex=root.ZIndex+3,Active=false,
  Visible=o.marker~=false})
 F.round(marker,'pill')
 local tri=new('Frame',marker,{Name='Point',BackgroundColor3=F.INK,AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,0,-2),Size=UDim2.fromOffset(5,5),
  Rotation=45,ZIndex=root.ZIndex+3,Active=false})
 new('UICorner',tri,{CornerRadius=UDim.new(0,1)})
 self.done,self.rest,self.marker=done,rest,marker
 function self.set(t,colors)
  t=math.clamp(tonumber(t) or 0,0,1)
  if colors then self.colors=colors end
  self.t=t
  local g=(t>0 and t<1) and gap or 0
  done.Visible=t>0;rest.Visible=t<1
  done.Position=UDim2.fromScale(0,0);done.Size=UDim2.new(t,-g/2,1,0)
  rest.Position=UDim2.new(t,g/2,0,0);rest.Size=UDim2.new(1-t,-g/2,1,0)
  dg.Color=span(self.colors,0,math.max(t,.02));rg.Color=span(self.colors,t,1)
  marker.Position=UDim2.new(t,0,.5,0)
  marker.Visible=o.marker~=false and t>0
 end
 self.set(o.value or 0)
 return self
end

-- A flat block: one colour, square, nothing else.
function F.block(parent,color,props)
 local f=new('Frame',parent,{BackgroundColor3=color or C.bone,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do f[k]=v end
 return f
end
-- Mono text. bold for numbers that matter.
function F.text(parent,text,size,color,props)
 local t=new('TextLabel',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text=text or '',TextSize=size or 14,
  FontFace=F.MONO,TextColor3=color or C.soot,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do t[k]=v end
 return t
end

------------------------------------------------------------------ grain
-- One 256 px tile of per-pixel grey noise, painted once into an
-- EditableImage. Every grain surface is a clipped window onto it that
-- jumps to a random spot 24 times a second, so the grain never holds still
-- (the reference's grain is new on every frame). If the image cannot be
-- made, Roblox's own 32 px noise tile stands in.
local SIZE=256
local FALLBACK='rbxasset://textures/noise.dds'
local source=nil
local function grainSource()
 if source~=nil then return source end
 source=false
 local ok,img=pcall(function()
  local image=assert(game:GetService('AssetService'):CreateEditableImage({Size=Vector2.new(SIZE,SIZE)}))
  local buf=buffer.create(SIZE*SIZE*4)
  local rng=Random.new(1117)
  for i=0,SIZE*SIZE-1 do
   local v=rng:NextInteger(0,255)
   buffer.writeu32(buf,i*4,v+v*256+v*65536+0xFF000000)
  end
  image:WritePixelsBuffer(Vector2.zero,Vector2.new(SIZE,SIZE),buf)
  return image
 end)
 if ok and img then F.grainImage=img;source=Content.fromObject(img) end
 return source
end
local live=setmetatable({},{__mode='k'})
F.live=live
-- alpha: how much grain shows (0 none, 1 pure noise). Returns the clip frame
-- and the noise image (set img.ImageTransparency to fade it).
-- (Owner, Dec 3: "remove all the grain texture". Nothing draws it now: the
-- two objects are still returned, hidden, for the callers that fade them.)
function F.grain(parent,alpha,zindex)
 local zz=zindex or z(parent)
 if true then
  local clip=new('Frame',parent,{Name='Grain',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=zz,Active=false,Visible=false})
  return clip,new('ImageLabel',clip,{Name='Noise',BackgroundTransparency=1,ImageTransparency=1,Active=false,Visible=false})
 end
 local clip=new('Frame',parent,{Name='Grain',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ClipsDescendants=true,ZIndex=zz,Active=false})
 local img=new('ImageLabel',clip,{Name='Noise',BackgroundTransparency=1,ScaleType=Enum.ScaleType.Tile,ZIndex=zz,Active=false,
  ImageTransparency=1-(alpha or .2),ResampleMode=Enum.ResamplerMode.Pixelated})
 local src=grainSource()
 local tile=src and SIZE or 32
 if src then img.ImageContent=src else img.Image=FALLBACK end
 img.TileSize=UDim2.fromOffset(tile,tile);img.Size=UDim2.new(1,tile,1,tile)
 img:SetAttribute('GrainTile',tile)
 live[img]=true
 return clip,img
end
-- A solid block filled with grain: the reference's textured bars.
function F.grainBlock(parent,color,alpha,props)
 local b=F.block(parent,color or C.taupe,props)
 F.grain(b,alpha or .45)
 return b
end
local acc=0
RunService.RenderStepped:Connect(function(dt)
 acc+=dt
 if acc<1/24 then return end
 acc=0
 for img in pairs(live) do
  if img.Parent then
   local tile=img:GetAttribute('GrainTile') or SIZE
   img.Position=UDim2.fromOffset(-math.random(0,tile-1),-math.random(0,tile-1))
  end
 end
end)

------------------------------------------------------------------ gradients
-- Gradients (owner, Nov 26: "lets get some gradients going too! ... start
-- adding gradients to the ui everywhere! ui that needs to change can use
-- linear gradients sparingly. however, most gradients should be mesh
-- gradients from either free images or made using online tools. NO FAKE MESH
-- GRADIENTS WITH CIRCLES. ONLY REAL MESH GRADIENTS. this will overhaul the
-- design language of the game").
-- Every surface gradient is a real mesh gradient: an image drawn by SwiftUI's
-- MeshGradient (a grid of colour points joined by Bezier patches, the same
-- construction as Illustrator's gradient mesh) in tools/mesh_gradients.swift,
-- uploaded to Roblox (assets/mesh/ids.json). Each surface shows its own
-- window onto the image, and that window drifts very slowly, so the colour
-- is alive the way the grain is. Linear gradients (F.linear) are only for
-- things that change: bars and the bag filling.
--  paper: cream, peach, blush, lilac (light panels, dark text)
--  dusk: plum, indigo, wine, deep teal (dark panels, light text)
--  ore: the ground's pastel rainbow (the loading screen, rich moments)
--  mint: ready and buy; gold: cash; aurora: weather and night; ember: full, close
F.MESH={
 paper='rbxassetid://138284908337416',dusk='rbxassetid://74788585590391',ore='rbxassetid://125761053573239',
 mint='rbxassetid://87302004314596',gold='rbxassetid://79960975963589',aurora='rbxassetid://123181450573057',
 ember='rbxassetid://121213035511209',
}
-- The flat colour each mesh averages to: a block's own background under the
-- image, so it reads right before the image has loaded.
F.MESH_BASE={
 paper=Color3.fromRGB(248,234,230),dusk=Color3.fromRGB(64,52,86),ore=Color3.fromRGB(214,190,210),
 mint=Color3.fromRGB(150,218,196),gold=Color3.fromRGB(255,196,110),aurora=Color3.fromRGB(70,100,150),
 ember=Color3.fromRGB(240,112,118),
}
-- Text that sits on each.
F.ON_MESH={paper=Color3.fromRGB(78,62,70),dusk=Color3.fromRGB(250,242,240),ore=Color3.fromRGB(70,56,72),
 mint=Color3.fromRGB(30,70,62),gold=Color3.fromRGB(86,52,34),aurora=Color3.fromRGB(246,244,255),ember=Color3.fromRGB(255,246,244)}
local drifting=setmetatable({},{__mode='k'})
local meshSerial=0
-- A mesh gradient filling `parent` (under its children). Returns the
-- ImageLabel. props may set Position/Size (for a padded parent), ZIndex,
-- ImageTransparency; o.still stops the drift.
function F.mesh(parent,name,props,still)
 local id=F.MESH[name] or F.MESH.paper
 meshSerial+=1
 local img=new('ImageLabel',parent,{Name='Mesh',BackgroundTransparency=1,Image=id,Size=UDim2.fromScale(1,1),
  ScaleType=Enum.ScaleType.Crop,ImageRectSize=Vector2.new(340,340),ZIndex=parent:IsA('GuiObject') and parent.ZIndex or 1,Active=false})
 for k,v in pairs(props or {}) do img[k]=v end
 -- (Soft: it rounds with its surface.)
 if not (props and props.Position) then fillCorner(img,parent) end
 if parent:IsA('GuiObject') and F.MESH_BASE[name] and parent.BackgroundTransparency<1 then parent.BackgroundColor3=F.MESH_BASE[name] end
 -- A window of its own onto the image, drifting on a slow loop.
 local seed=(meshSerial*2.399)%(math.pi*2)
 img.ImageRectOffset=Vector2.new(86+80*math.sin(seed),86+80*math.cos(seed*1.3))
 if not still then drifting[img]=seed end
 img:SetAttribute('Mesh',name)
 return img
end
-- Swap a mesh surface to another palette (a button turning ready).
function F.setMesh(img,name)
 if not img or img:GetAttribute('Mesh')==name then return end
 img.Image=F.MESH[name] or img.Image;img:SetAttribute('Mesh',name)
 local parent=img.Parent
 if parent and parent:IsA('GuiObject') and F.MESH_BASE[name] then parent.BackgroundColor3=F.MESH_BASE[name] end
end
-- A block with a mesh gradient on it.
function F.meshBlock(parent,name,props)
 local b=F.block(parent,F.MESH_BASE[name] or C.bone,props)
 F.mesh(b,name)
 return b
end
-- A linear gradient over a changing element (a bar, the bag): colours left
-- to right (or along `rotation`).
function F.linear(o,colors,rotation)
 local g=o:FindFirstChild('Linear')
 if not g then g=new('UIGradient',o,{Name='Linear'}) end
 local keys={}
 for i,c in ipairs(colors) do keys[i]=ColorSequenceKeypoint.new((i-1)/math.max(1,#colors-1),c) end
 g.Color=ColorSequence.new(keys);g.Rotation=rotation or 0
 return g
end
-- The pastel spectrum the bag and the bars fill with (the ground's hues).
F.SPECTRUM={Color3.fromRGB(255,170,150),Color3.fromRGB(255,206,140),Color3.fromRGB(240,232,150),Color3.fromRGB(160,226,176),
 Color3.fromRGB(140,206,236),Color3.fromRGB(176,170,244),Color3.fromRGB(232,164,224)}
function F.spectrum(t)
 local n=#F.SPECTRUM
 local f=1+math.clamp(t,0,1)*(n-1)
 local i=math.min(n-1,math.floor(f))
 return F.SPECTRUM[i]:Lerp(F.SPECTRUM[i+1],f-i)
end
------------------------------------------------------------------ vivid
-- Vivid (owner, Nov 28: "research fisch, fish it, steal an egg, throw food
-- for animals ... notice how colorful everything is ... there are too many
-- redundant colors and containers. it needs to be more vibrant, and less
-- slop"; docs/LUCK_UI_RESEARCH.md). What the chart games do: no box behind a
-- moment. Words float on the world in a heavy face with a dark outline, each
-- line its own colour meaning one thing; a block is only something you press
-- or a cell that holds something, and then it is one strong colour.
-- (Soft, Dec 7: a neutral near-black, the pictures' line colour.)
F.INK=Color3.fromRGB(30,29,34) -- hairlines, and the outline under floating words
F.VIVID={
 go=Color3.fromRGB(74,222,128), -- ready, pull, progress
 cash=Color3.fromRGB(255,204,64), -- money
 luck=Color3.fromRGB(255,186,56), -- a lucky roll, guidance
 strain=Color3.fromRGB(255,92,84), -- slipping, full
 sky=Color3.fromRGB(88,140,255),
 white=Color3.new(1,1,1),
}
-- The outline under a floating word. (Soft: thinner and a little see-
-- through, round joins; thick is the old ink weight, drawn at about 0.7.)
function F.outline(o,thick,color)
 local s=o:FindFirstChild('Ink') or new('UIStroke',o,{Name='Ink'})
 s.Color=color or F.INK;s.Thickness=math.max(1.25,(thick or 2)*.7);s.LineJoinMode=Enum.LineJoinMode.Round
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual;s.Transparency=.12
 return s
end
-- A floating word: bold, centred, a thin soft outline, no box.
function F.label(parent,text,size,color,props)
 size=size or 20
 local t=new('TextLabel',parent,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text=text or '',TextSize=size,FontFace=F.HEAVY,
  TextColor3=color or C.white,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do t[k]=v end
 F.outline(t,math.max(2,math.floor(size/11+.5)))
 return t
end
local rainbows=setmetatable({},{__mode='k'})
-- A big word lit from above: white at the top into `color` (a linear
-- gradient on words that come and go).
function F.shine(label,color)
 local g=label:FindFirstChild('Shine') or new('UIGradient',label,{Name='Shine'})
 rainbows[g]=nil;g.Rotation=90;g.Enabled=true
 g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.new(1,1,1):Lerp(color,.2)),ColorSequenceKeypoint.new(.45,color:Lerp(Color3.new(1,1,1),.12)),
  ColorSequenceKeypoint.new(1,color)})
 return g
end
-- The rarest words run a rainbow that turns slowly.
F.RAINBOW=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,92,120)),ColorSequenceKeypoint.new(.2,Color3.fromRGB(255,190,64)),
 ColorSequenceKeypoint.new(.4,Color3.fromRGB(250,246,96)),ColorSequenceKeypoint.new(.6,Color3.fromRGB(96,236,140)),
 ColorSequenceKeypoint.new(.8,Color3.fromRGB(96,170,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(206,112,255))})
function F.rainbow(label,on)
 local g=label:FindFirstChild('Shine') or new('UIGradient',label,{Name='Shine'})
 if on==false then rainbows[g]=nil;return g end
 g.Color=F.RAINBOW;g.Enabled=true;rainbows[g]=true
 return g
end
-- Put a word that floats on the world onto a tag (owner, Dec 7 later): its
-- outline and shine go, it turns dark, and a small see-through glass tag
-- hugs its words. The label keeps its own place and size, so code that
-- moves or recolours it each frame still works; the tag follows (it is a
-- sibling just under it, measured from the words). A label in a list
-- layout, or one that sizes itself, becomes its own tag instead.
-- o: {color (its words; false keeps them), tint (a meaning colour mixed
-- into the glass), alpha}. Returns the tag.
local TextService=game:GetService('TextService')
local function enumFont(face)
 local w=face.Weight.Value
 if string.find(face.Family,'BuilderSans') then
  return w<=400 and Enum.Font.BuilderSans or w<=500 and Enum.Font.BuilderSansMedium or w<=700 and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansExtraBold
 end
 return Enum.Font.BuilderSansBold
end
local measured,measuredN={},0
local function measure(text,size,face,width)
 local key=text..'|'..size..'|'..face.Family..face.Weight.Name..'|'..(width or 0)
 local m=measured[key]
 if not m then
  m=TextService:GetTextSize(text,size,enumFont(face),Vector2.new(width or 4000,4000))
  if measuredN>4000 then measured,measuredN={},0 end
  measured[key]=m;measuredN+=1
 end
 return m
end
local TAG_PROPS={Text=true,ContentText=true,TextSize=true,FontFace=true,Position=true,Size=true,AnchorPoint=true,Visible=true,
 TextTransparency=true,TextXAlignment=true,TextYAlignment=true,ZIndex=true,TextWrapped=true}
function F.tag(label,o)
 o=o or {}
 for _,c in ipairs(label:GetChildren()) do
  if c:IsA('UIStroke') and c.ApplyStrokeMode==Enum.ApplyStrokeMode.Contextual then c:Destroy()
  elseif c:IsA('UIGradient') and c.Name=='Shine' then rainbows[c]=nil;c:Destroy() end
 end
 label.TextStrokeTransparency=1
 if o.color~=false then label.TextColor3=o.color or F.INK end
 local size=label.TextSize
 local padX,padY=F.tagPad(size),math.max(1,math.floor(size*.05+.5))
 local alpha=o.alpha or F.TAG_ALPHA
 local glass=o.tint and F.TAG_GLASS:Lerp(o.tint,.32) or F.TAG_GLASS
 local parent=label.Parent
 local laid=parent and (parent:FindFirstChildWhichIsA('UIListLayout') or parent:FindFirstChildWhichIsA('UIGridLayout'))
 if laid or label.AutomaticSize~=Enum.AutomaticSize.None then
  label.BackgroundColor3=glass;label.BackgroundTransparency=alpha;label.BorderSizePixel=0
  F.round(label,F.tagRadius(size))
  local pad=label:FindFirstChildOfClass('UIPadding') or new('UIPadding',label,{})
  pad.PaddingLeft=UDim.new(0,padX);pad.PaddingRight=UDim.new(0,padX);pad.PaddingTop=UDim.new(0,padY);pad.PaddingBottom=UDim.new(0,padY)
  label.AutomaticSize=Enum.AutomaticSize.XY;label.Size=UDim2.fromOffset(0,0)
  return label
 end
 local tag=new('Frame',parent,{Name=label.Name..'Tag',BackgroundColor3=glass,BackgroundTransparency=alpha,BorderSizePixel=0,Active=false,Visible=false})
 F.round(tag,F.tagRadius(size))
 local scale=nil
 local function update()
  if not tag.Parent then return end
  local text=label.ContentText
  if not label.Visible or text=='' then tag.Visible=false;return end
  local P,S,A=label.Position,label.Size,label.AnchorPoint
  local wrap=label.TextWrapped and S.X.Scale==0 and S.X.Offset>0 and S.X.Offset or nil
  local m=measure(text,label.TextSize,label.FontFace,wrap)
  local w,h=m.X,m.Y
  if S.X.Scale==0 and S.X.Offset>0 then w=math.min(w,S.X.Offset) end
  local pl,pr,pt,pb=0,0,0,0
  local up=label:FindFirstChildOfClass('UIPadding')
  if up then pl,pr,pt,pb=up.PaddingLeft.Offset,up.PaddingRight.Offset,up.PaddingTop.Offset,up.PaddingBottom.Offset end
  local kx=label.TextXAlignment==Enum.TextXAlignment.Left and 0 or label.TextXAlignment==Enum.TextXAlignment.Right and 1 or .5
  local ky=label.TextYAlignment==Enum.TextYAlignment.Top and 0 or label.TextYAlignment==Enum.TextYAlignment.Bottom and 1 or .5
  local xs=P.X.Scale-A.X*S.X.Scale+kx*S.X.Scale
  local xo=P.X.Offset-A.X*S.X.Offset+kx*S.X.Offset-kx*w+(1-kx)*pl-kx*pr
  local ys=P.Y.Scale-A.Y*S.Y.Scale+ky*S.Y.Scale
  local yo=P.Y.Offset-A.Y*S.Y.Offset+ky*S.Y.Offset-ky*h+(1-ky)*pt-ky*pb
  tag.Position=UDim2.new(xs,math.floor(xo-padX+.5),ys,math.floor(yo-padY+.5))
  tag.Size=UDim2.fromOffset(math.ceil(w+padX*2),math.ceil(h+padY*2))
  tag.ZIndex=label.ZIndex-1
  tag.BackgroundTransparency=1-(1-alpha)*(1-label.TextTransparency)
  tag.Visible=true
 end
 -- (A bounce on the words, a UIScale, bounces the tag with them.)
 local function follow(child)
  if child:IsA('UIScale') then
   scale=scale or new('UIScale',tag,{})
   scale.Scale=child.Scale
   child:GetPropertyChangedSignal('Scale'):Connect(function() if scale then scale.Scale=child.Scale end end)
  end
 end
 for _,c in ipairs(label:GetChildren()) do follow(c) end
 label.ChildAdded:Connect(follow)
 if label.ZIndex<=1 then label.ZIndex=2 end
 label.Changed:Connect(function(prop) if TAG_PROPS[prop] then update() end end)
 label.AncestryChanged:Connect(function(child)
  if child==label then
   if label.Parent then tag.Parent=label.Parent;update() else tag:Destroy() end
  end
 end)
 label.Destroying:Connect(function() tag:Destroy() end)
 update()
 return tag
end
-- A tag that is its own glass (F.tag on a grown label) sized to its words
-- wrapped at `width`, measured in its real font, again whenever its text
-- changes. (Playtest, Dec 9: the engine's AutomaticSize wrapped a rock's
-- line at 139 or 159 px whatever room it had.)
function F.fitTag(label,width)
 label.AutomaticSize=Enum.AutomaticSize.None
 local serial=0
 local function fit()
  serial+=1
  local mine,text=serial,label.Text
  if text=='' then label.Size=UDim2.fromOffset(0,0);return end
  task.spawn(function()
   local q=Instance.new('GetTextBoundsParams')
   q.Text=text;q.Font=label.FontFace;q.Size=label.TextSize;q.Width=width;q.RichText=label.RichText
   local ok,b=pcall(function() return TextService:GetTextBoundsAsync(q) end)
   if not ok or mine~=serial then return end
   local pad=label:FindFirstChildOfClass('UIPadding')
   local px=pad and pad.PaddingLeft.Offset+pad.PaddingRight.Offset or 0
   local py=pad and pad.PaddingTop.Offset+pad.PaddingBottom.Offset or 0
   label.Size=UDim2.fromOffset(math.ceil(b.X)+px+2,math.ceil(b.Y)+py)
  end)
 end
 label:GetPropertyChangedSignal('Text'):Connect(fit)
 fit()
 return label
end
-- A vivid surface: the paper mesh gradient multiplied into `color`, so a
-- strong colour still has the mesh's soft shifts in it.
function F.vivid(parent,color,still)
 local img=F.mesh(parent,'paper',{ImageColor3=color},still)
 img:SetAttribute('Vivid',true)
 if parent:IsA('GuiObject') then parent.BackgroundColor3=color end
 return img
end
------------------------------------------------------------------ depth
-- Depth (owner, Dec 4: "ui redesign. look at the before and after. the main
-- thing is the texture behind the buttons. make it applicable to the ui. for
-- example the settings button bg has gears ... not every button needs this
-- treatment ... secondary buttons or sections dont have the bg"; of the
-- lines: "they are not a pattern. there are a few and variable width. they
-- are reflections"; "it has a LOT to give it good depth and you need them
-- ALL"; "one of the layeres should be a sort of glow that wraps the inside";
-- then: "make sure that the shines are wider, more subtle and fill more of
-- it. fix the clipping issues, make the patterns more zoomed out and more
-- subtle. figure out how the exemplar captures the 3d look versus ours
-- looking flat ... then apply everywhere").
-- Why the exemplar reads as 3D and the first pass read flat:
--  1. it is lit: its face runs from a light tint of its own colour at the
--     top to a deeper shade at the bottom (ours was even, with a grey film);
--  2. it has a side: a solid darker band of its own hue along the bottom,
--     under a dark step line, like the edge of a slab (ours was a thin grey
--     film over the face);
--  3. its light is coloured: the glow, rim and texture are lighter tints of
--     the face, not white, so nothing turns grey or chalky;
--  4. its texture is a real halftone: diamonds large at the ends shrinking
--     to nothing, not a pattern faded by opacity;
--  5. its words are 3D too: white, a thick ink outline and an ink drop under
--     them (ours were flat words on a flat face);
--  6. the ink outline wraps everything, and nothing hangs outside it to be
--     cut off by a panel (ours stroked outside the button, so a panel that
--     clips lost it at its edges).
-- So a main surface is, bottom to top and all inside its own bounds: its
-- colour (the mesh), shade (deeper at the bottom), light (a tint at the
-- top), its texture, the reflections (a few wide soft streaks cropped to
-- fill it), the inner glow, a tinted rim, the side band, the ink outline.
--  halftone: the ends of a button; gears, cubes: what a screen is about,
--  small, packed and faint, on its title bar
-- Only the main thing wears it: a screen's title bar and the buttons that
-- act, and the keys of the prompts. Small buttons, close, cells, rows and
-- sections stay plain. Images from tools/ui_patterns.swift
-- (assets/pattern/ids.json). (Dec 7: the slab, the streaks and the ink rim
-- gave way to the soft stack below; who wears it is unchanged.)
F.PATTERN={shine='rbxassetid://123263333609602',glow='rbxassetid://127027823749311',halftone='rbxassetid://106964958644509',
 gears='rbxassetid://103349532724993',cubes='rbxassetid://123745295139277'}
F.PATTERN_TILE={gears=72,cubes=72}
local BLACK=Color3.new(0,0,0)
-- One tiled texture filling `parent`. Returns the ImageLabel (nil for an
-- unknown name). props may set ImageTransparency, ImageColor3, TileSize.
function F.pattern(parent,name,props)
 local id=F.PATTERN[name]
 if not id then return nil end
 local tile=F.PATTERN_TILE[name] or 72
 local img=new('ImageLabel',parent,{Name='Pattern',BackgroundTransparency=1,Image=id,Size=UDim2.fromScale(1,1),ScaleType=Enum.ScaleType.Tile,
  TileSize=UDim2.fromOffset(tile,tile),ImageTransparency=.9,ZIndex=parent:IsA('GuiObject') and parent.ZIndex or 1,Active=false})
 for k,v in pairs(props or {}) do img[k]=v end
 return img
end
local function fall(o,top,bottom)
 return new('UIGradient',o,{Rotation=90,Transparency=NumberSequence.new(top,bottom)})
end
-- (Soft, Dec 7.) The stack is now what the pictures do to a coloured
-- thing: it is lit softly from above and a little deeper at its foot (a
-- volume, not a slab), it may carry a faint halftone at its ends (Dec 6's
-- dots, kept quiet), and a soft sheen lies across its top. No side band,
-- no streaks, no ink rim (filled colour has no line), and nothing behind
-- it. Every layer rounds with the surface (the surface
-- gets its own radius if it has none). o: {pattern ('halftone' default,
-- 'gears', 'cubes', false), tone ('dark'), color, tile, dots, radius,
-- line (a hairline, px, for a surface that wants an edge)}. outline and
-- side are the old stack's and are ignored. Returns the holder; hide it to
-- lay the surface flat again.
function F.depth(parent,o)
 o=o or {}
 local zz=parent:IsA('GuiObject') and parent.ZIndex or 1
 local old=parent:FindFirstChild('Depth');if old then old:Destroy() end
 local oldInk=parent:FindFirstChild('DepthInk');if oldInk then oldInk:Destroy() end
 local base=o.color or (parent:IsA('GuiObject') and parent.BackgroundColor3) or C.paper
 local dark=o.tone=='dark' or (base.R*.3+base.G*.59+base.B*.11)<.3
 local tint=base:Lerp(C.white,dark and .3 or .55)
 local w,h=offsetSize(parent)
 if not parent:FindFirstChildOfClass('UICorner') and parent:IsA('GuiObject') then F.round(parent,o.radius or F.radiusFor(w,h)) end
 if w<=0 then w=480 end
 if h<=0 then h=48 end
 local hold=new('Frame',parent,{Name='Depth',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=zz,Active=false})
 local function layer(name,props)
  local f=new('Frame',hold,{Name=name,BorderSizePixel=0,ZIndex=zz,Active=false})
  for k,v in pairs(props) do f[k]=v end
  return fillCorner(f,parent)
 end
 -- 1. A volume: deeper toward the foot, its own light tint on the top.
 fall(layer('Shade',{BackgroundColor3=BLACK,Size=UDim2.fromScale(1,1)}),1,dark and .78 or .88)
 -- Keep the whole capsule's radius. A half-height layer rounds to
 -- half the radius and leaves two pale ears above the button.
 local light=layer('Light',{BackgroundColor3=tint,Size=UDim2.fromScale(1,1)})
 new('UIGradient',light,{Rotation=90,Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,dark and .72 or .4),NumberSequenceKeypoint.new(.6,1),NumberSequenceKeypoint.new(1,1)})})
 -- 2. The dots, quiet, in from the ends (owner, Dec 6; Dec 7 kept them faint).
 local name=o.pattern==nil and 'halftone' or o.pattern
 if name=='halftone' then
  local tile=o.tile or math.clamp(math.min(h*2.4,w),80,150)
  local pw=math.min(tile,math.floor(w/2))
  for k,side in ipairs({0,1}) do
   fillCorner(new('ImageLabel',hold,{Name='Halftone',BackgroundTransparency=1,Image=F.PATTERN.halftone,ScaleType=Enum.ScaleType.Tile,
    TileSize=UDim2.fromOffset(tile,tile),AnchorPoint=Vector2.new(side,0),Position=UDim2.fromScale(side,0),Size=UDim2.new(0,pw,1,0),
    Rotation=k==2 and 180 or 0,ImageColor3=tint,ImageTransparency=math.max(o.dots or 0,dark and .86 or .78),ZIndex=zz,Active=false}),parent)
  end
 elseif name then
  fillCorner(F.pattern(hold,name,{ZIndex=zz,ImageColor3=tint,ImageTransparency=dark and .9 or .86}),parent)
 end
 -- 3. A soft sheen over the top, like light on a rounded glass.
 local sheen=layer('Sheen',{BackgroundColor3=C.white,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,math.max(2,math.floor(h*.08))),
  Size=UDim2.new(1,-math.min(math.floor(w*.65),math.floor(h*.84)),0,math.max(4,math.floor(h*.3)))})
 sheen.BackgroundTransparency=0
 fall(sheen,dark and .84 or .7,1)
 if o.line then F.hairline(parent,o.line) end
 return hold
end
-- A screen's title bar (owner, Dec 6: "the main thing needs a bar"): soft
-- since Dec 7, a pill of one strong colour (its mesh, the soft stack and
-- faint dots), nothing behind it. set(color) repaints it.
-- o: more options for F.depth. Its words: F.barText.
function F.bar(parent,color,props,o)
 -- (Dec 11, owner of every screen after the confirm card: "UI is still
 -- horrible"; seen on a phone, each screen was loose pieces on a blur under
 -- a coloured dotted bar. A screen is now one pale card, F.sheet, and its
 -- name is plain ink words at the card's top: the bar has no fill.)
 local bar=new('Frame',parent,{Name='Bar',BackgroundTransparency=1,ZIndex=z(parent)})
 for k,v in pairs(props or {}) do bar[k]=v end
 bar.BackgroundTransparency=1
 if not (o and o.sheet==false) and parent:IsA('GuiObject') then F.sheet(parent) end
 local self={root=bar,color=color}
 function self.set(c) self.color=c end
 return self
end
-- The one pale card a screen stands on (the confirm card's own paper and
-- corner). It lies behind everything in `panel` and reaches `pad` px past
-- it on every side; a screen's fit allows for that (F.SHEET_PAD).
F.SHEET=Color3.fromRGB(246,242,236)
F.CELL=Color3.fromRGB(230,227,225) -- a cell or a quiet button on the card
F.SHEET_PAD=20
function F.sheet(panel,pad)
 local old=panel:FindFirstChild('Sheet');if old then return old end
 pad=pad or F.SHEET_PAD
 local s=new('TextButton',panel,{Name='Sheet',Text='',AutoButtonColor=false,Selectable=false,BackgroundColor3=F.SHEET,
  Position=UDim2.fromOffset(-pad,-pad),Size=UDim2.new(1,pad*2,1,pad*2),ZIndex=panel.ZIndex})
 F.round(s,28)
 return s
end
-- A small amount of the item's own colour on the paper. Locked items
-- stay neutral. The model, stock and price are the only foreground layers.
function F.tint(color,amount)
 return color and F.SHEET:Lerp(color,amount or .24) or F.CELL
end
function F.plain(cell,color)
 cell.BackgroundColor3=color or F.CELL
 cell.BackgroundTransparency=0
end
-- A screen's name on its card: heavy ink words, nothing round them.
function F.barText(bar,text,size,props)
 local t=F.label(bar,text,size,F.INK,{ZIndex=bar.ZIndex+3,TextXAlignment=Enum.TextXAlignment.Left})
 for k,v in pairs(props or {}) do if k~='TextColor3' then t[k]=v end end
 if t.Size.Y.Scale==1 and t.Size.Y.Offset<0 then t.Size=UDim2.new(t.Size.X.Scale,t.Size.X.Offset,1,0) end
 if t.Name=='Title' then
  t.FontFace=F.DISPLAY
  t.Position=UDim2.new(t.Position.X.Scale,8,t.Position.Y.Scale,t.Position.Y.Offset)
  t.TextScaled=true
  new('UITextSizeConstraint',t,{MinTextSize=16,MaxTextSize=size})
 end
 t:SetAttribute('BarText',true)
 t.TextColor3=F.INK
 for _,c in ipairs(t:GetChildren()) do if c:IsA('UIStroke') then c.Enabled=false end end
 return t
end
-- Words on a coloured surface (Soft, Dec 7: the 3D words and their ink
-- drop are gone): bold, white on a deep colour and ink on a pale one (or
-- `color`), with a faint edge of the surface's own deep shade so white
-- still reads on the mesh. on=false takes the edge off (the word keeps the
-- colour it is given). Returns nil (there is no drop any more).
function F.depthText(label,on,color)
 local drop=label.Parent and label.Parent:FindFirstChild((label.Name)..'Drop')
 if drop then drop.Visible=false end
 local s=F.outline(label,2)
 if on==false then s.Enabled=false;return nil end
 local surface=label.Parent
 while surface and surface:IsA('GuiObject') and surface.BackgroundTransparency>=1 do surface=surface.Parent end
 local base=(surface and surface:IsA('GuiObject')) and surface.BackgroundColor3 or C.soot
 label.TextColor3=color or F.onColor(base)
 local white=label.TextColor3==C.white or (label.TextColor3.R+label.TextColor3.G+label.TextColor3.B)>2.4
 s.Enabled=white;s.Color=base:Lerp(BLACK,.45);s.Thickness=1.25;s.Transparency=.55
 return nil
end
F.shownPrompts={}
local driftAcc=0
RunService.RenderStepped:Connect(function(dt)
 driftAcc+=dt
 if driftAcc<1/30 then return end
 local t=os.clock()
 driftAcc=0
 for img,seed in pairs(drifting) do
  if img.Parent then
   img.ImageRectOffset=Vector2.new(86+80*math.sin(t*.045+seed),86+80*math.cos(t*.037+seed*1.3))
  end
 end
 for g in pairs(rainbows) do
  if g.Parent then g.Rotation=(t*90)%360 end
 end
 -- (Dec 6: a prompt's key and word showed through an open shop's veil, "E
 -- Shop" over the Advanced Shop's own BUY. F.promptsHidden, set by the
 -- client, is true while a screen is up; the keys are not drawn then.)
 local hide=F.promptsHidden~=nil and F.promptsHidden()==true
 for _,g in pairs(F.shownPrompts) do if g.Enabled==hide then g.Enabled=not hide end end
end)

------------------------------------------------------------------ pieces
-- Strip the old kit's decoration (rounding, outlines, gradients, studs,
-- rims, gloss) from an existing object. (Soft: the kit's own corner and
-- hairline, named Round and Hairline, stay.)
function F.flatten(o)
 for _,c in ipairs(o:GetChildren()) do
  if ((c:IsA('UICorner') and c.Name~='Round') or (c:IsA('UIStroke') and c.Name~='Hairline') or c:IsA('UIGradient')) or c.Name=='StudSurface' or c.Name=='KitRim' or c.Name=='KitGloss' then c:Destroy() end
 end
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 return o
end
-- A button (Soft, Dec 7): rounded (a pill when long and low, a soft block
-- when squarer), one colour or a mesh. A main one (a mesh button over 48 px
-- square, or o.depth) wears the soft stack (F.depth) and its words are
-- white or ink, whichever reads; small buttons, close, cells and rows stay
-- plain (o.depth=false). Pointed at, a pale wash; pressed, it darkens.
-- Disabled, it lies flat and its words take the colour the caller gives,
-- such as red for a price out of reach. o: {text, size, pos, color,
-- textColor, textSize, font, onClick, mesh, depth, pattern, radius}.
function F.button(parent,o)
 o=o or {}
 -- (A close, the wordless ember button of every screen, is quiet now: a
 -- pale round with an ink cross, like the confirm card's NO.)
 if o.mesh=='ember' and not o.paper and (o.text==nil or o.text=='') then o={size=o.size,pos=o.pos,color=F.CELL,onClick=o.onClick,radius=o.radius or 'pill'} end
 local color=o.color or C.soot
 local b=new('TextButton',parent,{Text='',AutoButtonColor=false,BackgroundColor3=color,Size=o.size or UDim2.fromOffset(64,32),
  Position=o.pos or UDim2.new(),ZIndex=z(parent),Selectable=true})
 local w,h=offsetSize(b)
 F.round(b,o.radius or F.radiusFor(w,h))
 local label=F.text(b,o.text or '',o.textSize or 14,o.textColor or F.ON_MESH[o.mesh] or C.bone,{FontFace=o.font or F.MONO_BOLD,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=b.ZIndex+2})
 local _,noise=F.grain(b,0,b.ZIndex+1)
 -- Pointed at: a pale wash over the face.
 local wash=fillCorner(new('Frame',b,{Name='Hover',Size=UDim2.fromScale(1,1),BackgroundColor3=C.white,BackgroundTransparency=1,ZIndex=b.ZIndex+1,Active=false}),b)
 -- (o.mesh: the face is a mesh gradient while enabled; disabled it is flat.)
 local face=o.mesh and F.mesh(b,o.mesh,{ZIndex=b.ZIndex}) or nil
 local sz=b.Size
 local main=sz.X.Scale>0 or sz.Y.Scale>0 or sz.X.Offset*sz.Y.Offset>2304
 local lines=face and o.depth~=false and (o.depth or main) and F.depth(b,{pattern=o.pattern,color=F.MESH_BASE[o.mesh]}) or nil
 local self={root=b,label=label,noise=noise,color=color,enabled=true,face=face,mesh=o.mesh,lines=lines,textColor=label.TextColor3}
 -- Stronger coloured meshes can be printed lightly on the HUD paper.
 if face and o.paper then face.ImageTransparency=o.paper end
 local hovering,pressed=false,false
 local function paint()
  b.BackgroundColor3=self.color
  if face then face.Visible=self.enabled;if self.enabled then b.BackgroundColor3=o.paper and F.SHEET or F.MESH_BASE[self.mesh] or self.color end end
  if lines then
   lines.Visible=self.enabled
   if self.enabled and label.Text~='' then F.depthText(label) else F.depthText(label,false);label.TextColor3=self.textColor end
  end
  -- Feedback sits over the mesh, which obscures the button background.
  wash.BackgroundColor3=pressed and F.INK or C.white
  wash.BackgroundTransparency=self.enabled and (pressed and .85 or hovering and .82 or 1) or 1
 end
 self.paint=paint
 b.MouseEnter:Connect(function() hovering=true;paint() end)
 b.MouseLeave:Connect(function() hovering=false;pressed=false;paint() end)
 b.SelectionGained:Connect(function() hovering=true;paint() end)
 b.SelectionLost:Connect(function() hovering=false;paint() end)
 b.MouseButton1Down:Connect(function() pressed=self.enabled;paint() end)
 b.MouseButton1Up:Connect(function() pressed=false;paint() end)
 b.Activated:Connect(function() pressed=false;paint();if o.onClick then o.onClick(self) end end)
 function self.set(text,col,textColor,enabled,mesh)
  if text then label.Text=text end
  if col then self.color=col end
  if textColor then label.TextColor3=textColor;self.textColor=textColor end
  if enabled~=nil then self.enabled=enabled end
  if mesh and face then self.mesh=mesh;F.setMesh(face,mesh);if lines then lines=F.depth(b,{pattern=o.pattern,color=F.MESH_BASE[mesh]});self.lines=lines end end
  paint()
 end
 paint()
 return self
end
-- ×: two thin bars crossed, no glyph.
-- Drone cores (owner, Dec 3: "eventually drones themselves will be combined
-- to make merged drone cores (make the cores spheres) so the ui to represent
-- how many drones you have is circles. so each circle is a color. you start
-- out with white circles with black outlines"). The one round thing in this
-- language, because a core is a sphere: a row of circles, white with an ink
-- rim. set(n, size, maxWidth, lit, colors): n circles `size` across, closing
-- up over one another when they would run past maxWidth; the first `lit`
-- are whole and the rest hollow (cores you still need); colors[i] is core
-- i's colour once merged cores exist. Returns the row's width.
F.CORE_INK=Color3.fromRGB(24,22,28)
function F.cores(parent,props)
 local holder=new('Frame',parent,{Name='Cores',BackgroundTransparency=1,Size=UDim2.fromOffset(0,16),ZIndex=z(parent),Active=false})
 for k,v in pairs(props or {}) do holder[k]=v end
 local self={root=holder,dots={},width=0}
 function self.set(n,size,maxWidth,lit,colors)
  n=math.clamp(math.floor(tonumber(n) or 0),0,64);size=size or 14
  lit=lit or n
  local step=size+3
  if n>1 and maxWidth and (n-1)*step+size>maxWidth then step=math.max(3,(maxWidth-size)/(n-1)) end
  for i=1,n do
   local d=self.dots[i]
   if not d then
    d=new('Frame',holder,{Name='Core',AnchorPoint=Vector2.new(0,.5),BackgroundColor3=C.white,ZIndex=holder.ZIndex+1,Active=false,LayoutOrder=i})
    new('UICorner',d,{CornerRadius=UDim.new(1,0)})
    new('UIStroke',d,{Name='Rim',Color=F.CORE_INK,Thickness=1.5})
    self.dots[i]=d
   end
   local whole=i<=lit
   d.Visible=true;d.Size=UDim2.fromOffset(size,size);d.Position=UDim2.new(0,math.floor((i-1)*step+.5),.5,0)
   d.BackgroundColor3=colors and colors[i] or C.white
   d.BackgroundTransparency=whole and 0 or .8
   d.Rim.Transparency=whole and 0 or .35
  end
  for i=n+1,#self.dots do self.dots[i].Visible=false end
  self.width=n>0 and math.floor((n-1)*step+size+.5) or 0
  holder.Size=UDim2.new(0,self.width,holder.Size.Y.Scale,holder.Size.Y.Offset)
  return self.width
 end
 return self
end
function F.cross(parent,color,thick)
 if parent:IsA('GuiObject') and parent.BackgroundTransparency<1 then
  local c=parent.BackgroundColor3
  if c.R*.3+c.G*.59+c.B*.11>.7 then color=F.INK end
 end
 local holder=new('Frame',parent,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.42,.42),ZIndex=z(parent,2)})
 for _,r in ipairs({45,-45}) do
  F.round(new('Frame',holder,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1.35,0,0,thick or 2),Rotation=r,BackgroundColor3=color or C.bone,ZIndex=holder.ZIndex}),'pill')
 end
 return holder
end
-- A row of n squares (levels, slots). Returns the squares.
function F.squares(parent,n,size,gap,color)
 local out={}
 for i=1,n do
  out[i]=new('Frame',parent,{Position=UDim2.fromOffset((i-1)*(size+gap),0),Size=UDim2.fromOffset(size,size),BackgroundColor3=color or C.stone,ZIndex=z(parent)})
  F.round(out[i],math.max(2,math.floor(size*.3)))
 end
 return out
end
-- Sound on/off without an icon: three bars that stand when sound is on and
-- lie flat when it is off.
function F.soundMark(parent,color)
 local holder=new('Frame',parent,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(16,14),ZIndex=z(parent,2)})
 local bars={}
 for i,h in ipairs({.55,1,.75}) do
  bars[i]=new('Frame',holder,{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,(i-1)*6,1,0),Size=UDim2.new(0,4,h,0),BackgroundColor3=color or C.soot,ZIndex=holder.ZIndex})
  F.round(bars[i],'pill')
 end
 local heights={.55,1,.75}
 local strike=new('Frame',holder,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(24,3),Rotation=-40,BackgroundColor3=color or C.soot,ZIndex=holder.ZIndex+1,Visible=false})
 F.round(strike,'pill')
 return function(on)
  -- (Off was one flat dash, which read as "minimise"; Dec 1.) Off: the
  -- bars stay, dimmed, with one line struck across them.
  for i,b in ipairs(bars) do
   b.Visible=true
   b.Size=UDim2.new(0,4,heights[i],0)
   b.BackgroundTransparency=on and 0 or .6
  end
  strike.Visible=not on
 end
end
-- Roblox's own prompt card (key, action, object name, rounded dark panel)
-- becomes a key cap and one word in a chip. Prompts that already draw their own
-- look (Style Custom: the gem tether, the pack counter) are left alone.
function F.prompts(player)
 local PPS=game:GetService('ProximityPromptService')
 local function adopt(p)
  if p:IsA('ProximityPrompt') and p.Style==Enum.ProximityPromptStyle.Default then
   p.Style=Enum.ProximityPromptStyle.Custom;p:SetAttribute('FlatPrompt',true)
  end
  -- (A prompt not meant for you, such as tucking in your own drone: off here only.)
  if p:IsA('ProximityPrompt') and p:GetAttribute('HideFor')==player.UserId then p.Enabled=false end
 end
 for _,d in ipairs(workspace:GetDescendants()) do adopt(d) end
 workspace.DescendantAdded:Connect(adopt)
 local shown=F.shownPrompts
 PPS.PromptShown:Connect(function(p,input)
  if not p:GetAttribute('FlatPrompt') or shown[p] then return end
  local anchor=p.Parent
  if not anchor or not (anchor:IsA('BasePart') or anchor:IsA('Attachment')) then return end
  local word=string.upper(p.ActionText~='' and p.ActionText or 'USE')
  local touch=input==Enum.ProximityPromptInputType.Touch
  local key=input==Enum.ProximityPromptInputType.Gamepad and ((p.GamepadKeyCode.Name:gsub('^Button','')))
   or (p.KeyboardKeyCode.Name)
  word=word:sub(1,1)..word:sub(2):lower()
  -- (Soft, Dec 7: the key is a rounded green cap with a glow, the word sits
  -- in a pale chip beside it, and a thin leader line drops from the key to
  -- the thing, like the pictures' labels. On touch the chip itself is green,
  -- to tap.)
  local K=48 -- the key cap (big: you press it)
  local KX=touch and 0 or K+8
  local w=KX+#word*13+44
  local gui=new('BillboardGui',player:FindFirstChildOfClass('PlayerGui'),{Name='FlatPrompt',Adornee=anchor,AlwaysOnTop=true,LightInfluence=0,
   Size=UDim2.fromOffset(w,K+16),StudsOffsetWorldSpace=Vector3.new(0,2.4,0),ResetOnSpawn=false,Active=true,ClipsDescendants=false})
  local b=new('TextButton',gui,{Size=UDim2.new(1,0,0,K),BackgroundTransparency=1,Text='',AutoButtonColor=false,ZIndex=2})
  local chip=F.chip(b,word,{size=24,font=F.SANS_BOLD,color=touch and F.VIVID.go or nil})
  chip.AnchorPoint=Vector2.new(0,.5);chip.Position=UDim2.new(0,KX,.5,0);chip.ZIndex=b.ZIndex+2
  local lead=touch and (#word*6+22) or K/2
  if touch then chip.Name='Key'
  else
   local face=new('Frame',b,{Name='Key',Size=UDim2.fromOffset(K,K),ZIndex=b.ZIndex+2})
   F.round(face,14)
   F.vivid(face,F.VIVID.go,true)
   F.depth(face,{pattern=false})
   F.depthText(F.label(face,key,26,C.white,{ZIndex=face.ZIndex+3}))
  end
  -- (Decoration, so tiny: a hairline leader and a small foot dot.)
  local line=new('Frame',gui,{Name='Leader',BackgroundColor3=F.INK,AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromOffset(lead,K+2),Size=UDim2.fromOffset(2,9),ZIndex=1})
  F.round(line,'pill')
  F.round(new('Frame',gui,{Name='Foot',BackgroundColor3=F.INK,AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromOffset(lead,K+10),Size=UDim2.fromOffset(4,4),ZIndex=1}),'pill')
  if p.HoldDuration>0 then
   -- A hold prompt (the teleport pads): the press is held, and a green bar
   -- fills a thin pill under the word while it is.
   b.MouseButton1Down:Connect(function() p:InputHoldBegin() end)
   b.MouseButton1Up:Connect(function() p:InputHoldEnd() end)
   b.MouseLeave:Connect(function() p:InputHoldEnd() end)
   local track=new('Frame',gui,{Name='HoldTrack',BackgroundColor3=F.GLASS,BackgroundTransparency=.15,Position=UDim2.fromOffset(KX+6,K+5),Size=UDim2.new(1,-KX-12,0,6),ZIndex=2})
   F.round(track,'pill')
   local bar=new('Frame',track,{Name='Hold',BackgroundColor3=F.VIVID.go,BorderSizePixel=0,Size=UDim2.new(0,0,1,0),ZIndex=3})
   F.round(bar,'pill')
   local tween=nil
   local TS=game:GetService('TweenService')
   local began=p.PromptButtonHoldBegan:Connect(function()
    if tween then tween:Cancel() end
    bar.Size=UDim2.new(0,0,1,0)
    tween=TS:Create(bar,TweenInfo.new(p.HoldDuration,Enum.EasingStyle.Linear),{Size=UDim2.new(1,0,1,0)});tween:Play()
   end)
   local ended=p.PromptButtonHoldEnded:Connect(function()
    if tween then tween:Cancel() end
    tween=TS:Create(bar,TweenInfo.new(.15),{Size=UDim2.new(0,0,1,0)});tween:Play()
   end)
   gui.Destroying:Connect(function() began:Disconnect();ended:Disconnect() end)
  else
   b.Activated:Connect(function() p:InputHoldBegin();task.defer(function() p:InputHoldEnd() end) end)
  end
  shown[p]=gui
 end)
 PPS.PromptHidden:Connect(function(p) local g=shown[p];shown[p]=nil;if g then g:Destroy() end end)
 PPS.PromptTriggered:Connect(function(p)
  local g=shown[p];if not g then return end
  -- The key goes down: a dark flash.
  local b=g:FindFirstChildOfClass('TextButton');local face=b and (b:FindFirstChild('Key') or b)
  if face then
   face.BackgroundColor3=F.VIVID.go:Lerp(C.coal,.45)
   local img=face:FindFirstChild('Mesh');if img then img.ImageColor3=face.BackgroundColor3 end
   task.delay(.12,function()
    if face.Parent then face.BackgroundColor3=F.VIVID.go;if img then img.ImageColor3=F.VIVID.go end end
   end)
  end
 end)
end
function F.money(n)
 n=math.floor(tonumber(n) or 0)
 if n>=1e9 then return (string.format('$%.1fB',n/1e9):gsub('%.0B','B')) end
 if n>=1e6 then return (string.format('$%.1fM',n/1e6):gsub('%.0M','M')) end
 if n>=1e5 then return (string.format('$%.0fK',n/1e3)) end
 local r=(tostring(n):reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''));return '$'..r
end
-- The one question card (owner, Dec 10, of the Shell Shop's "Buy Mining?
-- $15  NO / BUY": "this right here is the ultimate ui. every other screen
-- should strive to have this level of elegance ... no flavor text. clear
-- heiracrhy. no weird outline. good corner radius ... get that everywhere").
-- A pale card over a dimmed screen: one question, one big figure, a dark NO
-- and one coloured button. Nothing else is written on it. Every screen that
-- asks before it spends uses this.
-- F.ask(gui,{z}) -> {open(title,figure,yes,onYes,enabled), close(), isOpen(), box, yes, no}
function F.ask(gui,o)
 o=o or {}
 local z=o.z or 30
 local PALE=Color3.fromRGB(246,242,236)
 local veil=new('TextButton',gui,{Name='Ask',Text='',AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(20,18,28),
  BackgroundTransparency=.45,ZIndex=z,Visible=false,Selectable=false})
 local box=new('TextButton',veil,{Name='Box',Text='',AutoButtonColor=false,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
  Size=UDim2.fromOffset(384,216),BackgroundColor3=PALE,ZIndex=z+1,Selectable=false})
 F.round(box,28)
 local scale=new('UIScale',box,{})
 local title=F.text(box,'',30,F.INK,{Name='Title',FontFace=F.DISPLAY,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(12,24),Size=UDim2.new(1,-24,0,36),ZIndex=z+2,TextScaled=true})
 new('UITextSizeConstraint',title,{MaxTextSize=30,MinTextSize=18})
 local figure=F.text(box,'',44,F.INK,{Name='Figure',FontFace=F.HEAVY,TextScaled=true,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,62),Size=UDim2.new(1,0,0,52),ZIndex=z+2})
 new('UITextSizeConstraint',figure,{MaxTextSize=44,MinTextSize=20})
 local self={box=box,veil=veil}
 local onYes
 function self.close()
  veil.Visible=false;onYes=nil
  if o.onClose then o.onClose() end
 end
 function self.isOpen() return veil.Visible end
 local no=F.button(box,{text='NO',textSize=20,size=UDim2.fromOffset(112,56),color=F.CELL,textColor=F.INK,font=F.HEAVY,onClick=self.close})
 no.root.Name='No';no.root.Position=UDim2.fromOffset(24,136);no.root.ZIndex=z+2;no.label.ZIndex=z+4
 local yes=F.button(box,{text='OK',textSize=24,size=UDim2.fromOffset(212,56),mesh='mint',font=F.HEAVY,onClick=function()
  local f=onYes;self.close();if f then f() end
 end})
 yes.root.Name='Yes';yes.root.Position=UDim2.fromOffset(148,136);yes.root.ZIndex=z+2;yes.label.ZIndex=z+4
 self.yes,self.no=yes,no
 veil.Activated:Connect(self.close)
 -- figure: the big line (a price); nil for a plain question, and the card
 -- closes up. enabled=false greys the button (it still closes the card).
 local function fit()
  local v=F.view(gui)
  scale.Scale=math.min(1.25,math.max(1,v.X-32)/384,math.max(1,v.Y-32)/box.Size.Y.Offset)
 end
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if veil.Visible then fit() end end)
 function self.open(text,fig,yesText,f,enabled,extraHeight)
  title.Text=text;figure.Text=fig or '';figure.Visible=fig~=nil
  local top=fig and 136 or 84
  no.root.Position=UDim2.fromOffset(24,top);yes.root.Position=UDim2.fromOffset(148,top)
  box.Size=UDim2.fromOffset(384,top+80+(extraHeight or 0))
  if enabled==false then yes.set(yesText or 'OK',F.C.stone,F.C.ash,false);onYes=nil
  else yes.set(yesText or 'OK',nil,nil,true);onYes=f end
  fit()
  veil.Visible=true
 end
 return self
end
return F
