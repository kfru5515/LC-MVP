-- ModuleScript | 위치: ServerScriptService > MonsterLooks
-- 몬스터 외형: 투명한 히트박스(HumanoidRootPart) 안에 파트를 조립해 짐승·사람 모양을 만든다.
-- 로블록스 캐릭터처럼 각진 블록으로 만든다 (BLOCKY): 타원체·원기둥·공으로 주문한 파트도 상자로 만들고
-- 조금 줄여 부피를 맞춘다. 사람형 몬스터의 머리는 로블록스 머리(SpecialMesh Head)를 쓴다.
-- 모든 파트는 히트박스에 용접되어 같이 움직인다. (물리 계산 없음: Massless, CanCollide=false)
-- 다리·꼬리처럼 흔들리는 부분은 Motor6D(이름 "Swing")로 붙이고 속성을 달아 둔다:
--   Amp(흔들 각도, 도) / Phase(박자 0~1) / Axis("X" 앞뒤, "Y" 좌우)
-- 흔들리는 파트에 붙은 부속(발·소매 등)은 그 파트에 용접되어 같이 흔들린다.
-- 관절: K.swingOn 으로 흔들리는 파트에 또 흔들리는 파트(정강이·아래팔)를 단다. Mode "bend" 면
--   한쪽으로만 굽는다(무릎·팔꿈치). 관절 자리에는 공(Joint)을 넣어 이음매를 둥글게 깎는다.
-- 클라이언트 MonsterAnim이 움직일 때만 이 값으로 흔들어 준다.
-- 새 몬스터 외형은 LOOKS 표에 함수를 추가하면 된다. (없으면 네발 짐승 기본형)

local M = {}
local Faces = require(game:GetService("ReplicatedStorage"):WaitForChild("Faces"))
-- 지금 만드는 몬스터 (M.build가 정한다): 사람형이 저마다 다른 얼굴·옷차림이 되게 쓴다
local CURRENT = { id = "", def = {} }

local SM = Enum.Material.SmoothPlastic
local FAB = Enum.Material.Fabric
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.Wood
local LEATHER = Enum.Material.Leather
local BLACK = Color3.fromRGB(20, 16, 14)
local WHITE = Color3.fromRGB(240, 236, 226)
local IVORY = Color3.fromRGB(232, 222, 196)
local RED = Color3.fromRGB(190, 40, 34)
local PINK = Color3.fromRGB(200, 120, 120)
local STEEL = Color3.fromRGB(196, 202, 210)

local function shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
M.shade = shade

-- 조립 도구: root 기준 좌표(로컬, -Z가 앞, 바닥 = -s/2)
-- shape: nil(상자) | "ell"(타원체) | "cyl"(세로 원기둥, Y축) | Enum.PartType 값
-- 원기둥은 Part.Shape=Cylinder(길이가 X축)를 Z축으로 90도 돌려 세운다. 부속을 붙일 때는 돌리기 전 좌표(길이 = Y)를 쓴다.
local CYLROT = CFrame.Angles(0, 0, math.rad(90))
local NOROT = CFrame.new()
local BLOCKY = true

