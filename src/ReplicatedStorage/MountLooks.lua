-- ModuleScript | 위치: ReplicatedStorage > MountLooks
-- 탈것(말) 모델을 파트로 조립한다. NPC·몬스터처럼 로블록스식 블록 모양.
--   MountLooks.build(skinId) → Model "Mount" (PrimaryPart = Body)
--   좌표: 안장 위(탄 사람 엉덩이 자리)가 원점, 앞 = -Z, 땅 = y -SADDLE.
--   관절(Motor6D): LegFL·LegFR·LegBL·LegBR(어깨·엉덩이), KneeFL·KneeFR·KneeBL·KneeBR(무릎), Neck, Tail → 클라이언트(MountClient)가 달리기 동작을 준다.
--   Body는 서버(Mounts)가 캐릭터 HumanoidRootPart에 Motor6D "MountRoot"로 붙인다.
-- 탈것 종류(kind): horse(말: 밤색 준마·백마·흑마) / ox(청우) / deer(백록) / tiger(백호·흑표) / qilin(기린)
--   모두 같은 뼈대 이름·같은 안장 높이(SADDLE)·같은 등자·고삐 자리라 탄 자세와 달리기 동작(MountClient)을 그대로 쓴다.
--   빠르기·레벨·값은 ItemData(type "mount")에 있다. 짐승마다 Body 속성 Paws(발굽 소리 대신 조용히), Call(부를 때 울음).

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
	-- 말이 아닌 탈것: kind로 몸 생김새를 정한다
	ox = { kind = "ox", name = "청우", coat = rgb(70, 98, 96), dark = rgb(34, 46, 46), light = rgb(150, 168, 156), horn = rgb(226, 214, 186), saddle = rgb(96, 64, 40), blanket = rgb(150, 120, 60), trim = rgb(196, 150, 70) },
	deer = { kind = "deer", name = "백록", coat = rgb(236, 230, 216), dark = rgb(150, 124, 96), light = rgb(255, 252, 244), horn = rgb(196, 164, 116), saddle = rgb(120, 40, 36), blanket = rgb(70, 120, 110), trim = rgb(214, 180, 90) },
	tiger = { kind = "tiger", name = "백호", coat = rgb(238, 236, 228), dark = rgb(30, 28, 32), light = rgb(255, 255, 252), eye = rgb(90, 170, 230), stripes = true, saddle = rgb(130, 30, 30), blanket = rgb(40, 40, 56), trim = rgb(214, 170, 70) },
	panther = { kind = "tiger", name = "흑표", coat = rgb(30, 28, 34), dark = rgb(14, 12, 16), light = rgb(60, 56, 64), eye = rgb(240, 200, 60), saddle = rgb(110, 24, 40), blanket = rgb(70, 20, 40), trim = rgb(190, 160, 90) },
	qilin = { kind = "qilin", name = "기린", coat = rgb(56, 132, 108), dark = rgb(26, 66, 56), light = rgb(230, 214, 150), horn = rgb(236, 196, 90), flame = rgb(255, 150, 60), saddle = rgb(150, 30, 30), blanket = rgb(200, 150, 50), trim = rgb(240, 200, 90) },
	-- 보따리 전용 외형 (기간제 「탈것 외형 변경권」, Mounts). 빠르기는 타는 탈것 그대로, 모습만 바뀐다
	--   deluxe: 화려한 장식 (decorate): 갑주(armor)·빛 줄(glow)·빛나는 눈(eye)·갈기/꼬리 빛(mane, glowTail)·뿔 빛(glowHorn)·줄무늬 빛(stripe)
	--   안장 테두리 빛(trimGlow)·이마 장식(crest)·늘어뜨린 마의(cloth)·등 뒤 법륜(halo)·주변 빛과 반짝이·발자국 잔상(Trail)·테마 입자(fx: ember 불씨 / petal 꽃잎 / spark 번개 / cloud 구름)
	redhare = { name = "적토마", coat = rgb(170, 42, 30), dark = rgb(50, 14, 12), light = rgb(226, 130, 96), saddle = rgb(30, 26, 26), blanket = rgb(40, 30, 30), trim = rgb(220, 170, 60),
		deluxe = { glow = rgb(255, 96, 40), glow2 = rgb(255, 210, 90), armor = rgb(212, 160, 60), mane = rgb(255, 80, 30), glowTail = true, eye = rgb(255, 220, 120), trimGlow = rgb(255, 190, 70), crest = true, fx = "ember", cloth = rgb(120, 16, 18) } },
	jadedeer = { kind = "deer", name = "옥록", coat = rgb(150, 212, 186), dark = rgb(60, 120, 100), light = rgb(236, 252, 244), horn = rgb(240, 236, 210), saddle = rgb(40, 80, 90), blanket = rgb(230, 230, 220), trim = rgb(200, 220, 230),
		deluxe = { glow = rgb(110, 255, 200), glow2 = rgb(225, 255, 245), armor = rgb(214, 226, 232), glowHorn = true, glowTail = true, eye = rgb(160, 255, 230), trimGlow = rgb(140, 255, 215), fx = "petal", cloth = rgb(236, 246, 240), halo = true } },
	goldtiger = { kind = "tiger", name = "금호", coat = rgb(222, 164, 58), dark = rgb(40, 26, 20), light = rgb(250, 232, 190), eye = rgb(220, 60, 50), stripes = true, saddle = rgb(30, 26, 30), blanket = rgb(120, 20, 24), trim = rgb(240, 210, 120),
		deluxe = { glow = rgb(255, 190, 50), glow2 = rgb(255, 245, 200), armor = rgb(58, 42, 36), stripe = rgb(255, 110, 20), eye = rgb(255, 60, 40), trimGlow = rgb(255, 200, 70), crest = true, fx = "spark", cloth = rgb(26, 22, 26) } },
	azureqilin = { kind = "qilin", name = "청린", coat = rgb(44, 86, 170), dark = rgb(20, 36, 90), light = rgb(210, 226, 250), horn = rgb(220, 230, 240), flame = rgb(90, 190, 255), saddle = rgb(30, 40, 90), blanket = rgb(230, 236, 250), trim = rgb(200, 220, 255),
		deluxe = { glow = rgb(80, 180, 255), glow2 = rgb(230, 245, 255), armor = rgb(200, 215, 240), glowHorn = true, eye = rgb(200, 240, 255), trimGlow = rgb(120, 200, 255), fx = "cloud", cloth = rgb(24, 40, 100), halo = true } },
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


