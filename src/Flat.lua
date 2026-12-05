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
local F={}
local RunService=game:GetService('RunService')
F.U=8
F.C={
 bone=Color3.fromRGB(246,244,243),
 paper=Color3.fromRGB(232,227,226),
 stone=Color3.fromRGB(208,201,200),
 taupe=Color3.fromRGB(168,160,159),
 ash=Color3.fromRGB(128,121,119),
 soot=Color3.fromRGB(78,73,72),
 coal=Color3.fromRGB(46,43,43),
 white=Color3.new(1,1,1),
}
local C=F.C
F.MONO=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
F.MONO_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
F.SANS=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Medium)
F.SANS_BOLD=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.Bold)
F.HEAVY=Font.new('rbxasset://fonts/families/BuilderSans.json',Enum.FontWeight.ExtraBold)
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
F.INK=Color3.fromRGB(34,24,44) -- the outline under floating words
F.VIVID={
 go=Color3.fromRGB(64,226,120), -- ready, pull, progress
 cash=Color3.fromRGB(255,204,51), -- money
 luck=Color3.fromRGB(255,184,40), -- a lucky roll, guidance
 strain=Color3.fromRGB(255,84,92), -- slipping, full
 sky=Color3.fromRGB(76,182,255),
 white=Color3.new(1,1,1),
}
-- The outline under a floating word (square joins: the language is square).
function F.outline(o,thick,color)
 local s=o:FindFirstChild('Ink') or new('UIStroke',o,{Name='Ink'})
 s.Color=color or F.INK;s.Thickness=thick or 2;s.LineJoinMode=Enum.LineJoinMode.Miter
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual
 return s
end
-- A floating word: heavy, centred, outlined, no box.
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
-- treatment ... secondary buttons or sections dont have the bg"; then, of the
-- lines: "they are not a pattern. there are a few and variable width. they
-- are reflections"; "the other patterns are more dense and not multicolored
-- ... it has a LOT to give it good depth and you need them ALL").
-- A main surface is a stack, bottom to top: its colour (the mesh), light
-- falling on its top half, its texture, the reflections, a glow that wraps
-- the inside of its edges ("a sort of glow that wraps the inside"), a bright
-- rim along the top edge, a dark lip along the bottom, and an ink outline round it.
--  diamonds: a dense halftone that fades in from both ends (main buttons)
--  gears, cubes: what a screen is about, packed, one tone (its title bar)
--  shine: the reflections, five steep streaks of different widths, shown
--   once in the middle, never tiled
-- Only the main thing wears it: a screen's title bar and the buttons that
-- act. Small buttons, cells, rows and close stay plain. Still square. The
-- images are drawn by tools/ui_patterns.swift (assets/pattern/ids.json).
F.PATTERN={shine='rbxassetid://79990850340913',glow='rbxassetid://70691098426369',diamonds='rbxassetid://131937759208797',gears='rbxassetid://103349532724993',
 cubes='rbxassetid://123745295139277'}
F.PATTERN_TILE={diamonds=56,gears=128,cubes=128}
-- One tiled texture filling `parent`. Returns the ImageLabel (nil for an
-- unknown name). props may set ImageTransparency, ImageColor3, TileSize.
function F.pattern(parent,name,props)
 local id=F.PATTERN[name]
 if not id then return nil end
 local tile=F.PATTERN_TILE[name] or 128
 local img=new('ImageLabel',parent,{Name='Pattern',BackgroundTransparency=1,Image=id,Size=UDim2.fromScale(1,1),ScaleType=Enum.ScaleType.Tile,
  TileSize=UDim2.fromOffset(tile,tile),ImageTransparency=.86,ZIndex=parent:IsA('GuiObject') and parent.ZIndex or 1,Active=false})
 for k,v in pairs(props or {}) do img[k]=v end
 return img
