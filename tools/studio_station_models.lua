-- Distinct hub station models for the sky-station hub (Studio Edit, command bar
-- or Roblox Studio MCP). Each station gets its own silhouette instead of the
-- shared block kit. Idempotent: running it again rebuilds Map.StationModels.
--
--   MODE = 'build'   archive the old shared kit and build the new models
--   MODE = 'revert'  remove the new models and restore the archived kit
--
-- Nothing is deleted: the old SellStations pieces move to
-- ServerStorage.StationKitArchive and come back on revert. Host parts that
-- carry prompts and code references (QuartzShop, RubyShop, PackStation,
-- Printer, PrestigeStation, Converter) stay in place; only the visible
-- placeholder boxes are made transparent (original value kept in the
-- StationModelsOriginalTransparency attribute).
local MODE = MODE or 'build'

local ServerStorage = game:GetService('ServerStorage')
local map = workspace:WaitForChild('MiningAway'):WaitForChild('Map')
local slabs = map:WaitForChild('HubSquare')
local kit = map:FindFirstChild('SellStations')
local ARCHIVE_NAME = 'StationKitArchive'
local KIT_NAMES = {'Vacuum', 'Crew', 'Pack', 'Sell'}
local HOSTS = {'Printer', 'PrestigeStation'}

local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = rgb(236, 240, 246)
local PALE = rgb(210, 218, 230)
local INK = rgb(38, 44, 60)
local STEEL = rgb(120, 128, 142)

local function revert()
	local built = map:FindFirstChild('StationModels')
	if built then built:Destroy() end
	local archive = ServerStorage:FindFirstChild(ARCHIVE_NAME)
	if archive and kit then
		for _, item in ipairs(archive:GetChildren()) do item.Parent = kit end
		archive:Destroy()
	end
	for _, part in ipairs(map:GetDescendants()) do
		if part:IsA('BasePart') and part:GetAttribute('StationModelsOriginalTransparency') ~= nil then
			part.Transparency = part:GetAttribute('StationModelsOriginalTransparency')
			part:SetAttribute('StationModelsOriginalTransparency', nil)
		end
	end
	for _, hostName in ipairs({'QuartzShop', 'RubyShop'}) do
		local host = map:FindFirstChild(hostName)
		local sign = host and host:FindFirstChild('ShopSign')
		if sign and sign:GetAttribute('StationModelsOriginalCFrame') then
			sign.CFrame = sign:GetAttribute('StationModelsOriginalCFrame')
			sign.Size = sign:GetAttribute('StationModelsOriginalSize')
			sign:SetAttribute('StationModelsOriginalCFrame', nil)
			sign:SetAttribute('StationModelsOriginalSize', nil)
		end
	end
end

if MODE == 'revert' then
	revert()
	return 'reverted'
end

-- Rebuild from a clean state each run.
local old = map:FindFirstChild('StationModels')
if old then old:Destroy() end

-- Archive the shared kit once.
if kit then
	local archive = ServerStorage:FindFirstChild(ARCHIVE_NAME)
	if not archive then
		archive = Instance.new('Folder')
		archive.Name = ARCHIVE_NAME
		archive.Parent = ServerStorage
	end
	for _, name in ipairs(KIT_NAMES) do
		local item = kit:FindFirstChild(name)
		if item then item.Parent = archive end
	end
end

local function hide(part)
	if part and part:IsA('BasePart') then
		if part:GetAttribute('StationModelsOriginalTransparency') == nil then
			part:SetAttribute('StationModelsOriginalTransparency', part.Transparency)
		end
		part.Transparency = 1
	end
end
for _, name in ipairs(HOSTS) do hide(map:FindFirstChild(name, true)) end

local root = Instance.new('Folder')
root.Name = 'StationModels'

-- One frame per slab: origin on the slab's top face, -Z facing the hub center.
local function frameFor(slabName)
	local slab = slabs:FindFirstChild(slabName)
	assert(slab, 'HubSquare is missing ' .. slabName)
	local top = slab.Position + Vector3.new(0, slab.Size.Y / 2, 0)
	local hub = Vector3.new(0, top.Y, 0)
	return CFrame.lookAt(top, hub)
