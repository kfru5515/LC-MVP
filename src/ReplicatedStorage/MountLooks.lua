-- ModuleScript | 위치: ReplicatedStorage > MountLooks
-- 탈것(말) 모델을 파트로 조립한다. NPC·몬스터처럼 로블록스식 블록 모양.
--   MountLooks.build(skinId) → Model "Mount" (PrimaryPart = Body)
--   좌표: 안장 위(탄 사람 엉덩이 자리)가 원점, 앞 = -Z, 땅 = y -SADDLE.
--   관절(Motor6D): LegFL·LegFR·LegBL·LegBR(어깨·엉덩이), KneeFL·KneeFR·KneeBL·KneeBR(무릎), Neck, Tail → 클라이언트(MountClient)가 달리기 동작을 준다.
--   Body는 서버(Mounts)가 캐릭터 HumanoidRootPart에 Motor6D "MountRoot"로 붙인다.
-- 스킨(SKINS)은 색만 다르다. 속도는 모두 같다 (외형 상품으로 팔 수 있게 나눠 둠).

local MountLooks = {}

MountLooks.SADDLE = 4.6 -- 땅에서 안장까지 높이

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- coat: 몸, dark: 갈기·꼬리·발굽, light: 주둥이·발목, saddle / blanket / trim: 안장
MountLooks.SKINS = {
	horse = { name = "밤색 준마", coat = rgb(132, 78, 42), dark = rgb(46, 30, 22), light = rgb(196, 160, 120), saddle = rgb(120, 32, 28), blanket = rgb(40, 60, 110), trim = rgb(214, 170, 70) },
	white = { name = "백마", coat = rgb(232, 230, 224), dark = rgb(170, 166, 160), light = rgb(250, 246, 240), saddle = rgb(60, 40, 30), blanket = rgb(130, 30, 34), trim = rgb(214, 170, 70) },
	black = { name = "흑마", coat = rgb(38, 34, 36), dark = rgb(18, 16, 18), light = rgb(90, 80, 76), saddle = rgb(150, 30, 28), blanket = rgb(30, 30, 30), trim = rgb(214, 170, 70) },
}