end
-- The whole stack on `parent` (over its mesh, under its words). o: {pattern
-- (default 'diamonds'; false for none), outline (px; false for none), lip
-- (px), tone ('dark' for a dark surface: fainter light)}. Returns the
-- holder; hide it to lay the surface flat again.
function F.depth(parent,o)
 o=o or {}
 local zz=parent:IsA('GuiObject') and parent.ZIndex or 1
 local dark=o.tone=='dark'
 local hold=new('Frame',parent,{Name='Depth',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ClipsDescendants=true,ZIndex=zz,Active=false})
 -- Light on the top half, gone by the middle.
 local light=new('Frame',hold,{Name='Light',BackgroundColor3=C.white,Size=UDim2.fromScale(1,.6),ZIndex=zz,Active=false})
 new('UIGradient',light,{Rotation=90,Transparency=NumberSequence.new(dark and .82 or .66,1)})
 local name=o.pattern==nil and 'diamonds' or o.pattern
 if name then
  local img=F.pattern(hold,name,{ZIndex=zz,ImageTransparency=name=='diamonds' and .6 or (dark and .88 or .8)})
  -- The halftone comes in from both ends and is gone in the middle.
  if img and name=='diamonds' then
   new('UIGradient',img,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.34,1),
    NumberSequenceKeypoint.new(.66,1),NumberSequenceKeypoint.new(1,0)})})
  end
 end
 -- The reflections: twice as wide as the surface is tall, in the middle.
 local shine=new('ImageLabel',hold,{Name='Shine',BackgroundTransparency=1,Image=F.PATTERN.shine,AnchorPoint=Vector2.new(.5,0),
  Position=UDim2.fromScale(o.shineAt or .5,0),Size=UDim2.fromScale(1,1),ImageTransparency=dark and .86 or .74,ZIndex=zz,Active=false})
 new('UIAspectRatioConstraint',shine,{AspectRatio=2,AspectType=Enum.AspectType.ScaleWithParentSize,DominantAxis=Enum.DominantAxis.Height})
 -- The glow that wraps the inside: bright at every edge, gone a little way in.
 new('ImageLabel',hold,{Name='Glow',BackgroundTransparency=1,Image=F.PATTERN.glow,Size=UDim2.fromScale(1,1),ScaleType=Enum.ScaleType.Slice,
  SliceCenter=Rect.new(32,32,96,96),SliceScale=o.glow or .45,ImageTransparency=dark and .72 or .4,ZIndex=zz,Active=false})
 new('Frame',hold,{Name='Rim',BackgroundColor3=C.white,BackgroundTransparency=dark and .7 or .45,Size=UDim2.new(1,0,0,2),ZIndex=zz,Active=false})
 local lip=o.lip or 4
 new('Frame',hold,{Name='Lip',BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.74,AnchorPoint=Vector2.new(0,1),
  Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,0,lip),ZIndex=zz,Active=false})
 if o.outline~=false then
  local s=parent:FindFirstChild('DepthInk') or new('UIStroke',parent,{Name='DepthInk'})
  s.Color=F.INK;s.Thickness=o.outline or 3;s.LineJoinMode=Enum.LineJoinMode.Miter;s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 end
 return hold
end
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
end)

------------------------------------------------------------------ pieces
-- Strip the old kit's decoration (rounding, outlines, gradients, studs,
-- rims, gloss) from an existing object.
function F.flatten(o)
 for _,c in ipairs(o:GetChildren()) do
  if c:IsA('UICorner') or c:IsA('UIStroke') or c:IsA('UIGradient') or c.Name=='StudSurface' or c.Name=='KitRim' or c.Name=='KitGloss' then c:Destroy() end
 end
 if o:IsA('GuiObject') then o.BorderSizePixel=0 end
 return o