end

local function newModel(name)
	local model = Instance.new('Model')
	model.Name = name
	return model
end

-- Builder bound to one station.
local function builder(model, frame)
	local b = {}
	function b.part(name, size, at, color, material, shape, wedge)
		local p = wedge and Instance.new('WedgePart') or Instance.new('Part')
		p.Name = name
		p.Size = size
		p.CFrame = frame * at
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.Anchored = true
		p.CanTouch = false
		p.CanQuery = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape and not wedge then p.Shape = shape end
		p.Parent = model
		return p
	end
	-- Decorative pieces that players never stand on.
	function b.trim(...)
		local p = b.part(...)
		p.CanCollide = false
		p.CastShadow = false
		return p
	end
	function b.glow(name, size, at, color, shape)
		local p = b.trim(name, size, at, color, M.Neon, shape)
		return p
	end
	-- Cylinder standing upright (Roblox cylinders run along X).
	function b.column(name, diameter, height, at, color, material)
		return b.part(name, Vector3.new(height, diameter, diameter), at * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
	end
	-- Cylinder whose flat face looks toward the hub (axis along Z).
	function b.disc(name, diameter, thickness, at, color, material)
		return b.part(name, Vector3.new(thickness, diameter, diameter), at * CFrame.Angles(0, math.pi / 2, 0), color, material, Enum.PartType.Cylinder)
	end
	function b.light(part, color, range, brightness)
		local l = Instance.new('PointLight')
		l.Color = color
		l.Range = range
		l.Brightness = brightness or 1
		l.Shadows = false
		l.Parent = part
		return l
	end
	function b.sparkles(part, color, rate)
		local e = Instance.new('ParticleEmitter')
		e.Name = 'StationSparkles'
		e.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		e.Color = ColorSequence.new(color)
		e.LightEmission = 0.8
		e.Lifetime = NumberRange.new(0.8, 1.6)
		e.Speed = NumberRange.new(0.6, 1.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rate = rate or 4
		e.Drag = 1.5
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0)})
		e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
		e.Parent = part
		return e
	end
	return b
end

local function at(x, y, z) return CFrame.new(x, y, z) end
local rad = math.rad

-- Put an existing double-sided shop board on the new model.
local function mountSign(hostName, frame, offset, width)
	local host = map:FindFirstChild(hostName)
	local sign = host and host:FindFirstChild('ShopSign')
	if not sign then return end
	if sign:GetAttribute('StationModelsOriginalCFrame') == nil then
		sign:SetAttribute('StationModelsOriginalCFrame', sign.CFrame)
		sign:SetAttribute('StationModelsOriginalSize', sign.Size)
	end
	sign.Size = Vector3.new(width, sign.Size.Y, sign.Size.Z)
	-- The board's Front face reads toward the hub (-Z of the frame).
	sign.CFrame = frame * offset
end

