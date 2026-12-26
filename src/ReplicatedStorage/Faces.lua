-- ModuleScript | 위치: ReplicatedStorage > Faces
-- 사람 얼굴을 파트로 그린다 (NPC = NpcLooks, 사람형 몬스터·보스 = MonsterLooks).
--   예전에는 NPC가 모두 로블록스 기본 웃는 얼굴(같은 그림), 몬스터는 모두 같은 성난 눈·눈썹·일자 입이라 다 똑같아 보였다.
--   Faces.pick(rng, opts)  → 얼굴 생김새 (눈·눈썹·입·코·흉터·주름·볼터치·점, 눈동자 색)
--       opts = { female, old, fierce(몬스터), kind(순한 사람), eye(눈동자 색), glow(빛나는 눈), force = { eyes=, brows=, mouth=, ... } }
--   Faces.draw(add, headCF, k, f, colors) → 머리 앞면에 붙인다
--       add(name, size, cf, color, material, shape) : 부르는 쪽의 파트 만들기 함수 (shape "ell" = 타원체)
--       headCF : 머리 가운데, k : 머리 크기 배율 (로블록스 머리 1.2 = k 1), colors = { skin, hair, brow }
-- 얼굴 앞면은 머리 가운데에서 -Z로 0.53k쯤 (로블록스 머리 모양 기준)

local Faces = {}

local SM = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local BLACK = Color3.fromRGB(26, 20, 18)
local WHITE = Color3.fromRGB(246, 242, 236)

local function shade(c, m)
	return Color3.new(math.clamp(c.R * m, 0, 1), math.clamp(c.G * m, 0, 1), math.clamp(c.B * m, 0, 1))
end

local IRIS = {
	Color3.fromRGB(70, 44, 30), Color3.fromRGB(92, 60, 36), Color3.fromRGB(50, 34, 26), Color3.fromRGB(110, 78, 40), Color3.fromRGB(40, 40, 46),
}