local function kit(model, root)
	local K = {}
	local cyl = setmetatable({}, { __mode = "k" })
	local function frame(p)
		return cyl[p] and p.CFrame * CYLROT:Inverse() or p.CFrame
	end
	local function base(name, size, color, mat, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = mat or SM
		if BLOCKY then
			-- 둥근 모양 → 블록. 타원체·공은 같은 크기 상자보다 작아 보이므로 줄인다
			if shape == "ell" then
				size = size * 0.84
				p.Size = size
				shape = nil
			elseif shape == Enum.PartType.Ball then
				size = size * 0.8
				p.Size = size
				shape = nil
			elseif shape == Enum.PartType.Cylinder then
				shape = nil
			elseif shape == "cyl" then
				p.Size = Vector3.new(size.Y, size.X * 0.9, size.Z * 0.9)
				cyl[p] = true
				shape = false
			end
		end
		if shape == false then
			-- (블록으로 바꾼 세로 원기둥: 크기·방향만 원기둥과 같게)
		elseif shape == "ell" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		elseif shape == "cyl" then
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(size.Y, size.X, size.Z)
			cyl[p] = true
		elseif shape then
			p.Shape = shape
		end
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if K.track then
			table.insert(K.track, p) -- 머리처럼 나중에 관절로 묶을 부위를 모은다
		end
		return p
	end
	-- 고정 파트 (히트박스에 용접)
	function K.part(name, size, cf, color, mat, shape)
		local p = base(name, size, color, mat, shape)
		p.CFrame = root.CFrame * cf * (cyl[p] and CYLROT or NOROT)
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		p.Parent = model
		return p
	end
	function K.ell(name, size, cf, color, mat)
		return K.part(name, size, cf, color, mat, "ell")
	end
	function K.ball(name, d, cf, color, mat)
		return K.part(name, Vector3.new(d, d, d), cf, color, mat, Enum.PartType.Ball)
	end
	-- 다른 파트(흔들리는 파트 등)에 붙는 부속: cf는 그 파트 기준
	function K.on(parent, name, size, cf, color, mat, shape)
		local p = base(name, size, color, mat, shape)
		p.CFrame = frame(parent) * cf * (cyl[p] and CYLROT or NOROT)
		local w = Instance.new("WeldConstraint")
		w.Part0 = parent
		w.Part1 = p
		w.Parent = p
		p.Parent = model
		return p
	end
	-- 흔들리는 파트: pivot(관절 위치) 에서 offset 만큼 떨어진 곳에 달린다
	function K.swing(name, size, pivot, offset, color, amp, phase, axis, mat, shape)
		local p = base(name, size, color, mat, shape)
		offset = offset * (cyl[p] and CYLROT or NOROT)
		local w = Instance.new("Motor6D") -- 클라이언트가 Transform으로 흔든다 (Weld C0를 바꾸는 것보다 10배 넘게 싸다)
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
	-- 관절로 이어진 파트: parent(흔들리는 파트) 기준 pivot에서 굽는다
	-- mode "bend": 한 방향으로만 굽는다 (무릎·팔꿈치). amp 부호가 굽는 방향
	function K.swingOn(parent, name, size, pivot, offset, color, amp, phase, axis, mat, shape, mode)
		local p = base(name, size, color, mat, shape)
		offset = offset * (cyl[p] and CYLROT or NOROT)
		local rel = cyl[parent] and CYLROT:Inverse() or NOROT -- parent의 실제 CFrame 기준으로 바꾼다
		local w = Instance.new("Motor6D") -- 클라이언트가 Transform으로 흔든다 (Weld C0를 바꾸는 것보다 10배 넘게 싸다)
		w.Name = "Swing"
		w.Part0 = parent
		w.Part1 = p
		w.C0 = rel * pivot
		w.C1 = offset:Inverse()
		w:SetAttribute("Amp", amp)
		w:SetAttribute("Phase", phase)
		w:SetAttribute("Axis", axis or "X")
		if mode then
			w:SetAttribute("Mode", mode)
		end
		w.Parent = p
		p.CFrame = frame(parent) * pivot * offset
		p.Parent = model
		return p
	end
	-- 이미 붙인 파트(p)를 관절로 바꾼다: parent(없으면 히트박스)에 pivot(히트박스 기준 좌표)에서 돌아가게.
	-- 머리·턱·귀처럼 처음엔 고정으로 만들고 나서 관절로 묶을 때 쓴다. 파트 자리는 그대로다
	function K.joint(p, parent, pivot, amp, phase, axis)
		parent = parent or root
		for _, w in ipairs(p:GetChildren()) do
			if w:IsA("WeldConstraint") then
				w:Destroy()
			end
		end
		local at = root.CFrame * pivot
		local m = Instance.new("Motor6D")
		m.Name = "Swing"
		m.Part0 = parent
		m.Part1 = p
		m.C0 = parent.CFrame:Inverse() * at
		m.C1 = p.CFrame:Inverse() * at
		m:SetAttribute("Amp", amp or 0)
		m:SetAttribute("Phase", phase or 0)
		m:SetAttribute("Axis", axis or "X")
		m.Parent = p
		return m
	end
	-- 히트박스에 용접된 파트들을 다른 파트(머리 관절 등)에 옮겨 붙인다 (자리는 그대로)
	function K.reweld(list, to, skip)
		for _, p in ipairs(list) do
			if p ~= to and not (skip and skip[p]) then
				for _, w in ipairs(p:GetChildren()) do
					if w:IsA("WeldConstraint") and w.Part0 == root then
						w.Part0 = to
					end
				end
			end
		end
	end
	-- 눈: 흰자 + 홍채 + 동공 + 반사광. glow면 홍채가 빛난다
	function K.eyes(headCF, spread, d, iris, glow, parent)
		local add = parent and function(...)
			return K.on(parent, ...)
		end or K.part
		local rel = parent and (frame(parent):Inverse() * root.CFrame) or CFrame.new()
		for _, sx in ipairs({ -1, 1 }) do
			local c = rel * headCF * CFrame.new(sx * spread, 0, 0)
			if iris then
				add("EyeWhite", Vector3.new(d, d * 0.85, d * 0.6), c, IVORY, SM, "ell")
				local ir = add("Iris", Vector3.new(d * 0.66, d * 0.66, d * 0.4), c * CFrame.new(0, 0, -d * 0.16), iris, glow and Enum.Material.Neon or SM, "ell")
				add("Pupil", Vector3.new(d * 0.32, d * (glow and 0.5 or 0.34), d * 0.3), c * CFrame.new(0, 0, -d * 0.26), BLACK, SM, "ell")
				add("Glint", Vector3.new(d * 0.14, d * 0.14, d * 0.1), c * CFrame.new(-sx * d * 0.14, d * 0.16, -d * 0.31), WHITE, Enum.Material.Neon, "ell")
				if glow then
					ir.Transparency = 0.05
				end
			else
				add("Eye", Vector3.new(d, d, d * 0.7), c, BLACK, SM, "ell")
				add("Glint", Vector3.new(d * 0.25, d * 0.25, d * 0.15), c * CFrame.new(-sx * d * 0.15, d * 0.18, -d * 0.3), WHITE, Enum.Material.Neon, "ell")
			end
		end
	end
	return K
end
M.kit = kit

---------------------------------------------------------------------
-- 네발 짐승 기본형
---------------------------------------------------------------------
-- o: { L, H, W (몸통 비율), leg, legW, head, snout, ears = "point"|"round", tail = "up"|"bushy"|"short"|"long",
--      color, belly, nose, eye(홍채 색), glow, tusks, stripes, mane, hump, ruff, fangs, brow, paws, tailTip }
local function quadruped(K, s, o)
	local L, H, Wd = s * o.L, s * o.H, s * o.W
	local legLen = s * o.leg
	local legW = s * (o.legW or 0.12)
	local bottom = -s / 2
	local bodyY = bottom + legLen + H / 2
	local body = CFrame.new(0, bodyY, 0)
	local col = o.color
	local dark = shade(col, 0.72)

	-- 몸통: 가슴·배·엉덩이 타원체를 겹쳐 굴곡을 만든다
	-- 긴 몸통 하나를 중심으로, 가슴·엉덩이는 몸통 안에 살짝만 부풀게 (풍선처럼 따로 튀어나오지 않게)
	K.ell("Body", Vector3.new(Wd, H, L), body, col)
	K.ell("Chest", Vector3.new(Wd * 1.04, H * 1.05, L * 0.5), body * CFrame.new(0, H * 0.03, -L * 0.22), col)
	K.ell("Haunch", Vector3.new(Wd * 0.99, H * 0.97, L * 0.44), body * CFrame.new(0, H * 0.02, L * 0.25), col)
	K.ell("Back", Vector3.new(Wd * 0.46, H * 0.28, L * 0.78), body * CFrame.new(0, H * 0.4, 0), shade(col, 0.82))
	if o.belly then
		K.ell("Belly", Vector3.new(Wd * 0.82, H * 0.5, L * 0.7), body * CFrame.new(0, -H * 0.24, -L * 0.04), o.belly)
	end
	if o.hump then
		K.ell("Hump", Vector3.new(Wd * 0.95, H * 0.7, L * 0.38), body * CFrame.new(0, H * 0.42, -L * 0.2), o.hump)
	end
	if o.stripes then
		for i = -3, 3 do
			local z = i * L * 0.13
			local st = K.ell("Stripe", Vector3.new(Wd * (1.07 - math.abs(i) * 0.01), H * 0.78, L * 0.045), body * CFrame.new(0, H * 0.2, z) * CFrame.Angles(math.rad(i % 2 == 0 and 12 or -10), 0, 0), o.stripes)
			st.Name = "Stripe" .. i
		end
	end
	if o.mane then
		-- 목덜미부터 등까지 이어지는 갈기 (톱니)
		for i = 0, 5 do
			local z = -L * 0.5 + i * L * 0.13
			K.part("ManeSpike", Vector3.new(Wd * 0.18, H * (0.32 - i * 0.03), L * 0.14), body * CFrame.new(0, H * 0.55 - i * H * 0.03, z) * CFrame.Angles(math.rad(-20), 0, 0), o.mane, FAB, Enum.PartType.Wedge)
		end
	end

	-- 목
	local neckCF = body * CFrame.new(0, H * 0.3, -L * 0.46) * CFrame.Angles(math.rad(-35), 0, 0)
	K.ell("Neck", Vector3.new(Wd * 0.68, H * 0.75, L * 0.42), neckCF, col)
	if o.ruff then
		K.ell("Ruff", Vector3.new(Wd * 0.92, H * 0.95, L * 0.3), body * CFrame.new(0, H * 0.18, -L * 0.42), o.ruff)
	end

	-- 머리: 머리·주둥이·눈·귀를 한데 모아 목 관절(Head)에 붙이고, 턱(Jaw)·귀(Ear)는 머리에 달린 관절로 (2026-12-31)
	--   걸을 때 머리가 끄덕이고, 서 있으면 두리번거리고, 으르렁·물기 때 턱이 벌어진다 (MonsterAnim)
	K.track = {}
	local hs = s * o.head
	local headCF = body * CFrame.new(0, H * 0.58, -L / 2 - hs * 0.22)
	local headP = K.ell("Head", Vector3.new(hs * 0.95, hs * 0.82, hs * 0.95), headCF, col)
	K.ell("Cheek", Vector3.new(hs * 1.0, hs * 0.48, hs * 0.55), headCF * CFrame.new(0, -hs * 0.18, -hs * 0.05), o.cheek or col)
	local sn = s * (o.snout or 0.16)
	local snoutCF = headCF * CFrame.new(0, -hs * 0.14, -hs * 0.34 - sn * 0.3)
	K.ell("Snout", Vector3.new(hs * 0.5, hs * 0.4, hs * 0.3 + sn * 1.1), snoutCF, o.muzzle or o.belly or col)
	local jawLen = hs * 0.25 + sn * 0.9
	local jawP = K.ell("Jaw", Vector3.new(hs * 0.4, hs * 0.18, jawLen), snoutCF * CFrame.new(0, -hs * 0.18, sn * 0.1), o.belly or dark)
	K.ell("Nose", Vector3.new(hs * 0.24, hs * 0.15, hs * 0.13), snoutCF * CFrame.new(0, hs * 0.12, -hs * 0.14 - sn * 0.52), o.nose or BLACK)
	K.part("Mouth", Vector3.new(hs * 0.44, hs * 0.025, sn * 1.2), snoutCF * CFrame.new(0, -hs * 0.11, sn * 0.1), BLACK)
	if o.fangs then
		for _, sx in ipairs({ -1, 1 }) do
			K.part("Fang", Vector3.new(hs * 0.06, hs * 0.14, hs * 0.06), snoutCF * CFrame.new(sx * hs * 0.13, -hs * 0.17, -sn * 0.55) * CFrame.Angles(0, 0, math.rad(180)), IVORY, SM, Enum.PartType.Wedge)
		end
	end
	if o.brow then
		for _, sx in ipairs({ -1, 1 }) do
			K.ell("Brow", Vector3.new(hs * 0.3, hs * 0.1, hs * 0.14), headCF * CFrame.new(sx * hs * 0.24, hs * 0.26, -hs * 0.4) * CFrame.Angles(0, 0, math.rad(sx * 14)), dark)
		end
	end
	K.eyes(headCF * CFrame.new(0, hs * 0.14, -hs * 0.4), hs * 0.25, hs * 0.2, o.eye or Color3.fromRGB(120, 80, 40), o.glow)
	if o.tusks then
		for _, sx in ipairs({ -1, 1 }) do
			local t1 = K.part("Tusk", Vector3.new(hs * 0.09, hs * 0.26, hs * 0.09), snoutCF * CFrame.new(sx * hs * 0.24, -hs * 0.02, -sn * 0.35) * CFrame.Angles(math.rad(-20), 0, sx * math.rad(-20)), IVORY, SM, "cyl")
			K.on(t1, "TuskTip", Vector3.new(hs * 0.07, hs * 0.2, hs * 0.07), CFrame.new(0, hs * 0.18, 0) * CFrame.Angles(math.rad(-30), 0, 0), IVORY, SM, "cyl")
		end
	end
	local ears = {}
	for _, sx in ipairs({ -1, 1 }) do
		if o.ears == "round" then
			local e = K.ell("Ear", Vector3.new(hs * 0.32, hs * 0.3, hs * 0.12), headCF * CFrame.new(sx * hs * 0.36, hs * 0.38, hs * 0.08), col)
			K.on(e, "EarInner", Vector3.new(hs * 0.2, hs * 0.18, hs * 0.06), CFrame.new(0, -hs * 0.02, -hs * 0.04), o.earInner or dark, SM, "ell")
			ears[e] = headCF * CFrame.new(sx * hs * 0.3, hs * 0.26, hs * 0.08)
		else
			local e = K.part("Ear", Vector3.new(hs * 0.1, hs * 0.42, hs * 0.28), headCF * CFrame.new(sx * hs * 0.28, hs * 0.52, hs * 0.1) * CFrame.Angles(0, 0, sx * math.rad(-14)), col, SM, Enum.PartType.Wedge)
			K.on(e, "EarInner", Vector3.new(hs * 0.05, hs * 0.3, hs * 0.18), CFrame.new(0, -hs * 0.04, -hs * 0.02), o.earInner or PINK, SM, Enum.PartType.Wedge)
			ears[e] = headCF * CFrame.new(sx * hs * 0.24, hs * 0.32, hs * 0.1)
		end
	end
	-- 관절로 묶기: 목(머리 뒤 아래) → 머리, 머리 → 턱(뒤끝)·귀(밑동)
	local tracked = K.track
	K.track = nil
	K.joint(headP, nil, headCF * CFrame.new(0, -hs * 0.18, hs * 0.38), 5, 0, "X")
	local skip = { [jawP] = true }
	for e in pairs(ears) do
		skip[e] = true
	end
	K.reweld(tracked, headP, skip)
	K.joint(jawP, headP, snoutCF * CFrame.new(0, -hs * 0.14, sn * 0.1 + jawLen * 0.45), 0, 0, "X")
	for e, base in pairs(ears) do
		K.joint(e, headP, base, 0, 0, "X")
	end

	-- 다리 4개: 허벅지(엉덩이 관절) → 무릎 → 정강이(무릎 관절) → 발목 → 발 (대각선끼리 같은 박자)
	-- 허벅지 위쪽은 몸통 속에 묻혀 시작해서 몸과 다리가 이어져 보이게.
	-- 앞다리는 팔꿈치가 뒤로, 뒷다리는 무릎이 앞으로 꺾인 지그재그 자세. 걸을 때 발을 들며 무릎이 굽는다.
	local total = legLen + H * 0.45 -- 엉덩이 관절에서 땅까지
	local upLen = total * 0.52
	for i, p in ipairs({ { -1, -1, 0 }, { 1, -1, 0.5 }, { -1, 1, 0.5 }, { 1, 1, 0 } }) do
		local hind = p[2] == 1
		local rest = math.rad(hind and 16 or -8) -- 허벅지 기울기 (+ = 무릎이 앞으로)
		-- 꺾인 자세에서도 발바닥이 땅에 닿도록 정강이 길이를 맞춘다
		local lowLen = (total - upLen * 0.98 * math.cos(rest) - legW * 0.4) / math.cos(rest * 0.9) + legW * 0.15
		local hip = CFrame.new(p[1] * (Wd / 2 - legW * 0.6), bodyY - H * 0.05, p[2] * (L / 2 - legW * 1.1)) * CFrame.Angles(rest, 0, 0)
		-- 어깨·엉덩이 근육: 다리가 몸에서 자연스럽게 뻗어 나오게
		K.ell(hind and "HipMuscle" or "ShoulderMuscle", Vector3.new(legW * 1.3, H * 0.5, legW * (hind and 2.1 or 1.7)), CFrame.new(p[1] * (Wd / 2 - legW * 0.75), bodyY - H * 0.08, p[2] * (L / 2 - legW * 1.1)), col)
		local thigh = K.swing("Leg" .. i, Vector3.new(legW * 1.35, upLen * 1.15, legW * (hind and 1.85 or 1.45)), hip, CFrame.new(0, -upLen / 2, 0), col, 26, p[3], "X", SM, "ell")
		-- 무릎: 관절 공 + 정강이 (무릎 아래는 반대로 꺾여 발이 몸 아래로 온다)
		local kneeAt = CFrame.new(0, -upLen * 0.48, 0)
		K.on(thigh, "Knee", Vector3.new(legW * 0.94, legW * 0.94, legW * 0.94), kneeAt, o.legColor or col, SM, "ell")
		local shin = K.swingOn(thigh, "Shin", Vector3.new(legW * 0.86, lowLen, legW * 0.86), kneeAt * CFrame.Angles(-rest * 1.9, 0, 0), CFrame.new(0, -lowLen / 2, 0), o.legColor or col, hind and -34 or 38, p[3] + 0.25, "X", SM, "cyl", "bend")
		-- 발목 + 발 (발은 땅과 평평하게 되돌린다)
		local ankle = CFrame.new(0, -lowLen / 2 + legW * 0.15, 0)
		K.on(shin, "Ankle", Vector3.new(legW * 0.8, legW * 0.8, legW * 0.8), ankle, o.legColor or col, SM, "ell")
		local paw = K.on(shin, "Paw", Vector3.new(legW * 1.25, legW * 0.55, legW * 1.6), ankle * CFrame.Angles(rest * 0.9, 0, 0) * CFrame.new(0, -legW * 0.12, -legW * 0.32), o.paws or dark, SM, "ell")
		if o.claws then
			for c = -1, 1 do
				K.on(paw, "Claw", Vector3.new(legW * 0.12, legW * 0.12, legW * 0.35), CFrame.new(c * legW * 0.4, -legW * 0.12, -legW * 0.82), IVORY, SM, "ell")
			end
		else
			-- 발가락 (발끝을 둥글게 나눈다)
			for c = -1, 1 do
				K.on(paw, "Toe", Vector3.new(legW * 0.38, legW * 0.34, legW * 0.5), CFrame.new(c * legW * 0.36, -legW * 0.04, -legW * 0.6), o.paws or dark, SM, "ell")
			end
		end
	end

	-- 꼬리
	local tailBase = body * CFrame.new(0, H * 0.32, L / 2 - s * 0.02)
	if o.tail == "short" then
		K.ell("Tail", Vector3.new(s * 0.12, s * 0.12, s * 0.16), tailBase, col)
	elseif o.tail == "bushy" then
		local t = K.swing("Tail", Vector3.new(s * 0.2, s * 0.2, s * 0.5), tailBase, CFrame.Angles(math.rad(25), 0, 0) * CFrame.new(0, 0, s * 0.24), o.tailColor or col, 14, 0.25, "Y", SM, "ell")
		-- 꼬리 끝도 관절: 밑동보다 조금 늦게 따라 휘어 채찍처럼 물결친다
		K.swingOn(t, "TailTip", Vector3.new(s * 0.15, s * 0.15, s * 0.22), CFrame.new(0, 0, s * 0.15), CFrame.new(0, 0, s * 0.09), o.tailTip or o.belly or col, 20, 0.45, "Y", SM, "ell")
	elseif o.tail == "long" then
		local t = K.swing("Tail", Vector3.new(s * 0.1, s * 0.1, s * 0.36), tailBase, CFrame.Angles(math.rad(-15), 0, 0) * CFrame.new(0, 0, s * 0.17), o.tailColor or col, 18, 0.25, "Y", SM, "ell")
		-- 세 마디 꼬리: 밑동 → 가운데 → 끝으로 갈수록 늦게·크게 휘어 범 꼬리처럼 감긴다
		local t2 = K.swingOn(t, "Tail2", Vector3.new(s * 0.09, s * 0.09, s * 0.34), CFrame.new(0, 0, s * 0.16) * CFrame.Angles(math.rad(25), 0, 0), CFrame.new(0, 0, s * 0.15), o.tailColor or col, 22, 0.45, "Y", SM, "ell")
		K.swingOn(t2, "TailTip", Vector3.new(s * 0.1, s * 0.1, s * 0.16), CFrame.new(0, 0, s * 0.09), CFrame.new(0, 0, s * 0.07), o.tailTip or BLACK, 28, 0.65, "Y", SM, "ell")
		if o.stripes then
			for k = -1, 1 do
				K.on(t, "TailStripe", Vector3.new(s * 0.11, s * 0.11, s * 0.03), CFrame.new(0, 0, k * s * 0.1), o.stripes, SM, "ell")
			end
		end
	else
		local t = K.swing("Tail", Vector3.new(s * 0.1, s * 0.1, s * 0.36), tailBase, CFrame.Angles(math.rad(40), 0, 0) * CFrame.new(0, 0, s * 0.17), o.tailColor or col, 20, 0.25, "Y", SM, "ell")
		K.swingOn(t, "TailTip", Vector3.new(s * 0.08, s * 0.08, s * 0.14), CFrame.new(0, 0, s * 0.12), CFrame.new(0, 0, s * 0.06), o.tailTip or dark, 24, 0.45, "Y", SM, "ell")
	end
	return headCF, body
end

---------------------------------------------------------------------
-- 사람형 (산적·두목·강시·원숭이)
---------------------------------------------------------------------
-- o: { skin, cloth, trim, pants, belt, hat, hatColor, weapon("club"|"dao"), armsForward, hop, tail, beard,
--      shoulder, armor, mask, cape, ape, eye, glow, hair }
local function weapon(K, hand, k, kind)
	-- 손 기준: 칼자루를 -90도 돌려 앞(-Z)으로 뻗는다. 자루 기준 +Y가 칼끝
	local FWD = CFrame.new(0, -0.05 * k, -0.15 * k) * CFrame.Angles(math.rad(-90), 0, 0)
	if kind == "spear" then
		-- 창: 손을 가운데 두고 앞뒤로 긴 자루 + 창날 + 붉은 술
		local shaft = K.on(hand, "Weapon", Vector3.new(0.16 * k, 5.4 * k, 0.16 * k), FWD * CFrame.new(0, 0.9 * k, 0), Color3.fromRGB(110, 78, 50), WOOD, "cyl")
		K.on(shaft, "SpearHead", Vector3.new(0.08 * k, 0.9 * k, 0.32 * k), CFrame.new(0, 3.1 * k, 0), STEEL, METAL, Enum.PartType.Wedge)
		K.on(shaft, "SpearCollar", Vector3.new(0.24 * k, 0.22 * k, 0.24 * k), CFrame.new(0, 2.62 * k, 0), Color3.fromRGB(200, 160, 70), METAL, "cyl")
		K.on(shaft, "Tassel", Vector3.new(0.34 * k, 0.46 * k, 0.34 * k), CFrame.new(0, 2.38 * k, 0), RED, FAB, "ell")
		K.on(shaft, "ButtCap", Vector3.new(0.2 * k, 0.3 * k, 0.2 * k), CFrame.new(0, -2.75 * k, 0), Color3.fromRGB(70, 70, 76), METAL, "cyl")
	elseif kind == "axe" or kind == "greataxe" then
		-- 도끼: 두꺼운 자루 + 넓은 도끼날 (greataxe는 양날, 더 크다)
		local g = kind == "greataxe" and 1.35 or 1
		local shaft = K.on(hand, "Weapon", Vector3.new(0.24 * k * g, 3.3 * k * g, 0.24 * k * g), FWD * CFrame.new(0, 0.9 * k * g, 0), Color3.fromRGB(86, 58, 38), WOOD, "cyl")
		local head = K.on(shaft, "AxeHead", Vector3.new(0.3 * k * g, 0.5 * k * g, 0.36 * k * g), CFrame.new(0, 1.45 * k * g, 0), Color3.fromRGB(60, 60, 66), METAL)
		local sides = kind == "greataxe" and { -1, 1 } or { 1 }
		for _, sd in ipairs(sides) do
			local blade = K.on(head, "AxeBlade", Vector3.new(0.1 * k * g, 1.2 * k * g, 0.9 * k * g), CFrame.new(0, 0, sd * 0.6 * k * g), STEEL, METAL)
			K.on(blade, "AxeEdge", Vector3.new(0.11 * k * g, 1.2 * k * g, 0.06 * k * g), CFrame.new(0, 0, sd * 0.45 * k * g), WHITE, Enum.Material.Neon).Transparency = 0.55
		end
		if kind == "axe" then
			K.on(head, "AxeSpike", Vector3.new(0.1 * k, 0.24 * k, 0.4 * k), CFrame.new(0, 0, -0.38 * k) * CFrame.Angles(0, math.rad(180), 0), STEEL, METAL, Enum.PartType.Wedge)
		end
		K.on(shaft, "Wrap", Vector3.new(0.28 * k * g, 0.6 * k * g, 0.28 * k * g), CFrame.new(0, -0.9 * k * g, 0), Color3.fromRGB(60, 40, 28), LEATHER, "cyl")
	elseif kind == "staff" then
		-- 지팡이: 세로로 쥐고, 꼭대기에 해골 + 보랏빛 구슬
		local shaft = K.on(hand, "Weapon", Vector3.new(0.18 * k, 4.6 * k, 0.18 * k), CFrame.new(0, 0.9 * k, -0.08 * k), Color3.fromRGB(56, 36, 30), WOOD, "cyl")
		local skull = K.on(shaft, "StaffSkull", Vector3.new(0.5 * k, 0.48 * k, 0.5 * k), CFrame.new(0, 2.5 * k, 0), IVORY, SM, "ell")
		K.on(skull, "SkullEye", Vector3.new(0.12 * k, 0.1 * k, 0.04 * k), CFrame.new(-0.11 * k, 0.04 * k, -0.25 * k), BLACK)
		K.on(skull, "SkullEye", Vector3.new(0.12 * k, 0.1 * k, 0.04 * k), CFrame.new(0.11 * k, 0.04 * k, -0.25 * k), BLACK)
		K.on(shaft, "StaffOrb", Vector3.new(0.42 * k, 0.42 * k, 0.42 * k), CFrame.new(0, 2.95 * k, 0), Color3.fromRGB(190, 90, 255), Enum.Material.Neon, Enum.PartType.Ball)
		for a = 0, 2 do
			K.on(shaft, "StaffClaw", Vector3.new(0.07 * k, 0.5 * k, 0.07 * k), CFrame.new(0, 2.85 * k, 0) * CFrame.Angles(0, math.rad(a * 120), 0) * CFrame.new(0, 0, -0.22 * k) * CFrame.Angles(math.rad(-20), 0, 0), Color3.fromRGB(56, 36, 30), WOOD)
		end
	elseif kind == "scimitar" or kind == "longsword" or kind == "greatsword" then
		-- scimitar: 넓고 끝이 휜 서역 칼 / longsword: 가늘고 곧은 검(劍) / greatsword: 천마의 거대한 검붉은 검
		local L = kind == "greatsword" and 4.2 or (kind == "longsword" and 2.8 or 2.1)
		local W = kind == "greatsword" and 0.75 or (kind == "longsword" and 0.22 or 0.5)
		local bladeCol = kind == "greatsword" and Color3.fromRGB(34, 20, 24) or STEEL
		local edgeCol = kind == "greatsword" and Color3.fromRGB(255, 40, 30) or WHITE
		local grip = K.on(hand, "Weapon", Vector3.new(0.22 * k, (kind == "greatsword" and 1.1 or 0.75) * k, 0.22 * k), FWD, Color3.fromRGB(40, 24, 20), LEATHER, "cyl")
		local gy = (kind == "greatsword" and 0.55 or 0.42) * k
		K.on(grip, "Guard", Vector3.new((kind == "greatsword" and 1.3 or 0.7) * k, 0.12 * k, (kind == "longsword" and 0.3 or 0.45) * k), CFrame.new(0, gy, 0), Color3.fromRGB(200, 160, 70), METAL, kind == "longsword" and nil or "ell")
		local blade = K.on(grip, "Blade", Vector3.new(0.08 * k, L * k, W * k), CFrame.new(0, gy + L * k / 2, 0), bladeCol, METAL)
		K.on(blade, "Edge", Vector3.new(0.09 * k, L * k, 0.06 * k), CFrame.new(0, 0, -W * k / 2), edgeCol, Enum.Material.Neon).Transparency = kind == "greatsword" and 0.2 or 0.6
		if kind == "scimitar" then
			-- 끝으로 갈수록 넓어지며 뒤로 휜다
			K.on(blade, "BladeFlare", Vector3.new(0.08 * k, 0.7 * k, 0.75 * k), CFrame.new(0, L * k * 0.32, 0.12 * k), bladeCol, METAL)
			K.on(blade, "BladeTip", Vector3.new(0.08 * k, 0.6 * k, 0.75 * k), CFrame.new(0, L * k * 0.5 + 0.28 * k, 0.12 * k) * CFrame.Angles(0, math.rad(90), 0), bladeCol, METAL, Enum.PartType.Wedge)
		else
			K.on(blade, "BladeTip", Vector3.new(0.08 * k, W * 1.2 * k, W * k), CFrame.new(0, L * k / 2 + W * 0.6 * k, 0) * CFrame.Angles(0, math.rad(90), 0), bladeCol, METAL, Enum.PartType.Wedge)
		end
		if kind == "longsword" then
			K.on(grip, "SwordTassel", Vector3.new(0.12 * k, 0.6 * k, 0.12 * k), CFrame.new(0, -0.6 * k, 0.1 * k), RED, FAB, "ell")
		elseif kind == "greatsword" then
			K.on(blade, "Rune", Vector3.new(0.1 * k, L * 0.6 * k, 0.1 * k), CFrame.new(0, -L * 0.1 * k, 0.05 * k), Color3.fromRGB(255, 60, 40), Enum.Material.Neon)
		end
	elseif kind == "club" then
		local shaft = K.on(hand, "Weapon", Vector3.new(0.3 * k, 2.4 * k, 0.3 * k), CFrame.new(0, 0, -1.0 * k) * CFrame.Angles(math.rad(-90), 0, 0), Color3.fromRGB(104, 72, 44), WOOD, "cyl")
		local head = K.on(shaft, "ClubHead", Vector3.new(0.55 * k, 0.9 * k, 0.55 * k), CFrame.new(0, 1.1 * k, 0), Color3.fromRGB(90, 62, 38), WOOD, "cyl")
		for a = 0, 5 do
			K.on(head, "Stud", Vector3.new(0.16 * k, 0.16 * k, 0.16 * k), CFrame.Angles(0, math.rad(a * 60), 0) * CFrame.new(0, (a % 2 - 0.5) * 0.4 * k, -0.28 * k), Color3.fromRGB(70, 70, 76), METAL, "ell")
		end
		K.on(shaft, "Wrap", Vector3.new(0.34 * k, 0.5 * k, 0.34 * k), CFrame.new(0, -0.9 * k, 0), Color3.fromRGB(60, 44, 32), LEATHER, "cyl")
	else
		-- 도(刀): 손잡이 + 코등이 + 휜 칼날
		local grip = K.on(hand, "Weapon", Vector3.new(0.22 * k, 0.75 * k, 0.22 * k), CFrame.new(0, -0.05 * k, -0.15 * k) * CFrame.Angles(math.rad(-90), 0, 0), Color3.fromRGB(50, 30, 24), LEATHER, "cyl")
		K.on(grip, "Guard", Vector3.new(0.6 * k, 0.1 * k, 0.4 * k), CFrame.new(0, 0.42 * k, 0), Color3.fromRGB(200, 160, 70), METAL, "ell")
		local blade = K.on(grip, "Blade", Vector3.new(0.08 * k, 2.2 * k, 0.4 * k), CFrame.new(0, 1.55 * k, 0.03 * k), STEEL, METAL)
		K.on(blade, "BladeTip", Vector3.new(0.08 * k, 0.55 * k, 0.4 * k), CFrame.new(0, 1.37 * k, 0) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, Enum.PartType.Wedge)
		K.on(blade, "Edge", Vector3.new(0.09 * k, 2.2 * k, 0.06 * k), CFrame.new(0, 0, -0.2 * k), WHITE, Enum.Material.Neon).Transparency = 0.6
	end
end

local humanoid -- 아래에서 정의 (문파 차림 sectLook이 먼저 나온다)
-- 문파마다 다른 차림: 비무 상대(duelist)·대전 호법 무사(hq_sect)가 함께 쓴다.
-- 기본은 강호인 look(옷 색·관·무기: ReplicatedStorage.Wanderers) 위에 문파 특색을 얹는다. weapon = false 는 맨손(권법)
local SECT_LOOK = {
	shaolin = { bald = true, beads = true, cape = Color3.fromRGB(170, 40, 30), weapon = "staff", bulk = 1.15, belt = Color3.fromRGB(150, 40, 30), hat = false },
	wudang = { beard = Color3.fromRGB(30, 24, 20), cape = Color3.fromRGB(64, 84, 120), weapon = "longsword", belt = Color3.fromRGB(240, 240, 240) },
	huashan = { cape = Color3.fromRGB(236, 190, 214), belt = Color3.fromRGB(170, 60, 110), facepaint = Color3.fromRGB(240, 120, 170), weapon = "longsword" },
	zhongnan = { beard = Color3.fromRGB(90, 90, 90), cape = Color3.fromRGB(30, 36, 60), weapon = "longsword", shoulder = Color3.fromRGB(60, 70, 96) },
	zhuge = { beard = Color3.fromRGB(20, 20, 24), cape = Color3.fromRGB(236, 236, 230), weapon = "staff" },
	emei = { longHair = Color3.fromRGB(20, 16, 16), beads = true, weapon = "longsword", cape = Color3.fromRGB(170, 170, 184), hat = false },
	peng = { bulk = 1.28, beard = Color3.fromRGB(20, 16, 14), armor = Color3.fromRGB(110, 40, 30), shoulder = Color3.fromRGB(70, 40, 30), weapon = "dao" },
	qingcheng = { cape = Color3.fromRGB(60, 110, 70), weapon = "longsword", belt = Color3.fromRGB(220, 230, 200) },
	kongtong = { bulk = 1.22, weapon = false, shoulder = Color3.fromRGB(110, 80, 50), facepaint = Color3.fromRGB(200, 60, 40), belt = Color3.fromRGB(200, 60, 40) },
	namgung = { hat = "crown", cape = Color3.fromRGB(40, 80, 150), shoulder = Color3.fromRGB(214, 170, 70), weapon = "longsword" },
	tang = { mask = Color3.fromRGB(20, 40, 30), cape = Color3.fromRGB(24, 40, 32), weapon = "scimitar", backswords = true },
	diancang = { weapon = "longsword", weapon2 = "longsword", cape = Color3.fromRGB(150, 196, 226) },
	murong = { longHair = Color3.fromRGB(20, 16, 16), cape = Color3.fromRGB(150, 120, 190), weapon = "longsword", hat = "elder" },
	kunlun = { fur = Color3.fromRGB(240, 244, 250), weapon = "longsword", beard = Color3.fromRGB(40, 40, 44) },
	beggars = { gourd = true, beard = Color3.fromRGB(70, 56, 44), weapon = "club", belt = Color3.fromRGB(70, 110, 60) },
}
-- 호법 무사 2(중갑)의 무거운 병기
local HEAVY = { shaolin = "staff", beggars = "club", kongtong = false, peng = "greataxe", tang = "scimitar", zhuge = "spear", emei = "spear" }
local function sectLook(d, role)
	local o = { bulk = d.bulk, skin = Color3.fromRGB(222, 182, 146), cloth = d.robe, trim = d.trim, pants = shade(d.robe or Color3.new(0.5, 0.5, 0.5), 0.6), belt = d.trim, hat = d.hat, hatColor = d.hatColor, weapon = d.weapon, weapon2 = d.weapon2, longHair = d.longHair, brow = true, boot = Color3.fromRGB(40, 32, 28) }
	for k, v in pairs(SECT_LOOK[d.sect] or {}) do
		o[k] = v
	end
	if role == 2 then
		-- 중갑 호법: 문파 색 갑옷·쇠 어깨받이·투구, 무거운 병기
		o.bulk = (o.bulk or 1) + 0.15
		o.armor = shade(d.robe or o.cloth, 0.55)
		o.shoulder = Color3.fromRGB(150, 150, 160)
		if not o.bald then
			o.hat = "helmet"
		end
		local hv = HEAVY[d.sect]
		if hv == nil then
			hv = "spear"
		end
		o.weapon, o.weapon2, o.backswords = hv, nil, nil
		o.cape = shade(d.trim or o.cloth, 0.7)
	elseif role == 3 then
		-- 수좌·당주: 흰 수염의 노고수, 문파 장로관(또는 두건), 빛나는 눈, 바닥까지 끌리는 피풍
		o.beard = Color3.fromRGB(230, 230, 232)
		o.hair = Color3.fromRGB(220, 220, 224)
		if not o.bald then
			o.hat = (d.sect == "beggars" or d.sect == "kongtong") and "hood" or "elder"
			o.hatColor = shade(d.robe or o.cloth, 0.6)
		end
		o.cape = d.trim
		o.eye = Color3.fromRGB(255, 220, 120)
		o.glow = true
	elseif role == 1 then
		o.armor = o.armor or shade(d.robe or o.cloth, 0.75) -- 수문 검수: 가벼운 경갑
	end
	for k, v in pairs(o) do
		if v == false then
			o[k] = nil
		end
	end
	return o
end

-- 같은 종류의 사람형 몬스터(산적·수적·마교도·비무 상대 …)도 한 명 한 명 다르게:
--   피부색·옷 색 농담·체격을 조금씩, 가끔 두건이나 삿갓, 수염, 안대. 보스는 차림을 그대로 두고 얼굴만 정해 둔다
local HAIRS = { Color3.fromRGB(20, 16, 14), Color3.fromRGB(46, 32, 24), Color3.fromRGB(30, 24, 20), Color3.fromRGB(120, 116, 112) }
local BANDS = { Color3.fromRGB(150, 36, 30), Color3.fromRGB(30, 30, 34), Color3.fromRGB(40, 60, 100), Color3.fromRGB(110, 80, 50), Color3.fromRGB(70, 100, 60) }
local function tint(c, m)
	return c and Color3.new(math.clamp(c.R * m, 0, 1), math.clamp(c.G * m, 0, 1), math.clamp(c.B * m, 0, 1))
end
local function isBoss(id, def)
	return def.boss or def.regionBoss or id:sub(1, 5) == "boss_" or id == "heavenly_demon"
end
local function varyHuman(o, rng, female)
	o = table.clone(o)
	o.skin = Faces.skin(rng, o.skin or Color3.fromRGB(222, 182, 146))
	local m = 0.86 + rng:NextNumber() * 0.28
	o.cloth = tint(o.cloth, m)
	o.pants = tint(o.pants, 0.88 + rng:NextNumber() * 0.24)
	o.bulk = (o.bulk or 1) * (0.93 + rng:NextNumber() * 0.14)
	if not o.hair and not o.glow then
		o.hair = HAIRS[rng:NextInteger(1, #HAIRS)]
	end
	if o.hat == nil and not o.mask and not o.longHair and not o.bald then
		local r = rng:NextNumber()
		if r < 0.3 then
			o.hat, o.hatColor = "band", BANDS[rng:NextInteger(1, #BANDS)]
		elseif r < 0.45 then
			o.hat = "straw"
		end
	end
	if o.beard == nil and not female and not o.mask and rng:NextNumber() < 0.3 then
		o.beard = o.hair or HAIRS[1]
	end
	if not o.eyepatch and not o.glow and rng:NextNumber() < 0.07 then
		o.eyepatch = true
	end
	return o
end

humanoid = function(K, s, o)
	local k = s / 5 -- 기준 크기 5에 맞춘 비율
	CURRENT.humanoid, CURRENT.weapon = true, o.weapon -- 평타 동작 조합 고르기용 (M.build 끝)
	-- 저마다 다른 얼굴·차림 (보스는 늘 같은 얼굴, 차림은 그대로)
	local cid, cdef = CURRENT.id, CURRENT.def
	local boss = isBoss(cid, cdef)
	local female = cdef.sect == "emei" or cdef.female
	local faceRng = (boss or o.fixed) and Faces.rngFor(cid) or Random.new()
	if not boss and not o.ape and not o.fixed then
		o = varyHuman(o, faceRng, female)
	end
	local bottom = -s / 2
	local legLen = 1.9 * k
	local torsoH = 1.9 * k
	local torsoY = bottom + legLen + torsoH / 2
	local torso = CFrame.new(0, torsoY, 0)
	if o.ape then
		torso = torso * CFrame.new(0, -0.2 * k, 0) * CFrame.Angles(math.rad(-18), 0, 0)
	elseif o.hunch then
		-- 구부정한 자세 (장로·강시 왕): 상체를 앞으로 숙인다
		torso = torso * CFrame.new(0, -0.15 * k, 0) * CFrame.Angles(math.rad(-o.hunch), 0, 0)
	end
	local trim = o.trim or shade(o.cloth, 0.6)
	local bw = o.bulk or 1 -- 체격: 1보다 크면 우람하게, 작으면 호리호리하게
	local TW, TD = 1.9 * k * bw, 1.12 * k * (0.5 + bw * 0.5) -- 몸통 너비·두께 (타원)
	-- 타원 몸통 앞면의 z (x만큼 옆으로 갔을 때): 장식을 몸에 붙이는 데 쓴다
	local function front(x, inset)
		local t = math.clamp(x / (TW / 2), -0.98, 0.98)
		return -(TD / 2) * math.sqrt(1 - t * t) - (inset or 0)
	end

	-- 몸통: 가슴 + 배 + 골반 타원체를 겹쳐 둥글게 (상자 몸통 없음)
	if o.ape then
		K.ell("Torso", Vector3.new(2.0 * k, torsoH * 1.1, 1.4 * k), torso, o.cloth, FAB)
		K.ell("Chest", Vector3.new(1.3 * k, torsoH * 0.7, 0.6 * k), torso * CFrame.new(0, -0.1 * k, -0.45 * k), o.skin)
	else
		K.ell("Torso", Vector3.new(TW, torsoH * 1.08, TD), torso * CFrame.new(0, 0.05 * k, 0), o.cloth, FAB)
		K.ell("Chest", Vector3.new(TW * 1.02, torsoH * 0.6, TD * 1.04), torso * CFrame.new(0, torsoH * 0.2, -0.02 * k), o.cloth, FAB)
		K.ell("Waist", Vector3.new(TW * 0.9, torsoH * 0.55, TD * 0.92), torso * CFrame.new(0, -torsoH * 0.3, 0), o.cloth, FAB)
		-- 어깨: 몸통보다 조금만 넓게 (2026-12-28 줄임: 예전 2.3배·높이 0.72면 어깨가 떡 벌어져 보였다)
		K.ell("Shoulders", Vector3.new(TW * 1.05, 0.6 * k, TD), torso * CFrame.new(0, torsoH * 0.38, 0), o.cloth, FAB)
		-- 교령 (V자 깃): 가슴 곡면을 따라 붙인다
		for _, sx in ipairs({ -1, 1 }) do
			K.part("Collar", Vector3.new(0.28 * k, torsoH * 0.82, 0.06 * k), torso * CFrame.new(sx * 0.24 * k, 0.1 * k, front(0.24 * k, -0.02 * k)) * CFrame.Angles(0, sx * math.rad(-12), math.rad(sx * -24)), trim, FAB)
		end
		-- 도포 자락: 허리에서 퍼지는 치맛자락 10장 (둥글게 돌려 붙인다)
		local hemY = -torsoH / 2 - 0.5 * k
		for j = 0, 9 do
			local a = j / 10 * math.pi * 2
			local cx, cz = math.sin(a) * TW * 0.47, -math.cos(a) * TD * 0.5
			local panel = torso * CFrame.new(cx, hemY, cz) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-9), 0, 0)
			K.part("RobeSkirt", Vector3.new(0.66 * k, 1.15 * k, 0.07 * k), panel, o.cloth, FAB)
			K.part("RobeHem", Vector3.new(0.68 * k, 0.13 * k, 0.09 * k), panel * CFrame.new(0, -0.52 * k, 0), trim, FAB)
		end
	end
	if o.belt then
		K.ell("Belt", Vector3.new(TW * 0.98, 0.34 * k, TD * 1.02), torso * CFrame.new(0, -torsoH * 0.34, 0), o.belt, LEATHER)
		K.part("Buckle", Vector3.new(0.36 * k, 0.28 * k, 0.06 * k), torso * CFrame.new(0, -torsoH * 0.34, -TD * 0.5 - 0.02 * k), Color3.fromRGB(200, 160, 70), METAL, "ell")
	end
	if o.armor then
		-- 찰갑: 가슴 곡면을 따라 비늘 판 줄
		for row = 0, 2 do
			for col = -2, 2 do
				local x = col * 0.33 * k
				local turn = math.asin(math.clamp(x / (TW / 2), -0.9, 0.9)) * 0.8
				K.part("Lamellar", Vector3.new(0.34 * k, 0.32 * k, 0.06 * k), torso * CFrame.new(x, torsoH * 0.22 - row * 0.3 * k, front(x, 0.02 * k)) * CFrame.Angles(0, -turn, 0), (row + col) % 2 == 0 and o.armor or shade(o.armor, 0.8), METAL)
			end
		end
	end
	if o.shoulder then
		for _, sx in ipairs({ -1, 1 }) do
			-- 어깨받이: 어깨 관절을 덮을 만큼만 (예전 1.0×0.6×1.25는 머리만큼 컸다)
			local pd = K.ell("Pauldron", Vector3.new(0.7 * k * (0.6 + bw * 0.4), 0.4 * k, 0.9 * k), torso * CFrame.new(sx * 1.0 * k * bw, torsoH * 0.44, 0) * CFrame.Angles(0, 0, math.rad(sx * -22)), o.shoulder, METAL)
			K.on(pd, "PauldronRim", Vector3.new(0.74 * k, 0.09 * k, 0.94 * k), CFrame.new(0, -0.12 * k, 0), Color3.fromRGB(200, 160, 70), METAL, "ell")
		end
	end
	if o.cape then
		-- 망토: 어깨에서 늘어지는 두 폭 (등 곡면을 따라)
		for _, sx in ipairs({ -1, 1 }) do
			K.part("Cape", Vector3.new(1.0 * k, 2.6 * k, 0.08 * k), torso * CFrame.new(sx * 0.45 * k, -0.4 * k, TD * 0.52) * CFrame.Angles(math.rad(8), sx * math.rad(-12), 0), o.cape, FAB)
		end
	end

	-- 머리 (둥근 머리 + 턱): 머리·얼굴·관·머리카락을 모아 목 관절(Head)에 붙인다 → 끄덕이고 두리번거린다 (2026-12-31)
	local headCF = torso * CFrame.new(0, torsoH / 2 + 0.62 * k, o.ape and -0.3 * k or 0)
	K.track = {}
	K.part("Neck", Vector3.new(0.48 * k, 0.5 * k, 0.48 * k), torso * CFrame.new(0, torsoH / 2 + 0.16 * k, 0), o.skin, SM, "cyl")
	if o.ape then
		K.ell("Head", Vector3.new(1.15 * k, 1.1 * k, 1.05 * k), headCF, o.cloth, FAB)
		K.ell("Face", Vector3.new(0.85 * k, 0.8 * k, 0.5 * k), headCF * CFrame.new(0, -0.05 * k, -0.35 * k), o.skin)
		K.ell("Muzzle", Vector3.new(0.6 * k, 0.4 * k, 0.4 * k), headCF * CFrame.new(0, -0.3 * k, -0.52 * k), shade(o.skin, 0.9))
		for _, sx in ipairs({ -1, 1 }) do
			K.ell("Ear", Vector3.new(0.18 * k, 0.36 * k, 0.32 * k), headCF * CFrame.new(sx * 0.58 * k, 0.05 * k, 0), o.skin)
		end
		K.eyes(headCF * CFrame.new(0, 0.12 * k, -0.58 * k), 0.2 * k, 0.2 * k, Color3.fromRGB(150, 90, 30))
	else
		-- 로블록스 머리 (둥근 원기둥 모양) + 각진 눈·눈썹·입: 성난 로블록스 얼굴
		local HZ = 0.6 * k -- 얼굴 앞면
		local head = K.part("Head", Vector3.new(1.2 * k, 1.2 * k, 1.2 * k), headCF, o.skin)
		local hm = Instance.new("SpecialMesh")
		hm.MeshType = Enum.MeshType.Head
		hm.Parent = head
		-- 얼굴 (Faces): 사람마다 다른 눈매·눈썹·코·입·흉터. 예전엔 모두 같은 성난 눈·일자 입이었다
		--   싸우는 상대라 대개 사납지만, 비무 상대·문파 무사는 반쯤 덤덤한 얼굴. 복면이면 입을 그리지 않는다
		local duel = cdef.look == "duelist" or cdef.look == "hq_sect"
		local fierce = not duel or faceRng:NextNumber() < 0.5
		local face = Faces.pick(faceRng, { fierce = fierce and not female, female = female, old = o.beard ~= nil and o.hair and o.hair.R > 0.7, eye = o.eye, glow = o.glow, force = o.mask and { mouth = "none" } or nil })
		if face.mouth == "none" then
			face.mouth = "small"
		end
		Faces.draw(function(name, size, cf, color, mat, shape)
			if o.mask and (name == "Mouth" or name == "Teeth" or name == "Lips" or name == "Nose" or name == "NoseShade" or name == "Mole") then
				return nil -- 복면 아래
			end
			return K.part(name, size, cf, color, mat, shape)
		end, headCF, 1.2 * k, face, { skin = o.skin, hair = o.hair or BLACK })
		-- 머리카락: 정수리를 덮는 판 + 뒷머리
		if not o.bald then -- 소림 무승은 민머리
			K.part("Hair", Vector3.new(1.26 * k, 0.42 * k, 1.26 * k), headCF * CFrame.new(0, 0.46 * k, 0.03 * k), o.hair or BLACK)
			K.part("HairBack", Vector3.new(1.24 * k, 0.9 * k, 0.4 * k), headCF * CFrame.new(0, 0.08 * k, 0.45 * k), o.hair or BLACK)
		else
			for _, sx in ipairs({ -1, 0, 1 }) do
				K.ell("Ordination", Vector3.new(0.09 * k, 0.09 * k, 0.09 * k), headCF * CFrame.new(sx * 0.18 * k, 0.6 * k, -0.2 * k), shade(o.skin, 0.7))
			end
		end
		-- 상투·쪽머리·양갈래 (들판 무인 차림과 맞추려고: NpcLooks hairStyle)
		if not o.bald and not o.hat then
			if o.bun then
				K.ell("Bun", Vector3.new(0.5 * k, 0.5 * k, 0.5 * k), headCF * CFrame.new(0, 0.55 * k, 0.42 * k), o.hair or BLACK)
			elseif o.twinbun then
				for _, sx in ipairs({ -1, 1 }) do
					K.ell("Bun", Vector3.new(0.42 * k, 0.42 * k, 0.42 * k), headCF * CFrame.new(sx * 0.48 * k, 0.62 * k, 0.1 * k), o.hair or BLACK)
				end
			elseif o.topknot then
				K.ell("Topknot", Vector3.new(0.45 * k, 0.45 * k, 0.45 * k), headCF * CFrame.new(0, 0.72 * k, 0.05 * k), o.hair or BLACK)
			end
		end
		if o.mask then
			K.part("Mask", Vector3.new(1.26 * k, 0.5 * k, 1.26 * k), headCF * CFrame.new(0, -0.3 * k, -0.01 * k), o.mask, FAB)
			K.part("MaskTail", Vector3.new(0.18 * k, 0.7 * k, 0.06 * k), headCF * CFrame.new(0.2 * k, -0.4 * k, 0.56 * k) * CFrame.Angles(math.rad(15), 0, math.rad(-10)), o.mask, FAB)
		end
	end
	if o.beard then
		K.ell("Beard", Vector3.new(0.7 * k, 0.75 * k, 0.32 * k), headCF * CFrame.new(0, -0.66 * k, -0.4 * k), o.beard, FAB)
		for _, sx in ipairs({ -1, 1 }) do
			K.ell("Moustache", Vector3.new(0.34 * k, 0.1 * k, 0.1 * k), headCF * CFrame.new(sx * 0.16 * k, -0.24 * k, -0.47 * k) * CFrame.Angles(0, 0, math.rad(sx * 18)), o.beard)
		end
	end
	if o.hat == "band" then
		K.part("Headband", Vector3.new(1.28 * k, 0.2 * k, 1.28 * k), headCF * CFrame.new(0, 0.26 * k, 0), o.hatColor or RED, FAB)
		K.part("BandTail", Vector3.new(0.14 * k, 0.8 * k, 0.06 * k), headCF * CFrame.new(0.2 * k, -0.05 * k, 0.6 * k) * CFrame.Angles(math.rad(25), 0, math.rad(-12)), o.hatColor or RED, FAB)
		K.ell("Topknot", Vector3.new(0.45 * k, 0.45 * k, 0.45 * k), headCF * CFrame.new(0, 0.72 * k, 0.05 * k), o.hair or BLACK)
	elseif o.hat == "qing" then
		-- 청나라 관모 + 이마의 부적
		K.part("Hat", Vector3.new(1.35 * k, 0.18 * k, 1.35 * k), headCF * CFrame.new(0, 0.55 * k, 0), BLACK, FAB, "cyl")
		K.part("HatTop", Vector3.new(1.0 * k, 0.45 * k, 1.0 * k), headCF * CFrame.new(0, 0.82 * k, 0), Color3.fromRGB(40, 30, 50), FAB, "cyl")
		K.ball("HatButton", 0.3 * k, headCF * CFrame.new(0, 1.1 * k, 0), RED)
		local tal = K.part("Talisman", Vector3.new(0.5 * k, 1.05 * k, 0.04 * k), headCF * CFrame.new(0, -0.08 * k, -0.53 * k) * CFrame.Angles(math.rad(-6), 0, 0), Color3.fromRGB(240, 210, 80), FAB)
		for j = 0, 3 do
			K.on(tal, "Glyph", Vector3.new(j % 2 == 0 and 0.3 * k or 0.06 * k, 0.05 * k, 0.02 * k), CFrame.new(0, 0.3 * k - j * 0.18 * k, -0.025 * k), RED, Enum.Material.Neon)
		end
		K.on(tal, "GlyphV", Vector3.new(0.05 * k, 0.75 * k, 0.02 * k), CFrame.new(0, 0, -0.025 * k), RED, Enum.Material.Neon)
	elseif o.hat == "straw" then
		for j = 0, 2 do
			K.part("Hat", Vector3.new(2.4 * k - j * 0.75 * k, 0.12 * k, 2.4 * k - j * 0.75 * k), headCF * CFrame.new(0, 0.55 * k + j * 0.14 * k, 0), Color3.fromRGB(196, 168, 100), WOOD, "cyl")
		end
	elseif o.hat == "turban" then
		-- 서역 두건: 머리를 감싼 천 + 뒤로 늘어진 자락
		local hc = o.hatColor or IVORY
		K.ell("Turban", Vector3.new(1.45 * k, 0.75 * k, 1.45 * k), headCF * CFrame.new(0, 0.42 * k, 0.02 * k), hc, FAB)
		K.ell("TurbanWrap", Vector3.new(1.5 * k, 0.28 * k, 1.5 * k), headCF * CFrame.new(0, 0.2 * k, 0), shade(hc, 0.85), FAB)
		K.part("TurbanTail", Vector3.new(0.4 * k, 1.3 * k, 0.07 * k), headCF * CFrame.new(0.15 * k, -0.35 * k, 0.66 * k) * CFrame.Angles(math.rad(14), 0, math.rad(-8)), hc, FAB)
		K.ball("TurbanJewel", 0.2 * k, headCF * CFrame.new(0, 0.36 * k, -0.72 * k), Color3.fromRGB(60, 200, 160), Enum.Material.Neon)
	elseif o.hat == "hood" then
		-- 마교 두건: 뾰족하게 솟은 붉은 고깔 두건
		local hc = o.hatColor or RED
		K.part("Hood", Vector3.new(1.4 * k, 1.0 * k, 1.42 * k), headCF * CFrame.new(0, 0.24 * k, 0.06 * k), hc, FAB)
		K.part("HoodPeak", Vector3.new(1.0 * k, 0.9 * k, 1.0 * k), headCF * CFrame.new(0, 1.05 * k, 0.12 * k) * CFrame.Angles(math.rad(-12), math.rad(45), 0), shade(hc, 0.9), FAB, Enum.PartType.Wedge)
		K.part("HoodRim", Vector3.new(1.46 * k, 0.12 * k, 0.1 * k), headCF * CFrame.new(0, 0.62 * k, -0.68 * k), Color3.fromRGB(20, 14, 16), FAB)
		K.part("HoodDrape", Vector3.new(1.6 * k, 0.9 * k, 0.1 * k), headCF * CFrame.new(0, -0.5 * k, 0.66 * k), hc, FAB)
	elseif o.hat == "bamboo" then
		-- 삿갓 + 얼굴을 가리는 검은 망사 (혈마검수)
		for j = 0, 4 do
			K.part("Bamboo", Vector3.new(3.0 * k - j * 0.6 * k, 0.12 * k, 3.0 * k - j * 0.6 * k), headCF * CFrame.new(0, 0.62 * k + j * 0.15 * k, 0), j % 2 == 0 and Color3.fromRGB(40, 32, 30) or Color3.fromRGB(56, 44, 38), WOOD, "cyl")
		end
		for a = 0, 7 do
			local ang = a / 8 * math.pi * 2
			local veil = K.part("Veil", Vector3.new(1.15 * k, 1.1 * k, 0.04 * k), headCF * CFrame.new(math.sin(ang) * 1.38 * k, 0.05 * k, -math.cos(ang) * 1.38 * k) * CFrame.Angles(0, -ang, 0), Color3.fromRGB(16, 12, 14), FAB)
			veil.Transparency = 0.35
		end
	elseif o.hat == "crown" then
		-- 천마의 뿔 달린 관: 금 띠 + 크게 휘어 솟은 두 뿔 + 이마의 붉은 보석
		K.part("CrownBand", Vector3.new(1.32 * k, 0.28 * k, 1.32 * k), headCF * CFrame.new(0, 0.3 * k, 0), Color3.fromRGB(40, 20, 24), METAL)
		K.part("CrownTrim", Vector3.new(1.36 * k, 0.08 * k, 1.36 * k), headCF * CFrame.new(0, 0.44 * k, 0), Color3.fromRGB(230, 180, 70), METAL)
		K.ball("CrownGem", 0.3 * k, headCF * CFrame.new(0, 0.32 * k, -0.68 * k), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
		for _, sx in ipairs({ -1, 1 }) do
			local base = headCF * CFrame.new(sx * 0.5 * k, 0.55 * k, 0) * CFrame.Angles(0, 0, math.rad(sx * -28))
			local h1 = K.part("Horn", Vector3.new(0.34 * k, 0.9 * k, 0.34 * k), base * CFrame.new(0, 0.4 * k, 0), Color3.fromRGB(30, 22, 24), SM)
			local h2 = K.on(h1, "Horn", Vector3.new(0.26 * k, 0.8 * k, 0.26 * k), CFrame.new(0, 0.45 * k, 0) * CFrame.Angles(0, 0, math.rad(sx * 30)) * CFrame.new(0, 0.38 * k, 0), Color3.fromRGB(40, 28, 30), SM)
			K.on(h2, "HornTip", Vector3.new(0.18 * k, 0.5 * k, 0.18 * k), CFrame.new(0, 0.38 * k, 0) * CFrame.Angles(0, 0, math.rad(sx * 25)) * CFrame.new(0, 0.22 * k, 0), Color3.fromRGB(200, 40, 34), Enum.Material.Neon)
		end
	elseif o.hat == "helmet" then
		-- 장수 투구: 둥근 철모 + 챙 + 붉은 술 장식 + 볼 가리개
		K.part("Helmet", Vector3.new(1.38 * k, 0.62 * k, 1.38 * k), headCF * CFrame.new(0, 0.42 * k, 0), Color3.fromRGB(120, 122, 132), METAL)
		K.part("HelmetBrim", Vector3.new(1.6 * k, 0.1 * k, 1.6 * k), headCF * CFrame.new(0, 0.16 * k, 0), Color3.fromRGB(200, 160, 70), METAL)
		K.part("HelmetSpike", Vector3.new(0.12 * k, 0.5 * k, 0.12 * k), headCF * CFrame.new(0, 0.95 * k, 0), Color3.fromRGB(200, 160, 70), METAL, "cyl")
		K.ell("Plume", Vector3.new(0.5 * k, 0.6 * k, 0.5 * k), headCF * CFrame.new(0, 1.3 * k, 0.05 * k), RED, FAB)
		for _, sx in ipairs({ -1, 1 }) do
			K.part("CheekGuard", Vector3.new(0.1 * k, 0.6 * k, 0.6 * k), headCF * CFrame.new(sx * 0.66 * k, -0.15 * k, 0.05 * k), Color3.fromRGB(110, 112, 122), METAL)
		end
	elseif o.hat == "tigerhood" then
		-- 범 가죽 두건: 범 머리를 통째로 뒤집어썼다 (산적왕 흑호)
		local fur, stripe = Color3.fromRGB(214, 130, 50), BLACK
		local hood = K.part("TigerHood", Vector3.new(1.5 * k, 0.85 * k, 1.6 * k), headCF * CFrame.new(0, 0.48 * k, 0.05 * k), fur, FAB)
		for j = -1, 1 do
			K.on(hood, "TigerStripe", Vector3.new(0.12 * k, 0.86 * k, 1.62 * k), CFrame.new(j * 0.38 * k, 0, 0), stripe, FAB)
		end
		K.on(hood, "TigerSnout", Vector3.new(0.9 * k, 0.4 * k, 0.5 * k), CFrame.new(0, 0.05 * k, -0.95 * k), Color3.fromRGB(236, 220, 196), FAB)
		for _, sx in ipairs({ -1, 1 }) do
			K.on(hood, "TigerEar", Vector3.new(0.34 * k, 0.34 * k, 0.16 * k), CFrame.new(sx * 0.55 * k, 0.5 * k, 0.1 * k), fur, FAB)
			K.on(hood, "TigerFang", Vector3.new(0.1 * k, 0.32 * k, 0.1 * k), CFrame.new(sx * 0.24 * k, -0.3 * k, -1.08 * k), IVORY, SM, Enum.PartType.Wedge)
			K.on(hood, "TigerEye", Vector3.new(0.18 * k, 0.1 * k, 0.04 * k), CFrame.new(sx * 0.3 * k, 0.28 * k, -0.81 * k), Color3.fromRGB(255, 200, 40), Enum.Material.Neon)
		end
		K.part("TigerPelt", Vector3.new(1.7 * k, 2.2 * k, 0.1 * k), headCF * CFrame.new(0, -0.9 * k, 0.75 * k) * CFrame.Angles(math.rad(6), 0, 0), fur, FAB)
	elseif o.hat == "elder" then
		-- 장로의 높은 관: 위가 넓은 검은 관 + 금 띠 + 관을 꿰는 비녀
		K.part("ElderHat", Vector3.new(0.85 * k, 1.1 * k, 0.85 * k), headCF * CFrame.new(0, 0.95 * k, 0.05 * k), o.hatColor or BLACK, FAB)
		K.part("ElderHatTop", Vector3.new(1.05 * k, 0.12 * k, 1.05 * k), headCF * CFrame.new(0, 1.52 * k, 0.05 * k), o.hatColor or BLACK, FAB)
		K.part("ElderHatBand", Vector3.new(0.9 * k, 0.14 * k, 0.9 * k), headCF * CFrame.new(0, 0.55 * k, 0.05 * k), Color3.fromRGB(220, 170, 60), METAL)
		K.part("ElderPin", Vector3.new(1.7 * k, 0.08 * k, 0.08 * k), headCF * CFrame.new(0, 0.85 * k, 0.05 * k), Color3.fromRGB(220, 170, 60), METAL)
	end

	-- 얼굴·몸 꾸밈
	if o.eyepatch then
		K.part("EyePatch", Vector3.new(0.38 * k, 0.32 * k, 0.06 * k), headCF * CFrame.new(-0.26 * k, 0.1 * k, -0.68 * k), BLACK, LEATHER) -- 얼굴(Faces) 눈보다 앞에
		K.part("PatchStrap", Vector3.new(1.3 * k, 0.07 * k, 1.3 * k), headCF * CFrame.new(0, 0.12 * k, 0) * CFrame.Angles(0, 0, math.rad(-14)), BLACK, LEATHER)
	end
	if o.facepaint then
		for _, sx in ipairs({ -1, 1 }) do
			K.part("FacePaint", Vector3.new(0.08 * k, 0.4 * k, 0.04 * k), headCF * CFrame.new(sx * 0.24 * k, -0.18 * k, -0.6 * k), o.facepaint, Enum.Material.Neon)
		end
	end
	if o.longHair and o.flowHair then
		-- 풍성한 장발 (천마): 허리까지 두 겹으로 흘러내린 뒷머리 + 가슴까지 내려오는 옆머리 + 가운데 가르마 앞머리 + 금 비녀 꽂은 반묶음 상투
		local hc = o.longHair
		local hcLight = shade(hc, 1.6)
		K.part("LongHair", Vector3.new(1.34 * k, 2.3 * k, 0.42 * k), headCF * CFrame.new(0, -0.85 * k, 0.6 * k) * CFrame.Angles(math.rad(7), 0, 0), hc, FAB)
		K.part("LongHairEnd", Vector3.new(1.18 * k, 1.9 * k, 0.32 * k), headCF * CFrame.new(0, -2.75 * k, 0.86 * k) * CFrame.Angles(math.rad(10), 0, 0), hc, FAB)
		K.part("LongHairTip", Vector3.new(0.9 * k, 0.6 * k, 0.24 * k), headCF * CFrame.new(0, -3.85 * k, 1.04 * k) * CFrame.Angles(math.rad(12), 0, 0), hc, FAB)
		for _, sx in ipairs({ -1, 1 }) do
			-- 뒷머리 가닥 결 (조금 밝은 줄)
			K.part("HairStrand", Vector3.new(0.08 * k, 3.6 * k, 0.05 * k), headCF * CFrame.new(sx * 0.32 * k, -1.7 * k, 0.86 * k) * CFrame.Angles(math.rad(8), 0, math.rad(sx * -2)), hcLight, FAB)
			-- 옆머리: 귀 앞에서 가슴까지 (얼굴 옆을 감싼다)
			K.part("SideLock", Vector3.new(0.26 * k, 1.9 * k, 0.3 * k), headCF * CFrame.new(sx * 0.6 * k, -0.78 * k, -0.22 * k) * CFrame.Angles(math.rad(-4), 0, math.rad(sx * 4)), hc, FAB)
			K.part("SideLockTip", Vector3.new(0.2 * k, 0.5 * k, 0.24 * k), headCF * CFrame.new(sx * 0.64 * k, -1.92 * k, -0.27 * k), hc, FAB)
			-- 가운데 가르마에서 양옆으로 흘러내린 앞머리
			K.part("Bang", Vector3.new(0.5 * k, 0.32 * k, 0.12 * k), headCF * CFrame.new(sx * 0.32 * k, 0.4 * k, -0.62 * k) * CFrame.Angles(0, 0, math.rad(sx * -24)), hc, FAB)
		end
		-- 반묶음 상투 + 금 고리 + 비녀 (뿔·관 없이)
		K.ell("Topknot", Vector3.new(0.5 * k, 0.5 * k, 0.5 * k), headCF * CFrame.new(0, 0.82 * k, 0.12 * k), hc, FAB)
		K.part("TopknotRing", Vector3.new(0.56 * k, 0.12 * k, 0.56 * k), headCF * CFrame.new(0, 0.66 * k, 0.12 * k), Color3.fromRGB(230, 180, 70), METAL, "cyl")
		K.part("HairPin", Vector3.new(1.1 * k, 0.07 * k, 0.07 * k), headCF * CFrame.new(0, 0.84 * k, 0.12 * k) * CFrame.Angles(0, math.rad(20), math.rad(8)), Color3.fromRGB(230, 180, 70), METAL)
		K.ball("HairPinGem", 0.14 * k, headCF * CFrame.new(0.52 * k, 0.92 * k, -0.07 * k), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
	elseif o.longHair then
		-- 등까지 흘러내리는 긴 머리
		K.part("LongHair", Vector3.new(1.15 * k, 2.2 * k, 0.32 * k), headCF * CFrame.new(0, -0.9 * k, 0.62 * k) * CFrame.Angles(math.rad(8), 0, 0), o.longHair, FAB)
	end
	do
		local tracked = K.track
		K.track = nil
		local headP
		for _, p in ipairs(tracked) do
			if p.Name == "Head" then
				headP = p
			end
		end
		if headP then
			local skip = {}
			for _, p in ipairs(tracked) do
				if p.Name == "Neck" then
					skip[p] = true -- 목은 몸에 남긴다
				end
			end
			K.joint(headP, nil, torso * CFrame.new(0, torsoH / 2 + 0.12 * k, 0), 4, 0, "X")
			K.reweld(tracked, headP, skip)
		end
	end
	if o.fur then
		-- 어깨를 덮은 털 망토
		K.ell("FurMantle", Vector3.new(TW * 1.2, 0.6 * k, TD * 1.35), torso * CFrame.new(0, torsoH * 0.42, 0.08 * k), o.fur, FAB)
		K.part("FurCape", Vector3.new(TW * 0.95, 2.4 * k, 0.12 * k), torso * CFrame.new(0, -0.3 * k, TD * 0.58) * CFrame.Angles(math.rad(6), 0, 0), shade(o.fur, 0.85), FAB)
	end
	if o.beads then
		-- 염주: 가슴 앞으로 늘어진 V자 구슬 + 가운데 큰 구슬
		for j = -4, 4 do
			K.ell("Bead", Vector3.new(0.2 * k, 0.2 * k, 0.2 * k), torso * CFrame.new(j * 0.14 * k * bw, torsoH * 0.44 - (4 - math.abs(j)) * 0.09 * k, -TD * 0.54), Color3.fromRGB(110, 60, 30), WOOD)
		end
		K.ell("BigBead", Vector3.new(0.32 * k, 0.32 * k, 0.32 * k), torso * CFrame.new(0, torsoH * 0.44 - 0.46 * k, -TD * 0.56), Color3.fromRGB(150, 40, 30), WOOD)
	end
	if o.gourd then
		-- 개방: 허리춤의 술 호리병
		K.ell("Gourd", Vector3.new(0.6 * k, 0.65 * k, 0.6 * k), torso * CFrame.new(0.95 * k * bw, -torsoH * 0.46, 0.1 * k), Color3.fromRGB(196, 150, 70), WOOD)
		K.ell("GourdTop", Vector3.new(0.42 * k, 0.45 * k, 0.42 * k), torso * CFrame.new(0.95 * k * bw, -torsoH * 0.12, 0.1 * k), Color3.fromRGB(196, 150, 70), WOOD)
		K.part("GourdCord", Vector3.new(0.06 * k, 0.4 * k, 0.06 * k), torso * CFrame.new(0.95 * k * bw, torsoH * 0.04, 0.1 * k), Color3.fromRGB(170, 40, 30))
	end
	if o.backswords then
		-- 등에 X자로 멘 두 자루 검
		for _, sx in ipairs({ -1, 1 }) do
			local sw = K.part("BackSword", Vector3.new(0.07 * k, 2.6 * k, 0.2 * k), torso * CFrame.new(0, 0.2 * k, TD * 0.55 + 0.08 * k) * CFrame.Angles(0, 0, math.rad(sx * 35)), STEEL, METAL)
			K.on(sw, "BackHilt", Vector3.new(0.12 * k, 0.6 * k, 0.12 * k), CFrame.new(0, 1.55 * k, 0), Color3.fromRGB(40, 24, 20), LEATHER, "cyl")
			K.on(sw, "BackGuard", Vector3.new(0.5 * k, 0.1 * k, 0.24 * k), CFrame.new(0, 1.28 * k, 0), Color3.fromRGB(200, 160, 70), METAL)
		end
	end
	if o.auraBlades then
		-- 천마 등 뒤에 부채처럼 떠 있는 검붉은 기검 다섯 자루 (칼끝이 위로, 등에 바짝)
		for j = 0, 4 do
			local ang = math.rad(-50 + j * 25)
			local cf = torso * CFrame.new(0, 0.2 * k, TD * 0.5 + 0.55 * k) * CFrame.Angles(0, 0, ang) * CFrame.new(0, 1.5 * k, 0)
			local b = K.part("AuraBlade", Vector3.new(0.07 * k, 1.5 * k, 0.24 * k), cf * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(40, 14, 20), METAL)
			K.on(b, "AuraEdge", Vector3.new(0.08 * k, 1.5 * k, 0.06 * k), CFrame.new(0, 0, -0.12 * k), Color3.fromRGB(255, 40, 30), Enum.Material.Neon).Transparency = 0.2
			K.on(b, "AuraTip", Vector3.new(0.07 * k, 0.3 * k, 0.24 * k), CFrame.new(0, 0.9 * k, 0), Color3.fromRGB(255, 60, 40), Enum.Material.Neon, Enum.PartType.Wedge)
		end
	end
	if o.chains then
		-- 몸을 감은 쇠사슬 (천년 강시): 비스듬한 사슬 두 줄 + 손목에서 늘어진 사슬
		for _, sx in ipairs({ -1, 1 }) do
			for j = 0, 6 do
				local t = j / 6 - 0.5
				K.part("Chain", Vector3.new(0.22 * k, 0.12 * k, 0.32 * k), torso * CFrame.new(t * TW * 0.95 * sx, t * torsoH * 0.9, front(t * TW * 0.95, 0.04 * k)) * CFrame.Angles(0, 0, math.rad(sx * 45 + j * 90)), Color3.fromRGB(80, 82, 88), METAL)
			end
		end
	end
	if o.coffin then
		-- 등에 묶은 관짝 + 부적
		local cof = K.part("Coffin", Vector3.new(1.7 * k, 3.4 * k, 0.6 * k), torso * CFrame.new(0, 0.1 * k, TD * 0.5 + 0.38 * k) * CFrame.Angles(math.rad(6), 0, 0), Color3.fromRGB(46, 30, 24), WOOD)
		K.on(cof, "CoffinLid", Vector3.new(1.5 * k, 3.2 * k, 0.1 * k), CFrame.new(0, 0, 0.32 * k), Color3.fromRGB(70, 44, 32), WOOD)
		for j = -1, 1 do
			K.on(cof, "CoffinTalisman", Vector3.new(0.4 * k, 0.8 * k, 0.04 * k), CFrame.new(j * 0.42 * k, 0.3 * k - math.abs(j) * 0.5 * k, 0.39 * k), Color3.fromRGB(240, 210, 80), FAB)
		end
		K.on(cof, "CoffinRope", Vector3.new(1.8 * k, 0.12 * k, 0.7 * k), CFrame.new(0, 0.8 * k, 0), Color3.fromRGB(150, 120, 80), FAB)
	end
	if o.talismans then
		-- 몸 곳곳에 붙은 노란 부적
		for j, xy in ipairs({ { -0.5, 0.3 }, { 0.45, 0.1 }, { -0.2, -0.35 }, { 0.3, -0.5 } }) do
			local x = xy[1] * k
			K.part("BodyTalisman", Vector3.new(0.36 * k, 0.6 * k, 0.04 * k), torso * CFrame.new(x, xy[2] * k, front(x, 0.04 * k)) * CFrame.Angles(0, 0, math.rad(j * 17 - 30)), Color3.fromRGB(240, 210, 80), FAB)
		end
	end

	-- 팔: 어깨 관절 → 위팔 → 팔꿈치(굽는 관절) → 아래팔·넓은 소매 → 손 (강시는 앞으로 뻗은 채 고정)
	local armLen = (o.ape and 2.3 or 1.8) * k
	local upA, lowA = armLen * 0.5, armLen * 0.5
	local armW = 0.5 * k * bw
	for i, sx in ipairs({ -1, 1 }) do
		local shoulder = torso * CFrame.new(sx * 1.04 * k * bw, torsoH * 0.38, 0)
		K.ell("ShoulderJoint", Vector3.new(0.56 * k, 0.56 * k, 0.56 * k), shoulder, o.cloth, FAB)
		if o.armsForward then
			local upper = shoulder * CFrame.Angles(math.rad(90), 0, 0) -- 팔을 앞으로 (-Y가 앞)
			K.part("Arm", Vector3.new(armW, upA, armW), upper * CFrame.new(0, -upA / 2, 0), o.cloth, FAB, "cyl")
			K.ell("Elbow", Vector3.new(armW * 1.05, armW * 1.05, armW * 1.05), upper * CFrame.new(0, -upA, 0), o.cloth, FAB)
			K.part("Sleeve", Vector3.new(0.95 * k, lowA * 0.9, 0.95 * k), upper * CFrame.new(0, -upA - lowA * 0.5, 0), o.cloth, FAB, "cyl")
			K.part("Cuff", Vector3.new(1.0 * k, 0.14 * k, 1.0 * k), upper * CFrame.new(0, -armLen + 0.02 * k, 0), trim, FAB, "cyl")
			local hand = K.ell("Hand", Vector3.new(0.45 * k, 0.4 * k, 0.5 * k), shoulder * CFrame.new(0, 0, -armLen - 0.22 * k), o.skin)
			for n = -1, 1 do
				K.on(hand, "Nail", Vector3.new(0.06 * k, 0.06 * k, 0.4 * k), CFrame.new(n * 0.13 * k, 0, -0.38 * k), Color3.fromRGB(60, 70, 50), SM, "ell")
			end
		else
			local col = o.cloth
			local upper = K.swing("Arm" .. i, Vector3.new(armW, upA * 1.05, armW), shoulder * CFrame.Angles(0, 0, math.rad(sx * -6)), CFrame.new(0, -upA / 2, 0), col, 26, i == 1 and 0.5 or 0, "X", FAB, o.ape and "ell" or "cyl")
			local elbowAt = CFrame.new(0, -upA / 2, 0)
			K.on(upper, "Elbow", Vector3.new(armW * 1.08, armW * 1.08, armW * 1.08), elbowAt, col, FAB, "ell")
			-- 팔꿈치는 앞으로만 굽는다 (+ = 손이 앞으로). 평소에도 살짝 굽힌 자세
			local fore = K.swingOn(upper, "Forearm", Vector3.new(armW * 0.92, lowA, armW * 0.92), elbowAt * CFrame.Angles(math.rad(14), 0, 0), CFrame.new(0, -lowA / 2, 0), col, 30, (i == 1 and 0.5 or 0) + 0.75, "X", FAB, o.ape and "ell" or "cyl", "bend")
			if not o.ape then
				-- 넓은 소매: 아래팔을 감싸며 끝으로 갈수록 넓어진다
				K.on(fore, "Sleeve", Vector3.new(0.78 * k, lowA * 0.62, 0.78 * k), CFrame.new(0, -lowA * 0.12, 0), o.cloth, FAB, "cyl")
				K.on(fore, "SleeveFlare", Vector3.new(0.92 * k, lowA * 0.28, 0.92 * k), CFrame.new(0, -lowA * 0.36, 0), o.cloth, FAB, "cyl")
				K.on(fore, "Cuff", Vector3.new(0.96 * k, 0.12 * k, 0.96 * k), CFrame.new(0, -lowA * 0.5, 0), trim, FAB, "cyl")
			end
			K.on(fore, "Wrist", Vector3.new(0.3 * k, 0.3 * k, 0.3 * k), CFrame.new(0, -lowA / 2, 0), o.skin, SM, "ell")
			local hand = K.on(fore, "Hand", Vector3.new(0.42 * k, 0.5 * k, 0.4 * k), CFrame.new(0, -lowA / 2 - 0.2 * k, 0), o.skin, SM, "ell")
			K.on(hand, "Thumb", Vector3.new(0.14 * k, 0.26 * k, 0.14 * k), CFrame.new(sx * -0.16 * k, 0.04 * k, -0.14 * k) * CFrame.Angles(math.rad(-20), 0, 0), o.skin, SM, "ell")
			if o.fists then
				-- 권법가: 쇠 권갑 + 손등의 마기 (o.fists = 권갑 색, o.fistGlow = 빛)
				K.on(hand, "Gauntlet", Vector3.new(0.54 * k, 0.5 * k, 0.52 * k), CFrame.new(0, 0.06 * k, 0), o.fists, METAL, "ell")
				K.on(fore, "Bracer", Vector3.new(0.5 * k, lowA * 0.42, 0.5 * k), CFrame.new(0, -lowA * 0.22, 0), o.fists, METAL, "cyl")
				if o.fistGlow then
					K.on(hand, "FistGlow", Vector3.new(0.6 * k, 0.56 * k, 0.6 * k), CFrame.new(0, 0.04 * k, 0), o.fistGlow, Enum.Material.Neon, "ell").Transparency = 0.55
				end
			end
			if i == 2 and o.weapon then
				weapon(K, hand, k, o.weapon)
			elseif i == 1 and o.weapon2 then
				weapon(K, hand, k, o.weapon2) -- 쌍검 등 왼손 무기
			end
		end
	end
	-- 다리: 엉덩이 관절 → 허벅지 → 무릎(뒤로만 굽는 관절) → 정강이 → 장화
	local upL = legLen * 0.52
	for i, sx in ipairs({ -1, 1 }) do
		local hip = torso * CFrame.new(sx * 0.46 * k * bw, -torsoH / 2 + 0.1 * k, 0)
		local phase = i == 1 and 0.5 or 0
		local legW = 0.7 * k * (0.4 + bw * 0.6)
		local thigh = K.swing("Leg" .. i, Vector3.new(legW, upL * 1.08, legW), hip, CFrame.new(0, -upL / 2, 0), o.pants or o.cloth, o.hop and 6 or 28, phase, "X", FAB, o.ape and "ell" or "cyl")
		local kneeAt = CFrame.new(0, -upL / 2, 0)
		K.on(thigh, "Knee", Vector3.new(legW * 1.04, legW * 1.04, legW * 1.04), kneeAt, o.pants or o.cloth, FAB, "ell")
		local lowL = legLen - upL + 0.1 * k
		local shin = K.swingOn(thigh, "Shin", Vector3.new(legW * 0.9, lowL, legW * 0.9), kneeAt, CFrame.new(0, -lowL / 2, 0), o.pants or o.cloth, o.hop and -6 or -42, phase + 0.25, "X", FAB, o.ape and "ell" or "cyl", "bend")
		if not o.ape then
			-- 장화: 정강이를 감싸는 통 + 둥근 발등
			K.on(shin, "Boot", Vector3.new(0.78 * k, 0.75 * k, 0.78 * k), CFrame.new(0, -lowL / 2 + 0.38 * k, 0), o.boot or Color3.fromRGB(36, 28, 24), LEATHER, "cyl")
			K.on(shin, "BootToe", Vector3.new(0.72 * k, 0.42 * k, 1.05 * k), CFrame.new(0, -lowL / 2 + 0.16 * k, -0.18 * k), o.boot or Color3.fromRGB(36, 28, 24), LEATHER, "ell")
			K.on(shin, "Wrap", Vector3.new(0.8 * k, 0.14 * k, 0.8 * k), CFrame.new(0, -lowL / 2 + 0.8 * k, 0), IVORY, FAB, "cyl")
		else
			K.on(shin, "Foot", Vector3.new(0.6 * k, 0.3 * k, 0.9 * k), CFrame.new(0, -lowL / 2 + 0.1 * k, -0.2 * k), o.skin, SM, "ell")
		end
	end
	if o.tail then
		local t = K.swing("Tail", Vector3.new(0.22 * k, 0.22 * k, 1.4 * k), torso * CFrame.new(0, -torsoH * 0.35, 0.55 * k), CFrame.Angles(math.rad(-35), 0, 0) * CFrame.new(0, 0, 0.7 * k), o.cloth, 20, 0.25, "Y", FAB, "ell")
		K.on(t, "TailCurl", Vector3.new(0.2 * k, 0.2 * k, 1.0 * k), CFrame.new(0, 0, 0.6 * k) * CFrame.Angles(math.rad(-50), 0, 0) * CFrame.new(0, 0, 0.45 * k), o.cloth, FAB, "ell")
	end
	return headCF, torso
end

---------------------------------------------------------------------
-- 뱀 / 전갈
---------------------------------------------------------------------
local function snake(K, s, o)
	local bottom = -s / 2
	local n = 12
	local len = s * 1.6
	for i = 1, n do
		local t = (i - 1) / (n - 1)
		local d = s * (0.3 - t * 0.2)
		local z = -s * 0.45 + t * len
		local wave = math.sin(t * math.pi * 2) * s * 0.12
		local seg = K.swing("Seg" .. i, Vector3.new(d, d * 0.8, d * 1.5), CFrame.new(0, bottom + d * 0.4, -s * 0.5), CFrame.new(wave, 0, z + s * 0.5), o.color, 8 + t * 14, t * 1.5, "Y", SM, "ell")
		K.on(seg, "BellyScale", Vector3.new(d * 0.8, d * 0.4, d * 1.4), CFrame.new(0, -d * 0.22, 0), o.belly or IVORY, SM, "ell")
		if i % 2 == 0 and i < n then
			K.on(seg, "Pattern", Vector3.new(d * 0.55, d * 0.3, d * 0.7), CFrame.new(0, d * 0.32, 0) * CFrame.Angles(0, math.rad(45), 0), o.color2 or BLACK, SM)
		end
	end
	-- 머리 (고개를 든 채)
	local neck = CFrame.new(0, bottom + s * 0.3, -s * 0.6) * CFrame.Angles(math.rad(-40), 0, 0)
	K.ell("Neck", Vector3.new(s * 0.26, s * 0.24, s * 0.46), neck, o.color)
	K.ell("NeckBelly", Vector3.new(s * 0.2, s * 0.2, s * 0.42), neck * CFrame.new(0, -s * 0.05, -s * 0.02), o.belly or IVORY)
	local headCF = CFrame.new(0, bottom + s * 0.52, -s * 0.82)
	K.ell("Head", Vector3.new(s * 0.36, s * 0.2, s * 0.44), headCF, o.color)
	K.ell("HeadTop", Vector3.new(s * 0.3, s * 0.08, s * 0.36), headCF * CFrame.new(0, s * 0.08, 0.01), o.color2 or shade(o.color, 0.7))
	K.ell("Jaw", Vector3.new(s * 0.28, s * 0.08, s * 0.36), headCF * CFrame.new(0, -s * 0.07, s * 0.01), o.belly or IVORY)
	for _, sx in ipairs({ -1, 1 }) do
		local c = headCF * CFrame.new(sx * s * 0.14, s * 0.05, -s * 0.08)
		K.ell("Eye", Vector3.new(s * 0.08, s * 0.08, s * 0.08), c, Color3.fromRGB(240, 200, 40), Enum.Material.Neon)
		K.part("Slit", Vector3.new(s * 0.012, s * 0.065, s * 0.02), c * CFrame.new(sx * s * 0.035, 0, -s * 0.025), BLACK)
	end
	local tongue = K.part("Tongue", Vector3.new(s * 0.03, s * 0.015, s * 0.16), headCF * CFrame.new(0, -s * 0.04, -s * 0.28), RED)
	for _, sx in ipairs({ -1, 1 }) do
		K.on(tongue, "Fork", Vector3.new(s * 0.02, s * 0.012, s * 0.06), CFrame.new(sx * s * 0.012, 0, -s * 0.1) * CFrame.Angles(0, math.rad(sx * 25), 0), RED)
	end
end

local function scorpion(K, s, o)
	local bottom = -s / 2
	local bodyY = bottom + s * 0.24
	local body = CFrame.new(0, bodyY, 0)
	local col, col2 = o.color, o.color2 or shade(o.color, 0.7)
	-- 등딱지: 마디 판이 겹친 몸
	for i = 0, 3 do
		local z = -s * 0.22 + i * s * 0.16
		K.ell("Plate" .. i, Vector3.new(s * (0.58 - i * 0.04), s * 0.2, s * 0.24), body * CFrame.new(0, s * 0.02, z), i % 2 == 0 and col or shade(col, 0.88))
		K.ell("PlateEdge" .. i, Vector3.new(s * (0.6 - i * 0.04), s * 0.08, s * 0.06), body * CFrame.new(0, s * 0.06, z + s * 0.1), col2)
	end
	K.ell("Underside", Vector3.new(s * 0.5, s * 0.12, s * 0.66), body * CFrame.new(0, -s * 0.06, 0), col2)
	local headCF = body * CFrame.new(0, 0, -s * 0.42)
	K.ell("Head", Vector3.new(s * 0.42, s * 0.18, s * 0.28), headCF, col)
	for _, sx in ipairs({ -1, 1 }) do
		K.ell("Eye", Vector3.new(s * 0.06, s * 0.06, s * 0.06), headCF * CFrame.new(sx * s * 0.05, s * 0.08, -s * 0.06), BLACK)
		K.ell("Glint", Vector3.new(s * 0.02, s * 0.02, s * 0.02), headCF * CFrame.new(sx * s * 0.05 - s * 0.01, s * 0.1, -s * 0.085), WHITE, Enum.Material.Neon)
		K.part("Mandible", Vector3.new(s * 0.04, s * 0.04, s * 0.1), headCF * CFrame.new(sx * s * 0.06, -s * 0.04, -s * 0.15) * CFrame.Angles(0, math.rad(sx * 20), 0), col2)
	end
	-- 집게: 팔(흔들림) + 아래팔 + 집게 두 갈래
	for i, sx in ipairs({ -1, 1 }) do
		local sh = headCF * CFrame.new(sx * s * 0.18, 0, -s * 0.02)
		local arm = K.swing("Claw" .. i, Vector3.new(s * 0.1, s * 0.1, s * 0.32), sh, CFrame.Angles(0, sx * math.rad(-35), 0) * CFrame.new(0, 0, -s * 0.16), col, 12, i * 0.5, "Y", SM, "ell")
		local fore = K.on(arm, "Forearm", Vector3.new(s * 0.11, s * 0.11, s * 0.3), CFrame.new(0, s * 0.03, -s * 0.15) * CFrame.Angles(0, sx * math.rad(55), 0) * CFrame.new(0, 0, -s * 0.13), col, SM, "ell")
		local pincer = K.on(fore, "Pincer", Vector3.new(s * 0.2, s * 0.14, s * 0.26), CFrame.new(0, 0, -s * 0.2), col2, SM, "ell")
		K.on(pincer, "FingerA", Vector3.new(s * 0.06, s * 0.06, s * 0.22), CFrame.new(-sx * s * 0.04, 0, -s * 0.18) * CFrame.Angles(0, sx * math.rad(12), 0), col2, SM, "ell")
		K.on(pincer, "FingerB", Vector3.new(s * 0.05, s * 0.05, s * 0.18), CFrame.new(sx * s * 0.05, 0, -s * 0.16) * CFrame.Angles(0, sx * math.rad(-14), 0), shade(col2, 0.8), SM, "ell")
	end
	-- 다리 8개: 위로 꺾였다가 땅을 짚는다
	for i = 1, 4 do
		for j, sx in ipairs({ -1, 1 }) do
			local hip = body * CFrame.new(sx * s * 0.24, 0, -s * 0.18 + (i - 1) * s * 0.13)
			local upper = K.swing("Leg" .. i .. j, Vector3.new(s * 0.26, s * 0.045, s * 0.045), hip, CFrame.Angles(0, sx * math.rad((i - 2.5) * 14), sx * math.rad(-30)) * CFrame.new(sx * s * 0.12, 0, 0), col2, 18, ((i + j) % 2) * 0.5, "Y", SM, "ell")
			local knee = CFrame.new(sx * s * 0.12, 0, 0)
			K.on(upper, "LegLow", Vector3.new(s * 0.04, s * 0.26, s * 0.04), knee * CFrame.Angles(0, 0, sx * math.rad(-10)) * CFrame.new(0, -s * 0.12, 0), col2, SM, "cyl")
		end
	end
	-- 꼬리: 뒤에서 등 위로 말려 올라간다
	local prev = body * CFrame.new(0, s * 0.04, s * 0.3)
	for i = 1, 6 do
		prev = prev * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 0, s * 0.12)
		local d = s * (0.17 - i * 0.012)
		K.ell("Tail" .. i, Vector3.new(d, d, s * 0.16), prev, i % 2 == 0 and col or shade(col, 0.88))
		prev = prev * CFrame.new(0, 0, s * 0.02)
	end
	local bulb = prev * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 0, s * 0.1)
	K.ell("Venom", Vector3.new(s * 0.14, s * 0.13, s * 0.18), bulb, Color3.fromRGB(150, 60, 40))
	K.part("Stinger", Vector3.new(s * 0.04, s * 0.16, s * 0.04), bulb * CFrame.new(0, -s * 0.04, -s * 0.12) * CFrame.Angles(math.rad(-60), 0, 0), BLACK, SM, "cyl")
	K.ell("VenomGlow", Vector3.new(s * 0.03, s * 0.03, s * 0.03), bulb * CFrame.new(0, -s * 0.1, -s * 0.2), Color3.fromRGB(120, 255, 90), Enum.Material.Neon)
end

---------------------------------------------------------------------
-- 몬스터별 설정
---------------------------------------------------------------------
-- 독거미 (사천당가): 앞몸통 + 큰 배(붉은 모래시계 무늬) + 긴 다리 8개 + 붉은 눈 무리 + 독니
local function spider(K, s, o)
	local bottom = -s / 2
	local bodyY = bottom + s * 0.34
	local col, col2 = o.color, o.color2 or shade(o.color, 0.6)
	local thorax = CFrame.new(0, bodyY, -s * 0.12)
	K.ell("Body", Vector3.new(s * 0.42, s * 0.26, s * 0.4), thorax, col)
	local abd = CFrame.new(0, bodyY + s * 0.08, s * 0.32) * CFrame.Angles(math.rad(-12), 0, 0)
	K.ell("Abdomen", Vector3.new(s * 0.62, s * 0.5, s * 0.7), abd, col)
	K.ell("AbdomenFur", Vector3.new(s * 0.5, s * 0.1, s * 0.56), abd * CFrame.new(0, s * 0.21, 0), col2)
	-- 모래시계 무늬: 꼭짓점이 맞닿은 마름모 둘
	for _, dz in ipairs({ -0.08, 0.08 }) do
		K.part("Hourglass", Vector3.new(s * 0.12, s * 0.03, s * 0.12), abd * CFrame.new(0, s * 0.25, dz * s) * CFrame.Angles(0, math.rad(45), 0), o.mark or RED, Enum.Material.Neon)
	end
	local headCF = thorax * CFrame.new(0, s * 0.02, -s * 0.24)
	K.ell("Head", Vector3.new(s * 0.26, s * 0.18, s * 0.18), headCF, col)
	for i, e in ipairs({ { -0.06, 0.06 }, { 0.06, 0.06 }, { -0.1, 0.03 }, { 0.1, 0.03 }, { -0.03, 0.09 }, { 0.03, 0.09 } }) do
		K.ell("Eye", Vector3.new(s * (i <= 2 and 0.06 or 0.035), s * (i <= 2 and 0.06 or 0.035), s * 0.04), headCF * CFrame.new(e[1] * s, e[2] * s, -s * 0.08), o.eye or RED, Enum.Material.Neon)
	end
	for _, sx in ipairs({ -1, 1 }) do
		local fangCF = headCF * CFrame.new(sx * s * 0.05, -s * 0.1, -s * 0.08) * CFrame.Angles(math.rad(-15), 0, math.rad(sx * 10))
		K.part("Fang", Vector3.new(s * 0.05, s * 0.14, s * 0.05), fangCF, BLACK, SM, Enum.PartType.Wedge)
		K.ell("VenomGlow", Vector3.new(s * 0.03, s * 0.03, s * 0.03), fangCF * CFrame.new(0, -s * 0.07, 0), Color3.fromRGB(120, 255, 90), Enum.Material.Neon)
		K.ell("Palp", Vector3.new(s * 0.05, s * 0.05, s * 0.16), headCF * CFrame.new(sx * s * 0.1, -s * 0.04, -s * 0.12) * CFrame.Angles(math.rad(20), 0, 0), col2)
	end
	-- 다리 8개: 높이 솟은 무릎에서 꺾여 땅을 짚는다
	for i = 1, 4 do
		for j, sx in ipairs({ -1, 1 }) do
			local hip = thorax * CFrame.new(sx * s * 0.18, 0, -s * 0.12 + (i - 1) * s * 0.08)
			local yaw = sx * math.rad((i - 2.5) * -28)
			local upper = K.swing("Leg" .. i .. j, Vector3.new(s * 0.42, s * 0.05, s * 0.05), hip, CFrame.Angles(0, yaw, sx * math.rad(-38)) * CFrame.new(sx * s * 0.2, 0, 0), col2, 16, ((i + j) % 2) * 0.5, "Y", SM, "ell")
			local knee = CFrame.new(sx * s * 0.2, 0, 0)
			K.on(upper, "KneeJoint", Vector3.new(s * 0.07, s * 0.07, s * 0.07), knee, col, SM, "ell")
			K.on(upper, "LegLow", Vector3.new(s * 0.04, s * 0.48, s * 0.04), knee * CFrame.Angles(0, 0, sx * math.rad(-14)) * CFrame.new(0, -s * 0.22, 0), col2, SM, "cyl")
		end
	end
end

-- 왕지네 (사천당가·점창): 납작한 마디 열두 개, 마디마다 다리 한 쌍, 큰 독턱과 더듬이
local function centipede(K, s, o)
	local bottom = -s / 2
	local n = 12
	local len = s * 1.9
	local col, col2 = o.color, o.color2 or shade(o.color, 0.55)
	for i = 1, n do
		local t = (i - 1) / (n - 1)
		local d = s * (0.36 - t * 0.12)
		local z = -s * 0.5 + t * len
		local wave = math.sin(t * math.pi * 2.5) * s * 0.1
		local seg = K.swing("Seg" .. i, Vector3.new(d * 1.3, d * 0.5, d * 0.9), CFrame.new(0, bottom + d * 0.42, -s * 0.5), CFrame.new(wave, 0, z + s * 0.5), i % 2 == 0 and col or shade(col, 0.85), 6 + t * 10, t * 2, "Y", SM, "ell")
		K.on(seg, "Plate", Vector3.new(d * 1.2, d * 0.12, d * 0.3), CFrame.new(0, d * 0.22, d * 0.3), col2, SM)
		for _, sx in ipairs({ -1, 1 }) do
			local leg = K.on(seg, "SegLeg", Vector3.new(d * 0.9, d * 0.1, d * 0.1), CFrame.new(sx * d * 0.95, -d * 0.05, 0) * CFrame.Angles(0, 0, sx * math.rad(-30)), o.legColor or Color3.fromRGB(230, 170, 60), SM, "ell")
			K.on(leg, "SegFoot", Vector3.new(d * 0.08, d * 0.4, d * 0.08), CFrame.new(sx * d * 0.42, -d * 0.16, 0), o.legColor or Color3.fromRGB(230, 170, 60), SM, "cyl")
		end
	end
	-- 머리 (조금 들어 올린 채) + 독턱 + 더듬이
	local headCF = CFrame.new(0, bottom + s * 0.24, -s * 0.66) * CFrame.Angles(math.rad(-15), 0, 0)
	K.ell("Head", Vector3.new(s * 0.36, s * 0.16, s * 0.3), headCF, o.headColor or Color3.fromRGB(170, 40, 30))
	for _, sx in ipairs({ -1, 1 }) do
		K.ell("Eye", Vector3.new(s * 0.05, s * 0.05, s * 0.05), headCF * CFrame.new(sx * s * 0.11, s * 0.05, -s * 0.1), BLACK)
		local jawCF = headCF * CFrame.new(sx * s * 0.09, -s * 0.04, -s * 0.2) * CFrame.Angles(0, sx * math.rad(30), 0)
		K.part("Forcipule", Vector3.new(s * 0.05, s * 0.05, s * 0.22), jawCF, BLACK, SM)
		K.ell("VenomGlow", Vector3.new(s * 0.03, s * 0.03, s * 0.03), jawCF * CFrame.new(0, 0, -s * 0.11), Color3.fromRGB(120, 255, 90), Enum.Material.Neon)
		local antCF = headCF * CFrame.new(sx * s * 0.08, s * 0.05, -s * 0.32) * CFrame.Angles(math.rad(25), sx * math.rad(-25), 0)
		K.part("Antenna", Vector3.new(s * 0.025, s * 0.025, s * 0.42), antCF, o.legColor or Color3.fromRGB(230, 170, 60), SM)
		K.part("AntennaTip", Vector3.new(s * 0.04, s * 0.04, s * 0.04), antCF * CFrame.new(0, 0, -s * 0.21), BLACK, SM, Enum.PartType.Ball)
	end
	-- 꼬리 끝 두 갈래 집게발
	local tailZ = -s * 0.5 + len + s * 0.05
	for _, sx in ipairs({ -1, 1 }) do
		K.part("TailHook", Vector3.new(s * 0.04, s * 0.04, s * 0.26), CFrame.new(sx * s * 0.06, bottom + s * 0.1, tailZ) * CFrame.Angles(0, sx * math.rad(20), 0), BLACK, SM)
	end
end

-- 독두꺼비 (사천당가·청성): 납작한 몸, 툭 튀어나온 노란 눈, 오돌토돌한 독혹, 부푼 목주머니
local function toad(K, s, o)
	local bottom = -s / 2
	local col, belly = o.color, o.belly or Color3.fromRGB(210, 200, 140)
	local body = CFrame.new(0, bottom + s * 0.36, 0.05 * s)
	K.ell("Body", Vector3.new(s * 0.9, s * 0.5, s * 0.92), body, col)
	K.ell("Belly", Vector3.new(s * 0.78, s * 0.3, s * 0.8), body * CFrame.new(0, -s * 0.12, -s * 0.02), belly)
	local headCF = body * CFrame.new(0, s * 0.08, -s * 0.42)
	K.ell("Head", Vector3.new(s * 0.78, s * 0.34, s * 0.46), headCF, col)
	K.ell("Mouth", Vector3.new(s * 0.7, s * 0.05, s * 0.3), headCF * CFrame.new(0, -s * 0.08, -s * 0.06), shade(col, 0.5))
	K.ell("ThroatSac", Vector3.new(s * 0.4, s * 0.22, s * 0.3), headCF * CFrame.new(0, -s * 0.18, -s * 0.02), Color3.fromRGB(230, 200, 120))
	for _, sx in ipairs({ -1, 1 }) do
		local eye = headCF * CFrame.new(sx * s * 0.22, s * 0.16, -s * 0.06)
		K.ell("EyeBump", Vector3.new(s * 0.2, s * 0.16, s * 0.2), eye, col)
		K.ell("Eye", Vector3.new(s * 0.15, s * 0.13, s * 0.12), eye * CFrame.new(0, s * 0.02, -s * 0.05), o.eye or Color3.fromRGB(240, 210, 40), Enum.Material.Neon)
		K.part("Pupil", Vector3.new(s * 0.1, s * 0.025, s * 0.02), eye * CFrame.new(0, s * 0.02, -s * 0.115), BLACK)
		-- 앞다리·뒷다리 (뒷다리는 접혀 옆으로 크게 튀어나온다)
		local front = K.swing("Leg" .. (sx < 0 and 1 or 2), Vector3.new(s * 0.12, s * 0.3, s * 0.12), body * CFrame.new(sx * s * 0.34, -s * 0.06, -s * 0.28), CFrame.new(0, -s * 0.13, -s * 0.02), col, 20, sx < 0 and 0 or 0.5, "X", SM, "ell")
		K.on(front, "Paw", Vector3.new(s * 0.2, s * 0.05, s * 0.18), CFrame.new(0, -s * 0.15, -s * 0.06), belly, SM, "ell")
		local hind = K.swing("Leg" .. (sx < 0 and 3 or 4), Vector3.new(s * 0.22, s * 0.2, s * 0.42), body * CFrame.new(sx * s * 0.42, -s * 0.08, s * 0.24), CFrame.new(sx * s * 0.04, 0, s * 0.02), col, 22, sx < 0 and 0.5 or 0, "X", SM, "ell")
		K.on(hind, "Paw", Vector3.new(s * 0.26, s * 0.05, s * 0.22), CFrame.new(sx * s * 0.04, -s * 0.12, -s * 0.12), belly, SM, "ell")
	end
	-- 등의 독혹 (밝은 주황·연두)
	for i = 0, 8 do
		local a = i * 2.39
		local r = s * (0.1 + (i % 3) * 0.08)
		K.ell("Wart", Vector3.new(s * 0.08, s * 0.06, s * 0.08), body * CFrame.new(math.cos(a) * r, s * 0.23, math.sin(a) * r), i % 2 == 0 and Color3.fromRGB(240, 140, 40) or Color3.fromRGB(150, 220, 80), i % 3 == 0 and Enum.Material.Neon or SM)
	end
end

local LOOKS = {
	wild_dog = function(K, s, d)
		quadruped(K, s, { L = 0.9, H = 0.34, W = 0.34, leg = 0.36, head = 0.36, snout = 0.2, ears = "point", tail = "up", color = d.color, belly = Color3.fromRGB(196, 168, 128), muzzle = Color3.fromRGB(196, 168, 128), fangs = true, brow = true, eye = Color3.fromRGB(150, 96, 40), tailTip = Color3.fromRGB(196, 168, 128) })
	end,
	wolf = function(K, s, d)
		quadruped(K, s, { L = 0.95, H = 0.36, W = 0.34, leg = 0.38, head = 0.36, snout = 0.24, ears = "point", tail = "bushy", color = d.color, belly = Color3.fromRGB(205, 205, 210), ruff = Color3.fromRGB(150, 150, 156), muzzle = Color3.fromRGB(205, 205, 210), fangs = true, brow = true, claws = true, eye = Color3.fromRGB(230, 180, 40), glow = true, tailTip = Color3.fromRGB(70, 70, 76) })
	end,
	snow_wolf = function(K, s, d)
		quadruped(K, s, { L = 0.95, H = 0.36, W = 0.34, leg = 0.38, head = 0.36, snout = 0.24, ears = "point", tail = "bushy", color = d.color, belly = WHITE, ruff = WHITE, muzzle = WHITE, fangs = true, brow = true, claws = true, eye = Color3.fromRGB(80, 190, 255), glow = true, nose = Color3.fromRGB(60, 60, 70), earInner = Color3.fromRGB(190, 200, 215), tailTip = WHITE })
	end,
	night_wolf = function(K, s, d)
		quadruped(K, s, { L = 0.98, H = 0.36, W = 0.34, leg = 0.38, head = 0.36, snout = 0.25, ears = "point", tail = "bushy", color = d.color, belly = Color3.fromRGB(60, 66, 86), ruff = Color3.fromRGB(26, 28, 40), muzzle = Color3.fromRGB(56, 60, 80), fangs = true, brow = true, claws = true, eye = Color3.fromRGB(110, 200, 255), glow = true, tailTip = Color3.fromRGB(20, 22, 32) })
	end,
	-- 원귀: 소복 입고 머리를 풀어 헤친 창백한 귀신 (FX에서 몸을 반투명하게)
	wraith = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(214, 226, 236), cloth = d.color, trim = Color3.fromRGB(150, 170, 200), pants = d.color, hair = Color3.fromRGB(12, 12, 18), eye = Color3.fromRGB(140, 230, 255), glow = true, armsForward = true, boot = d.color })
	end,
	boar = function(K, s, d)
		quadruped(K, s, { L = 0.9, H = 0.48, W = 0.5, leg = 0.22, legW = 0.14, head = 0.44, snout = 0.18, ears = "point", tail = "short", color = d.color, mane = Color3.fromRGB(58, 40, 30), tusks = true, brow = true, nose = Color3.fromRGB(160, 110, 100), muzzle = shade(d.color, 1.15), paws = Color3.fromRGB(40, 30, 26), eye = Color3.fromRGB(150, 40, 30), earInner = Color3.fromRGB(90, 60, 50) })
	end,
	bear = function(K, s, d)
		quadruped(K, s, { L = 0.85, H = 0.5, W = 0.54, leg = 0.28, legW = 0.19, head = 0.4, snout = 0.15, ears = "round", tail = "short", color = d.color, belly = Color3.fromRGB(86, 66, 50), hump = shade(d.color, 1.12), muzzle = Color3.fromRGB(140, 110, 84), claws = true, brow = true, eye = Color3.fromRGB(110, 60, 30), earInner = Color3.fromRGB(110, 84, 66) })
	end,
	tiger = function(K, s, d)
		quadruped(K, s, { L = 0.98, H = 0.36, W = 0.38, leg = 0.32, legW = 0.15, head = 0.38, snout = 0.14, ears = "round", tail = "long", color = d.color, belly = WHITE, stripes = BLACK, muzzle = WHITE, fangs = true, brow = true, claws = true, eye = Color3.fromRGB(240, 200, 40), glow = true, tailColor = d.color, earInner = WHITE, paws = Color3.fromRGB(240, 226, 200) })
	end,
	-- 백호왕 (필드 보스): 흰 바탕에 잿빛 줄무늬, 목을 두른 흰 갈기, 얼음빛으로 빛나는 눈, 더 큰 머리·어깨
	boss_tiger = function(K, s, d)
		quadruped(K, s, { L = 1.0, H = 0.4, W = 0.42, leg = 0.33, legW = 0.17, head = 0.44, snout = 0.15, ears = "round", tail = "long", color = d.color, belly = WHITE, stripes = Color3.fromRGB(70, 74, 86), ruff = WHITE, mane = Color3.fromRGB(226, 230, 240), hump = shade(d.color, 1.04), muzzle = WHITE, fangs = true, brow = true, claws = true, eye = Color3.fromRGB(110, 210, 255), glow = true, tailColor = d.color, tailTip = Color3.fromRGB(60, 64, 76), earInner = Color3.fromRGB(190, 200, 215), paws = WHITE })
	end,
	bandit = function(K, s, d)
		humanoid(K, s, { bulk = 0.88, skin = Color3.fromRGB(214, 170, 130), cloth = Color3.fromRGB(96, 84, 70), trim = Color3.fromRGB(60, 50, 40), pants = Color3.fromRGB(60, 52, 44), belt = Color3.fromRGB(40, 30, 24), hat = "band", hatColor = Color3.fromRGB(150, 40, 34), mask = Color3.fromRGB(40, 34, 30), weapon = "club" })
	end,
	bandit_chief = function(K, s, d)
		-- 산적 두목: 우람한 체격 + 털 망토 + 애꾸 + 큰 도끼
		humanoid(K, s, { bulk = 1.25, skin = Color3.fromRGB(200, 150, 110), cloth = Color3.fromRGB(110, 34, 30), trim = Color3.fromRGB(200, 160, 60), pants = Color3.fromRGB(40, 30, 26), belt = Color3.fromRGB(50, 36, 28), hat = "band", hatColor = BLACK, weapon = "axe", beard = BLACK, armor = Color3.fromRGB(96, 96, 104), fur = Color3.fromRGB(100, 76, 54), eyepatch = true, eye = Color3.fromRGB(150, 40, 30) })
	end,
	-- 산적왕 흑호 (필드 보스): 범 가죽 두건 + 검은 털 망토 + 양날 큰 도끼, 거구
	boss_bandit = function(K, s, d)
		humanoid(K, s, { bulk = 1.4, skin = Color3.fromRGB(190, 140, 100), cloth = Color3.fromRGB(40, 30, 28), trim = Color3.fromRGB(214, 130, 50), pants = Color3.fromRGB(30, 24, 22), belt = Color3.fromRGB(214, 130, 50), hat = "tigerhood", weapon = "greataxe", beard = BLACK, armor = Color3.fromRGB(56, 52, 54), shoulder = Color3.fromRGB(70, 60, 56), fur = Color3.fromRGB(30, 26, 26), eyepatch = true, brow = true, eye = Color3.fromRGB(255, 170, 40), glow = true, boot = Color3.fromRGB(24, 20, 18) })
	end,
	mounted_bandit = function(K, s, d)
		-- 말 + 말 탄 도적
		local _, body = quadruped(K, s, { L = 1.0, H = 0.34, W = 0.3, leg = 0.44, legW = 0.1, head = 0.32, snout = 0.2, ears = "point", tail = "bushy", color = Color3.fromRGB(110, 76, 50), tailColor = Color3.fromRGB(40, 28, 20), tailTip = Color3.fromRGB(30, 22, 16), mane = Color3.fromRGB(40, 28, 20), paws = Color3.fromRGB(40, 30, 26), muzzle = Color3.fromRGB(90, 62, 42), eye = Color3.fromRGB(60, 36, 20) })
		local k = s / 5
		local H = s * 0.34
		-- 안장 + 안장 천
		K.ell("SaddleCloth", Vector3.new(s * 0.36, s * 0.1, s * 0.34), body * CFrame.new(0, H * 0.42, s * 0.02), Color3.fromRGB(150, 34, 30), FAB)
		K.ell("Saddle", Vector3.new(s * 0.24, s * 0.1, s * 0.24), body * CFrame.new(0, H * 0.55, s * 0.02), Color3.fromRGB(70, 44, 30), LEATHER)
		local seat = body * CFrame.new(0, H * 0.6 + 0.2 * k, s * 0.02)
		local torso = seat * CFrame.new(0, 0.95 * k, 0)
		K.ell("RiderTorso", Vector3.new(1.6 * k, 1.8 * k, 1.0 * k), torso, Color3.fromRGB(80, 60, 44), FAB)
		K.ell("RiderShoulders", Vector3.new(1.72 * k, 0.55 * k, 1.0 * k), torso * CFrame.new(0, 0.6 * k, 0), Color3.fromRGB(80, 60, 44), FAB)
		K.ell("RiderBelt", Vector3.new(1.5 * k, 0.3 * k, 0.98 * k), torso * CFrame.new(0, -0.55 * k, 0), Color3.fromRGB(40, 30, 24), LEATHER)
		for _, sx in ipairs({ -1, 1 }) do
			K.part("RiderCollar", Vector3.new(0.26 * k, 1.4 * k, 0.06 * k), torso * CFrame.new(sx * 0.22 * k, 0.1 * k, -0.47 * k) * CFrame.Angles(0, sx * math.rad(-10), math.rad(sx * -24)), Color3.fromRGB(50, 38, 28), FAB)
			-- 말 옆구리로 내린 다리: 허벅지 → 무릎 → 정강이 → 장화 (등자에 발을 건 자세)
			local hipR = seat * CFrame.new(sx * (s * 0.15 + 0.2 * k), 0, -0.1 * k)
			local thighCF = hipR * CFrame.Angles(math.rad(60), 0, sx * math.rad(-14)) * CFrame.new(0, -0.5 * k, 0)
			K.part("RiderThigh", Vector3.new(0.6 * k, 1.1 * k, 0.6 * k), thighCF, Color3.fromRGB(50, 42, 36), FAB, "cyl")
			local kneeR = thighCF * CFrame.new(0, -0.55 * k, 0)
			K.ell("RiderKnee", Vector3.new(0.62 * k, 0.62 * k, 0.62 * k), kneeR, Color3.fromRGB(50, 42, 36), FAB)
			local shinCF = kneeR * CFrame.Angles(math.rad(-75), 0, 0) * CFrame.new(0, -0.55 * k, 0)
			K.part("RiderShin", Vector3.new(0.56 * k, 1.1 * k, 0.56 * k), shinCF, Color3.fromRGB(50, 42, 36), FAB, "cyl")
			K.part("RiderBoot", Vector3.new(0.64 * k, 0.6 * k, 0.64 * k), shinCF * CFrame.new(0, -0.3 * k, 0), Color3.fromRGB(30, 24, 20), LEATHER, "cyl")
			K.ell("RiderBootToe", Vector3.new(0.58 * k, 0.36 * k, 0.95 * k), shinCF * CFrame.new(0, -0.55 * k, -0.18 * k), Color3.fromRGB(30, 24, 20), LEATHER)
			-- 팔: 어깨 → 위팔 → 팔꿈치 → 아래팔 (고삐·창을 쥔 자세)
			local sh = torso * CFrame.new(sx * 0.92 * k, 0.6 * k, 0)
			K.ell("RiderShoulder", Vector3.new(0.6 * k, 0.6 * k, 0.6 * k), sh, Color3.fromRGB(80, 60, 44), FAB)
			local upperCF = sh * CFrame.Angles(math.rad(25), 0, sx * math.rad(-10)) * CFrame.new(0, -0.45 * k, 0)
			K.part("RiderArm", Vector3.new(0.46 * k, 0.9 * k, 0.46 * k), upperCF, Color3.fromRGB(80, 60, 44), FAB, "cyl")
			local elbowR = upperCF * CFrame.new(0, -0.45 * k, 0)
			K.ell("RiderElbow", Vector3.new(0.48 * k, 0.48 * k, 0.48 * k), elbowR, Color3.fromRGB(80, 60, 44), FAB)
			local foreCF = elbowR * CFrame.Angles(math.rad(65), 0, 0) * CFrame.new(0, -0.42 * k, 0)
			K.part("RiderForearm", Vector3.new(0.5 * k, 0.84 * k, 0.5 * k), foreCF, Color3.fromRGB(80, 60, 44), FAB, "cyl")
			K.ell("RiderHand", Vector3.new(0.38 * k, 0.42 * k, 0.38 * k), foreCF * CFrame.new(0, -0.55 * k, 0), Color3.fromRGB(205, 160, 120))
		end
		local head = torso * CFrame.new(0, 1.45 * k, 0)
		K.part("RiderNeck", Vector3.new(0.44 * k, 0.4 * k, 0.44 * k), torso * CFrame.new(0, 0.98 * k, 0), Color3.fromRGB(205, 160, 120), SM, "cyl")
		K.ell("RiderHead", Vector3.new(0.92 * k, 1.06 * k, 0.96 * k), head, Color3.fromRGB(205, 160, 120))
		K.ell("RiderHair", Vector3.new(0.98 * k, 0.62 * k, 1.0 * k), head * CFrame.new(0, 0.28 * k, 0.04 * k), BLACK)
		K.eyes(head * CFrame.new(0, 0.1 * k, -0.4 * k), 0.2 * k, 0.17 * k, Color3.fromRGB(60, 40, 30))
		K.ell("RiderMask", Vector3.new(0.98 * k, 0.56 * k, 1.0 * k), head * CFrame.new(0, -0.28 * k, -0.03 * k), Color3.fromRGB(110, 30, 28), FAB)
		for j = 0, 2 do
			K.part("RiderHat", Vector3.new(2.3 * k - j * 0.7 * k, 0.12 * k, 2.3 * k - j * 0.7 * k), head * CFrame.new(0, 0.52 * k + j * 0.13 * k, 0), Color3.fromRGB(90, 66, 40), WOOD, "cyl")
		end
		-- 창: 자루 + 창날 + 붉은 술
		local spear = K.part("Spear", Vector3.new(0.14 * k, 5.4 * k, 0.14 * k), torso * CFrame.new(1.15 * k, 0.3 * k, -1.2 * k) * CFrame.Angles(math.rad(-75), 0, 0), Color3.fromRGB(120, 86, 56), WOOD, "cyl")
		K.on(spear, "SpearHead", Vector3.new(0.08 * k, 0.8 * k, 0.3 * k), CFrame.new(0, 3.0 * k, 0), STEEL, METAL, Enum.PartType.Wedge)
		K.on(spear, "Tassel", Vector3.new(0.3 * k, 0.4 * k, 0.3 * k), CFrame.new(0, 2.5 * k, 0), RED, FAB, "ell")
		-- 고삐
		K.part("Rein", Vector3.new(0.05 * k, 0.05 * k, s * 0.5), body * CFrame.new(0, H * 0.9, -s * 0.36) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(50, 34, 24), LEATHER)
	end,
	sand_bandit = function(K, s, d)
		-- 서역 마적: 두건 + 얼굴 가리개 + 휜 서역 칼, 호리호리
		humanoid(K, s, { bulk = 0.92, skin = Color3.fromRGB(190, 140, 96), cloth = d.color, trim = Color3.fromRGB(150, 60, 40), pants = Color3.fromRGB(120, 96, 66), belt = Color3.fromRGB(170, 50, 40), hat = "turban", hatColor = Color3.fromRGB(226, 206, 160), mask = Color3.fromRGB(170, 70, 50), weapon = "scimitar", eye = Color3.fromRGB(60, 40, 30) })
	end,
	blood_wolf = function(K, s, d)
		quadruped(K, s, { L = 0.98, H = 0.37, W = 0.35, leg = 0.38, head = 0.37, snout = 0.25, ears = "point", tail = "bushy", color = d.color, belly = Color3.fromRGB(60, 20, 20), ruff = Color3.fromRGB(40, 14, 14), muzzle = Color3.fromRGB(70, 24, 24), fangs = true, brow = true, claws = true, eye = Color3.fromRGB(255, 60, 40), glow = true, tailTip = Color3.fromRGB(30, 10, 10) })
	end,
	demon_cultist = function(K, s, d)
		-- 마교 교도: 뾰족한 붉은 두건 + 창, 마른 체격
		humanoid(K, s, { bulk = 0.9, skin = Color3.fromRGB(200, 170, 150), cloth = d.color, trim = Color3.fromRGB(170, 24, 30), pants = Color3.fromRGB(24, 20, 24), belt = Color3.fromRGB(170, 24, 30), hat = "hood", hatColor = Color3.fromRGB(140, 18, 26), mask = Color3.fromRGB(20, 16, 20), weapon = "spear", eye = Color3.fromRGB(255, 50, 40), glow = true, boot = Color3.fromRGB(16, 14, 16) })
	end,
	heavenly_demon = function(K, s, d)
		-- 천마: 반묶음 상투(금 비녀) + 허리까지 흘러내린 풍성한 장발·옆머리 + 붉은 얼굴 무늬 + 거대한 검붉은 검 + 등 뒤에 뜬 기검 여섯
		humanoid(K, s, { bulk = 1.15, skin = Color3.fromRGB(226, 206, 196), cloth = d.color, trim = Color3.fromRGB(230, 180, 70), pants = Color3.fromRGB(18, 12, 16), belt = Color3.fromRGB(230, 180, 70), hat = false, hair = Color3.fromRGB(12, 8, 10), longHair = Color3.fromRGB(14, 10, 12), flowHair = true, facepaint = Color3.fromRGB(255, 30, 30), weapon = "greatsword", auraBlades = true, shoulder = Color3.fromRGB(120, 16, 24), armor = Color3.fromRGB(40, 14, 20), cape = Color3.fromRGB(150, 12, 22), brow = true, eye = Color3.fromRGB(255, 30, 20), glow = true, boot = Color3.fromRGB(12, 8, 10) })
	end,
	demon_blade = function(K, s, d)
		-- 혈마검수: 망사 드리운 삿갓 + 양손에 곧은 검 + 등에 X자 검 두 자루
		humanoid(K, s, { skin = Color3.fromRGB(196, 166, 146), cloth = d.color, trim = Color3.fromRGB(20, 14, 16), pants = Color3.fromRGB(20, 14, 16), belt = Color3.fromRGB(220, 40, 40), hat = "bamboo", mask = Color3.fromRGB(150, 16, 22), weapon = "longsword", weapon2 = "longsword", backswords = true, shoulder = Color3.fromRGB(40, 20, 22), cape = Color3.fromRGB(150, 16, 22), brow = true, eye = Color3.fromRGB(255, 40, 30), glow = true, boot = Color3.fromRGB(14, 10, 12) })
	end,
	demon_elder = function(K, s, d)
		-- 마교 장로: 구부정한 등 + 높은 관 + 하얀 긴 머리·수염 + 해골 지팡이
		humanoid(K, s, { hunch = 16, skin = Color3.fromRGB(214, 196, 180), cloth = d.color, trim = Color3.fromRGB(220, 170, 60), pants = Color3.fromRGB(30, 16, 28), belt = Color3.fromRGB(220, 170, 60), hat = "elder", hatColor = Color3.fromRGB(20, 14, 20), hair = Color3.fromRGB(236, 236, 240), longHair = Color3.fromRGB(230, 230, 236), beard = Color3.fromRGB(236, 236, 240), weapon = "staff", cape = Color3.fromRGB(20, 10, 18), brow = true, eye = Color3.fromRGB(200, 80, 255), glow = true, boot = Color3.fromRGB(16, 12, 16) })
	end,
	demon_guard = function(K, s, d)
		-- 혈마 친위대: 뿔 장식 투구 + 검붉은 중갑 + 큰 도끼 + 등에 붉은 피풍, 떡 벌어진 체격
		humanoid(K, s, { bulk = 1.2, skin = Color3.fromRGB(196, 160, 136), cloth = d.color, trim = Color3.fromRGB(200, 150, 60), pants = Color3.fromRGB(26, 16, 18), belt = Color3.fromRGB(200, 150, 60), hat = "helmet", weapon = "greataxe", shoulder = Color3.fromRGB(110, 20, 26), armor = Color3.fromRGB(44, 14, 18), cape = Color3.fromRGB(140, 16, 24), brow = true, eye = Color3.fromRGB(255, 50, 40), glow = true, boot = Color3.fromRGB(16, 10, 12) })
	end,
	demon_sorcerer = function(K, s, d)
		-- 마교 주술사: 보랏빛 두건 + 온몸의 부적 + 지팡이, 마른 체격
		humanoid(K, s, { bulk = 0.85, skin = Color3.fromRGB(206, 190, 196), cloth = d.color, trim = Color3.fromRGB(190, 80, 255), pants = Color3.fromRGB(30, 16, 36), belt = Color3.fromRGB(190, 80, 255), hat = "hood", hatColor = Color3.fromRGB(70, 24, 90), mask = Color3.fromRGB(26, 12, 30), weapon = "staff", talismans = true, cape = Color3.fromRGB(40, 14, 50), eye = Color3.fromRGB(210, 90, 255), glow = true, boot = Color3.fromRGB(18, 12, 20) })
	end,
	demon_jailer = function(K, s, d)
		-- 뇌옥 옥졸: 맨팔의 거구 + 머리띠 + 몸을 감은 쇠사슬 + 철퇴
		humanoid(K, s, { bulk = 1.3, skin = Color3.fromRGB(190, 146, 112), cloth = d.color, trim = Color3.fromRGB(110, 30, 26), pants = Color3.fromRGB(40, 32, 28), belt = Color3.fromRGB(110, 30, 26), hat = "band", hatColor = Color3.fromRGB(120, 24, 24), weapon = "club", chains = true, brow = true, eye = Color3.fromRGB(70, 40, 30), boot = Color3.fromRGB(30, 24, 20) })
	end,
	demon_assassin = function(K, s, d)
		-- 암영살수: 검은 두건·복면 + 양손에 휜 칼, 날렵한 체격
		humanoid(K, s, { bulk = 0.88, skin = Color3.fromRGB(200, 170, 150), cloth = d.color, trim = Color3.fromRGB(150, 20, 30), pants = Color3.fromRGB(18, 16, 22), belt = Color3.fromRGB(150, 20, 30), hat = "hood", hatColor = Color3.fromRGB(20, 18, 24), mask = Color3.fromRGB(14, 12, 16), weapon = "scimitar", weapon2 = "scimitar", eye = Color3.fromRGB(255, 60, 60), glow = true, boot = Color3.fromRGB(12, 10, 14) })
	end,
	demon_hound = function(K, s, d)
		-- 혈마견: 혈랑보다 굵은 몸에 엄니, 붉게 빛나는 눈, 검은 갈기
		quadruped(K, s, { L = 0.96, H = 0.4, W = 0.38, leg = 0.37, head = 0.38, snout = 0.24, ears = "point", tail = "bushy", color = d.color, belly = Color3.fromRGB(50, 14, 16), ruff = Color3.fromRGB(20, 8, 10), mane = Color3.fromRGB(20, 8, 10), muzzle = Color3.fromRGB(60, 18, 20), fangs = true, tusks = true, brow = true, claws = true, eye = Color3.fromRGB(255, 40, 30), glow = true, tailTip = Color3.fromRGB(16, 6, 8) })
	end,
	hq_guard = function(K, s, d)
		-- 본거지 호법 무사: 술 달린 투구 + 창
		humanoid(K, s, { bulk = 1.1, skin = Color3.fromRGB(214, 172, 132), cloth = d.color, trim = Color3.fromRGB(212, 170, 70), pants = Color3.fromRGB(34, 30, 30), belt = Color3.fromRGB(200, 160, 60), hat = "helmet", weapon = "spear", shoulder = Color3.fromRGB(150, 150, 160), armor = Color3.fromRGB(110, 112, 122), cape = Color3.fromRGB(70, 20, 18), brow = true, boot = Color3.fromRGB(24, 22, 22) })
	end,
	jiangshi = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(170, 192, 178), cloth = Color3.fromRGB(40, 50, 92), trim = Color3.fromRGB(190, 150, 60), pants = Color3.fromRGB(30, 36, 70), belt = Color3.fromRGB(180, 140, 50), hat = "qing", armsForward = true, hop = true, eye = Color3.fromRGB(230, 40, 40), glow = true, boot = Color3.fromRGB(20, 20, 26) })
	end,
	-- 천년 강시 (필드 보스): 구부정한 거구 + 등에 묶은 관짝 + 몸을 감은 쇠사슬 + 온몸의 부적, 낡은 잿빛 관복
	boss_jiangshi = function(K, s, d)
		humanoid(K, s, { bulk = 1.2, hunch = 10, skin = Color3.fromRGB(130, 160, 150), cloth = Color3.fromRGB(56, 60, 70), trim = Color3.fromRGB(150, 120, 60), pants = Color3.fromRGB(40, 44, 52), belt = Color3.fromRGB(140, 110, 50), hat = "qing", armsForward = true, hop = true, coffin = true, chains = true, talismans = true, longHair = Color3.fromRGB(30, 34, 36), eye = Color3.fromRGB(120, 255, 160), glow = true, boot = Color3.fromRGB(20, 20, 26) })
	end,
	monkey = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(226, 170, 140), cloth = d.color, tail = true, ape = true })
	end,
	-- 만독사왕: 거대한 독사 + 용처럼 뒤로 휜 두 뿔 + 머리 양옆 붉은 지느러미 + 독이 맺힌 이빨
	boss_serpent = function(K, s, d)
		snake(K, s, { color = d.color, color2 = Color3.fromRGB(70, 30, 90), belly = Color3.fromRGB(214, 200, 120) })
		local bottom = -s / 2
		local headCF = CFrame.new(0, bottom + s * 0.52, -s * 0.82)
		local BONE = Color3.fromRGB(226, 214, 180)
		local FRILL = Color3.fromRGB(170, 40, 50)
		for _, sx in ipairs({ -1, 1 }) do
			local base = headCF * CFrame.new(sx * s * 0.1, s * 0.1, s * 0.1)
			K.part("Horn", Vector3.new(s * 0.05, s * 0.05, s * 0.22), base * CFrame.Angles(math.rad(35), math.rad(sx * 18), 0) * CFrame.new(0, 0, s * 0.1), BONE)
			K.part("HornTip", Vector3.new(s * 0.035, s * 0.035, s * 0.14), base * CFrame.Angles(math.rad(60), math.rad(sx * 22), 0) * CFrame.new(0, s * 0.03, s * 0.24), BONE)
			for k = 0, 2 do
				K.part("Frill", Vector3.new(s * 0.012, s * (0.16 - k * 0.03), s * 0.09), headCF * CFrame.new(sx * s * 0.19, s * 0.02, s * (0.02 + k * 0.08)) * CFrame.Angles(0, 0, math.rad(sx * (30 + k * 10))), FRILL, Enum.Material.SmoothPlastic)
			end
			K.part("Fang", Vector3.new(s * 0.025, s * 0.07, s * 0.025), headCF * CFrame.new(sx * s * 0.06, -s * 0.09, -s * 0.17), BONE)
			K.ell("Venom", Vector3.new(s * 0.03, s * 0.03, s * 0.03), headCF * CFrame.new(sx * s * 0.06, -s * 0.13, -s * 0.17), Color3.fromRGB(150, 255, 90), Enum.Material.Neon)
		end
		K.part("Crest", Vector3.new(s * 0.03, s * 0.08, s * 0.3), headCF * CFrame.new(0, s * 0.12, s * 0.06), FRILL)
	end,
	-- 흑사채주 사혈마: 뿔 투구 + 모래빛 두루마기 위 검붉은 중갑 + 양손 휜 칼 + 검은 털 망토, 거구
	boss_heuksa = function(K, s, d)
		humanoid(K, s, { bulk = 1.35, skin = Color3.fromRGB(176, 128, 96), cloth = Color3.fromRGB(150, 116, 76), trim = Color3.fromRGB(150, 20, 28), pants = Color3.fromRGB(40, 28, 24), belt = Color3.fromRGB(200, 150, 60), hat = "helmet", weapon = "scimitar", weapon2 = "scimitar", beard = Color3.fromRGB(20, 14, 12), armor = Color3.fromRGB(60, 16, 20), shoulder = Color3.fromRGB(100, 20, 26), fur = Color3.fromRGB(26, 20, 20), cape = Color3.fromRGB(120, 14, 22), brow = true, eye = Color3.fromRGB(255, 70, 30), glow = true, boot = Color3.fromRGB(20, 14, 12) })
	end,
	-- 혈운도인: 곤륜 도포 위에 피 얼룩, 장로관, 백발, 장검, 몸 둘레를 떠도는 핏빛 비검, 등의 붉은 피풍
	boss_bloodtao = function(K, s, d)
		humanoid(K, s, { bulk = 1.05, skin = Color3.fromRGB(206, 186, 170), cloth = Color3.fromRGB(196, 200, 210), trim = Color3.fromRGB(150, 24, 34), pants = Color3.fromRGB(60, 50, 60), belt = Color3.fromRGB(120, 20, 28), hat = "elder", hatColor = Color3.fromRGB(40, 30, 36), weapon = "longsword", longHair = Color3.fromRGB(230, 226, 220), auraBlades = true, cape = Color3.fromRGB(110, 14, 22), talismans = true, brow = true, eye = Color3.fromRGB(255, 50, 50), glow = true, boot = Color3.fromRGB(30, 22, 26) })
	end,
	snake = function(K, s, d)
		snake(K, s, { color = d.color, color2 = Color3.fromRGB(40, 70, 30), belly = Color3.fromRGB(200, 210, 140) })
	end,
	scorpion = function(K, s, d)
		scorpion(K, s, { color = d.color, color2 = Color3.fromRGB(110, 70, 36) })
	end,
	-- 사천당가의 독충들
	poison_spider = function(K, s, d)
		spider(K, s, { color = d.color, color2 = Color3.fromRGB(30, 22, 36), mark = Color3.fromRGB(230, 30, 40) })
	end,
	centipede = function(K, s, d)
		centipede(K, s, { color = d.color, color2 = Color3.fromRGB(40, 20, 16), headColor = Color3.fromRGB(190, 50, 30), legColor = Color3.fromRGB(240, 180, 60) })
	end,
	poison_toad = function(K, s, d)
		toad(K, s, { color = d.color, belly = Color3.fromRGB(216, 206, 150) })
	end,
	-- 곤륜 설산의 설인: 하얀 털, 우람한 체격, 얼음빛 눈
	yeti = function(K, s, d)
		humanoid(K, s, { bulk = 1.3, skin = Color3.fromRGB(150, 170, 190), cloth = d.color, fur = Color3.fromRGB(244, 248, 252), ape = true, brow = true, eye = Color3.fromRGB(120, 210, 255), glow = true })
	end,
	-- 강호인 비무 상대: 문파 옷차림을 그대로 (ReplicatedStorage.Wanderers 의 look → MonsterData duel_<문파>)
	duelist = function(K, s, d)
		-- 들판의 무인(NpcLooks 차림)과 같은 사람으로: 예전엔 문파 기본 차림 + 무작위 얼굴이라 비무를 걸면 전혀 다른 사람(수염 난 노인 등)으로 바뀌었다
		local st = d.npcStyle
		if not st then
			humanoid(K, s, sectLook(d, 0))
			return
		end
		local HAT = { band = "band", straw = "straw", helmet = "helmet", scholar = "band", taoist = "elder", nun = "hood", noble = "crown" }
		local hs = st.hairStyle
		local o = {
			skin = st.skin or Color3.fromRGB(234, 198, 160),
			cloth = st.robe, trim = st.trim, belt = st.sash or st.trim,
			pants = st.pants or shade(st.robe or Color3.new(0.5, 0.5, 0.5), 0.6),
			hair = st.hair or Color3.fromRGB(24, 20, 18),
			bald = hs == "bald" or nil,
			longHair = hs == "long" and (st.hair or Color3.fromRGB(24, 20, 18)) or nil,
			bun = hs == "bun" or nil, twinbun = hs == "twinbun" or nil, topknot = (hs == "topknot" or hs == "messy") or nil,
			hat = st.hat and HAT[st.hat] or false, hatColor = st.hatColor,
			beard = st.beard and (st.beardColor or st.hair) or nil,
			bulk = st.burly and 1.15 or (st.female and 0.9 or 1),
			weapon = d.weapon, weapon2 = d.weapon2,
			brow = true, boot = Color3.fromRGB(40, 32, 28),
		}
		if st.vest or st.apron then
			o.armor = st.vest or st.apron -- 조끼·앞치마
		end
		for k, v in pairs(o) do
			if v == false then
				o[k] = nil
			end
		end
		o.fixed = true
		humanoid(K, s, o)
	end,
	-- 본거지 대전 호법 무사 (문파마다 셋: role 1 수문 검수 · 2 중갑 호법 · 3 수좌). MonsterData hq_<문파>_<role>
	hq_sect = function(K, s, d)
		humanoid(K, s, sectLook(d, d.role or 1))
	end,
	-- 장강수로채주 철갑룡: 우람한 거구, 붉은 머리띠, 쇠비늘 갑옷과 남빛 망토, 애꾸, 거대한 작살창
	boss_pirate = function(K, s, d)
		humanoid(K, s, { bulk = 1.35, skin = Color3.fromRGB(180, 130, 92), cloth = d.color, trim = Color3.fromRGB(200, 170, 90), pants = Color3.fromRGB(30, 40, 54), belt = Color3.fromRGB(160, 40, 30), hat = "band", hatColor = Color3.fromRGB(180, 30, 30), weapon = "spear", beard = Color3.fromRGB(30, 24, 20), shoulder = Color3.fromRGB(90, 100, 110), armor = Color3.fromRGB(70, 84, 96), cape = Color3.fromRGB(24, 40, 70), eyepatch = true, brow = true, eye = Color3.fromRGB(120, 200, 255), glow = true, boot = Color3.fromRGB(30, 26, 24) })
	end,
	-- 좌호법 파천권마: 맨손의 거구 권마. 민머리에 붉은 머리띠, 웃통 위로 검붉은 갑주, 쇠 권갑에 핏빛 마기
	boss_demon_left = function(K, s, d)
		humanoid(K, s, { bulk = 1.4, skin = Color3.fromRGB(200, 150, 120), cloth = d.color, trim = Color3.fromRGB(220, 170, 60), pants = Color3.fromRGB(26, 14, 18), belt = Color3.fromRGB(220, 170, 60), hat = "band", hatColor = Color3.fromRGB(190, 20, 30), facepaint = Color3.fromRGB(210, 30, 30), beard = Color3.fromRGB(24, 16, 14), shoulder = Color3.fromRGB(110, 20, 26), armor = Color3.fromRGB(46, 16, 20), fists = Color3.fromRGB(60, 56, 60), fistGlow = Color3.fromRGB(255, 40, 30), brow = true, eye = Color3.fromRGB(255, 60, 30), glow = true, boot = Color3.fromRGB(20, 12, 14) })
	end,
	-- 우호법 혈영창마: 호리호리한 창수. 검은 투구에 붉은 술, 긴 머리, 검붉은 비늘갑옷과 피풍, 긴 창
	boss_demon_right = function(K, s, d)
		humanoid(K, s, { bulk = 1.05, skin = Color3.fromRGB(214, 190, 176), cloth = d.color, trim = Color3.fromRGB(200, 30, 60), pants = Color3.fromRGB(20, 12, 18), belt = Color3.fromRGB(200, 30, 60), hat = "helmet", longHair = Color3.fromRGB(16, 10, 14), weapon = "spear", shoulder = Color3.fromRGB(60, 20, 30), armor = Color3.fromRGB(34, 14, 22), cape = Color3.fromRGB(150, 14, 40), mask = Color3.fromRGB(30, 14, 20), brow = true, eye = Color3.fromRGB(255, 40, 90), glow = true, boot = Color3.fromRGB(14, 10, 12) })
	end,
	-- 강남 물길의 수적: 삿갓 + 남빛 짧은 옷 + 손도끼, 맨발에 가까운 짚신
	river_pirate = function(K, s, d)
		humanoid(K, s, { skin = Color3.fromRGB(196, 150, 110), cloth = d.color, trim = Color3.fromRGB(220, 210, 180), pants = Color3.fromRGB(60, 70, 80), belt = Color3.fromRGB(170, 130, 80), hat = "straw", hatColor = Color3.fromRGB(200, 176, 120), mask = Color3.fromRGB(40, 60, 80), weapon = "axe", eye = Color3.fromRGB(60, 40, 30), boot = Color3.fromRGB(150, 120, 80) })
	end,
}