------------------------------------------------------------------------
-- Quartz Workshop: an open workbench booth with a pegboard of tools and a
-- big quartz cluster on the bench. Cool teal accent.
------------------------------------------------------------------------
do
	local QUARTZ = rgb(120, 205, 196)
	local CRYSTAL = rgb(182, 228, 226)
	local WOOD = rgb(196, 168, 128)
	local frame = frameFor('VacuumSlab')
	local model = newModel('QuartzWorkshop')
	local b = builder(model, frame)
	b.part('Floor', Vector3.new(11, 0.4, 8), at(0, 0.2, 0.5), PALE)
	b.trim('FloorEdge', Vector3.new(11.2, 0.12, 0.3), at(0, 0.42, -3.4), QUARTZ, M.Neon)
	-- Back wall with a pegboard.
	b.part('BackWall', Vector3.new(11, 7.5, 0.8), at(0, 4.15, 4.1), WHITE)
	b.part('Pegboard', Vector3.new(8.4, 3.6, 0.15), at(0, 5.0, 3.63), rgb(214, 196, 160), M.Wood)
	for i = -3, 3 do
		for j = 0, 2 do
			b.trim('Peg', Vector3.new(0.12, 0.12, 0.25), at(i * 1.15, 3.7 + j * 1.2, 3.5), rgb(150, 128, 96))
		end
	end
	-- Tools on the board: hammer, wrench, pick.
	b.trim('HammerHandle', Vector3.new(0.25, 2.2, 0.2), at(-2.9, 4.9, 3.45), WOOD, M.Wood)
	b.trim('HammerHead', Vector3.new(1.1, 0.45, 0.35), at(-2.9, 5.95, 3.42), STEEL, M.Metal)
	b.trim('WrenchShaft', Vector3.new(0.3, 2.0, 0.15), at(-0.4, 4.8, 3.45) * CFrame.Angles(0, 0, rad(20)), STEEL, M.Metal)
	b.trim('WrenchJaw', Vector3.new(0.8, 0.5, 0.18), at(-0.75, 5.75, 3.43) * CFrame.Angles(0, 0, rad(20)), STEEL, M.Metal)
	b.trim('PickHandle', Vector3.new(0.25, 2.4, 0.2), at(2.6, 4.8, 3.45), WOOD, M.Wood)
	b.trim('PickHead', Vector3.new(1.8, 0.3, 0.3), at(2.6, 5.95, 3.42) * CFrame.Angles(0, 0, rad(8)), INK, M.Metal)
	-- Awning sloping toward the hub.
	b.part('Awning', Vector3.new(11.6, 0.35, 4.2), at(0, 8.1, 2.3) * CFrame.Angles(rad(-14), 0, 0), QUARTZ)
	b.trim('AwningLip', Vector3.new(11.6, 0.5, 0.2), at(0, 7.4, 0.25), rgb(92, 170, 162))
	for _, x in ipairs({-5.2, 5.2}) do
		b.part('AwningPost', Vector3.new(0.4, 7.6, 0.4), at(x, 4.0, 0.6), WHITE)
	end
	-- Workbench.
	b.part('BenchTop', Vector3.new(8.6, 0.45, 2.8), at(0, 3.05, 1.2), WOOD, M.Wood)
	for _, x in ipairs({-3.9, 3.9}) do
		for _, z in ipairs({0.1, 2.3}) do
			b.part('BenchLeg', Vector3.new(0.35, 2.65, 0.35), at(x, 1.55, z), INK)
		end
	end
	b.part('BenchShelf', Vector3.new(8.0, 0.25, 2.4), at(0, 1.1, 1.2), rgb(170, 142, 104), M.Wood)
	-- Vise on the bench.
	b.trim('ViseBase', Vector3.new(1.0, 0.4, 0.9), at(-2.8, 3.48, 0.6), INK, M.Metal)
	b.trim('ViseJaw', Vector3.new(0.9, 0.7, 0.3), at(-2.8, 3.95, 0.3), STEEL, M.Metal)
	-- Quartz cluster: one tall crystal with smaller ones around it.
	local cluster = {
		{0.95, 3.4, 0.95, 1.6, 0, 0},
		{0.7, 2.2, 0.7, 2.25, 22, -18},
		{0.6, 1.8, 0.6, 1.05, -20, 15},
		{0.5, 1.3, 0.5, 2.0, 10, 30},
		{0.55, 1.5, 0.55, 1.25, -12, -28},
	}
	for i, c in ipairs(cluster) do
		local h = c[2]
		local crystal = b.trim('Quartz' .. i, Vector3.new(c[1], h, c[3]), at(c[4], 3.28 + h / 2 * math.cos(rad(c[5])), 1.25) * CFrame.Angles(0, rad(45), rad(c[5])) * CFrame.Angles(rad(c[6] * 0.3), 0, 0), CRYSTAL, M.Glass)
		crystal.Transparency = 0.25
	end
	local core = b.glow('QuartzCore', Vector3.new(0.4, 2.0, 0.4), at(1.6, 4.2, 1.25) * CFrame.Angles(0, rad(45), 0), rgb(170, 255, 240))
	b.light(core, QUARTZ, 12, 1.2)
	b.sparkles(core, CRYSTAL, 3)
	mountSign('QuartzShop', frame, at(0, 9.9, 0.3), 10)
	model.Parent = root
end