---------------------------------------------------------------------
-- 화려한 장식 (보따리 전용 외형: SKINS[..].deluxe). 말·짐승 모두 이름 붙은 파트(Body·Chest·Rump·Neck·Head·Hoof·Paw ...)에 덧붙인다
---------------------------------------------------------------------
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function emitter(parent, tex, c1, c2, size, rate, life, speed, light)
	local e = Instance.new("ParticleEmitter")
	e.Name = "DeluxeFx"
	e.Texture = tex
	e.Color = ColorSequence.new(c1, c2 or c1)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life[1], life[2])
	e.Speed = NumberRange.new(speed[1], speed[2])
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = light or 1
	e.Rate = rate
	e.Parent = parent
	return e
end

local function decorate(model, S)
	local D = S.deluxe
	if not D then
		return
	end
	local CF = CFrame.new
	local A = CFrame.Angles
	local r = math.rad
	local neon, metal = Enum.Material.Neon, Enum.Material.Metal
	local body = model.PrimaryPart
	local chest, rump = model:FindFirstChild("Chest"), model:FindFirstChild("Rump")
	local neck, head = model:FindFirstChild("Neck"), model:FindFirstChild("Head")
	local glow, glow2 = D.glow, D.glow2 or D.glow
	local function on(base, name, size, offset, color, mat)
		local q = part(model, name, size, base.CFrame * offset, color, mat)
		q.CastShadow = false
		weld(base, q)
		return q
	end

	-- 갑주: 가슴판(빛나는 보석), 목 가리개, 엉덩이 옆판, 얼굴 가리개 (+ 이마 깃)
	if D.armor then
		if chest then
			local cs = chest.Size
			on(chest, "Barding", Vector3.new(cs.X + 0.14, cs.Y * 0.72, 0.16), CF(0, -0.1, -cs.Z / 2 - 0.05), D.armor, metal)
			on(chest, "BardingEdge", Vector3.new(cs.X + 0.18, 0.1, 0.2), CF(0, -0.1 - cs.Y * 0.36, -cs.Z / 2 - 0.06), glow2, neon)
			on(chest, "BardingGem", Vector3.new(0.42, 0.42, 0.12), CF(0, 0.05, -cs.Z / 2 - 0.16) * A(0, 0, r(45)), glow, neon)
		end
		-- 엉덩이 장식판 (금속 + 보석)
		if rump then
			local rs = rump.Size
			on(rump, "Barding", Vector3.new(rs.X * 0.7, 0.12, rs.Z * 0.9), CF(0, rs.Y / 2 + 0.05, 0), D.armor, metal)
			on(rump, "BardingGem", Vector3.new(0.3, 0.12, 0.3), CF(0, rs.Y / 2 + 0.12, 0) * A(0, r(45), 0), glow, neon)
		end
		if neck then
			local ns = neck.Size
			on(neck, "Barding", Vector3.new(ns.X + 0.12, ns.Y * 0.6, 0.14), CF(0, 0, -ns.Z / 2 - 0.05), D.armor, metal)
		end
		if head then
			local hs = head.Size
			on(head, "Chanfron", Vector3.new(hs.X * 0.62, 0.12, hs.Z * 0.72), CF(0, hs.Y / 2 + 0.05, -hs.Z * 0.12), D.armor, metal)
			on(head, "ChanfronGem", Vector3.new(0.26, 0.1, 0.26), CF(0, hs.Y / 2 + 0.12, -hs.Z * 0.1) * A(0, r(45), 0), glow, neon)
			if D.crest then
				on(head, "Crest", Vector3.new(0.1, 0.9, 0.55), CF(0, hs.Y / 2 + 0.5, 0.15) * A(r(-25), 0, 0), glow, neon)
			end
		end
	end

	-- 옆구리 빛 줄
	local bs = body.Size
	for _, x in ipairs({ -1, 1 }) do
		on(body, "GlowLine", Vector3.new(0.06, 0.1, bs.Z * 0.85), CF(x * (bs.X / 2 + 0.03), -bs.Y * 0.32, 0), glow, neon)
	end

	-- 마의(馬衣): 안장 아래로 늘어뜨린 천, 빛나는 단과 술 (안장 자리 = 원점 기준, 등자보다 바깥)
	if D.cloth then
		local half = bs.X / 2 + 0.1
		for _, x in ipairs({ -1, 1 }) do
			local c = part(model, "Caparison", Vector3.new(0.08, 1.5, 3.4), CF(x * half, -0.85, 0.45), D.cloth, Enum.Material.Fabric)
			c.CastShadow = false
			weld(body, c)
			local hem = part(model, "CaparisonHem", Vector3.new(0.1, 0.14, 3.44), CF(x * (half + 0.01), -1.6, 0.45), glow, neon)
			hem.CastShadow = false
			weld(body, hem)
			local band = part(model, "CaparisonBand", Vector3.new(0.1, 0.1, 3.44), CF(x * (half + 0.01), -0.2, 0.45), D.armor or glow2, metal)
			band.CastShadow = false
			weld(body, band)
			local emblem = part(model, "CaparisonEmblem", Vector3.new(0.1, 0.5, 0.5), CF(x * (half + 0.02), -0.9, 0.45) * A(r(45), 0, 0), glow2, neon)
			emblem.CastShadow = false
			weld(body, emblem)
			for k = 0, 4 do
				local t = part(model, "Tassel", Vector3.new(0.12, 0.32, 0.12), CF(x * (half + 0.01), -1.82, -1.05 + k * 0.75), D.armor or glow2, metal)
				t.CastShadow = false
				weld(body, t)
			end
		end
	end

	-- 법륜(法輪): 탄 사람 등 뒤에 떠 있는 빛 고리
	if D.halo then
		local center = CF(0, 2.3, 1.45)
		local R, N = 1.25, 16
		for k = 1, N do
			local a = (k / N) * math.pi * 2
			-- 고리는 앞뒤를 바라보는 원 (XY 평면): z축으로 돌려 놓고 바깥으로 R
			local seg = part(model, "Halo", Vector3.new(2 * math.pi * R / N + 0.06, 0.14, 0.12), center * A(0, 0, a) * CF(0, R, 0), glow2, neon)
			seg.CastShadow = false
			weld(body, seg)
		end
		for k = 1, 8 do
			local a = (k / 8) * math.pi * 2
			local ray = part(model, "HaloRay", Vector3.new(0.06, 0.55, 0.06), center * A(0, 0, a) * CF(0, R + 0.4, 0), glow, neon)
			ray.CastShadow = false
			weld(body, ray)
		end
		local core = part(model, "HaloCore", Vector3.new(0.3, 0.3, 0.3), center * A(0, 0, r(45)), glow, neon)
		core.CastShadow = false
		core.Transparency = 0.2
		weld(body, core)
	end

	-- 눈·갈기·꼬리·뿔·줄무늬·안장 테두리를 빛나게
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local n = d.Name
			if n == "Eye" then
				d.Color, d.Material = D.eye or glow2, neon
			elseif (n == "Mane" or n == "Forelock") and D.mane then
				d.Color, d.Material = D.mane, neon
			elseif (n == "Tail" or n == "TailTip") and D.glowTail then
				d.Color, d.Material = D.mane or glow, neon
			elseif (n == "Antler" or n == "Horn" or n == "HornTip") and D.glowHorn then
				d.Color, d.Material = glow2, neon
			elseif n == "Stripe" and D.stripe then
				d.Color, d.Material = D.stripe, neon
			elseif (n == "BlanketTrim" or n == "Pommel" or n == "Stirrup") and D.trimGlow then
				d.Color, d.Material = D.trimGlow, neon
			end
		end
	end

	-- 주변 빛과 반짝이
	local light = Instance.new("PointLight")
	light.Color = glow
	light.Brightness = 2.4
	light.Range = 14
	light.Parent = body
	emitter(body, SPARK, glow, glow2, 0.5, 10, { 0.8, 1.4 }, { 0.4, 1.2 })

	-- 테마 입자
	if D.fx == "ember" then
		local e = emitter(body, FIRE, glow, glow2, 0.45, 14, { 0.5, 0.9 }, { 1, 2 })
		e.Acceleration = Vector3.new(0, 4, 0)
	elseif D.fx == "petal" then
		local e = emitter(body, SPARK, rgb(255, 200, 230), glow, 0.35, 8, { 1.6, 2.4 }, { 0.3, 0.8 }, 0.6)
		e.Acceleration = Vector3.new(0, -1.5, 0)
		e.RotSpeed = NumberRange.new(-90, 90)
	elseif D.fx == "spark" then
		local e = emitter(body, SPARK, glow2, glow, 0.6, 22, { 0.15, 0.35 }, { 4, 7 })
		e.Name = "DeluxeSpark"
	elseif D.fx == "cloud" then
		-- 발밑 구름은 발마다 (아래)
	end

	-- 발마다: 달리면 빛 잔상(Trail), 테마에 따라 불씨·구름
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "Hoof" or d.Name == "Paw") then
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, -0.05, 0)
			a0.Parent = d
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, 0.75, 0)
			a1.Parent = d
			local t = Instance.new("Trail")
			t.Name = "DeluxeTrail"
			t.Attachment0, t.Attachment1 = a0, a1
			t.Color = ColorSequence.new(glow, glow2)
			t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
			t.Lifetime = 0.35
			t.LightEmission = 1
			t.FaceCamera = true
			t.MinLength = 0.05
			t.Parent = d
			if D.fx == "ember" then
				emitter(d, FIRE, glow, glow2, 0.4, 10, { 0.25, 0.45 }, { 0.5, 1.5 })
			elseif D.fx == "cloud" then
				local c = emitter(d, SMOKE, glow2, glow, 1.2, 8, { 0.5, 0.8 }, { 0.3, 0.8 }, 0.4)
				c.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2) })
			end
		end
	end