---------------------------------------------------------------------
-- 종류별 기운 연출 (파티클·빛) — 정예 몬스터일수록 존재감 있게
---------------------------------------------------------------------
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function emitter(part, props)
	if not part then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "FxAttachment"
	a.Position = props.offset or Vector3.zero
	a.Parent = part
	local e = Instance.new("ParticleEmitter")
	e.Name = props.name or "Aura"
	e.Texture = props.texture or SMOKE
	e.Color = ColorSequence.new(props.color)
	e.LightEmission = props.light or 0.4
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, props.alpha or 0.7), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, props.size0 or 1), NumberSequenceKeypoint.new(1, props.size1 or 2) })
	e.Lifetime = props.life or NumberRange.new(1, 1.6)
	e.Speed = props.speed or NumberRange.new(0.5, 1.5)
	e.Rate = props.rate or 5
	e.SpreadAngle = props.spread or Vector2.new(30, 30)
	e.Acceleration = props.accel or Vector3.zero
	e.EmissionDirection = props.dir or Enum.NormalId.Top
	e.Drag = props.drag or 0
	e.LockedToPart = props.locked or false
	e.Parent = a
	return e
end

local FX = {
	-- 강시: 몸에서 피어오르는 초록 시기(尸氣) + 은은한 초록빛
	-- 만독사왕: 머리에서 독안개가 피어오르고 초록 빛
	boss_serpent = function(model, s)
		local head = model:FindFirstChild("Head", true)
		emitter(head, { color = Color3.fromRGB(140, 230, 80), alpha = 0.75, size0 = s * 0.15, size1 = s * 0.5, rate = 9, light = 0.5, speed = NumberRange.new(0.5, 1.5), accel = Vector3.new(0, 1, 0) })
		if head then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(150, 255, 90)
			l.Range = s * 2
			l.Brightness = 0.8
			l.Shadows = false
			l.Parent = head
		end
	end,
	-- 좌호법: 두 주먹에서 피어오르는 마기
	boss_demon_left = function(model, s)
		for _, p in ipairs(model:GetDescendants()) do
			if p.Name == "FistGlow" then
				emitter(p, { color = Color3.fromRGB(255, 50, 30), alpha = 0.75, size0 = s * 0.06, size1 = s * 0.2, rate = 10, light = 0.6, speed = NumberRange.new(0.4, 1.2), accel = Vector3.new(0, 2, 0) })
			end
		end
		local torso = model:FindFirstChild("Torso")
		if torso then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 60, 40)
			l.Range = s * 1.8
			l.Brightness = 0.7
			l.Shadows = false
			l.Parent = torso
		end
	end,
	-- 우호법: 창끝과 피풍 둘레의 검붉은 기운
	boss_demon_right = function(model, s)
		local tip = model:FindFirstChild("SpearHead", true)
		emitter(tip, { color = Color3.fromRGB(255, 40, 90), alpha = 0.7, size0 = s * 0.05, size1 = s * 0.16, rate = 12, light = 0.7, speed = NumberRange.new(0.2, 0.8), accel = Vector3.new(0, 1, 0) })
		local torso = model:FindFirstChild("Torso")
		emitter(torso, { color = Color3.fromRGB(150, 20, 50), alpha = 0.85, size0 = s * 0.18, size1 = s * 0.45, rate = 5, light = 0.3, speed = NumberRange.new(0.5, 1.2), accel = Vector3.new(0, 1.2, 0) })
	end,
	-- 혈운도인: 몸 둘레의 핏빛 안개
	boss_bloodtao = function(model, s)
		local torso = model:FindFirstChild("Torso")
		emitter(torso, { color = Color3.fromRGB(200, 30, 40), alpha = 0.8, size0 = s * 0.2, size1 = s * 0.55, rate = 8, light = 0.4, speed = NumberRange.new(0.6, 1.6), accel = Vector3.new(0, 1.5, 0) })
		if torso then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 50, 50)
			l.Range = s * 2.2
			l.Brightness = 0.8
			l.Shadows = false
			l.Parent = torso
		end
	end,
	jiangshi = function(model, s)
		local torso = model:FindFirstChild("Torso")
		emitter(torso, { color = Color3.fromRGB(110, 230, 150), alpha = 0.78, size0 = s * 0.25, size1 = s * 0.6, rate = 7, light = 0.6, speed = NumberRange.new(0.6, 1.6), accel = Vector3.new(0, 1.2, 0) })
		if torso then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(110, 255, 160)
			l.Range = s * 2.2
			l.Brightness = 0.7
			l.Shadows = false
			l.Parent = torso
		end
	end,
	-- 설랑: 코끝 하얀 입김 + 털에 반짝이는 서리
	snow_wolf = function(model, s)
		emitter(model:FindFirstChild("Nose"), { color = Color3.fromRGB(235, 245, 255), alpha = 0.55, size0 = s * 0.05, size1 = s * 0.3, rate = 2.5, life = NumberRange.new(0.6, 1), speed = NumberRange.new(1.5, 2.5), dir = Enum.NormalId.Front, drag = 2, light = 0.2 })
		emitter(model:FindFirstChild("Body"), { texture = SPARKLE, color = Color3.fromRGB(190, 230, 255), alpha = 0.3, size0 = s * 0.06, size1 = 0, rate = 4, life = NumberRange.new(0.5, 0.9), speed = NumberRange.new(0, 0.3), spread = Vector2.new(180, 180), light = 1 })
	end,
	-- 독전갈: 독침 끝에서 떨어지는 독 방울
	scorpion = function(model, s)
		emitter(model:FindFirstChild("VenomGlow"), { texture = SPARKLE, color = Color3.fromRGB(140, 255, 90), alpha = 0.1, size0 = s * 0.05, size1 = s * 0.02, rate = 2, life = NumberRange.new(0.5, 0.8), speed = NumberRange.new(0, 0.2), accel = Vector3.new(0, -24, 0), light = 1 })
	end,
	-- 독충: 독니·독턱에서 떨어지는 독 방울
	poison_spider = function(model, s)
		for _, g in ipairs(model:GetChildren()) do
			if g.Name == "VenomGlow" then
				emitter(g, { texture = SPARKLE, color = Color3.fromRGB(140, 255, 90), alpha = 0.15, size0 = s * 0.04, size1 = s * 0.02, rate = 1.5, life = NumberRange.new(0.4, 0.7), speed = NumberRange.new(0, 0.2), accel = Vector3.new(0, -20, 0), light = 1 })
			end
		end
	end,
	centipede = function(model, s)
		emitter(model:FindFirstChild("Head"), { color = Color3.fromRGB(120, 200, 80), alpha = 0.7, size0 = s * 0.08, size1 = s * 0.3, rate = 2, life = NumberRange.new(0.8, 1.2), speed = NumberRange.new(0.3, 0.8), drag = 2, light = 0.3 })
	end,
	poison_toad = function(model, s)
		emitter(model:FindFirstChild("Body"), { color = Color3.fromRGB(150, 220, 80), alpha = 0.75, size0 = s * 0.06, size1 = s * 0.22, rate = 1.5, life = NumberRange.new(0.8, 1.4), speed = NumberRange.new(0.5, 1), spread = Vector2.new(40, 40), dir = Enum.NormalId.Top, light = 0.3 })
	end,
	yeti = function(model, s)
		emitter(model:FindFirstChild("Head"), { color = Color3.fromRGB(235, 245, 255), alpha = 0.6, size0 = s * 0.04, size1 = s * 0.2, rate = 2, life = NumberRange.new(0.6, 1), speed = NumberRange.new(1, 2), dir = Enum.NormalId.Front, drag = 2, light = 0.2 })
	end,
	-- 흑풍랑: 발밑에 감도는 검푸른 안개
	night_wolf = function(model, s)
		emitter(model:FindFirstChild("Body"), { color = Color3.fromRGB(40, 60, 110), alpha = 0.75, size0 = s * 0.3, size1 = s * 0.7, rate = 5, light = 0.15, speed = NumberRange.new(0.2, 0.6), spread = Vector2.new(180, 20), accel = Vector3.new(0, 0.4, 0) })
	end,
	-- 원귀: 몸이 반쯤 비치고, 푸른 도깨비불이 맴돈다
	wraith = function(model, s)
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.5 then
				p.Transparency = 0.38
				p.CastShadow = false
			end
		end
		local torso = model:FindFirstChild("Torso")
		emitter(torso, { texture = SPARKLE, color = Color3.fromRGB(120, 210, 255), alpha = 0.2, size0 = s * 0.08, size1 = 0, rate = 6, life = NumberRange.new(1, 1.6), speed = NumberRange.new(0.5, 1.2), spread = Vector2.new(180, 180), light = 1 })
		emitter(torso, { color = Color3.fromRGB(190, 220, 255), alpha = 0.82, size0 = s * 0.35, size1 = s * 0.8, rate = 4, light = 0.3, speed = NumberRange.new(0.2, 0.5), spread = Vector2.new(180, 30), accel = Vector3.new(0, 0.8, 0) })
		if torso then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(130, 200, 255)
			l.Range = s * 2.6
			l.Brightness = 1
			l.Shadows = false
			l.Parent = torso
		end
	end,
	-- 마교 장로: 몸을 휘감는 보랏빛 마기(魔氣) + 붉은 빛
	demon_elder = function(model, s)
		local torso = model:FindFirstChild("Torso")
		emitter(torso, { color = Color3.fromRGB(150, 40, 200), alpha = 0.7, size0 = s * 0.3, size1 = s * 0.7, rate = 8, light = 0.5, speed = NumberRange.new(0.4, 1.2), spread = Vector2.new(180, 30), accel = Vector3.new(0, 1.4, 0) })
		if torso then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(200, 60, 255)
			l.Range = s * 2.4
			l.Brightness = 0.9
			l.Shadows = false
			l.Parent = torso
		end
	end,
	-- 천마: 핏빛 마기가 소용돌이치며 피어오르고, 몸에서 붉은 빛이 번진다
	heavenly_demon = function(model, s)
		local torso = model:FindFirstChild("Torso")
		emitter(torso, { color = Color3.fromRGB(200, 16, 24), alpha = 0.66, size0 = s * 0.3, size1 = s * 0.8, rate = 12, light = 0.5, speed = NumberRange.new(0.6, 1.6), spread = Vector2.new(180, 40), accel = Vector3.new(0, 2, 0) })
		emitter(torso, { offset = Vector3.new(0, -s * 0.4, 0), color = Color3.fromRGB(30, 6, 10), alpha = 0.6, size0 = s * 0.4, size1 = s * 0.9, rate = 6, light = 0, speed = NumberRange.new(0.3, 0.8), spread = Vector2.new(180, 8), accel = Vector3.new(0, 0.6, 0) })
		if torso then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(255, 40, 30)
			l.Range = s * 2.2
			l.Brightness = 1.1
			l.Shadows = false
			l.Parent = torso
		end
	end,
	-- 혈마검수: 몸을 두른 핏빛 살기
	demon_blade = function(model, s)
		emitter(model:FindFirstChild("Torso"), { offset = Vector3.new(0, -s * 0.2, 0), color = Color3.fromRGB(190, 20, 24), alpha = 0.74, size0 = s * 0.25, size1 = s * 0.6, rate = 6, light = 0.35, speed = NumberRange.new(0.4, 1), spread = Vector2.new(180, 20), accel = Vector3.new(0, 1, 0) })
	end,
	-- 마교 주술사: 손끝에서 피어오르는 보랏빛 마기
	demon_sorcerer = function(model, s)
		local torso = model:FindFirstChild("Torso")
		emitter(torso, { color = Color3.fromRGB(170, 60, 230), alpha = 0.72, size0 = s * 0.25, size1 = s * 0.6, rate = 6, light = 0.5, speed = NumberRange.new(0.4, 1.1), spread = Vector2.new(180, 30), accel = Vector3.new(0, 1.2, 0) })
		if torso then
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(190, 70, 255)
			l.Range = s * 2
			l.Brightness = 0.7
			l.Shadows = false
			l.Parent = torso
		end
	end,
	-- 혈마 친위대 · 혈마견: 발밑의 핏빛 살기
	demon_guard = function(model, s)
		emitter(model:FindFirstChild("Torso"), { offset = Vector3.new(0, -s * 0.35, 0), color = Color3.fromRGB(170, 20, 26), alpha = 0.76, size0 = s * 0.28, size1 = s * 0.6, rate = 5, light = 0.3, speed = NumberRange.new(0.3, 0.8), spread = Vector2.new(180, 10), accel = Vector3.new(0, 0.7, 0) })
	end,
	demon_hound = function(model, s)
		emitter(model:FindFirstChild("Body") or model:FindFirstChild("Torso"), { color = Color3.fromRGB(150, 16, 20), alpha = 0.8, size0 = s * 0.2, size1 = s * 0.45, rate = 4, light = 0.3, speed = NumberRange.new(0.3, 0.7), spread = Vector2.new(180, 20), accel = Vector3.new(0, 0.8, 0) })
	end,
	-- 마교 교도: 발밑의 검붉은 살기
	demon_cultist = function(model, s)
		emitter(model:FindFirstChild("Torso"), { offset = Vector3.new(0, -s * 0.35, 0), color = Color3.fromRGB(120, 20, 26), alpha = 0.78, size0 = s * 0.25, size1 = s * 0.55, rate = 4, light = 0.2, speed = NumberRange.new(0.3, 0.8), spread = Vector2.new(180, 10), accel = Vector3.new(0, 0.6, 0) })
	end,
	-- 산적 두목: 발밑에 깔리는 검붉은 살기
	bandit_chief = function(model, s)
		emitter(model:FindFirstChild("Torso"), { offset = Vector3.new(0, -s * 0.35, 0), color = Color3.fromRGB(150, 30, 26), alpha = 0.72, size0 = s * 0.3, size1 = s * 0.65, rate = 5, light = 0.3, speed = NumberRange.new(0.3, 0.9), spread = Vector2.new(180, 10), accel = Vector3.new(0, 0.8, 0) })
	end,
	-- 호랑이: 눈에서 흐르는 금빛 기운
	tiger = function(model, s)
		for _, e in ipairs(model:GetChildren()) do
			if e.Name == "Iris" then
				emitter(e, { texture = SPARKLE, color = Color3.fromRGB(255, 210, 80), alpha = 0.2, size0 = s * 0.05, size1 = 0, rate = 3, life = NumberRange.new(0.3, 0.5), speed = NumberRange.new(0.5, 1), dir = Enum.NormalId.Back, light = 1 })
			end
		end
	end,
}

