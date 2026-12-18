-- 개발용: 필드 나무·덤불을 고퀄 에셋(Yasu's Stylized Tree Pack, ServerStorage.YasuTreePack)으로 바꾸고
-- 모든 자연물을 지형 표면에 붙인다 (Studio 편집 모드에서 실행).
-- require(game.ServerStorage._Foliage).replaceAll()   -- 교체 + 접지
-- require(game.ServerStorage._Foliage).groundAll()    -- 접지만
local F = {}

local BROAD = { "Tree_01", "Tree_02", "Tree_03", "Tree_04", "Tree_05", "Tree_06", "Tree_09", "Tree_12", "Tree_14", "Tree_17", "Tree_18" }
local TALL = { "Tree_07", "Tree_08", "Tree_10", "Tree_13", "Tree_16" }
local BUSH = { "Bush_01", "Bush_02", "Bush_03" }

-- 잎 색: 넓은잎은 연두~초록, 소나무 대용(키 큰 나무)은 짙은 청록
local TINT = {
	Tree = {
		Color3.fromRGB(112, 150, 66), Color3.fromRGB(96, 138, 58), Color3.fromRGB(128, 160, 72),
		Color3.fromRGB(104, 146, 80), Color3.fromRGB(140, 150, 60), Color3.fromRGB(196, 120, 56),
	},
	Pine = { Color3.fromRGB(58, 98, 72), Color3.fromRGB(50, 88, 62), Color3.fromRGB(68, 108, 70) },
	Bush = { Color3.fromRGB(92, 136, 62), Color3.fromRGB(104, 146, 66), Color3.fromRGB(84, 124, 58) },
}

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }

local function ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1100, 0), rp)
	if not r then return nil end
	return r.Position, r.Normal, r.Material
end
F.ground = ground

local function bottomOffset(m)
	local cf, size = m:GetBoundingBox()
	return m:GetPivot().Position.Y - (cf.Position.Y - size.Y / 2), size
end

-- 모델 바닥을 (x, y, z)에 맞추되 경사에 따라 조금 더 묻는다
local function plant(m, pos, normal, yaw)
	local off, size = bottomOffset(m)
	local slope = 1 - math.clamp(normal.Y, 0, 1)
	local sink = 0.4 + slope * math.max(size.X, size.Z) * 0.35
	m:PivotTo(CFrame.new(pos.X, pos.Y + off - sink, pos.Z) * CFrame.Angles(0, yaw, 0))
end

local function pick(rnd, list)
	return list[rnd:NextInteger(1, #list)]
end

local function tintCanopy(m, color)
	for _, d in m:GetDescendants() do
		if d:IsA("SurfaceAppearance") and d.Parent and d.Parent.Name:find("Canopy") then
			pcall(function()
				d.Color = color
			end)
		end
		if d:IsA("BasePart") and d.Name:find("Canopy") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
end

local function make(kind, rnd, height)
	local pack = game.ServerStorage:FindFirstChild("YasuTreePack")
	local src
	if kind == "Bush" then
		src = pack.Models_Bushes.Models[pick(rnd, BUSH)]
	elseif kind == "Pine" then
		src = pack.Models_Trees.Models[pick(rnd, TALL)]
	else
		src = pack.Models_Trees.Models[pick(rnd, BROAD)]
	end
	local m = src:Clone()
	local _, size = bottomOffset(m)
	m:ScaleTo(m:GetScale() * (height / size.Y))
	m.Name = kind
	tintCanopy(m, pick(rnd, TINT[kind]))
	if kind == "Bush" then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CastShadow = false
				d.CanCollide = false
			end
		end
	end
	return m
end

F.make = make
F.plant = plant

-- 기존 모델의 위치·크기를 그대로 써서 새 에셋으로 바꾼다
function F.replaceIn(folder, kinds)
	local rnd = Random.new(20261218)
	local swapped, grounded, removed = 0, 0, 0
	for i, old in folder:GetChildren() do
		local kind = old.Name
		if old:IsA("Model") and kinds[kind] then
			local cf, size = old:GetBoundingBox()
			local pos, normal, mat = ground(cf.Position.X, cf.Position.Z)
			if not pos or mat == Enum.Material.Water or normal.Y < 0.55 then
				old:Destroy()
				removed += 1
			else
				local target = math.clamp(size.Y * kinds[kind] * rnd:NextNumber(0.85, 1.15), 6, 70)
				local m = make(kind, rnd, target)
				plant(m, pos, normal, rnd:NextNumber(0, math.pi * 2))
				m.Parent = folder
				old:Destroy()
				swapped += 1
			end
		elseif old:IsA("Model") then
			-- 바위 등은 접지만
			local cf = old:GetBoundingBox()
			local pos, normal = ground(cf.Position.X, cf.Position.Z)
			if pos then
				local off, size = bottomOffset(old)
				old:PivotTo(old:GetPivot() + Vector3.new(0, pos.Y + off - size.Y * 0.25 - old:GetPivot().Position.Y, 0))
				grounded += 1
			end
		end
		if i % 40 == 0 then
			task.wait()
		end
	end
	return swapped, grounded, removed
end

function F.replaceAll()
	local s, g, r = F.replaceIn(workspace.Nature, { Tree = 1.35, Pine = 1.3, Bush = 0.9 })
	-- 문파 마당의 장식 소나무
	local s2 = 0
	for _, v in workspace.World.Villages:GetChildren() do
		local deco = v:FindFirstChild("Deco")
		if deco then
			local a = F.replaceIn(deco, { Pine = 1.4 })
			s2 += a
		end
	end
	return ("swapped %d (+%d in compounds), rocks grounded %d, removed %d"):format(s, s2, g, r)
end

function F.groundAll()
	local n = 0
	for i, m in workspace.Nature:GetChildren() do
		local cf = m:GetBoundingBox()
		local pos, normal = ground(cf.Position.X, cf.Position.Z)
		if pos then
			plant(m, pos, normal, select(2, m:GetPivot():ToEulerAnglesYXZ()))
			n += 1
		end
		if i % 60 == 0 then
			task.wait()
		end
	end
	return "grounded " .. n
end

return F
