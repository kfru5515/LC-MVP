-- ModuleScript | 위치: ServerStorage > _Chimneys (개발용 도구, 게임 중에는 쓰지 않는다)
-- 마을·고을·객잔·낙양 저잣거리 집 지붕에 벽돌 굴뚝과 밥 짓는 연기를 얹는다.
--   C.build()  : 예전 굴뚝을 지우고 다시 얹는다. 결과 문자열을 돌려준다.
--   지붕 위치는 집 모델 위에서 아래로 레이캐스트해 찾는다 (휘어진 지붕에도 뜨지 않게).
--   집마다 다 얹지 않고 고르게 일부만 (한 마을 2/3, 고을 5채, 객잔 전부, 저잣거리 3채).

local C = {}

local STACK_COLOR = Color3.fromRGB(96, 84, 74)
local CAP_COLOR = Color3.fromRGB(62, 58, 56)

local function part(parent, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function smoke(cap)
	local e = Instance.new("ParticleEmitter")
	e.Name = "ChimneySmoke"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(196, 192, 186), Color3.fromRGB(220, 218, 214))
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 4.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.6, 0.8), NumberSequenceKeypoint.new(1, 1) })
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(2, 3.2)
	e.SpreadAngle = Vector2.new(8, 8)
	e.Lifetime = NumberRange.new(5, 7)
	e.Acceleration = Vector3.new(0.8, 0.5, 0.3) -- 바람에 살짝 기운다
	e.Drag = 0.4
	e.Rate = 2.5
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-15, 15)
	e.Parent = cap
end

-- house 모델 지붕에 굴뚝 하나
local function addChimney(house, holder, sideSign)
	local cf, size = house:GetBoundingBox()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { house }
	-- 지붕 한쪽(용마루에서 조금 비켜) 자리를 찾는다
	for _, frac in ipairs({ { 0.28, 0.18 }, { 0.22, -0.2 }, { -0.25, 0.15 }, { 0.15, 0.05 } }) do
		local local_ = Vector3.new(size.X * frac[1] * sideSign, 0, size.Z * frac[2])
		local top = cf * CFrame.new(local_.X, size.Y / 2 + 6, local_.Z)
		local hit = workspace:Raycast(top.Position, Vector3.new(0, -(size.Y + 12), 0), params)
		if hit and hit.Normal.Y > 0.3 then
			local base = hit.Position.Y - 0.9 -- 지붕에 조금 박는다
			local h = 3.8
			local yaw = select(2, cf:ToEulerAnglesYXZ())
			local rot = CFrame.Angles(0, yaw, 0)
			local m = Instance.new("Model")
			m.Name = "Chimney"
			part(m, "Stack", Vector3.new(1.1, h, 1.1), CFrame.new(hit.Position.X, base + h / 2, hit.Position.Z) * rot, STACK_COLOR, Enum.Material.Brick)
			local cap = part(m, "Cap", Vector3.new(1.5, 0.3, 1.5), CFrame.new(hit.Position.X, base + h + 0.15, hit.Position.Z) * rot, CAP_COLOR, Enum.Material.Slate)
			smoke(cap)
			m.Parent = holder
			return true
		end
	end
	return false
end

function C.build()
	local world = workspace:FindFirstChild("World")
	if not world then
		return "World 폴더 없음"
	end
	-- 예전 굴뚝 지우기
	local holder = world:FindFirstChild("Chimneys")
	if holder then
		holder:Destroy()
	end
	holder = Instance.new("Folder")
	holder.Name = "Chimneys"
	holder.Parent = world

	local made, tried = 0, 0
	local function each(list, pick)
		for i, house in ipairs(list) do
			if pick(i) then
				tried += 1
				if addChimney(house, holder, (i % 2 == 0) and 1 or -1) then
					made += 1
				end
			end
		end
	end
	local land = world:FindFirstChild("Landscape")
	-- 마을(Hamlet): 집 3채 중 2채
	local hamlets = land and land:FindFirstChild("Hamlets")
	for _, h in ipairs(hamlets and hamlets:GetChildren() or {}) do
		local houses = {}
		for _, d in ipairs(h:GetChildren()) do
			if d:IsA("Model") and d.Name == "House" then
				table.insert(houses, d)
			end
		end
		each(houses, function(i)
			return i % 3 ~= 0
		end)
	end
	-- 고을(Towns): 집 12채 중 5채쯤
	local towns = land and land:FindFirstChild("Towns")
	for _, t in ipairs(towns and towns:GetChildren() or {}) do
		local houses = {}
		for _, d in ipairs(t:GetChildren()) do
			if d:IsA("Model") and d.Name == "House" then
				table.insert(houses, d)
			end
		end
		each(houses, function(i)
			return i % 5 == 1 or i % 5 == 3
		end)
	end
	-- 길가 객잔: 전부
	local roadside = land and land:FindFirstChild("Roadside")
	local inns = {}
	for _, d in ipairs(roadside and roadside:GetChildren() or {}) do
		if d:IsA("Model") and d.Name == "Inn" then
			table.insert(inns, d)
		end
	end
	each(inns, function()
		return true
	end)
	-- 낙양 저잣거리: 주루·객잔·약방
	local luoyang = world:FindFirstChild("낙양성")
	local market = luoyang and luoyang:FindFirstChild("Market")
	local shops = {}
	for _, name in ipairs({ "주루", "객잔", "약방" }) do
		local m = market and market:FindFirstChild(name)
		if m then
			table.insert(shops, m)
		end
	end
	each(shops, function()
		return true
	end)
	return string.format("굴뚝 %d개 (시도 %d)", made, tried)
end

return C