end
-- A flat button. o: {text, size(px), color, textColor, onClick, font}.
-- Hover lifts a layer of grain over it; press darkens it.
function F.button(parent,o)
 o=o or {}
 local color=o.color or C.soot
 local b=new('TextButton',parent,{Text='',AutoButtonColor=false,BackgroundColor3=color,Size=o.size or UDim2.fromOffset(64,32),
  Position=o.pos or UDim2.new(),ZIndex=z(parent),Selectable=true})
 local label=F.text(b,o.text or '',o.textSize or 14,o.textColor or C.bone,{FontFace=o.font or F.MONO_BOLD,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=b.ZIndex+2})
 local _,noise=F.grain(b,0,b.ZIndex+1)
 -- Pointed at: a pale wash over the face.
 local wash=new('Frame',b,{Name='Hover',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ZIndex=b.ZIndex+1,Active=false})
 -- (o.mesh: the face is a mesh gradient while enabled; disabled it is flat.)
 local face=o.mesh and F.mesh(b,o.mesh,{ZIndex=b.ZIndex}) or nil
 -- (Dec 4: a main button wears the whole depth stack over its mesh: light,
 -- halftone, reflections, rim, lip, ink outline. Main is a mesh button
 -- larger than 48 px square; o.depth=false leaves one plain, o.depth=true
 -- forces it, o.pattern picks another texture.)
 local sz=b.Size
 local main=sz.X.Scale>0 or sz.Y.Scale>0 or sz.X.Offset*sz.Y.Offset>2304
 local lines=face and o.depth~=false and (o.depth or main) and F.depth(b,{pattern=o.pattern}) or nil
 local self={root=b,label=label,noise=noise,color=color,enabled=true,face=face,mesh=o.mesh,lines=lines}
 local hovering=false
 local function paint()
  b.BackgroundColor3=self.color
  if lines then lines.Visible=self.enabled end
  if face then face.Visible=self.enabled;if self.enabled then b.BackgroundColor3=F.MESH_BASE[self.mesh] or self.color end end
  wash.BackgroundTransparency=(hovering and self.enabled) and .8 or 1
 end
 self.paint=paint
 b.MouseEnter:Connect(function() hovering=true;paint() end)
 b.MouseLeave:Connect(function() hovering=false;paint() end)
 b.SelectionGained:Connect(function() hovering=true;paint() end)
 b.SelectionLost:Connect(function() hovering=false;paint() end)
 b.MouseButton1Down:Connect(function() if self.enabled then b.BackgroundColor3=self.color:Lerp(C.coal,.35) end end)
 b.MouseButton1Up:Connect(paint)
 b.Activated:Connect(function() paint();if o.onClick then o.onClick(self) end end)
 function self.set(text,col,textColor,enabled,mesh)
  if text then label.Text=text end
  if col then self.color=col end
  if textColor then label.TextColor3=textColor end
  if enabled~=nil then self.enabled=enabled end
  if mesh and face then self.mesh=mesh;F.setMesh(face,mesh) end
  paint()
 end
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
    new('UIStroke',d,{Name='Rim',Color=F.CORE_INK,Thickness=2})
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
 local holder=new('Frame',parent,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.42,.42),ZIndex=z(parent,2)})
 for _,r in ipairs({45,-45}) do
  new('Frame',holder,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1.35,0,0,thick or 2),Rotation=r,BackgroundColor3=color or C.bone,ZIndex=holder.ZIndex})
 end
 return holder
end
-- A row of n squares (levels, slots). Returns the squares.
function F.squares(parent,n,size,gap,color)
 local out={}
 for i=1,n do
  out[i]=new('Frame',parent,{Position=UDim2.fromOffset((i-1)*(size+gap),0),Size=UDim2.fromOffset(size,size),BackgroundColor3=color or C.stone,ZIndex=z(parent)})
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
 end
 local heights={.55,1,.75}
 local strike=new('Frame',holder,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(24,3),Rotation=-40,BackgroundColor3=color or C.soot,ZIndex=holder.ZIndex+1,Visible=false})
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
-- becomes a key square and one word. Prompts that already draw their own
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
 local shown={}
 PPS.PromptShown:Connect(function(p,input)
  if not p:GetAttribute('FlatPrompt') or shown[p] then return end
  local anchor=p.Parent
  if not anchor or not (anchor:IsA('BasePart') or anchor:IsA('Attachment')) then return end
  local word=string.upper(p.ActionText~='' and p.ActionText or 'USE')
  local touch=input==Enum.ProximityPromptInputType.Touch
  local key=input==Enum.ProximityPromptInputType.Gamepad and ((p.GamepadKeyCode.Name:gsub('^Button','')))
   or (p.KeyboardKeyCode.Name)
  word=word:sub(1,1)..word:sub(2):lower()
  -- (Nov 28, vivid: no dusk block. A green key square and the word floating
  -- beside it, outlined; on touch the word sits on the green, to tap.)
  local w=(touch and 0 or 40)+12+#word*11+12
  local gui=new('BillboardGui',player:FindFirstChildOfClass('PlayerGui'),{Name='FlatPrompt',Adornee=anchor,AlwaysOnTop=true,LightInfluence=0,
   Size=UDim2.fromOffset(w,40),StudsOffsetWorldSpace=Vector3.new(0,2.4,0),ResetOnSpawn=false,Active=true,ClipsDescendants=false})
  local b=new('TextButton',gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text='',AutoButtonColor=false})
  local face=touch and b or new('Frame',b,{Name='Key',Size=UDim2.fromOffset(40,40),ZIndex=b.ZIndex+1})
  if touch then b.BackgroundTransparency=0 end
  F.vivid(face,F.VIVID.go,true)
  if not touch then F.label(face,key,20,C.white,{ZIndex=face.ZIndex+2}) end
  F.label(b,word,20,C.white,{TextXAlignment=Enum.TextXAlignment.Left,Position=UDim2.fromOffset(touch and 12 or 50,0),
   Size=UDim2.new(1,touch and -24 or -50,1,0),ZIndex=b.ZIndex+3})
  b.Activated:Connect(function() p:InputHoldBegin();task.defer(function() p:InputHoldEnd() end) end)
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
return F
