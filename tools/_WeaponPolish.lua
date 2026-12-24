-- 개발용: 무기 모델(ReplicatedStorage.WeaponModels) 다듬기 (Studio 편집 모드에서 실행)
--   require(game.ServerStorage._WeaponPolish).run()
-- AI로 만든 무기 메시는 회색 플라스틱 한 덩이라 밋밋하다. 부위마다 재질·색을 입히고 장식을 붙인다.
--   칼: 쇠 날(광택) · 금속 코등이 · 천을 감은 손잡이 · 칼자루 끝 매듭과 술 · (상급) 날 가운데 홈선, 코등이 보석
--   창·언월도·방천극: 쇠 날 · 나무(옻칠) 자루 · 자루의 금속 띠 · 날 밑 붉은 술(상모) · 물미(자루 끝 쇠)
--   부채: 종이·깃털·비단 부채면 · 대나무·금속 손잡이 · 손잡이 끝 술
--   현악기: 나무 몸통(옻칠) · 양 끝 술
-- 붙인 장식은 이름이 "Polish_"로 시작하고, 다시 실행하면 지우고 새로 붙인다 (몇 번 실행해도 같다).
local W = {}

local Mat = Enum.Material
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local RED = rgb(176, 30, 34)
local GOLD = rgb(214, 170, 72)
local BRONZE = rgb(160, 112, 58)

-- 부위 색·재질 (이름 → { 재질, 색, 광택 })
local SPEC = {
	wooden_sword = {
		blade_geom = { Mat.Wood, rgb(186, 140, 92) }, guard_geom = { Mat.Wood, rgb(112, 74, 44) }, handle_geom = { Mat.Fabric, rgb(96, 46, 34) },
		tassel = rgb(170, 60, 40),
	},
	iron_sword = {
		blade_geom = { Mat.Metal, rgb(150, 156, 164), 0.12 }, guard_geom = { Mat.Metal, BRONZE }, handle_geom = { Mat.Fabric, rgb(44, 34, 30) },
		tassel = RED,
	},
	steel_sword = {
		blade_geom = { Mat.Metal, rgb(206, 214, 226), 0.3 }, guard_geom = { Mat.Metal, GOLD, 0.1 }, handle_geom = { Mat.Fabric, rgb(124, 24, 30) },
		tassel = RED, fuller = rgb(90, 100, 118), gem = rgb(60, 140, 230),
	},
	jade_sword = { tassel = rgb(90, 200, 150), fuller = rgb(200, 255, 230), gem = rgb(230, 40, 50) },
	iron_spear = {
		head_geom = { Mat.Metal, rgb(176, 182, 190), 0.22 }, shaft_geom = { Mat.Wood, rgb(104, 70, 44) },
		tassel = RED, band = BRONZE, butt = rgb(80, 80, 86),
	},
	guandao = {
		blade_geom = { Mat.Metal, rgb(196, 202, 212), 0.28 }, shaft_geom = { Mat.Wood, rgb(96, 34, 28) },
		tassel = RED, band = GOLD, butt = BRONZE,
	},
	fangtian_ji = {
		head_geom = { Mat.Metal, rgb(214, 220, 230), 0.32 }, shaft_geom = { Mat.Wood, rgb(34, 30, 30) },
		tassel = RED, band = GOLD, butt = GOLD,
	},
	dragon_guandao = { tassel = rgb(60, 180, 130), band = GOLD, butt = GOLD },
	paper_fan = {
		leaf_geom = { Mat.Fabric, rgb(238, 226, 198) }, handle_geom = { Mat.Wood, rgb(176, 146, 86) },
		tassel = RED,
	},
	feather_fan = {
		feathers_geom = { Mat.Fabric, rgb(242, 240, 234) }, handle_geom = { Mat.Wood, rgb(92, 60, 40) },
		tassel = rgb(60, 100, 170),
	},
	bagua_fan = {
		leaf_geom = { Mat.Fabric, rgb(44, 42, 52) }, handle_geom = { Mat.Metal, GOLD, 0.1 },
		tassel = RED,
	},
	jade_fan = { tassel = rgb(230, 190, 80) },
	small_gayageum = { body_geom = { Mat.Wood, rgb(168, 118, 66) }, tassel = RED },
	geomungo = { body_geom = { Mat.Wood, rgb(110, 70, 42) }, tassel = rgb(60, 90, 150) },
	phoenix_zither = { body_geom = { Mat.Wood, rgb(140, 36, 30) }, tassel = GOLD },
	thunder_zither = { tassel = rgb(170, 140, 255) },
}