------------------------------------------------------------------------
-- Star Shop: a round pavilion with a domed violet roof and a big gold star.
------------------------------------------------------------------------
do
	local GOLD = rgb(255, 200, 70)
	local VIOLET = rgb(96, 70, 170)
	local frame = frameFor('CrewSlab')
	local model = newModel('StarShop')
	local b = builder(model, frame)
	b.column('Base', 11, 0.5, at(0, 0.25, 0), PALE)
	b.column('BaseRing', 11.3, 0.14, at(0, 0.5, 0), GOLD, M.Neon).CanCollide = false
	b.column('Dais', 8, 0.4, at(0, 0.7, 0.6), WHITE)
	-- Curved front counter from short segments.
	for i = -3, 3 do
		local angle = rad(i * 16)
		local cf = at(0, 0, 0.6) * CFrame.Angles(0, angle, 0) * at(0, 0, -3.6)
		b.part('Counter', Vector3.new(1.6, 2.6, 0.8), cf * at(0, 2.2, 0), WHITE)
		b.part('CounterTop', Vector3.new(1.7, 0.25, 1.1), cf * at(0, 3.6, 0), GOLD)
	end
	-- Columns around the back half.
	for i = 0, 4 do
		local angle = rad(90 + i * 45)
		local x, z = math.cos(angle) * 4.6, math.sin(angle) * 4.6 + 0.6
		b.column('Column', 0.6, 7.2, at(x, 4.3, z), WHITE)
	end
	-- Roof: stacked discs read as a shallow dome.
	b.column('Roof', 11, 0.5, at(0, 8.1, 0.6), VIOLET)
	b.column('RoofTrim', 11.3, 0.18, at(0, 7.8, 0.6), GOLD, M.Neon).CanCollide = false
	b.column('Dome1', 8.6, 0.6, at(0, 8.6, 0.6), VIOLET)
	b.column('Dome2', 6.0, 0.6, at(0, 9.1, 0.6), rgb(116, 88, 196))
	b.column('Dome3', 3.2, 0.5, at(0, 9.55, 0.6), rgb(136, 108, 214))
	b.column('Spire', 0.35, 1.8, at(0, 10.6, 0.6), GOLD, M.Metal)
	-- Five-point star facing the hub.
	local star = at(0, 12.9, 0.6)
	local center = b.glow('StarCore', Vector3.new(1.2, 1.2, 0.5), star * CFrame.Angles(0, 0, rad(45)), GOLD)
	for i = 0, 4 do
		local spin = CFrame.Angles(0, 0, rad(i * 72))
		-- Two mirrored wedges make one pointed ray in the star's plane.
		b.trim('StarRayL', Vector3.new(0.45, 1.8, 0.55), star * spin * at(-0.275, 1.3, 0) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Neon, nil, true)
		b.trim('StarRayR', Vector3.new(0.45, 1.8, 0.55), star * spin * at(0.275, 1.3, 0) * CFrame.Angles(0, -math.pi / 2, 0), GOLD, M.Neon, nil, true)
	end
	b.light(center, GOLD, 16, 1.4)
	b.sparkles(center, GOLD, 6)
	mountSign('RubyShop', frame, at(0, 6.6, -3.1), 9)
	model.Parent = root
end