-- 사람형 몬스터 평타 동작 (칠 때마다 다음 것으로). 2026-12-31: 예전엔 보스만 여러 동작, 나머지는 모두 내리치기 하나였다.
--   chop 내리치기 · thrust 찌르기 · sweep 휩쓸기 · double 두 팔 내리치기 · palm 장풍 · kick 발차기 · uppercut 올려베기
--   backhand 몸 안쪽에서 바깥으로 되베기 · flurry 좌우 연타 · slam 두 팔로 땅 내려찍기(무릎을 굽힌다)
local ATK_BY_ID = {
	bandit = "chop,sweep,chop,backhand", -- 몽둥이 막휘두르기
	bandit_chief = "chop,backhand,uppercut,slam", -- 도끼
	sand_bandit = "sweep,backhand,thrust,chop", -- 곡도
	river_pirate = "chop,sweep,kick,backhand",
	jiangshi = "palm,double,palm", -- 뻣뻣한 두 팔
	monkey = "flurry,kick,double,flurry", -- 할퀴기 연타
	wraith = "sweep,backhand,palm",
	yeti = "slam,double,sweep,slam", -- 거구의 내려찍기
	demon_cultist = "thrust,thrust,sweep,uppercut", -- 창
	demon_blade = "double,flurry,sweep,uppercut", -- 쌍검
	demon_elder = "palm,sweep,slam,palm",
	demon_sorcerer = "palm,thrust,palm,backhand",
	demon_jailer = "slam,chop,backhand,chop", -- 철퇴
	hq_guard = "thrust,sweep,thrust,kick",
}
local ATK_BY_WEAPON = {
	longsword = "thrust,sweep,uppercut,backhand",
	dao = "chop,sweep,backhand,chop",
	scimitar = "sweep,backhand,chop",
	staff = "sweep,thrust,kick,chop",
	spear = "thrust,thrust,sweep,uppercut",
	club = "chop,sweep,slam",
	axe = "chop,backhand,uppercut",
	greataxe = "slam,sweep,chop",
	greatsword = "sweep,slam,uppercut",
	none = "flurry,palm,kick,palm", -- 맨손(권법)
}

