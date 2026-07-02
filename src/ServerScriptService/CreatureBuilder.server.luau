--[[
	CreatureBuilder.server.luau — FULL BUILD
	Builds all 6 creature species as Model templates in ServerStorage:
	  1. Blobkin      — round blob, antenna
	  2. Spikemaw     — angular body, dorsal spines
	  3. Fluffalo     — wide oval, fluffy sphere texture, droopy ears
	  4. Gloomfin     — teardrop fish body, side fins, glowing belly stripe
	  5. Crunchback   — low armored shell (wedge), stubby claws
	  6. Vexling      — thin wispy body, ghost tail, hollow dark eyes
	
	Each creature:
	  - Has an oversized head (60% of body), chunky stubby legs
	  - Has glowing PointLight eyes (unique color per species)
	  - Has CollectionService "Creature" tag applied
	  - Stores species attributes: CreatureId, Rarity
	  - PrimaryPart is always the body (HumanoidRootPart)
]]

print("[BUILDER] CreatureBuilder started")

local ServerStorage      = game:GetService("ServerStorage")
local CollectionService  = game:GetService("CollectionService")

-- ── Folder setup ──────────────────────────────────────────────────────────
local creaturesFolder = ServerStorage:FindFirstChild("Creatures")
if not creaturesFolder then
	creaturesFolder = Instance.new("Folder")
	creaturesFolder.Name = "Creatures"
	creaturesFolder.Parent = ServerStorage
end