------------------------------------------------------------------------
-- Pack Counter: a card vending machine with three fanned cards on top and
-- delivery crates beside it. Teal shell and gold lid like the pack crate.
------------------------------------------------------------------------
do
	local TEAL = rgb(32, 119, 133)
	local GOLD = rgb(240, 186, 70)
	local frame = frameFor('PackSlab')
	local model = newModel('PackCounter')
	local b = builder(model, frame)
	b.part('Plinth', Vector3.new(7.5, 0.5, 5), at(0, 0.25, 1.5), PALE)
	b.part('Cabinet', Vector3.new(6, 5.4, 3.6), at(0, 3.2, 1.7), TEAL, M.SmoothPlastic)
	b.part('CabinetTop', Vector3.new(6.4, 0.4, 4.0), at(0, 6.1, 1.7), GOLD)
	b.trim('FacePanel', Vector3.new(4.6, 3.6, 0.15), at(0, 3.6, -0.13), rgb(24, 92, 104))
	b.glow('Slot', Vector3.new(3.0, 0.35, 0.12), at(0, 2.3, -0.22), rgb(255, 225, 140))
	b.part('Tray', Vector3.new(3.6, 0.25, 1.2), at(0, 1.6, -0.6), GOLD)
	b.glow('Screen', Vector3.new(3.6, 1.4, 0.1), at(0, 4.6, -0.22), rgb(75, 209, 220))
	-- Coin button.
	b.trim('Button', Vector3.new(0.25, 0.7, 0.7), at(2.55, 3.4, -0.15) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Neon, Enum.PartType.Cylinder)
	-- Three fanned cards.
	for i = -1, 1 do
		local cf = at(i * 1.5, 8.2 - math.abs(i) * 0.35, 1.7) * CFrame.Angles(0, 0, rad(-i * 16))
		b.trim('Card', Vector3.new(2.2, 3.1, 0.16), cf, GOLD)
		b.trim('CardFace', Vector3.new(1.75, 2.6, 0.2), cf * at(0, 0, -0.02), WHITE)
		b.glow('CardGem', Vector3.new(0.6, 0.6, 0.22), cf * at(0, 0.3, -0.04) * CFrame.Angles(0, 0, rad(45)), ({rgb(170, 170, 170), rgb(255, 210, 80), rgb(120, 230, 140)})[i + 2])
	end
	-- Delivery crates beside the machine.
	local function crate(x, y, z, turn)
		local cf = at(x, y, z) * CFrame.Angles(0, rad(turn), 0)
		b.part('Crate', Vector3.new(1.9, 1.15, 1.6), cf, TEAL, M.CorrodedMetal)
		b.trim('CrateLid', Vector3.new(1.96, 0.24, 1.66), cf * at(0, 0.66, 0), GOLD)
		b.glow('CrateSeal', Vector3.new(1.94, 0.06, 1.64), cf * at(0, 0.5, 0), rgb(75, 209, 220))
	end
	crate(4.4, 0.6, 0.6, 12)
	crate(4.6, 0.6, 2.5, -6)
	crate(4.5, 1.9, 1.5, 25)
	local gem = model:FindFirstChild('Screen')
	b.light(gem, rgb(75, 209, 220), 12, 1)
	b.sparkles(model:FindFirstChild('CabinetTop'), GOLD, 4)
	model.Parent = root
end

------------------------------------------------------------------------
-- Sell: an ore smelter. Hopper on top, glowing furnace mouth, chimney, and a
-- coin chute spilling coins toward the hub.
------------------------------------------------------------------------
do
	local GREEN = rgb(96, 186, 132)
	local COIN = rgb(255, 204, 72)
	local frame = frameFor('SellSlab')
	local model = newModel('SellSmelter')
	local b = builder(model, frame)
	b.part('Plinth', Vector3.new(8, 0.5, 7), at(0, 0.25, 1), PALE)
	b.part('Furnace', Vector3.new(5.4, 4.2, 4.6), at(0, 2.6, 1.6), rgb(70, 74, 84), M.Slate)
	b.part('Band', Vector3.new(5.6, 0.5, 4.8), at(0, 3.9, 1.6), GREEN)
	b.trim('MouthFrame', Vector3.new(3.2, 2.0, 0.3), at(0, 2.0, -0.75), INK, M.Metal)
	local mouth = b.glow('Mouth', Vector3.new(2.6, 1.5, 0.2), at(0, 2.0, -0.85), rgb(255, 140, 50))
	b.light(mouth, rgb(255, 150, 60), 14, 1.6)
	-- Hopper: four sloped walls around an open top.
	for i = 0, 3 do
		local spin = CFrame.Angles(0, rad(i * 90), 0)
		b.part('Hopper', Vector3.new(5.6, 2.0, 1.1), at(0, 5.75, 1.6) * spin * at(0, 0, 2.3), GREEN, M.SmoothPlastic, nil, true)
	end
	b.trim('HopperOre', Vector3.new(3.4, 0.5, 3.4), at(0, 5.3, 1.6), rgb(150, 120, 200))
	-- Chimney.
	b.column('Chimney', 1.4, 5.5, at(1.8, 7.2, 3.1), rgb(84, 88, 98), M.Metal)
	b.column('ChimneyCap', 1.8, 0.35, at(1.8, 10.0, 3.1), GREEN)
	local smoke = Instance.new('ParticleEmitter')
	smoke.Name = 'Smoke'
	smoke.Texture = 'rbxasset://textures/particles/smoke_main.dds'
	smoke.Color = ColorSequence.new(rgb(230, 230, 236))
	smoke.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1)})
	smoke.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.4)})
	smoke.Lifetime = NumberRange.new(1.6, 2.6)
	smoke.Speed = NumberRange.new(2, 3)
	smoke.Rate = 3
	smoke.SpreadAngle = Vector2.new(12, 12)
	smoke.Parent = model:FindFirstChild('ChimneyCap')
	-- Coin chute and pile.
	b.part('Chute', Vector3.new(1.6, 0.25, 2.6), at(-1.9, 1.35, -1.6) * CFrame.Angles(rad(22), 0, 0), GREEN)
	for _, x in ipairs({-0.82, 0.82}) do
		b.trim('ChuteRail', Vector3.new(0.12, 0.35, 2.6), at(-1.9 + x, 1.55, -1.6) * CFrame.Angles(rad(22), 0, 0), INK)
	end
	local coins = {{-1.9, 0.6, -3.2}, {-1.4, 0.6, -3.5}, {-2.4, 0.6, -3.4}, {-1.7, 0.78, -3.35}, {-2.1, 0.96, -3.3}, {-1.5, 0.6, -2.9}}
	for i, c in ipairs(coins) do
		b.trim('Coin' .. i, Vector3.new(0.18, 0.75, 0.75), at(c[1], c[2], c[3]) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(rad(i * 23), 0, 0), COIN, M.Neon, Enum.PartType.Cylinder)
	end
	b.sparkles(model:FindFirstChild('Coin4'), COIN, 4)
	model.Parent = root