end

local buildBeast -- 아래 (말이 아닌 탈것)

function MountLooks.build(skinId)
	local S = MountLooks.SKINS[skinId] or MountLooks.SKINS.horse
	if S.kind then
		return buildBeast(S)
	end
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
	decorate(model, S) -- 보따리 전용 외형이면 화려한 장식
	return model
end

---------------------------------------------------------------------
-- 말이 아닌 탈것 (청우·백록·백호/흑표·기린)
--   뼈대는 말과 같다: Body(PrimaryPart) · Neck · Tail · LegFL/FR/BL/BR · KneeFL/FR/BL/BR
--   안장 위가 원점, 앞 = -Z, 땅 = y -SADDLE. 등자·고삐 끝 자리도 말과 같다 (탄 자세를 그대로 쓴다)
---------------------------------------------------------------------
local SHAPE = {
	-- body/chest/rump: 몸통 크기, neck: 목 (크기·자리·기울기), head: 머리, leg: 다리 굵기와 자리(앞 z, 뒤 z, 좌우 x)
	ox = {
		body = Vector3.new(2.3, 2.5, 5.6), bodyY = -1.4, chest = Vector3.new(2.5, 2.5, 1.2), rump = Vector3.new(2.4, 2.3, 1.1),
		neck = { Vector3.new(1.6, 1.8, 1.6), CFrame.new(0, -0.9, -3.3) * CFrame.Angles(math.rad(-15), 0, 0) },
		head = { Vector3.new(1.5, 1.3, 1.9), CFrame.new(0, -0.55, -4.45) * CFrame.Angles(math.rad(10), 0, 0) },
		legW = 0.95, legZ = { -2.4, 2.55 }, legX = 0.78, upperH = 1.2,
		tail = { Vector3.new(0.25, 2.0, 0.25), -15 },
	},
	deer = {
		body = Vector3.new(1.7, 1.9, 5.0), bodyY = -1.2, chest = Vector3.new(1.85, 1.8, 0.9), rump = Vector3.new(1.85, 1.8, 0.9),
		neck = { Vector3.new(0.9, 2.6, 1.0), CFrame.new(0, 0.2, -3.2) * CFrame.Angles(math.rad(-38), 0, 0) },
		head = { Vector3.new(0.85, 0.85, 1.6), CFrame.new(0, 1.35, -4.15) * CFrame.Angles(math.rad(-14), 0, 0) },
		legW = 0.45, legZ = { -2.2, 2.35 }, legX = 0.55, upperH = 1.3,
		tail = { Vector3.new(0.45, 0.7, 0.3), -40 },
	},
	tiger = {
		body = Vector3.new(2.1, 1.9, 5.8), bodyY = -1.3, chest = Vector3.new(2.2, 2.0, 1.0), rump = Vector3.new(2.15, 1.9, 1.0),
		neck = { Vector3.new(1.5, 1.6, 1.5), CFrame.new(0, -0.75, -3.2) * CFrame.Angles(math.rad(-20), 0, 0) },
		head = { Vector3.new(1.7, 1.5, 1.6), CFrame.new(0, -0.2, -4.05) },
		legW = 0.85, legZ = { -2.45, 2.6 }, legX = 0.7, upperH = 1.25,
		tail = { Vector3.new(0.4, 3.0, 0.4), -55 },
	},
	qilin = {
		body = Vector3.new(1.9, 2.2, 5.4), bodyY = -1.25, chest = Vector3.new(2.1, 2.0, 1.0), rump = Vector3.new(2.1, 2.1, 1.0),
		neck = { Vector3.new(1.2, 2.7, 1.3), CFrame.new(0, 0.3, -3.15) * CFrame.Angles(math.rad(-35), 0, 0) },
		head = { Vector3.new(1.15, 1.1, 2.0), CFrame.new(0, 1.55, -4.05) * CFrame.Angles(math.rad(-18), 0, 0) },
		legW = 0.6, legZ = { -2.35, 2.6 }, legX = 0.66, upperH = 1.25,
		tail = { Vector3.new(0.5, 2.4, 0.5), -25 },
	},
}