local function part(model, name, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = model
	return p
end

-- 고정 용접 (Weld: 상대 위치를 C0에 적어 두므로 복제·이동 뒤에도 어긋나지 않는다)
local function weld(a, b)
	local w = Instance.new("Weld")
	w.Part0 = a
	w.Part1 = b
	w.C0 = a.CFrame:Inverse() * b.CFrame
	w.Parent = b
end

-- pivot(원점 기준 CFrame)에서 도는 관절
local function joint(name, p0, p1, pivot)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = p0.CFrame:Inverse() * pivot
	m.C1 = p1.CFrame:Inverse() * pivot
	m.Parent = p0
	return m
end

function MountLooks.build(skinId)
	local S = MountLooks.SKINS[skinId] or MountLooks.SKINS.horse
	local model = Instance.new("Model")
	model.Name = "Mount"
	local CF = CFrame.new
	local A = CFrame.Angles
	local r = math.rad

	-- 몸통 (안장 아래)
	-- 안장 둘레는 조금 좁게 (탄 사람 무릎이 말 옆구리 밖으로 나오게)
	local body = part(model, "Body", Vector3.new(1.9, 2.2, 5.4), CF(0, -1.25, 0.3), S.coat)
	model.PrimaryPart = body
	local chest = part(model, "Chest", Vector3.new(2.1, 2.0, 1.0), CF(0, -1.2, -2.65), S.coat)
	weld(body, chest)
	local rump = part(model, "Rump", Vector3.new(2.1, 2.1, 1.0), CF(0, -1.1, 3.05), S.coat)
	weld(body, rump)

	-- 안장·안장깔개·등자
	local blanket = part(model, "Blanket", Vector3.new(2.1, 0.14, 2.6), CF(0, -0.1, 0.35), S.blanket, Enum.Material.Fabric)
	weld(body, blanket)
	local seat = part(model, "Saddle", Vector3.new(1.8, 0.4, 1.9), CF(0, 0.08, 0.35), S.saddle, Enum.Material.Fabric)
	weld(body, seat)
	local cantle = part(model, "Cantle", Vector3.new(1.6, 0.5, 0.3), CF(0, 0.35, 1.2), S.saddle, Enum.Material.Fabric)
	weld(body, cantle)
	local pommel = part(model, "Pommel", Vector3.new(0.6, 0.5, 0.3), CF(0, 0.35, -0.55), S.trim, Enum.Material.Metal)
	weld(body, pommel)
	for _, x in ipairs({ -1, 1 }) do
		-- 등자: 탄 사람 발이 닿는 자리 (MountClient R15_POSE로 계산한 발 위치)
		local top = Vector3.new(x * 1.0, -0.2, 0.3)
		local foot = Vector3.new(x * 1.24, -1.25, -0.67)
		local strap = part(model, "Strap", Vector3.new(0.1, 0.1, (foot - top).Magnitude), CFrame.lookAt((top + foot) / 2, foot), S.dark)
		weld(body, strap)
		local stirrup = part(model, "Stirrup", Vector3.new(0.5, 0.14, 0.7), CF(foot.X, foot.Y - 0.05, foot.Z), S.trim, Enum.Material.Metal)
		weld(body, stirrup)
		local trim = part(model, "BlanketTrim", Vector3.new(0.1, 0.9, 2.6), CF(x * 1.0, -0.55, 0.35), S.trim, Enum.Material.Fabric)
		weld(body, trim)
	end

	-- 목·머리 (목 관절에서 고개를 끄덕인다)
	local neckPivot = CF(0, -0.7, -2.6)
	local neck = part(model, "Neck", Vector3.new(1.2, 2.7, 1.3), CF(0, 0.3, -3.15) * A(r(-35), 0, 0), S.coat)
	local mane = part(model, "Mane", Vector3.new(0.35, 2.6, 0.45), neck.CFrame * CF(0, 0.1, 0.7), S.dark)
	weld(neck, mane)
	local head = part(model, "Head", Vector3.new(1.1, 1.05, 2.1), CF(0, 1.55, -4.05) * A(r(-18), 0, 0), S.coat)
	weld(neck, head)
	local muzzle = part(model, "Muzzle", Vector3.new(0.95, 0.8, 0.7), head.CFrame * CF(0, -0.15, -1.0), S.light)
	weld(neck, muzzle)
	local forelock = part(model, "Forelock", Vector3.new(0.5, 0.25, 0.6), head.CFrame * CF(0, 0.6, 0.2), S.dark)
	weld(neck, forelock)
	for _, x in ipairs({ -1, 1 }) do
		local ear = part(model, "Ear", Vector3.new(0.25, 0.55, 0.25), head.CFrame * CF(x * 0.33, 0.75, 0.75), S.coat)
		weld(neck, ear)
		local eye = part(model, "Eye", Vector3.new(0.08, 0.2, 0.2), head.CFrame * CF(x * 0.56, 0.18, 0.1), rgb(20, 16, 14))
		weld(neck, eye)
		-- 굴레(고삐 고리)
		local ring = part(model, "Bit", Vector3.new(0.1, 0.25, 0.25), head.CFrame * CF(x * 0.5, -0.2, -0.85), S.trim, Enum.Material.Metal)
		weld(neck, ring)
	end
	local bridle = part(model, "Bridle", Vector3.new(1.16, 0.12, 0.12), head.CFrame * CF(0, -0.1, -0.6), S.dark)
	weld(neck, bridle)
	-- 고삐: 재갈에서 탄 사람 손까지 (MountClient R15_POSE의 손 자리)
	for _, x in ipairs({ -1, 1 }) do
		local a = (head.CFrame * CF(x * 0.5, -0.2, -0.85)).Position
		local b = Vector3.new(x * 0.46, 0.55, -1.1)
		local rein = part(model, "Rein", Vector3.new(0.07, 0.07, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), S.dark)
		weld(neck, rein)
	end
	joint("Neck", body, neck, neckPivot)

	-- 꼬리
	local tailPivot = CF(0, -0.35, 3.5)
	local tail = part(model, "Tail", Vector3.new(0.5, 2.3, 0.5), tailPivot * A(r(-25), 0, 0) * CF(0, -1.05, 0), S.dark)
	joint("Tail", body, tail, tailPivot)

	-- 다리: 넓적다리 →(무릎 관절)→ 정강이 → 발목(밝은 털) → 발굽
	local legs = {
		{ "LegFL", -0.65, -2.35 },
		{ "LegFR", 0.65, -2.35 },
		{ "LegBL", -0.68, 2.6 },
		{ "LegBR", 0.68, 2.6 },
	}
	local ground = -MountLooks.SADDLE
	for _, L in ipairs(legs) do
		local x, z = L[2], L[3]
		local pivotY = -2.15
		local upper = part(model, L[1], Vector3.new(0.75, 1.25, 0.8), CF(x, pivotY - 0.55, z), S.coat)
		local lowerH = (pivotY - 1.15) - (ground + 0.5)
		local lower = part(model, "Shin", Vector3.new(0.55, lowerH, 0.55), CF(x, pivotY - 1.15 - lowerH / 2, z), S.coat)
		local sock = part(model, "Sock", Vector3.new(0.6, 0.32, 0.6), CF(x, ground + 0.4, z), S.light)
		weld(lower, sock)
		local hoof = part(model, "Hoof", Vector3.new(0.66, 0.24, 0.7), CF(x, ground + 0.12, z - 0.03), S.dark)
		weld(lower, hoof)
		local knee = part(model, "KneeCap", Vector3.new(0.62, 0.3, 0.66), CF(x, pivotY - 1.15, z), S.coat)
		weld(upper, knee)
		joint(L[1], body, upper, CF(x, pivotY, z))
		joint("Knee" .. L[1]:sub(4), upper, lower, CF(x, pivotY - 1.15, z)) -- KneeFL·KneeFR·KneeBL·KneeBR
	end

	-- 발굽 먼지 (MountClient가 달리는 빠르기에 맞춰 Rate를 바꾼다)
	local dustAt = Instance.new("Attachment")
	dustAt.Name = "Dust"
	dustAt.Position = Vector3.new(0, ground + 1.25 + 0.2, 0.5) -- Body 기준 (Body 중심 y -1.25)
	dustAt.Parent = body
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(rgb(176, 156, 122))
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.6) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(0.5, 0.9)
	dust.Speed = NumberRange.new(1, 3)
	dust.SpreadAngle = Vector2.new(60, 20)
	dust.Rate = 0
	dust.LightEmission = 0
	dust.Parent = dustAt

	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = d == body or d.Name == "Neck" or d.Name:sub(1, 3) == "Leg"
		end
	end
	return model
end

return MountLooks