end

------------------------------------------------------------------------
-- Drone Printer: a gantry 3D printer with a half-printed drone on the bed.
------------------------------------------------------------------------
do
	local BLUE = rgb(70, 160, 215)
	local frame = frameFor('PrinterSlab')
	local model = newModel('DronePrinter')
	local b = builder(model, frame)
	b.part('Base', Vector3.new(9, 0.7, 7), at(0, 0.35, 0.8), PALE)
	b.part('Bed', Vector3.new(6.4, 0.35, 4.6), at(0, 0.88, 0.8), INK)
	for i = -2, 2 do
		b.glow('BedLineX', Vector3.new(6.2, 0.04, 0.06), at(0, 1.07, 0.8 + i * 0.9), BLUE)
		b.glow('BedLineZ', Vector3.new(0.06, 0.04, 4.4), at(i * 1.25, 1.07, 0.8), BLUE)
	end
	-- Gantry frame.
	for _, x in ipairs({-4.1, 4.1}) do
		for _, z in ipairs({-2.4, 4.0}) do
			b.part('Post', Vector3.new(0.5, 7.2, 0.5), at(x, 4.3, z), WHITE)
		end
		b.part('SideRail', Vector3.new(0.6, 0.6, 7.0), at(x, 7.9, 0.8), BLUE)
	end
	b.part('Bridge', Vector3.new(8.8, 0.6, 0.7), at(0, 7.9, 0.6), WHITE)
	b.part('Carriage', Vector3.new(1.4, 1.0, 1.2), at(-0.6, 7.3, 0.6), rgb(52, 120, 170))
	b.column('Nozzle', 0.35, 1.6, at(-0.6, 6.0, 0.6), STEEL, M.Metal)
	local tip = b.glow('NozzleTip', Vector3.new(0.3, 0.3, 0.3), at(-0.6, 5.15, 0.6), rgb(130, 220, 255), Enum.PartType.Ball)
	b.light(tip, BLUE, 10, 1.4)
	-- Half-printed drone: lower hull, two arms and one rotor so far.
	b.column('DroneHull', 2.3, 0.6, at(0, 1.4, 0.8), rgb(199, 203, 205))
	b.glow('PrintLayer', Vector3.new(0.06, 2.35, 2.35), at(0, 1.72, 0.8) * CFrame.Angles(0, 0, math.pi / 2), BLUE, Enum.PartType.Cylinder)
	b.trim('DroneArmA', Vector3.new(3.8, 0.25, 0.35), at(0, 1.35, 0.8) * CFrame.Angles(0, rad(45), 0), rgb(160, 166, 172))
	b.trim('DroneArmB', Vector3.new(1.9, 0.25, 0.35), at(-0.67, 1.35, 1.47) * CFrame.Angles(0, rad(-45), 0), rgb(160, 166, 172))
	b.column('Rotor', 1.1, 0.12, at(1.34, 1.5, -0.54), INK).CanCollide = false
	-- Filament spool on the side.
	b.disc('Spool', 1.8, 0.9, at(4.7, 3.2, 2.6) * CFrame.Angles(0, math.pi / 2, 0), BLUE)
	b.disc('SpoolHub', 0.8, 1.1, at(4.7, 3.2, 2.6) * CFrame.Angles(0, math.pi / 2, 0), WHITE)
	b.sparkles(tip, rgb(130, 220, 255), 6)
	model.Parent = root