local function newPart(model, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = "Polish_" .. name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local w = Instance.new("WeldConstraint")
	w.Part0 = model.PrimaryPart
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

-- 부위가 방향 d로 얼마나 뻗었는지 (절반 길이)
local function halfExtent(p, d)
	local l = p.CFrame:VectorToObjectSpace(d)
	return 0.5 * (math.abs(l.X) * p.Size.X + math.abs(l.Y) * p.Size.Y + math.abs(l.Z) * p.Size.Z)
end

-- 가장 긴 축 (월드 방향)과 그 길이, 그다음으로 굵은 두께
local function longAxis(p)
	local s = p.Size
	local axes = { { s.X, p.CFrame.RightVector }, { s.Y, p.CFrame.UpVector }, { s.Z, p.CFrame.LookVector } }
	table.sort(axes, function(a, b)
		return a[1] > b[1]
	end)
	return axes[1][2], axes[1][1], axes[2][1]
end

-- 축 d를 따라 놓인 원기둥 CFrame (원기둥은 X축이 길이 방향)
local function alongCF(pos, d)
	local up = math.abs(d.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
	return CFrame.fromMatrix(pos, d, d:Cross(up).Unit)
end

-- 매듭 + 끈 + 술 (point에서 d 방향으로 늘어진다)
local function tassel(model, point, d, color, scale)
	scale = scale or 1
	newPart(model, "Knot", Vector3.new(0.2, 0.2, 0.2) * scale, CFrame.new(point), color, Mat.Fabric, Enum.PartType.Ball)
	newPart(model, "Cord", Vector3.new(0.4 * scale, 0.05, 0.05), alongCF(point + d * 0.3 * scale, d), color, Mat.Fabric, Enum.PartType.Cylinder)
	newPart(model, "TasselCap", Vector3.new(0.12 * scale, 0.16 * scale, 0.16 * scale), alongCF(point + d * 0.52 * scale, d), GOLD, Mat.Metal, Enum.PartType.Cylinder)
	newPart(model, "Tassel", Vector3.new(0.5 * scale, 0.22 * scale, 0.22 * scale), alongCF(point + d * 0.82 * scale, d), color, Mat.Fabric, Enum.PartType.Cylinder)
end

-- 날 밑 상모: 자루를 감싼 고리 + 아래로 늘어진 붉은 털 다발
local function horsehair(model, point, d, thick, color)
	newPart(model, "TuftRing", Vector3.new(0.16, thick + 0.18, thick + 0.18), alongCF(point, d), GOLD, Mat.Metal, Enum.PartType.Cylinder)
	local side = d:Cross(math.abs(d.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis).Unit
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local off = (side * math.cos(a) + d:Cross(side) * math.sin(a)) * (thick / 2 + 0.06)
		local dir = (d + off.Unit * 0.35).Unit
		newPart(model, "Tuft", Vector3.new(0.75, 0.09, 0.09), alongCF(point + off + dir * 0.38, dir), color, Mat.Fabric, Enum.PartType.Cylinder)
	end
end

local function polish(model, spec)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name:sub(1, 7) == "Polish_" then
			d:Destroy()
		end
	end
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			parts[d.Name] = d
			local s = spec[d.Name]
			if s then
				d.Material = s[1]
				d.Color = s[2]
				d.Reflectance = s[3] or 0
			end
		end
	end
	local blade = parts.blade_geom or parts.head_geom
	local handle = parts.handle_geom
	local shaft = parts.shaft_geom
	local leaf = parts.leaf_geom or parts.feathers_geom
	local body = parts.body_geom

	if blade and handle then
		-- 칼: 칼자루 끝 매듭·술, 날 홈선, 코등이 보석
		local d = (handle.Position - blade.Position).Unit -- 날 → 자루 쪽
		local pommel = handle.Position + d * halfExtent(handle, d)
		tassel(model, pommel + d * 0.05, d, spec.tassel or RED, 1)
		newPart(model, "Pommel", Vector3.new(0.14, 0.32, 0.32), alongCF(pommel - d * 0.04, d), spec.gem and GOLD or BRONZE, Mat.Metal, Enum.PartType.Cylinder)
		if spec.fuller then
			-- 날 가운데 홈선: 날 길이의 62%, 날 두께를 살짝 넘겨 양면에 보인다 (옥검은 빛나는 선)
			local len = halfExtent(blade, d) * 2
			local flatAxis = (blade.Size.X < blade.Size.Z) and blade.CFrame.RightVector or blade.CFrame.LookVector -- 날의 얇은 방향
			local mat = spec.fuller == rgb(200, 255, 230) and Mat.Neon or Mat.Metal
			newPart(model, "Fuller", Vector3.new(len * 0.62, math.min(blade.Size.X, blade.Size.Z) + 0.02, 0.07),
				CFrame.fromMatrix(blade.Position + d * len * 0.12, d, flatAxis), spec.fuller, mat)
		end
		if spec.gem and parts.guard_geom then
			local g = parts.guard_geom
			local face = (g.Size.X < g.Size.Z) and g.CFrame.RightVector or g.CFrame.LookVector
			local ext = halfExtent(g, face)
			for _, sgn in ipairs({ -1, 1 }) do
				newPart(model, "Gem", Vector3.new(0.18, 0.18, 0.18), CFrame.new(g.Position + face * sgn * (ext + 0.02)), spec.gem, Mat.Neon, Enum.PartType.Ball)
			end
		end
	elseif blade and shaft then
		-- 창류: 날 밑 상모, 자루 띠, 물미
		-- 메시의 경계 상자는 실제 자루보다 굵고 날이 자루를 덮고 있어서, 복제본에 광선을 쏴 실제 굵기·중심을 잰다
		local d = (shaft.Position - blade.Position).Unit -- 날 → 자루 끝
		local axis, len = longAxis(shaft)
		if axis:Dot(d) < 0 then
			axis = -axis
		end
		local top = shaft.Position - axis * len / 2 -- 날 쪽 끝
		local probe = model:Clone()
		probe.Parent = workspace
		local pshaft = probe:FindFirstChild(shaft.Name)
		pshaft.CanQuery = true
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { pshaft }
		local side = axis:Cross(Vector3.yAxis)
		if side.Magnitude < 0.1 then
			side = axis:Cross(Vector3.xAxis)
		end
		side = side.Unit
		local side2 = axis:Cross(side).Unit
		-- k(0~1) 자리의 실제 자루 중심과 굵기
		local function at(k)
			local c = top + axis * len * k
			local function span(v)
				local a = workspace:Raycast(c + v * 3, -v * 6, rp)
				local b = workspace:Raycast(c - v * 3, v * 6, rp)
				if a and b then
					return (a.Position - b.Position).Magnitude, (a.Position + b.Position) / 2
				end
			end
			local w1, m1 = span(side)
			local w2, m2 = span(side2)
			if not (w1 and w2) then
				return c, 0.2
			end
			-- 두 방향의 중심을 합친다 (각 방향의 중심은 그 방향 성분만 믿을 수 있다)
			local center = c + side * (m1 - c):Dot(side) + side2 * (m2 - c):Dot(side2)
			return center, math.max(w1, w2)
		end
		-- 날이 자루를 덮는 곳(날 끝)까지는 상모를 달지 않는다
		local bh = halfExtent(blade, axis)
		local headEnd = (blade.Position + axis * bh - top):Dot(axis)
		local tuftK = math.clamp((math.max(headEnd, 0) + 0.12) / len, 0.03, 0.4)
		local tc, tw = at(tuftK)
		horsehair(model, tc, axis, tw, spec.tassel or RED)
		if spec.band then
			for _, f in ipairs({ 0.3, 0.62, 1 }) do
				local bc, bw = at(tuftK + (0.86 - tuftK) * f)
				newPart(model, "Band", Vector3.new(0.14, bw + 0.07, bw + 0.07), alongCF(bc, axis), spec.band, Mat.Metal, Enum.PartType.Cylinder)
			end
		end
		local ec, ew = at(0.97)
		probe:Destroy()
		newPart(model, "Butt", Vector3.new(0.4, ew + 0.08, ew + 0.08), alongCF(ec, axis), spec.butt or BRONZE, Mat.Metal, Enum.PartType.Cylinder)
		newPart(model, "ButtTip", Vector3.new(0.22, 0.22, 0.22) + Vector3.one * ew * 0.4, CFrame.new(ec + axis * (len * 0.03 + 0.12)), spec.butt or BRONZE, Mat.Metal, Enum.PartType.Ball)
	elseif leaf and handle then
		-- 부채: 손잡이 끝 술
		local d = (handle.Position - leaf.Position).Unit
		local tip = handle.Position + d * halfExtent(handle, d)
		tassel(model, tip, d, spec.tassel or RED, 0.9)
	elseif body then
		-- 현악기: 양 끝 술
		local axis, len = longAxis(body)
		for _, s in ipairs({ -1, 1 }) do
			local endp = body.Position + axis * s * len / 2
			tassel(model, endp, -Vector3.yAxis, spec.tassel or RED, 0.9)
		end
	end
end

function W.run()
	local folder = game:GetService("ReplicatedStorage"):WaitForChild("WeaponModels")
	local done = {}
	for name, spec in pairs(SPEC) do
		local m = folder:FindFirstChild(name)
		if m and m.PrimaryPart then
			polish(m, spec)
			local n = 0
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					n += 1
				end
			end
			table.insert(done, name .. ":" .. n)
		end
	end
	table.sort(done)
	return table.concat(done, " ")
end

return W
