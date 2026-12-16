-- ModuleScript | 위치: ServerScriptService > MonsterLooks
-- 몬스터 외형: 투명한 히트박스(HumanoidRootPart) 안에 파트를 조립해 짐승·사람 모양을 만든다.
-- 모든 파트는 히트박스에 용접되어 같이 움직인다. (물리 계산 없음: Massless, CanCollide=false)
-- 다리·꼬리처럼 흔들리는 부분은 Weld(이름 "Swing")로 붙이고 속성을 달아 둔다:
--   Amp(흔들 각도, 도) / Phase(박자 0~1) / Axis("X" 앞뒤, "Y" 좌우)
-- 클라이언트 MonsterAnim이 움직일 때만 이 값으로 흔들어 준다.
-- 새 몬스터 외형은 LOOKS 표에 함수를 추가하면 된다. (없으면 네발 짐승 기본형)

local M = {}

local SM = Enum.Material.SmoothPlastic
local FAB = Enum.Material.Fabric
local BLACK = Color3.fromRGB(20, 16, 14)
local WHITE = Color3.fromRGB(240, 236, 226)
local RED = Color3.fromRGB(190, 40, 34)

-- 조립 도구: root 기준 좌표(로컬, -Z가 앞, 바닥 = -s/2)
local function kit(model, root)
	local K = {}
	local function base(name, size, color, mat, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = mat or SM
		if shape then
			p.Shape = shape
		end
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		return p
	end
	-- 고정 파트
	function K.part(name, size, cf, color, mat, shape)
		local p = base(name, size, color, mat, shape)
		p.CFrame = root.CFrame * cf
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		p.Parent = model
		return p
	end
	function K.ball(name, d, cf, color, mat)
		return K.part(name, Vector3.new(d, d, d), cf, color, mat, Enum.PartType.Ball)
	end
	-- 흔들리는 파트: pivot(관절 위치) 에서 offset 만큼 떨어진 곳에 달린다
	function K.swing(name, size, pivot, offset, color, amp, phase, axis, mat, shape)
		local p = base(name, size, color, mat, shape)
		local w = Instance.new("Weld")
		w.Name = "Swing"
		w.Part0 = root
		w.Part1 = p
		w.C0 = pivot
		w.C1 = offset:Inverse()
		w:SetAttribute("Amp", amp)
		w:SetAttribute("Phase", phase)
		w:SetAttribute("Axis", axis or "X")
		w.Parent = p
		p.CFrame = root.CFrame * pivot * offset
		p.Parent = model
		return p
	end
	function K.eyes(headCF, spread, d, color)
		for _, sx in ipairs({ -1, 1 }) do
			K.ball("Eye", d, headCF * CFrame.new(sx * spread, 0, 0), color or BLACK)
		end
	end
	return K
end
M.kit = kit

---------------------------------------------------------------------
-- 네발 짐승 기본형
---------------------------------------------------------------------
-- o: { L, H, W (몸통 비율), leg, legW, head, snout, ears = "point"|"round", tail = "up"|"bushy"|"short"|"long",
--      color, belly, nose, eye, tusks, stripes, mane }
local function quadruped(K, s, o)
	local L, H, Wd = s * o.L, s * o.H, s * o.W
	local legLen = s * o.leg
	local legW = s * (o.legW or 0.12)
	local bottom = -s / 2
	local bodyY = bottom + legLen + H / 2
	local body = CFrame.new(0, bodyY, 0)
	K.part("Body", Vector3.new(Wd, H, L), body, o.color)
	if o.belly then
		K.part("Belly", Vector3.new(Wd * 0.8, H * 0.3, L * 0.8), body * CFrame.new(0, -H * 0.38, 0), o.belly)
	end
	if o.mane then
		K.part("Mane", Vector3.new(Wd * 1.12, H * 1.1, L * 0.35), body * CFrame.new(0, H * 0.05, -L * 0.33), o.mane)
	end
	if o.stripes then
		for i = -2, 2 do
			K.part("Stripe", Vector3.new(Wd * 1.04, H * 0.55, L * 0.06), body * CFrame.new(0, H * 0.24, i * L * 0.18), o.stripes)
		end
	end
	-- 머리
	local hs = s * o.head
	local headCF = body * CFrame.new(0, H * 0.3, -L / 2 - hs * 0.3)
	K.part("Head", Vector3.new(hs * 0.9, hs * 0.85, hs), headCF, o.color)
	local sn = s * (o.snout or 0.16)
	local snoutCF = headCF * CFrame.new(0, -hs * 0.18, -hs * 0.5 - sn * 0.4)
	K.part("Snout", Vector3.new(hs * 0.5, hs * 0.42, sn), snoutCF, o.belly or o.color)
	K.part("Nose", Vector3.new(hs * 0.22, hs * 0.16, hs * 0.08), snoutCF * CFrame.new(0, hs * 0.13, -sn / 2), o.nose or BLACK)
	K.eyes(headCF * CFrame.new(0, hs * 0.12, -hs * 0.5), hs * 0.24, hs * 0.16, o.eye)
	if o.tusks then
		for _, sx in ipairs({ -1, 1 }) do
			K.part("Tusk", Vector3.new(hs * 0.08, hs * 0.3, hs * 0.08), snoutCF * CFrame.new(sx * hs * 0.24, hs * 0.05, -sn * 0.3) * CFrame.Angles(math.rad(-25), 0, sx * math.rad(-15)), WHITE)
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		if o.ears == "round" then
			K.ball("Ear", hs * 0.3, headCF * CFrame.new(sx * hs * 0.36, hs * 0.42, hs * 0.1), o.color)
		else
			local e = K.part("Ear", Vector3.new(hs * 0.12, hs * 0.38, hs * 0.26), headCF * CFrame.new(sx * hs * 0.3, hs * 0.55, hs * 0.12) * CFrame.Angles(0, 0, sx * math.rad(-12)), o.color)
			e.Shape = Enum.PartType.Wedge
		end
	end
	-- 다리 4개 (대각선끼리 같은 박자)
	for i, p in ipairs({ { -1, -1, 0 }, { 1, -1, 0.5 }, { -1, 1, 0.5 }, { 1, 1, 0 } }) do
		local hip = CFrame.new(p[1] * (Wd / 2 - legW * 0.6), bodyY - H * 0.3, p[2] * (L / 2 - legW * 0.8))
		K.swing("Leg" .. i, Vector3.new(legW, legLen + H * 0.3, legW), hip, CFrame.new(0, -(legLen + H * 0.3) / 2, 0), o.color, 28, p[3], "X")
	end
	-- 꼬리
	local tailBase = body * CFrame.new(0, H * 0.3, L / 2)
	if o.tail == "short" then
		K.ball("Tail", s * 0.12, tailBase, o.color)
	elseif o.tail == "bushy" then
		K.swing("Tail", Vector3.new(s * 0.16, s * 0.16, s * 0.42), tailBase, CFrame.Angles(math.rad(25), 0, 0) * CFrame.new(0, 0, s * 0.2), o.tailColor or o.color, 14, 0.25, "Y")
	elseif o.tail == "long" then
		K.swing("Tail", Vector3.new(s * 0.08, s * 0.08, s * 0.6), tailBase, CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(0, 0, s * 0.3), o.tailColor or o.color, 18, 0.25, "Y")
	else
		K.swing("Tail", Vector3.new(s * 0.08, s * 0.08, s * 0.34), tailBase, CFrame.Angles(math.rad(40), 0, 0) * CFrame.new(0, 0, s * 0.16), o.tailColor or o.color, 20, 0.25, "Y")
	end
	return headCF, body
end

---------------------------------------------------------------------
-- 사람형 (산적·두목·강시·원숭이)
---------------------------------------------------------------------
-- o: { skin, cloth, pants, belt, hat, hatColor, weapon, scale(몸 비율), armsForward, tail, beard, shoulder }
local function humanoid(K, s, o)
	local k = s / 5 -- 기준 크기 5에 맞춘 비율
	local bottom = -s / 2
	local legLen = 1.9 * k
	local torsoH = 1.9 * k
	local torsoY = bottom + legLen + torsoH / 2
	local torso = CFrame.new(0, torsoY, 0)
	K.part("Torso", Vector3.new(1.9 * k, torsoH, 1.0 * k), torso, o.cloth, FAB)
	if o.belt then
		K.part("Belt", Vector3.new(1.95 * k, 0.3 * k, 1.05 * k), torso * CFrame.new(0, -torsoH * 0.32, 0), o.belt, FAB)
	end
	if o.shoulder then
		for _, sx in ipairs({ -1, 1 }) do
			K.part("Pauldron", Vector3.new(0.9 * k, 0.45 * k, 1.2 * k), torso * CFrame.new(sx * 1.05 * k, torsoH * 0.42, 0), o.shoulder, Enum.Material.Metal)
		end
	end
	local headCF = torso * CFrame.new(0, torsoH / 2 + 0.6 * k, 0)
	K.part("Head", Vector3.new(1.05 * k, 1.1 * k, 1.05 * k), headCF, o.skin)
	K.eyes(headCF * CFrame.new(0, 0.12 * k, -0.53 * k), 0.24 * k, 0.16 * k, o.eye)
	if o.beard then
		K.part("Beard", Vector3.new(0.9 * k, 0.5 * k, 0.2 * k), headCF * CFrame.new(0, -0.4 * k, -0.5 * k), o.beard)
	end
	if o.hat == "band" then
		K.part("Headband", Vector3.new(1.1 * k, 0.22 * k, 1.1 * k), headCF * CFrame.new(0, 0.3 * k, 0), o.hatColor or RED, FAB)
	elseif o.hat == "qing" then
		-- 청나라 관모 + 이마의 부적
		K.part("Hat", Vector3.new(1.3 * k, 0.35 * k, 1.3 * k), headCF * CFrame.new(0, 0.62 * k, 0), BLACK, FAB)
		K.part("HatTop", Vector3.new(0.8 * k, 0.4 * k, 0.8 * k), headCF * CFrame.new(0, 0.95 * k, 0), BLACK, FAB)
		K.ball("HatButton", 0.3 * k, headCF * CFrame.new(0, 1.2 * k, 0), RED)
		K.part("Talisman", Vector3.new(0.5 * k, 1.0 * k, 0.04 * k), headCF * CFrame.new(0, -0.05 * k, -0.56 * k), Color3.fromRGB(240, 210, 80), FAB)
	elseif o.hat == "straw" then
		local h = K.part("Hat", Vector3.new(0.4 * k, 2.2 * k, 2.2 * k), headCF * CFrame.new(0, 0.6 * k, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(196, 168, 100), FAB)
		h.Shape = Enum.PartType.Cylinder
	end
	-- 팔 (강시는 앞으로 뻗은 채 고정)
	for i, sx in ipairs({ -1, 1 }) do
		local shoulder = torso * CFrame.new(sx * 1.25 * k, torsoH * 0.38, 0)
		local armLen = 1.8 * k
		if o.armsForward then
			K.part("Arm", Vector3.new(0.55 * k, 0.55 * k, armLen), shoulder * CFrame.new(0, 0, -armLen / 2 + 0.2 * k), o.cloth, FAB)
			K.part("Hand", Vector3.new(0.5 * k, 0.5 * k, 0.4 * k), shoulder * CFrame.new(0, 0, -armLen), o.skin)
		else
			local arm = K.swing("Arm" .. i, Vector3.new(0.6 * k, armLen, 0.6 * k), shoulder, CFrame.new(0, -armLen / 2 + 0.2 * k, 0), o.cloth, 24, i == 1 and 0.5 or 0, "X", FAB)
			if i == 2 and o.weapon then
				-- 오른손 무기 (칼날이 앞으로)
				local hand = arm.CFrame * CFrame.new(0, -armLen / 2, 0)
				local blade = Instance.new("Part")
				blade.Name = "Weapon"
				blade.Size = Vector3.new(0.15 * k, 0.4 * k, (o.weapon == "club" and 2.0 or 2.6) * k)
				blade.Color = o.weapon == "club" and Color3.fromRGB(110, 76, 46) or Color3.fromRGB(200, 204, 210)
				blade.Material = o.weapon == "club" and Enum.Material.Wood or Enum.Material.Metal
				blade.Anchored, blade.CanCollide, blade.CanTouch, blade.Massless, blade.CastShadow = false, false, false, true, false
				blade.CFrame = hand * CFrame.new(0, 0, -blade.Size.Z / 2 + 0.2 * k)
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = arm, blade
				w.Parent = blade
				blade.Parent = arm.Parent
			end
		end
	end
	-- 다리
	for i, sx in ipairs({ -1, 1 }) do
		local hip = torso * CFrame.new(sx * 0.48 * k, -torsoH / 2, 0)
		K.swing("Leg" .. i, Vector3.new(0.75 * k, legLen, 0.75 * k), hip, CFrame.new(0, -legLen / 2, 0), o.pants or o.cloth, o.hop and 6 or 28, i == 1 and 0.5 or 0, "X", FAB)
	end
	if o.tail then
		K.swing("Tail", Vector3.new(0.2 * k, 0.2 * k, 1.8 * k), torso * CFrame.new(0, -torsoH * 0.35, 0.5 * k), CFrame.Angles(math.rad(-35), 0, 0) * CFrame.new(0, 0, 0.9 * k), o.cloth, 20, 0.25, "Y")
	end
end

---------------------------------------------------------------------
-- 뱀 / 전갈
---------------------------------------------------------------------
local function snake(K, s, o)
	local bottom = -s / 2
	local n = 7
	for i = 1, n do
		local t = (i - 1) / (n - 1)
		local d = s * (0.34 - t * 0.2)
		local z = -s * 0.5 + t * s * 1.3
		K.swing("Seg" .. i, Vector3.new(d, d, d), CFrame.new(0, bottom + d / 2, -s * 0.5), CFrame.new(0, 0, z + s * 0.5), (i % 2 == 0) and (o.color2 or o.color) or o.color, 10 + t * 14, t * 1.5, "Y", SM, Enum.PartType.Ball)
	end
	-- 머리 (살짝 든 채)
	local headCF = CFrame.new(0, bottom + s * 0.42, -s * 0.72)
	K.part("Head", Vector3.new(s * 0.34, s * 0.22, s * 0.42), headCF, o.color)
	K.eyes(headCF * CFrame.new(0, s * 0.06, -s * 0.12), s * 0.12, s * 0.08, Color3.fromRGB(240, 200, 40))
	K.part("Tongue", Vector3.new(s * 0.05, s * 0.02, s * 0.16), headCF * CFrame.new(0, -s * 0.05, -s * 0.28), RED)
	K.part("Neck", Vector3.new(s * 0.22, s * 0.3, s * 0.22), CFrame.new(0, bottom + s * 0.26, -s * 0.58) * CFrame.Angles(math.rad(-30), 0, 0), o.color)
end

local function scorpion(K, s, o)
	local bottom = -s / 2
	local bodyY = bottom + s * 0.22
	local body = CFrame.new(0, bodyY, 0)
	K.part("Body", Vector3.new(s * 0.55, s * 0.22, s * 0.7), body, o.color)
	K.part("Head", Vector3.new(s * 0.4, s * 0.18, s * 0.25), body * CFrame.new(0, 0, -s * 0.45), o.color)
	K.eyes(body * CFrame.new(0, s * 0.1, -s * 0.55), s * 0.08, s * 0.06, BLACK)
	-- 집게
	for i, sx in ipairs({ -1, 1 }) do
		local sh = body * CFrame.new(sx * s * 0.25, 0, -s * 0.45)
		K.swing("Claw" .. i, Vector3.new(s * 0.1, s * 0.1, s * 0.4), sh, CFrame.Angles(0, sx * math.rad(-25), 0) * CFrame.new(0, 0, -s * 0.2), o.color, 12, i * 0.5, "Y")
		K.part("Pincer", Vector3.new(s * 0.22, s * 0.12, s * 0.22), sh * CFrame.new(sx * s * 0.17, 0, -s * 0.45), o.color2 or o.color)
	end
	-- 다리 6개
	for i = 1, 3 do
		for j, sx in ipairs({ -1, 1 }) do
			local hip = body * CFrame.new(sx * s * 0.26, 0, -s * 0.2 + (i - 1) * s * 0.22)
			K.swing("Leg" .. i .. j, Vector3.new(s * 0.36, s * 0.05, s * 0.05), hip, CFrame.Angles(0, 0, sx * math.rad(-35)) * CFrame.new(sx * s * 0.16, 0, 0), o.color2 or o.color, 20, ((i + j) % 2) * 0.5, "Y")
		end
	end
	-- 꼬리 (뒤에서 위로 돌아 올라간다)
	local prev = body * CFrame.new(0, 0, s * 0.35)
	for i = 1, 5 do
		local ang = math.rad(i * 34)
		local seg = prev * CFrame.Angles(ang / i * 1.0, 0, 0)
		seg = prev * CFrame.Angles(math.rad(34), 0, 0) * CFrame.new(0, 0, s * 0.13)
		K.ball("Tail" .. i, s * (0.2 - i * 0.015), seg, o.color)
		prev = seg * CFrame.new(0, 0, s * 0.1)
	end
	K.part("Stinger", Vector3.new(s * 0.08, s * 0.2, s * 0.08), prev * CFrame.new(0, -s * 0.05, 0) * CFrame.Angles(math.rad(40), 0, 0), BLACK)
end

---------------------------------------------------------------------
-- 몬스터별 설정
---------------------------------------------------------------------
local LOOKS = {
	wild_dog = function(K, s, d)
		quadruped(K, s, { L = 0.9, H = 0.36, W = 0.36, leg = 0.34, head = 0.38, snout = 0.2, ears = "point", tail = "up", color = d.color, belly = Color3.fromRGB(190, 160, 120) })
	end,
	wolf = function(K, s, d)
		quadruped(K, s, { L = 0.95, H = 0.36, W = 0.34, leg = 0.36, head = 0.36, snout = 0.24, ears = "point", tail = "bushy", color = d.color, belly = Color3.fromRGB(200, 200, 205), eye = Color3.fromRGB(230, 180, 40) })
	end,
	snow_wolf = function(K, s, d)
		quadruped(K, s, { L = 0.95, H = 0.36, W = 0.34, leg = 0.36, head = 0.36, snout = 0.24, ears = "point", tail = "bushy", color = d.color, belly = WHITE, eye = Color3.fromRGB(80, 170, 255), nose = Color3.fromRGB(60, 60, 70) })
	end,
	boar = function(K, s, d)
		quadruped(K, s, { L = 0.9, H = 0.46, W = 0.5, leg = 0.24, legW = 0.14, head = 0.42, snout = 0.16, ears = "point", tail = "short", color = d.color, mane = Color3.fromRGB(70, 50, 38), tusks = true, nose = Color3.fromRGB(150, 100, 90) })
	end,
	bear = function(K, s, d)
		quadruped(K, s, { L = 0.85, H = 0.48, W = 0.52, leg = 0.28, legW = 0.18, head = 0.38, snout = 0.14, ears = "round", tail = "short", color = d.color, belly = Color3.fromRGB(90, 70, 52) })
	end,
	tiger = function(K, s, d)
		quadruped(K, s, { L = 0.95, H = 0.36, W = 0.38, leg = 0.32, legW = 0.14, head = 0.36, snout = 0.14, ears = "round", tail = "long", color = d.color, belly = WHITE, stripes = BLACK, eye = Color3.fromRGB(240, 200, 40), tailColor = d.color })
	end,
	bandit = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(214, 170, 130), cloth = Color3.fromRGB(96, 84, 70), pants = Color3.fromRGB(60, 52, 44), belt = Color3.fromRGB(40, 30, 24), hat = "band", weapon = "club" })
	end,
	bandit_chief = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(200, 150, 110), cloth = Color3.fromRGB(110, 34, 30), pants = Color3.fromRGB(40, 30, 26), belt = Color3.fromRGB(200, 160, 60), hat = "band", hatColor = BLACK, weapon = "sword", beard = BLACK, shoulder = Color3.fromRGB(80, 80, 86) })
	end,
	mounted_bandit = function(K, s, d)
		-- 말 + 말 탄 도적 (말은 네발, 사람은 말 등 위)
		local _, body = quadruped(K, s, { L = 1.0, H = 0.34, W = 0.3, leg = 0.42, legW = 0.1, head = 0.3, snout = 0.26, ears = "point", tail = "bushy", color = Color3.fromRGB(110, 76, 50), tailColor = BLACK, mane = Color3.fromRGB(40, 28, 20) })
		local k = s / 5
		local seat = body * CFrame.new(0, s * 0.17 + 0.95 * k * 0.6, s * 0.05)
		K.part("RiderTorso", Vector3.new(1.6 * k, 1.7 * k, 0.9 * k), seat * CFrame.new(0, 0.5 * k, 0), Color3.fromRGB(80, 60, 44), FAB)
		local head = seat * CFrame.new(0, 1.85 * k, 0)
		K.part("RiderHead", Vector3.new(0.95 * k, 1.0 * k, 0.95 * k), head, Color3.fromRGB(205, 160, 120))
		K.eyes(head * CFrame.new(0, 0.1 * k, -0.48 * k), 0.22 * k, 0.14 * k)
		local hat = K.part("RiderHat", Vector3.new(0.3 * k, 2.0 * k, 2.0 * k), head * CFrame.new(0, 0.55 * k, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 50, 30), FAB)
		hat.Shape = Enum.PartType.Cylinder
		K.part("Spear", Vector3.new(0.15 * k, 0.15 * k, 5 * k), seat * CFrame.new(1.0 * k, 0.6 * k, -1.2 * k) * CFrame.Angles(math.rad(10), 0, 0), Color3.fromRGB(120, 86, 56), Enum.Material.Wood)
	end,
	jiangshi = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(170, 190, 180), cloth = Color3.fromRGB(40, 50, 90), pants = Color3.fromRGB(30, 36, 70), belt = Color3.fromRGB(180, 140, 50), hat = "qing", armsForward = true, hop = true, eye = Color3.fromRGB(200, 40, 40) })
	end,
	monkey = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(230, 190, 150), cloth = d.color, tail = true })
	end,
	snake = function(K, s, d)
		snake(K, s, { color = d.color, color2 = Color3.fromRGB(150, 180, 70) })
	end,
	scorpion = function(K, s, d)
		scorpion(K, s, { color = d.color, color2 = Color3.fromRGB(120, 80, 40) })
	end,
}

-- root: 몬스터의 HumanoidRootPart (히트박스). 외형을 만들고 히트박스는 투명하게 한다.
function M.build(model, root, id, def)
	local fn = LOOKS[id]
	local K = kit(model, root)
	local ok, err = pcall(function()
		if fn then
			fn(K, def.size, def)
		else
			quadruped(K, def.size, { L = 0.9, H = 0.4, W = 0.4, leg = 0.3, head = 0.36, ears = "point", tail = "up", color = def.color })
		end
	end)
	if not ok then
		warn("[MonsterLooks]", id, err)
		return false
	end
	root.Transparency = 1
	return true
end

return M