function buildBeast(S)
	local P = SHAPE[S.kind]
	local model = Instance.new("Model")
	model.Name = "Mount"
	local CF = CFrame.new
	local A = CFrame.Angles
	local r = math.rad
	local ground = -MountLooks.SADDLE
	local kind = S.kind
	local fur = (kind == "qilin") and Enum.Material.SmoothPlastic or Enum.Material.Fabric

	-- 몸통
	local body = part(model, "Body", P.body, CF(0, P.bodyY, 0.3), S.coat, fur)
	model.PrimaryPart = body
	local halfZ = P.body.Z / 2
	local chest = part(model, "Chest", P.chest, CF(0, P.bodyY + 0.05, 0.3 - halfZ - P.chest.Z / 2 + 0.25), S.coat, fur)
	weld(body, chest)
	local rump = part(model, "Rump", P.rump, CF(0, P.bodyY + 0.1, 0.3 + halfZ + P.rump.Z / 2 - 0.25), S.coat, fur)
	weld(body, rump)
	local belly = part(model, "Belly", Vector3.new(P.body.X * 0.8, 0.3, P.body.Z * 0.7), CF(0, P.bodyY - P.body.Y / 2, 0.3), S.light, fur)
	weld(body, belly)

	-- 안장 (말과 같은 자리)
	local blanket = part(model, "Blanket", Vector3.new(P.body.X + 0.2, 0.14, 2.6), CF(0, -0.1, 0.35), S.blanket, Enum.Material.Fabric)
	weld(body, blanket)
	local seat = part(model, "Saddle", Vector3.new(1.8, 0.4, 1.9), CF(0, 0.08, 0.35), S.saddle, Enum.Material.Fabric)
	weld(body, seat)
	local cantle = part(model, "Cantle", Vector3.new(1.6, 0.5, 0.3), CF(0, 0.35, 1.2), S.saddle, Enum.Material.Fabric)
	weld(body, cantle)
	local pommel = part(model, "Pommel", Vector3.new(0.6, 0.5, 0.3), CF(0, 0.35, -0.55), S.trim, Enum.Material.Metal)
	weld(body, pommel)
	for _, x in ipairs({ -1, 1 }) do
		local top = Vector3.new(x * 1.0, -0.2, 0.3)
		local foot = Vector3.new(x * 1.24, -1.25, -0.67)
		local strap = part(model, "Strap", Vector3.new(0.1, 0.1, (foot - top).Magnitude), CFrame.lookAt((top + foot) / 2, foot), S.dark)
		weld(body, strap)
		local stirrup = part(model, "Stirrup", Vector3.new(0.5, 0.14, 0.7), CF(foot.X, foot.Y - 0.05, foot.Z), S.trim, Enum.Material.Metal)
		weld(body, stirrup)
		local trim = part(model, "BlanketTrim", Vector3.new(0.1, 0.9, 2.6), CF(x * (P.body.X / 2 + 0.06), -0.55, 0.35), S.trim, Enum.Material.Fabric)
		weld(body, trim)
	end

	-- 목·머리
	local neckCF = P.neck[2]
	local neckPivot = CF(0, P.bodyY + 0.5, 0.3 - halfZ)
	local neck = part(model, "Neck", P.neck[1], neckCF, S.coat, fur)
	local head = part(model, "Head", P.head[1], P.head[2], S.coat, fur)
	weld(neck, head)
	local hs = P.head[1]
	local function onHead(name, size, offset, color, mat)
		local q = part(model, name, size, head.CFrame * offset, color, mat or fur)
		weld(neck, q)
		return q
	end
	local eyeColor = S.eye or rgb(20, 16, 14)
	for _, x in ipairs({ -1, 1 }) do
		local eye = onHead("Eye", Vector3.new(0.08, 0.18, 0.22), CF(x * (hs.X / 2 + 0.02), hs.Y * 0.18, -hs.Z * 0.12), eyeColor, Enum.Material.SmoothPlastic)
		if S.eye then
			eye.Material = Enum.Material.Neon
		end
		-- 재갈 고리 (고삐가 여기서 손으로)
		onHead("Bit", Vector3.new(0.1, 0.25, 0.25), CF(x * (hs.X / 2 - 0.05), -hs.Y * 0.2, -hs.Z * 0.4), S.trim, Enum.Material.Metal)
	end
	if kind == "ox" then
		-- 넓적한 주둥이·코뚜레, 옆으로 뻗었다 위로 휘는 뿔, 어깨 혹
		onHead("Muzzle", Vector3.new(1.3, 0.85, 0.6), CF(0, -0.3, -hs.Z / 2 - 0.2), S.light)
		onHead("NoseRing", Vector3.new(0.5, 0.1, 0.1), CF(0, -0.55, -hs.Z / 2 - 0.52), S.trim, Enum.Material.Metal)
		for _, x in ipairs({ -1, 1 }) do
			onHead("Horn", Vector3.new(0.9, 0.3, 0.3), CF(x * (hs.X / 2 + 0.35), hs.Y / 2 - 0.05, 0.1) * A(0, 0, r(x * 12)), S.horn, Enum.Material.SmoothPlastic)
			onHead("HornTip", Vector3.new(0.24, 0.65, 0.24), CF(x * (hs.X / 2 + 0.75), hs.Y / 2 + 0.3, 0.05) * A(0, 0, r(-x * 20)), S.horn, Enum.Material.SmoothPlastic)
			onHead("Ear", Vector3.new(0.5, 0.2, 0.3), CF(x * (hs.X / 2 + 0.2), hs.Y * 0.15, 0.45), S.coat)
		end
		local hump = part(model, "Hump", Vector3.new(1.7, 0.7, 1.4), CF(0, P.bodyY + P.body.Y / 2 + 0.15, -1.85), S.coat, fur)
		weld(body, hump)
	elseif kind == "deer" then
		-- 가는 주둥이, 큰 귀, 가지 친 뿔, 등의 흰 점
		onHead("Muzzle", Vector3.new(0.65, 0.55, 0.6), CF(0, -0.15, -hs.Z / 2 - 0.15), S.light)
		onHead("Nose", Vector3.new(0.3, 0.2, 0.1), CF(0, -0.05, -hs.Z / 2 - 0.47), rgb(40, 30, 26), Enum.Material.SmoothPlastic)
		for _, x in ipairs({ -1, 1 }) do
			onHead("Ear", Vector3.new(0.55, 0.3, 0.2), CF(x * (hs.X / 2 + 0.2), hs.Y / 2 - 0.05, 0.45) * A(0, 0, r(x * 25)), S.coat)
			-- 뿔: 줄기 + 가지 셋
			local base = CF(x * 0.25, hs.Y / 2, 0.3)
			onHead("Antler", Vector3.new(0.14, 1.4, 0.14), base * A(r(-15), 0, r(-x * 18)) * CF(0, 0.7, 0), S.horn, Enum.Material.SmoothPlastic)
			onHead("Antler", Vector3.new(0.12, 0.8, 0.12), base * CF(x * 0.35, 1.1, -0.15) * A(r(-40), 0, r(-x * 40)), S.horn, Enum.Material.SmoothPlastic)
			onHead("Antler", Vector3.new(0.12, 0.9, 0.12), base * CF(x * 0.5, 1.5, 0.2) * A(r(25), 0, r(-x * 35)), S.horn, Enum.Material.SmoothPlastic)
			onHead("Antler", Vector3.new(0.1, 0.6, 0.1), base * CF(x * 0.2, 1.85, -0.05) * A(r(-10), 0, r(x * 10)), S.horn, Enum.Material.SmoothPlastic)
		end
		for i, v in ipairs({ { -0.7, 1.9 }, { 0.65, 2.3 }, { -0.6, -1.6 }, { 0.7, -1.2 }, { -0.75, 0.9 }, { 0.72, 1.4 } }) do
			local spot = part(model, "Spot", Vector3.new(0.08, 0.32, 0.32), CF(v[1] > 0 and P.body.X / 2 or -P.body.X / 2, P.bodyY + 0.45 - (i % 2) * 0.3, v[2]), S.light, fur)
			weld(body, spot)
		end
	elseif kind == "tiger" then
		-- 넓은 얼굴, 둥근 귀, 흰 볼털, 줄무늬
		onHead("Muzzle", Vector3.new(1.1, 0.7, 0.55), CF(0, -0.35, -hs.Z / 2 - 0.2), S.light)
		onHead("Nose", Vector3.new(0.4, 0.25, 0.12), CF(0, -0.05, -hs.Z / 2 - 0.5), S.stripes and rgb(210, 140, 150) or S.dark, Enum.Material.SmoothPlastic)
		for _, x in ipairs({ -1, 1 }) do
			onHead("Ear", Vector3.new(0.45, 0.45, 0.2), CF(x * (hs.X / 2 - 0.2), hs.Y / 2 + 0.15, 0.3), S.coat)
			onHead("EarIn", Vector3.new(0.25, 0.25, 0.05), CF(x * (hs.X / 2 - 0.2), hs.Y / 2 + 0.12, 0.19), S.dark)
			onHead("Cheek", Vector3.new(0.35, 0.7, 0.9), CF(x * (hs.X / 2 + 0.1), -0.25, -0.1), S.light)
		end
		if S.stripes then
			for k = 1, 3 do
				onHead("Stripe", Vector3.new(0.12, 0.06, 0.6), CF((k - 2) * 0.35, hs.Y / 2 + 0.02, -0.1) * A(0, r((k - 2) * 15), 0), S.dark)
			end
			for i = 1, 7 do
				local z = -2.4 + i * 0.72
				for _, x in ipairs({ -1, 1 }) do
					local st = part(model, "Stripe", Vector3.new(0.06, 1.3 - (i % 2) * 0.35, 0.22), CF(x * (P.body.X / 2 + 0.01), P.bodyY + 0.2, z) * A(r(x * (12 + (i % 3) * 6)), 0, 0), S.dark, fur)
					weld(body, st)
				end
			end
		end
	elseif kind == "qilin" then
		-- 용 머리 같은 얼굴, 뿔 둘, 불꽃 갈기, 등과 옆구리의 금빛 비늘
		onHead("Muzzle", Vector3.new(1.0, 0.8, 0.7), CF(0, -0.15, -hs.Z / 2 - 0.25), S.coat)
		onHead("Whisker", Vector3.new(1.6, 0.08, 0.08), CF(0, -0.35, -hs.Z / 2 - 0.4), S.horn, Enum.Material.Neon)
		for _, x in ipairs({ -1, 1 }) do
			onHead("Horn", Vector3.new(0.18, 1.4, 0.18), CF(x * 0.3, hs.Y / 2 + 0.5, 0.45) * A(r(-35), 0, r(-x * 10)), S.horn, Enum.Material.Metal)
			onHead("HornTip", Vector3.new(0.14, 0.6, 0.14), CF(x * 0.36, hs.Y / 2 + 1.2, 0.95) * A(r(-70), 0, 0), S.horn, Enum.Material.Metal)
			onHead("Ear", Vector3.new(0.25, 0.5, 0.25), CF(x * 0.45, hs.Y / 2 + 0.1, 0.75), S.coat)
		end
		local mane = part(model, "Mane", Vector3.new(0.45, 2.6, 0.5), neck.CFrame * CF(0, 0.1, 0.72), S.flame, Enum.Material.Neon)
		weld(neck, mane)
		for i = 1, 6 do
			local sc = part(model, "Scale", Vector3.new(P.body.X + 0.06, 0.12, 0.45), CF(0, P.bodyY - 0.35 - (i % 2) * 0.25, -2.0 + i * 0.75), S.light, Enum.Material.Metal)
			weld(body, sc)
		end
		local fire = Instance.new("ParticleEmitter")
		fire.Name = "Aura"
		fire.Texture = "rbxasset://textures/particles/fire_main.dds"
		fire.Color = ColorSequence.new(S.flame, S.horn)
		fire.LightEmission = 0.8
		fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		fire.Lifetime = NumberRange.new(0.3, 0.6)
		fire.Speed = NumberRange.new(1, 2)
		fire.Rate = 18
		fire.Parent = mane
	end
	-- 고삐
	for _, x in ipairs({ -1, 1 }) do
		local a = (head.CFrame * CF(x * (hs.X / 2 - 0.05), -hs.Y * 0.2, -hs.Z * 0.4)).Position
		local b = Vector3.new(x * 0.46, 0.55, -1.1)
		local rein = part(model, "Rein", Vector3.new(0.07, 0.07, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), S.dark)
		weld(neck, rein)
	end
	joint("Neck", body, neck, neckPivot)

	-- 꼬리 (호랑이는 길게 휘어 올라간다)
	local tailPivot = CF(0, P.bodyY + 0.6, 0.3 + halfZ + P.rump.Z - 0.3)
	local tsz, tang = P.tail[1], P.tail[2]
	local tail = part(model, "Tail", tsz, tailPivot * A(r(tang), 0, 0) * CF(0, -tsz.Y / 2 + 0.1, 0), kind == "qilin" and S.flame or (kind == "deer" and S.light or S.coat), kind == "qilin" and Enum.Material.Neon or fur)
	if kind == "tiger" then
		local tip = part(model, "TailTip", Vector3.new(0.42, 0.7, 0.42), tail.CFrame * CF(0, -tsz.Y / 2, 0), S.stripes and S.dark or S.dark, fur)
		weld(tail, tip)
	end
	joint("Tail", body, tail, tailPivot)

	-- 다리: 넓적다리 →(무릎)→ 정강이 → 발 (호랑이는 넓은 발, 나머지는 발굽)
	local w = P.legW
	local pivotY = P.bodyY - 0.9
	for _, L in ipairs({ { "LegFL", -1, P.legZ[1] }, { "LegFR", 1, P.legZ[1] }, { "LegBL", -1, P.legZ[2] }, { "LegBR", 1, P.legZ[2] } }) do
		local x, z = L[2] * P.legX, L[3]
		local upper = part(model, L[1], Vector3.new(w, P.upperH, w + 0.05), CF(x, pivotY - P.upperH / 2 + 0.1, z), S.coat, fur)
		local kneeY = pivotY - P.upperH + 0.1
		local footH = kind == "tiger" and 0.4 or 0.26
		local lowerH = kneeY - (ground + footH)
		local lower = part(model, "Shin", Vector3.new(w * 0.78, lowerH, w * 0.78), CF(x, kneeY - lowerH / 2, z), S.coat, fur)
		if kind == "tiger" then
			local paw = part(model, "Paw", Vector3.new(w + 0.15, footH, w + 0.35), CF(x, ground + footH / 2, z - 0.12), S.light, fur)
			weld(lower, paw)
		else
			local hoof = part(model, "Hoof", Vector3.new(w * 0.85, footH, w * 0.9), CF(x, ground + footH / 2, z - 0.03), kind == "qilin" and S.horn or S.dark, kind == "qilin" and Enum.Material.Metal or Enum.Material.SmoothPlastic)
			weld(lower, hoof)
			if kind == "qilin" then
				-- 발굽에 불꽃 (구름 위를 걷는 듯)
				local fx = Instance.new("ParticleEmitter")
				fx.Texture = "rbxasset://textures/particles/fire_main.dds"
				fx.Color = ColorSequence.new(S.flame)
				fx.LightEmission = 0.7
				fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
				fx.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
				fx.Lifetime = NumberRange.new(0.25, 0.45)
				fx.Speed = NumberRange.new(0.5, 1.5)
				fx.Rate = 10
				fx.Parent = hoof
			end
		end
		local knee = part(model, "KneeCap", Vector3.new(w * 0.85, 0.3, w * 0.9), CF(x, kneeY, z), S.coat, fur)
		weld(upper, knee)
		joint(L[1], body, upper, CF(x, pivotY, z))
		joint("Knee" .. L[1]:sub(4), upper, lower, CF(x, kneeY, z))
	end

	-- 발 먼지 (MountClient가 달리는 빠르기에 맞춰 Rate를 바꾼다)
	local dustAt = Instance.new("Attachment")
	dustAt.Name = "Dust"
	dustAt.Position = Vector3.new(0, ground - P.bodyY + 0.2, 0.5)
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
	dust.Parent = dustAt

	body:SetAttribute("Paws", kind == "tiger") -- 발굽 소리 대신 조용히
	body:SetAttribute("Call", (kind == "tiger" and "growl1") or (kind == "qilin" and "neigh") or "") -- 부를 때 울음
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = d == body or d.Name == "Neck" or d.Name:sub(1, 3) == "Leg"
		end
	end
	decorate(model, S) -- 보따리 전용 외형이면 화려한 장식
	return model
end

return MountLooks
