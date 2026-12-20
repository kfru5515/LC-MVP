-- Script | 위치: ServerScriptService > Herbs
-- 약초 채집: 사냥터마다 둘레에 약초 무더기(풀잎 + 붉은 열매)를 몇 개 심는다. 가까이 가서 E를 1초 누르면 캔다.
--   권장 레벨 12 미만 사냥터 = 산삼, 12 이상 = 영지버섯 (가끔 다른 쪽도 나온다). 캐면 사라졌다가 RESPAWN초 뒤 다시 자란다.
--   약초는 먹거나(인벤토리에서 사용) 상점에 판다 (ItemData herb_*).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local PER_REGION = 3
local RESPAWN = 90
local RING = { 18, 55 } -- 사냥터 중심에서 이 거리 사이에 심는다

local folder = Instance.new("Folder")
folder.Name = "Herbs"
folder.Parent = workspace

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("World", 30) }

local function part(model, name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Grass
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	return p
end

-- 약초 무더기 모양 (잎 몇 장 + 열매/버섯 갓). kind = "ginseng" | "lingzhi"
local function build(pos, kind)
	local model = Instance.new("Model")
	model.Name = "HerbNode"
	local base = part(model, "Base", Vector3.new(2.2, 0.3, 2.2), CFrame.new(pos + Vector3.new(0, 0.15, 0)), Color3.fromRGB(70, 110, 50), Enum.Material.Grass)
	model.PrimaryPart = base
	local rng = Random.new()
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local cf = CFrame.new(pos + Vector3.new(math.cos(a) * 0.5, 0.8, math.sin(a) * 0.5))
			* CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(35))
		part(model, "Leaf", Vector3.new(1.4, 0.12, 0.5), cf, Color3.fromRGB(80, 150, 60):Lerp(Color3.fromRGB(140, 190, 80), rng:NextNumber()), Enum.Material.SmoothPlastic)
	end
	if kind == "lingzhi" then
		-- 영지버섯: 붉은 갈색 갓 두 개
		part(model, "Stem", Vector3.new(0.3, 0.7, 0.3), CFrame.new(pos + Vector3.new(0.3, 0.5, 0)), Color3.fromRGB(150, 110, 70), Enum.Material.Wood)
		part(model, "Cap", Vector3.new(0.3, 1.2, 1.2), CFrame.new(pos + Vector3.new(0.3, 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(170, 60, 40), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		part(model, "Cap2", Vector3.new(0.25, 0.8, 0.8), CFrame.new(pos + Vector3.new(-0.4, 0.6, 0.3)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 50, 35), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	else
		-- 산삼: 가운데 줄기 끝의 붉은 열매
		part(model, "Stem", Vector3.new(0.15, 1.4, 0.15), CFrame.new(pos + Vector3.new(0, 0.9, 0)), Color3.fromRGB(90, 140, 60), Enum.Material.SmoothPlastic)
		for i = 1, 4 do
			local a = i / 4 * math.pi * 2
			part(model, "Berry", Vector3.new(0.3, 0.3, 0.3), CFrame.new(pos + Vector3.new(math.cos(a) * 0.15, 1.65, math.sin(a) * 0.15)), Color3.fromRGB(220, 40, 40), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
	end
	-- 눈에 띄게: 은은한 반짝임
	local glow = Instance.new("ParticleEmitter")
	glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glow.Color = ColorSequence.new(Color3.fromRGB(200, 255, 160))
	glow.LightEmission = 1
	glow.Size = NumberSequence.new(0.25, 0)
	glow.Transparency = NumberSequence.new(0.2, 1)
	glow.Lifetime = NumberRange.new(0.8, 1.4)
	glow.Rate = 2
	glow.Speed = NumberRange.new(0.3, 0.8)
	glow.SpreadAngle = Vector2.new(180, 180)
	glow.Parent = base

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HerbPrompt"
	prompt.ActionText = "채집"
	prompt.ObjectText = kind == "lingzhi" and "영지버섯" or "산삼"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	model.Parent = folder
	return model, prompt
end

local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), rp)
	if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.75 then
		return hit.Position
	end
end

local function plant(spot)
	local kind = spot.kind
	if math.random() < 0.15 then
		kind = kind == "ginseng" and "lingzhi" or "ginseng" -- 가끔 다른 약초
	end
	local model, prompt = build(spot.pos, kind)
	spot.model = model
	prompt.Triggered:Connect(function(player)
		if spot.model ~= model or not model.Parent then
			return
		end
		local data = Api.getData(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not data or not root or (root.Position - spot.pos).Magnitude > 12 then
			return
		end
		spot.model = nil
		model:Destroy()
		local itemId = kind == "lingzhi" and "herb_lingzhi" or "herb_ginseng"
		local count = math.random() < 0.25 and 2 or 1
		Api.addItem(data, itemId, count)
		Api.notify(player, string.format("채집: %s x%d", kind == "lingzhi" and "영지버섯" or "산삼", count))
		Api.pushState(player)
		task.delay(RESPAWN, function()
			plant(spot)
		end)
	end)
end

-- 사냥터마다 둘레에 자리를 정한다
local spots = {}
for _, r in ipairs(WorldMap.regions) do
	local h = r.hunt and r.hunt[1]
	if h then
		local lo = tonumber(tostring(r.level or ""):match("(%d+)")) or 1
		local kind = lo >= 12 and "lingzhi" or "ginseng"
		local made = 0
		for _ = 1, 12 do
			if made >= PER_REGION then
				break
			end
			local a = math.random() * math.pi * 2
			local d = RING[1] + math.random() * (RING[2] - RING[1])
			local pos = groundAt(h.at.X + math.cos(a) * d, h.at.Z + math.sin(a) * d)
			if pos and not WorldConfig.isInSafeZone(pos) then
				table.insert(spots, { pos = pos, kind = kind })
				made += 1
			end
		end
	end
end
for i, spot in ipairs(spots) do
	plant(spot)
	if i % 10 == 0 then
		task.wait()
	end
end