-- root: 몬스터의 HumanoidRootPart (히트박스). 외형을 만들고 히트박스는 투명하게 한다.
function M.build(model, root, id, def)
	-- 자기 외형이 있으면 그것을, 없으면 빌려 온 외형(def.look)을 쓴다 (필드 보스도 이제 자기 외형이 있다)
	local lookId = LOOKS[id] and id or (def.look or id)
	local fn = LOOKS[lookId]
	local K = kit(model, root)
	CURRENT.id, CURRENT.def = id, def
	CURRENT.humanoid, CURRENT.weapon = nil, nil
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
	-- 사람형 몬스터 평타 동작 조합 (MonsterAnim): 데이터에 따로 없으면 몬스터·병기에 맞춰 고른다
	if CURRENT.humanoid and not model:GetAttribute("AtkStyles") then
		local st = ATK_BY_ID[lookId] or ATK_BY_ID[id] or ATK_BY_WEAPON[CURRENT.weapon or "none"] or ATK_BY_WEAPON.none
		model:SetAttribute("AtkStyles", st)
	end
	-- 큰 파트만 그림자를 드리운다 (발밑에 그림자가 생겨 땅에 붙어 보인다)
	local s = def.size
	local fxId = FX[lookId] and lookId or def.look
	if fxId and FX[fxId] then
		pcall(FX[fxId], model, s)
	end
	if def.elite then
		-- 정예: 보랏빛 기운 + 작은 빛
		local core = model:FindFirstChild("Torso") or model:FindFirstChild("Body") or root
		emitter(core, { offset = Vector3.new(0, -s * 0.25, 0), color = Color3.fromRGB(170, 90, 255), alpha = 0.6, size0 = s * 0.25, size1 = s * 0.6, rate = 6, light = 0.7, life = NumberRange.new(0.9, 1.5), speed = NumberRange.new(0.5, 1.4), spread = Vector2.new(180, 15), accel = Vector3.new(0, 1.5, 0) })
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(180, 110, 255)
		l.Range = s * 2.2
		l.Brightness = 1
		l.Shadows = false
		l.Parent = core
	end
	if def.boss then
		-- 보스: 발밑에서 피어오르는 금빛 패기 + 붉은 빛 (멀리서도 보이게)
		local core = model:FindFirstChild("Torso") or root
		emitter(core, { offset = Vector3.new(0, -s * 0.3, 0), color = Color3.fromRGB(255, 190, 70), alpha = 0.55, size0 = s * 0.35, size1 = s * 0.9, rate = 10, light = 0.8, life = NumberRange.new(1.2, 2), speed = NumberRange.new(0.8, 2), spread = Vector2.new(180, 15), accel = Vector3.new(0, 2, 0) })
		emitter(core, { texture = SPARKLE, color = Color3.fromRGB(255, 230, 140), alpha = 0.1, size0 = s * 0.08, size1 = 0, rate = 6, light = 1, life = NumberRange.new(0.8, 1.4), speed = NumberRange.new(2, 4), spread = Vector2.new(180, 180) })
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 120, 60)
		l.Range = s * 3
		l.Brightness = 1.4
		l.Shadows = false
		l.Parent = core
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root and p.Size.Magnitude > s * 0.45 then
			p.CastShadow = true
		end
	end
	root.Transparency = 1
	return true
end

return M