-- ── Helpers ───────────────────────────────────────────────────────────────
local function part(name, size, color, mat, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CastShadow = true
	p.Parent = parent
	return p
end

local function sphere(name, size, color, mat, parent)
	local p = part(name, size, color, mat, parent)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function cylinder(name, size, color, mat, parent)
	local p = part(name, size, color, mat, parent)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Cylinder
	m.Parent = p
	return p
end

local function weld(root, child, offset)
	-- Position child relative to root, then weld
	child.CFrame = root.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = child
	w.Parent = root
end

local function glowEye(parent, root, offset, glowColor)
	local eye = sphere("Eye", Vector3.new(0.45, 0.45, 0.45), Color3.new(0.05,0.05,0.05), Enum.Material.SmoothPlastic, parent)
	weld(root, eye, offset)
	local pl = Instance.new("PointLight")
	pl.Brightness = 0.6
	pl.Range = 3
	pl.Color = glowColor or Color3.new(1,1,1)
	pl.Parent = eye

	-- Pupil highlight
	local pupil = sphere("Pupil", Vector3.new(0.18, 0.18, 0.18), Color3.new(1,1,1), Enum.Material.Neon, parent)
	weld(eye, pupil, CFrame.new(0, 0, -0.2))
	return eye
end

local function addLeg(parent, root, offset)
	local leg = cylinder("Leg", Vector3.new(0.3, 0.6, 0.3), root.Color, Enum.Material.SmoothPlastic, parent)
	weld(root, leg, offset * CFrame.Angles(0,0,math.rad(90)))
	return leg
end

local function finalize(model, body, creatureId, rarity)
	-- All non-primary parts: no collide
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			if p ~= body then p.CanCollide = false end
		end
	end
	body.CanCollide = true
	model.PrimaryPart = body
	model:SetAttribute("CreatureId", creatureId)
	model:SetAttribute("Rarity", rarity or "Common")
	CollectionService:AddTag(model, "Creature")
	model.Parent = creaturesFolder
end

-- ════════════════════════════════════════════
-- 1. BLOBKIN — round blob, antenna, neon tip
-- ════════════════════════════════════════════
local function buildBlobkin()
	local m = Instance.new("Model"); m.Name = "blobkin"

	-- Body: squashed sphere
	local body = sphere("HumanoidRootPart", Vector3.new(2, 1.7, 2), Color3.fromHex("#A3E635"), Enum.Material.SmoothPlastic, m)

	-- Head: 60% of body, slightly forward+up
	local head = sphere("Head", Vector3.new(1.3, 1.3, 1.3), Color3.fromHex("#BEF264"), Enum.Material.SmoothPlastic, m)
	weld(body, head, CFrame.new(0, 0.9, -0.6))

	-- Eyes
	glowEye(m, head, CFrame.new(-0.32, 0.1, -0.55), Color3.fromHex("#39FF14"))
	glowEye(m, head, CFrame.new( 0.32, 0.1, -0.55), Color3.fromHex("#39FF14"))

	-- Legs (4 stubby)
	addLeg(m, body, CFrame.new(-0.65, -1.0, -0.4))
	addLeg(m, body, CFrame.new( 0.65, -1.0, -0.4))
	addLeg(m, body, CFrame.new(-0.65, -1.0,  0.4))
	addLeg(m, body, CFrame.new( 0.65, -1.0,  0.4))

	-- Antenna
	local antennaStem = cylinder("Antenna", Vector3.new(0.18, 1.1, 0.18), Color3.fromHex("#4ADE80"), Enum.Material.SmoothPlastic, m)
	weld(head, antennaStem, CFrame.new(0, 0.9, 0) * CFrame.Angles(0,0,math.rad(90)))

	local antennaTip = sphere("AntennaTip", Vector3.new(0.5, 0.5, 0.5), Color3.fromHex("#39FF14"), Enum.Material.Neon, m)
	weld(antennaStem, antennaTip, CFrame.new(0.6, 0, 0))
	local pl = Instance.new("PointLight"); pl.Color=Color3.fromHex("#39FF14"); pl.Range=5; pl.Brightness=0.8; pl.Parent=antennaTip

	finalize(m, body, "blobkin", "Common")
end

-- ════════════════════════════════════════════
-- 2. SPIKEMAW — wide angular body, dorsal spines
-- ════════════════════════════════════════════
local function buildSpikemaw()
	local m = Instance.new("Model"); m.Name = "spikemaw"
	local BODY_COLOR = Color3.fromHex("#78350F")

	local body = part("HumanoidRootPart", Vector3.new(2.4, 1.2, 2.0), BODY_COLOR, Enum.Material.SmoothPlastic, m)

	local head = sphere("Head", Vector3.new(1.5, 1.0, 1.4), Color3.fromHex("#92400E"), Enum.Material.SmoothPlastic, m)
	weld(body, head, CFrame.new(0, 0.5, -0.9))

	glowEye(m, head, CFrame.new(-0.4, 0.1, -0.6), Color3.fromHex("#DC2626"))
	glowEye(m, head, CFrame.new( 0.4, 0.1, -0.6), Color3.fromHex("#DC2626"))

	addLeg(m, body, CFrame.new(-0.8, -0.8, -0.5))
	addLeg(m, body, CFrame.new( 0.8, -0.8, -0.5))
	addLeg(m, body, CFrame.new(-0.8, -0.8,  0.5))
	addLeg(m, body, CFrame.new( 0.8, -0.8,  0.5))

	-- Dorsal spines (5, decreasing height toward tail)
	for i = 1, 5 do
		local spineH = 0.9 - (i-1)*0.14
		local spine = cylinder("Spine", Vector3.new(0.22, spineH, 0.22), Color3.fromHex("#451A03"), Enum.Material.SmoothPlastic, m)
		weld(body, spine, CFrame.new(0, 0.6 + spineH/2, -0.7 + (i-1)*0.36) * CFrame.Angles(0,0,math.rad(90)))
	end

	finalize(m, body, "spikemaw", "Uncommon")
end

-- ════════════════════════════════════════════
-- 3. FLUFFALO — wide oval, sphere "fluff" details, droopy ears
-- ════════════════════════════════════════════
local function buildFluffalo()
	local m = Instance.new("Model"); m.Name = "fluffalo"
	local BODY_COLOR = Color3.fromHex("#F9A8D4")

	local body = sphere("HumanoidRootPart", Vector3.new(2.8, 2.0, 2.4), BODY_COLOR, Enum.Material.Fabric, m)

	local head = sphere("Head", Vector3.new(1.7, 1.4, 1.5), Color3.fromHex("#FBCFE8"), Enum.Material.Fabric, m)
	weld(body, head, CFrame.new(0, 1.0, -1.0))

	glowEye(m, head, CFrame.new(-0.4, 0.1, -0.65), Color3.fromHex("#FF6B9D"))
	glowEye(m, head, CFrame.new( 0.4, 0.1, -0.65), Color3.fromHex("#FF6B9D"))

	-- Fluffy texture spheres scattered on body
	local fluffPositions = {
		CFrame.new(-0.8, 0.7, 0.3), CFrame.new(0.8, 0.7, 0.3),
		CFrame.new(0, 1.0, 0.6), CFrame.new(-0.6, 0.0, 0.9),
		CFrame.new(0.6, 0.0, 0.9), CFrame.new(0, -0.8, 0.5),
	}
	for _, cf in fluffPositions do
		local fluff = sphere("Fluff", Vector3.new(0.65, 0.65, 0.65), Color3.fromHex("#FECDD3"), Enum.Material.Fabric, m)
		weld(body, fluff, cf)
	end

	-- Droopy ears
	local earL = part("EarL", Vector3.new(0.4, 1.2, 0.2), BODY_COLOR, Enum.Material.Fabric, m)
	weld(head, earL, CFrame.new(-0.7, 0.2, 0.2) * CFrame.Angles(0,0,math.rad(25)))
	local earR = part("EarR", Vector3.new(0.4, 1.2, 0.2), BODY_COLOR, Enum.Material.Fabric, m)
	weld(head, earR, CFrame.new( 0.7, 0.2, 0.2) * CFrame.Angles(0,0,math.rad(-25)))

	-- Fluffy tail
	local tail = sphere("Tail", Vector3.new(0.9, 0.9, 0.9), Color3.fromHex("#FECDD3"), Enum.Material.Fabric, m)
	weld(body, tail, CFrame.new(0, -0.2, 1.3))

	addLeg(m, body, CFrame.new(-0.85, -1.1, -0.5))
	addLeg(m, body, CFrame.new( 0.85, -1.1, -0.5))
	addLeg(m, body, CFrame.new(-0.85, -1.1,  0.5))
	addLeg(m, body, CFrame.new( 0.85, -1.1,  0.5))

	finalize(m, body, "fluffalo", "Rare")
end

-- ════════════════════════════════════════════
-- 4. GLOOMFIN — teardrop fish, side fins, glowing belly stripe
-- ════════════════════════════════════════════
local function buildGloomfin()
	local m = Instance.new("Model"); m.Name = "gloomfin"

	local body = sphere("HumanoidRootPart", Vector3.new(1.4, 1.6, 2.6), Color3.fromHex("#0E7490"), Enum.Material.SmoothPlastic, m)
	body.Size = Vector3.new(1.4, 1.6, 2.6) -- teardrop via stretch

	-- Glowing belly stripe (neon underside)
	local belly = sphere("Belly", Vector3.new(0.9, 0.5, 2.2), Color3.fromHex("#22D3EE"), Enum.Material.Neon, m)
	weld(body, belly, CFrame.new(0, -0.55, 0))
	local bl = Instance.new("PointLight"); bl.Color=Color3.fromHex("#22D3EE"); bl.Range=6; bl.Brightness=0.7; bl.Parent=belly

	-- Head (merged with body front)
	local head = sphere("Head", Vector3.new(1.1, 1.1, 0.9), Color3.fromHex("#155E75"), Enum.Material.SmoothPlastic, m)
	weld(body, head, CFrame.new(0, 0.1, -1.4))

	glowEye(m, head, CFrame.new(-0.3, 0.1, -0.4), Color3.fromHex("#22D3EE"))
	glowEye(m, head, CFrame.new( 0.3, 0.1, -0.4), Color3.fromHex("#22D3EE"))

	-- Side fins
	local finShape = Vector3.new(0.9, 0.12, 0.6)
	local finL = part("FinL", finShape, Color3.fromHex("#0C4A6E"), Enum.Material.SmoothPlastic, m)
	weld(body, finL, CFrame.new(-0.9, 0.1, 0.1) * CFrame.Angles(0,0,math.rad(35)))
	local finR = part("FinR", finShape, Color3.fromHex("#0C4A6E"), Enum.Material.SmoothPlastic, m)
	weld(body, finR, CFrame.new( 0.9, 0.1, 0.1) * CFrame.Angles(0,0,math.rad(-35)))

	-- Tail fin
	local tailFin = part("TailFin", Vector3.new(0.1, 1.1, 0.6), Color3.fromHex("#0C4A6E"), Enum.Material.SmoothPlastic, m)
	weld(body, tailFin, CFrame.new(0, 0.0, 1.45))

	-- Stubby bottom fins instead of legs (Gloomfin floats)
	addLeg(m, body, CFrame.new(-0.4, -0.9, -0.3))
	addLeg(m, body, CFrame.new( 0.4, -0.9, -0.3))

	finalize(m, body, "gloomfin", "Rare")
end

-- ════════════════════════════════════════════
-- 5. CRUNCHBACK — low armored shell, wedge plate, claws
-- ════════════════════════════════════════════
local function buildCrunchback()
	local m = Instance.new("Model"); m.Name = "crunchback"

	local body = part("HumanoidRootPart", Vector3.new(2.6, 0.9, 2.2), Color3.fromHex("#713F12"), Enum.Material.SmoothPlastic, m)

	-- Armored shell on top (wedge shape)
	local shell = part("Shell", Vector3.new(2.3, 0.9, 2.0), Color3.fromHex("#431407"), Enum.Material.DiamondPlate, m)
	local shellMesh = Instance.new("SpecialMesh")
	shellMesh.MeshType = Enum.MeshType.Wedge
	shellMesh.Scale = Vector3.new(1, 1, 1)
	shellMesh.Parent = shell
	weld(body, shell, CFrame.new(0, 0.7, 0))

	-- Shell plates (3 decorative strips)
	for i = 1, 3 do
		local plate = part("ShellPlate", Vector3.new(2.1, 0.12, 0.28), Color3.fromHex("#78350F"), Enum.Material.DiamondPlate, m)
		weld(body, plate, CFrame.new(0, 0.6, -0.5 + (i-1)*0.5))
	end

	-- Head (low, wide)
	local head = sphere("Head", Vector3.new(1.2, 0.85, 1.0), Color3.fromHex("#92400E"), Enum.Material.SmoothPlastic, m)
	weld(body, head, CFrame.new(0, 0.1, -1.5))

	glowEye(m, head, CFrame.new(-0.32, 0.1, -0.45), Color3.fromHex("#F59E0B"))
	glowEye(m, head, CFrame.new( 0.32, 0.1, -0.45), Color3.fromHex("#F59E0B"))

	-- Stubby claws (front)
	local function claw(offset)
		local c = part("Claw", Vector3.new(0.5, 0.4, 0.6), Color3.fromHex("#451A03"), Enum.Material.DiamondPlate, m)
		weld(body, c, offset)
	end
	claw(CFrame.new(-1.1, -0.45, -0.8))
	claw(CFrame.new( 1.1, -0.45, -0.8))

	-- Legs
	addLeg(m, body, CFrame.new(-1.0, -0.55, -0.3))
	addLeg(m, body, CFrame.new( 1.0, -0.55, -0.3))
	addLeg(m, body, CFrame.new(-1.0, -0.55,  0.7))
	addLeg(m, body, CFrame.new( 1.0, -0.55,  0.7))

	finalize(m, body, "crunchback", "Epic")
end

-- ════════════════════════════════════════════
-- 6. VEXLING — wispy ghost body, fading tail, hollow dark eyes
-- ════════════════════════════════════════════
local function buildVexling()
	local m = Instance.new("Model"); m.Name = "vexling"
	local VOID_COLOR = Color3.fromHex("#4C1D95")

	-- Semi-transparent main body
	local body = sphere("HumanoidRootPart", Vector3.new(1.5, 2.0, 1.5), VOID_COLOR, Enum.Material.SmoothPlastic, m)
	body.Transparency = 0.2

	-- Head
	local head = sphere("Head", Vector3.new(1.2, 1.2, 1.0), Color3.fromHex("#5B21B6"), Enum.Material.SmoothPlastic, m)
	head.Transparency = 0.2
	weld(body, head, CFrame.new(0, 1.1, -0.2))

	-- Hollow dark eyes (no glow — completely black)
	local eyeL = sphere("Eye", Vector3.new(0.4, 0.4, 0.4), Color3.new(0,0,0), Enum.Material.Neon, m)
	weld(head, eyeL, CFrame.new(-0.3, 0.05, -0.48))
	local eyeR = sphere("Eye", Vector3.new(0.4, 0.4, 0.4), Color3.new(0,0,0), Enum.Material.Neon, m)
	weld(head, eyeR, CFrame.new( 0.3, 0.05, -0.48))

	-- Ghost tail (3 progressively more transparent segments)
	for i = 1, 3 do
		local seg = sphere("TailSeg", Vector3.new(0.8 - i*0.15, 0.8 - i*0.15, 0.8 - i*0.15), VOID_COLOR, Enum.Material.SmoothPlastic, m)
		seg.Transparency = 0.2 + i * 0.22
		weld(body, seg, CFrame.new(0, -1.0 - i*0.6, i*0.2))
	end

	-- Dark particle aura
	local aura = Instance.new("ParticleEmitter")
	aura.Color = ColorSequence.new(Color3.fromHex("#6B21A8"), Color3.fromHex("#4C1D95"))
	aura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 0.0),
	})
	aura.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 1.0),
	})
	aura.Speed = NumberRange.new(0.5, 1.5)
	aura.Rate = 15
	aura.Lifetime = NumberRange.new(1.5, 2.5)
	aura.SpreadAngle = Vector2.new(180, 180)
	aura.Parent = body

	-- Rim light (purple)
	local rl = Instance.new("PointLight")
	rl.Color = Color3.fromHex("#6B21A8")
	rl.Range = 8
	rl.Brightness = 0.5
	rl.Parent = body

	-- No physical legs — it floats
	-- (Humanoid with no gravity effectively in a BodyVelocity arrangement)

	finalize(m, body, "vexling", "Void")
end

-- ── Build all 6 ───────────────────────────────────────────────────────────
buildBlobkin()
buildSpikemaw()
buildFluffalo()
buildGloomfin()
buildCrunchback()
buildVexling()

print("[BUILDER] All 6 creature templates built in ServerStorage.Creatures")