local function choose(rng, t)
	return t[rng:NextInteger(1, #t)]
end

function Faces.pick(rng, opts)
	opts = opts or {}
	rng = rng or Random.new()
	local f = {}
	if opts.fierce then
		f.eyes = choose(rng, { "fierce", "fierce", "narrow", "almond", "glare" })
		f.brows = choose(rng, { "angry", "angry", "thick", "straight" })
		f.mouth = choose(rng, { "frown", "flat", "snarl", "smirk", "grit" })
		f.scar = rng:NextNumber() < 0.3 and choose(rng, { "eye", "cheek", "nose" }) or nil
	elseif opts.female then
		f.eyes = choose(rng, { "round", "almond", "smile", "almond" })
		f.brows = choose(rng, { "thin", "arched", "thin" })
		f.mouth = choose(rng, { "lips", "lips", "smile", "small" })
		f.lashes = true
		f.blush = rng:NextNumber() < 0.6
	elseif opts.old then
		f.eyes = choose(rng, { "smile", "narrow", "dot", "almond" })
		f.brows = choose(rng, { "sad", "thick", "straight" })
		f.mouth = choose(rng, { "smile", "flat", "small" })
		f.wrinkles = true
	else
		f.eyes = choose(rng, opts.kind and { "smile", "dot", "round" } or { "dot", "almond", "narrow", "round", "almond" })
		f.brows = choose(rng, opts.kind and { "sad", "thin", "straight" } or { "straight", "thin", "thick", "arched", "angry" })
		f.mouth = choose(rng, opts.kind and { "smile", "smile", "small" } or { "smile", "flat", "smirk", "grin", "small" })
		f.scar = rng:NextNumber() < 0.06 and "cheek" or nil
	end
	f.nose = choose(rng, { "small", "long", "wide" })
	f.mole = rng:NextNumber() < 0.1 and { rng:NextNumber() * 2 - 1, rng:NextNumber() } or nil
	f.iris = opts.eye or choose(rng, IRIS)
	f.glow = opts.glow
	f.spread = 0.19 + rng:NextNumber() * 0.05 -- 눈 사이 (사람마다 조금씩)
	f.eyeY = 0.03 + rng:NextNumber() * 0.06
	for key, v in pairs(opts.force or {}) do
		f[key] = v
	end
	return f
end

function Faces.draw(add, head, k, f, colors)
	colors = colors or {}
	local skin = colors.skin or Color3.fromRGB(234, 198, 160)
	local browC = colors.brow or colors.hair or BLACK
	local line = shade(skin, 0.42)
	local Z = -0.53 * k
	local function at(x, y, z, rz)
		return head * CFrame.new(x * k, y * k, (z or 0) + Z) * CFrame.Angles(0, 0, math.rad(rz or 0))
	end
	local function bar(name, w, h, x, y, rz, color, z, mat)
		return add(name, Vector3.new(w * k, h * k, 0.05 * k), at(x, y, (z or 0) * k, rz), color or line, mat or SM)
	end
	local function blob(name, w, h, x, y, color, z, mat)
		return add(name, Vector3.new(w * k, h * k, 0.06 * k), at(x, y, (z or 0) * k), color, mat or SM, "ell")
	end
	local sp, ey = f.spread or 0.21, f.eyeY or 0.06

	-- 눈
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * sp
		local e = f.eyes
		if e == "dot" then
			blob("Eye", 0.12, 0.15, x, ey, BLACK)
			blob("Glint", 0.04, 0.04, x - sx * 0.02, ey + 0.03, WHITE, -0.012, NEON)
		elseif e == "narrow" then
			bar("Eye", 0.2, 0.045, x, ey, sx * -5, BLACK)
		elseif e == "smile" then
			-- 웃는 눈 (^ ^)
			bar("Eye", 0.085, 0.04, x - 0.032, ey - 0.012, 35, BLACK)
			bar("Eye", 0.085, 0.04, x + 0.032, ey - 0.012, -35, BLACK)
		else
			-- 흰자 + 눈동자 (almond 아몬드형 · round 동그란 · fierce 사나운(안쪽이 처짐) · glare 부릅뜬)
			local w, h = 0.22, 0.12
			if e == "round" then
				w, h = 0.19, 0.18
			elseif e == "glare" then
				w, h = 0.22, 0.16
			end
			local tilt = (e == "fierce" and sx * 14) or (e == "glare" and sx * 6) or 0
			add("EyeWhite", Vector3.new(w * k, h * k, 0.06 * k), at(x, ey, 0, tilt), WHITE, SM, "ell")
			local ir = h * 0.95
			add("Iris", Vector3.new(ir * k, ir * k, 0.06 * k), at(x, ey - 0.005, -0.012 * k), f.iris or IRIS[1], f.glow and NEON or SM, "ell")
			add("Pupil", Vector3.new(ir * 0.45 * k, ir * (f.glow and 0.7 or 0.5) * k, 0.06 * k), at(x, ey - 0.005, -0.022 * k), BLACK, SM, "ell")
			add("Glint", Vector3.new(0.035 * k, 0.035 * k, 0.04 * k), at(x - sx * 0.03, ey + 0.025, -0.03 * k), WHITE, NEON, "ell")
			if e == "fierce" or e == "glare" then
				-- 위 눈꺼풀 (눈매를 날카롭게)
				bar("Lid", w + 0.02, 0.035, x, ey + h / 2 - 0.01, tilt, BLACK, -0.01)
			end
		end
		if f.lashes then
			bar("Lash", 0.2, 0.03, x + sx * 0.01, ey + 0.075, sx * -10, BLACK, -0.01)
			bar("Lash", 0.05, 0.03, x + sx * 0.11, ey + 0.09, sx * -40, BLACK, -0.01)
		end
	end

	-- 눈썹
	local bw, bh, btilt, by = 0.25, 0.06, 0, 0.21
	local b = f.brows
	if b == "thin" then
		bh, btilt = 0.035, -4
	elseif b == "thick" then
		bw, bh, btilt = 0.28, 0.1, 6
	elseif b == "angry" then
		bw, bh, btilt, by = 0.28, 0.08, 20, 0.19
	elseif b == "sad" then
		bh, btilt = 0.06, -16
	elseif b == "arched" then
		bh, btilt, by = 0.04, -10, 0.23
	end
	if b ~= "none" then
		for _, sx in ipairs({ -1, 1 }) do
			bar("Brow", bw, bh, sx * (sp - 0.02), ey + by - 0.06, sx * btilt, browC, -0.005)
		end
	end

	-- 코: 얼굴이 납작해 보이지 않게 살짝 도드라진 그림자
	local n = f.nose
	local nw, nh = 0.1, 0.13
	if n == "long" then
		nw, nh = 0.09, 0.19
	elseif n == "wide" then
		nw, nh = 0.15, 0.11
	end
	add("Nose", Vector3.new(nw * k, nh * k, 0.08 * k), at(0, ey - 0.15, -0.025 * k), shade(skin, 0.9), SM)
	bar("NoseShade", nw * 0.8, 0.03, 0, ey - 0.15 - nh / 2 + 0.01, 0, shade(skin, 0.7), -0.03)

	-- 입
	local my = -0.29
	local m = f.mouth
	if m == "smile" then
		bar("Mouth", 0.14, 0.04, 0, my, 0)
		bar("Mouth", 0.07, 0.04, -0.095, my + 0.02, -30)
		bar("Mouth", 0.07, 0.04, 0.095, my + 0.02, 30)
	elseif m == "frown" then
		bar("Mouth", 0.14, 0.04, 0, my, 0)
		bar("Mouth", 0.07, 0.04, -0.095, my - 0.02, 30)
		bar("Mouth", 0.07, 0.04, 0.095, my - 0.02, -30)
	elseif m == "smirk" then
		bar("Mouth", 0.16, 0.04, 0.02, my, 0)
		bar("Mouth", 0.07, 0.04, 0.12, my + 0.02, 30)
	elseif m == "grin" then
		blob("Mouth", 0.24, 0.1, 0, my, shade(skin, 0.3))
		bar("Teeth", 0.18, 0.035, 0, my + 0.02, 0, WHITE, -0.012)
	elseif m == "snarl" then
		blob("Mouth", 0.24, 0.11, 0, my, Color3.fromRGB(60, 20, 20))
		bar("Teeth", 0.2, 0.03, 0, my + 0.025, 0, WHITE, -0.012)
		bar("Teeth", 0.2, 0.03, 0, my - 0.03, 0, WHITE, -0.012)
	elseif m == "grit" then
		bar("Teeth", 0.2, 0.06, 0, my, 0, WHITE)
		bar("Mouth", 0.2, 0.02, 0, my, 0, line, -0.005)
	elseif m == "lips" then
		blob("Lips", 0.14, 0.065, 0, my + 0.01, Color3.fromRGB(196, 74, 84))
	elseif m == "small" then
		bar("Mouth", 0.09, 0.035, 0, my, 0)
	else
		bar("Mouth", 0.22, 0.045, 0, my, 0)
	end

	-- 볼터치·주름·흉터·점
	if f.blush then
		for _, sx in ipairs({ -1, 1 }) do
			local p = blob("Blush", 0.13, 0.06, sx * 0.29, ey - 0.16, Color3.fromRGB(240, 150, 150))
			if p then
				p.Transparency = 0.35
			end
		end
	end
	if f.wrinkles then
		bar("Wrinkle", 0.3, 0.022, 0, ey + 0.3, 0, shade(skin, 0.7))
		for _, sx in ipairs({ -1, 1 }) do
			bar("Wrinkle", 0.1, 0.02, sx * (sp + 0.02), ey - 0.085, sx * -10, shade(skin, 0.72))
			bar("Wrinkle", 0.06, 0.02, sx * 0.15, my + 0.06, sx * 50, shade(skin, 0.72))
		end
	end
	if f.scar == "eye" then
		bar("Scar", 0.04, 0.4, -sp, ey, 18, Color3.fromRGB(170, 90, 90), -0.025)
	elseif f.scar == "cheek" then
		bar("Scar", 0.035, 0.22, 0.3, ey - 0.15, -30, Color3.fromRGB(170, 90, 90), -0.005)
		bar("Scar", 0.12, 0.025, 0.3, ey - 0.15, -30, Color3.fromRGB(170, 90, 90), -0.006)
	elseif f.scar == "nose" then
		bar("Scar", 0.34, 0.035, 0, ey - 0.12, -12, Color3.fromRGB(170, 90, 90), -0.04)
	end
	if f.mole then
		blob("Mole", 0.035, 0.035, f.mole[1] * 0.25, my + 0.05 + f.mole[2] * 0.08, shade(skin, 0.4), -0.005)
	end
end

-- 피부색을 조금씩 다르게 (같은 바탕 피부에서)
function Faces.skin(rng, base)
	local d = rng:NextInteger(-14, 12)
	return Color3.fromRGB(
		math.clamp(math.floor(base.R * 255 + d + rng:NextInteger(-4, 4)), 0, 255),
		math.clamp(math.floor(base.G * 255 + d * 1.05 + rng:NextInteger(-4, 4)), 0, 255),
		math.clamp(math.floor(base.B * 255 + d * 1.1 + rng:NextInteger(-4, 4)), 0, 255)
	)
end

-- 이름 같은 글자로 정해지는 Random (같은 NPC는 늘 같은 얼굴)
function Faces.rngFor(key)
	local h = 5381
	key = tostring(key)
	for i = 1, #key do
		h = (h * 33 + key:byte(i)) % 2147483647
	end
	return Random.new(h)
end

return Faces