end

------------------------------------------------------------------------
-- Prestige: a ring portal on a stepped plinth with a floating crown.
------------------------------------------------------------------------
do
	local PURPLE = rgb(150, 100, 225)
	local frame = frameFor('PrestigeSlab')
	local model = newModel('PrestigePortal')
	local b = builder(model, frame)
	b.part('Step1', Vector3.new(9.5, 0.5, 7.5), at(0, 0.25, 1), PALE)
	b.part('Step2', Vector3.new(7.5, 0.5, 5.5), at(0, 0.75, 1.2), WHITE)
	b.part('Step3', Vector3.new(5.5, 0.5, 3.5), at(0, 1.25, 1.4), PALE)
	b.trim('StepGlow', Vector3.new(7.6, 0.1, 0.15), at(0, 1.0, -1.58), PURPLE, M.Neon)
	-- Ring of 20 segments, standing up and facing the hub.
	local center = at(0, 6.2, 1.4)
	local radius = 4.0
	local count = 20
	for i = 0, count - 1 do
		local angle = (i + 0.5) * 2 * math.pi / count
		local seg = 2 * radius * math.sin(math.pi / count) + 0.08
		b.part('RingSegment', Vector3.new(seg, 0.9, 1.0), center * CFrame.Angles(0, 0, angle) * at(0, radius, 0), i % 2 == 0 and PURPLE or rgb(120, 78, 196))
	end
	local veil = b.trim('Veil', Vector3.new(0.1, 7.2, 7.2), center * CFrame.Angles(0, math.pi / 2, 0), rgb(190, 150, 255), M.Neon, Enum.PartType.Cylinder)
	veil.Transparency = 0.55
	b.light(veil, PURPLE, 18, 1.5)
	b.sparkles(veil, rgb(210, 180, 255), 8)
	-- Feet that hold the ring on the plinth.
	for _, x in ipairs({-2.2, 2.2}) do
		b.part('RingFoot', Vector3.new(1.2, 1.6, 1.4), at(x, 2.2, 1.4), WHITE)
	end
	-- Floating crown above the ring.
	local crown = at(0, 11.6, 1.4)
	b.trim('CrownBand', Vector3.new(0.5, 2.0, 2.0), crown * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 200, 70), M.Metal, Enum.PartType.Cylinder)
	for i = 0, 4 do
		local spin = CFrame.Angles(0, rad(i * 72), 0)
		b.trim('CrownPoint', Vector3.new(0.35, 0.9, 0.45), crown * spin * at(0, 0.6, -0.85), rgb(255, 200, 70), M.Metal, nil, true)
	end
	local jewel = b.glow('CrownJewel', Vector3.new(0.6, 0.6, 0.6), crown * at(0, 0.3, 0), PURPLE, Enum.PartType.Ball)
	b.light(jewel, PURPLE, 8, 1)
	model.Parent = root
end

root.Parent = map
local parts = 0
for _, d in ipairs(root:GetDescendants()) do if d:IsA('BasePart') then parts += 1 end end
return ('built %d station models, %d parts'):format(#root:GetChildren(), parts)
