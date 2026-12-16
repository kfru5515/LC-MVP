-- 개발용: 낙양성(시작 마을) 생성기. Studio 편집 모드에서 require(...).build() 로 다시 만들 수 있다.
-- 좌표: 낙양 = (0,0,0), -Z = 북쪽. 성벽 중심선 ±92.
local M = {}
local Mat = Enum.Material
local C = {
	TILE = Color3.fromRGB(58, 66, 70), RIDGE = Color3.fromRGB(42, 48, 52),
	PLASTER = Color3.fromRGB(236, 228, 208), RED = Color3.fromRGB(160, 44, 36),
	DARKRED = Color3.fromRGB(116, 34, 30), WOOD = Color3.fromRGB(140, 96, 60),
	DARKWOOD = Color3.fromRGB(72, 48, 34), STONE = Color3.fromRGB(176, 172, 160),
	WALL = Color3.fromRGB(150, 146, 136), PAVE = Color3.fromRGB(200, 194, 180),
	EARTH = Color3.fromRGB(190, 172, 138), SAND = Color3.fromRGB(230, 212, 168),
	GOLD = Color3.fromRGB(214, 170, 70), LEAF = Color3.fromRGB(78, 124, 66),
	GRASS = Color3.fromRGB(104, 140, 80), CLOTH = Color3.fromRGB(238, 230, 200),
	PILLAR = Color3.fromRGB(96, 100, 100),
}
M.C = C
local H, WT, WH, G, GH = 92, 6, 16, 9, 12 -- 성벽 중심선, 두께, 높이, 성문 반폭, 성문 높이

local function finish(p, name, shadow)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = name or "Part"
	if shadow == false then p.CastShadow = false end
end
function M.P(par, size, cf, color, mat, name, shadow)
	local p = Instance.new("Part")
	p.Size = size p.CFrame = cf p.Color = color or C.STONE p.Material = mat or Mat.SmoothPlastic
	finish(p, name, shadow) p.Parent = par
	return p
end
local P = M.P
function M.W(par, size, cf, color, mat, name)
	local p = Instance.new("WedgePart")
	p.Size = size p.CFrame = cf p.Color = color or C.TILE p.Material = mat or Mat.Slate
	finish(p, name or "Roof") p.Parent = par
	return p
end
local W = M.W
function M.Cyl(par, len, dia, cf, color, mat, name, shadow) -- cf의 Y축 방향 원기둥
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(len, dia, dia)
	p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	p.Color = color p.Material = mat or Mat.SmoothPlastic
	finish(p, name, shadow) p.Parent = par
	return p
end
function M.Ball(par, d, cf, color, mat, name)
	local p = P(par, Vector3.new(d, d, d), cf, color, mat, name, false)
	p.Shape = Enum.PartType.Ball
	return p
end

function M.root()
	local w = workspace:FindFirstChild("World")
	local r = w:FindFirstChild("낙양성")
	if not r then r = Instance.new("Model") r.Name = "낙양성" r.Parent = w end
	return r
end
function M.sub(name)
	local r = M.root()
	local old = r:FindFirstChild(name)
	if old then old:Destroy() end
	local f = Instance.new("Model") f.Name = name f.Parent = r
	return f
end

local function yawOut(dx, dz) return math.atan2(-dx, -dz) end -- 로컬 -Z가 (dx,dz)를 향하는 회전
local function wedgeCF(cf, x, y, z, dx, dz) return cf * CFrame.new(x, y, z) * CFrame.Angles(0, yawOut(dx, dz), 0) end

local function corners(par, cf, W2, D2, color)
	for _, sx in { -1, 1 } do for _, sz in { -1, 1 } do
		local c = cf * CFrame.new(sx * W2, 0.2, sz * D2) * CFrame.Angles(0, yawOut(sx, sz), 0) * CFrame.Angles(math.rad(24), 0, 0) * CFrame.new(0, 0.25, -0.9)
		P(par, Vector3.new(0.8, 0.7, 3.4), c, color or C.TILE, Mat.Slate, "Eave", false)
	end end
end

-- 우진각 지붕(추녀가 들린 동양식). cf = 처마 높이의 중심, w >= d 권장
function M.hipRoof(par, cf, w, d, h, o, color, mat)
	color = color or C.TILE
	if d > w then cf = cf * CFrame.Angles(0, math.pi / 2, 0) w, d = d, w end
	local W2, D2 = w / 2 + o, d / 2 + o
	P(par, Vector3.new(W2 * 2 - 0.6, 0.6, D2 * 2 - 0.6), cf * CFrame.new(0, -0.3, 0), C.DARKWOOD, Mat.Wood, "Eaves", false)
	for _, s in { -1, 1 } do
		W(par, Vector3.new(W2 * 2, h, D2), wedgeCF(cf, 0, h / 2, s * D2 / 2, 0, s), color, mat)
		W(par, Vector3.new(D2 * 2, h, D2), wedgeCF(cf, s * (W2 - D2 / 2), h / 2, 0, s, 0), color, mat)
	end
	local L = math.max(0, (W2 - D2) * 2)
	if L > 0.5 then
		P(par, Vector3.new(L + 1.2, 0.9, 1.1), cf * CFrame.new(0, h + 0.2, 0), C.RIDGE, Mat.Slate, "Ridge", false)
		for _, s in { -1, 1 } do
			P(par, Vector3.new(0.9, 2, 1.1), cf * CFrame.new(s * (L / 2 + 0.3), h + 1, 0) * CFrame.Angles(0, 0, s * math.rad(-12)), C.RIDGE, Mat.Slate, "RidgeEnd", false)
		end
	end
	corners(par, cf, W2, D2, color)
end

-- 아래층 처마(위층이 올라갈 자리를 남김)
function M.skirt(par, cf, w, d, shrink, h, o, color)
	color = color or C.TILE
	local W2, D2 = w / 2 + o, d / 2 + o
	local run = o + shrink
	P(par, Vector3.new(W2 * 2 - 0.6, 0.6, D2 * 2 - 0.6), cf * CFrame.new(0, -0.3, 0), C.DARKWOOD, Mat.Wood, "Eaves", false)
	for _, s in { -1, 1 } do
		W(par, Vector3.new(W2 * 2, h, run), wedgeCF(cf, 0, h / 2, s * (D2 - run / 2), 0, s), color)
		W(par, Vector3.new(D2 * 2, h, run), wedgeCF(cf, s * (W2 - run / 2), h / 2, 0, s, 0), color)
	end
	corners(par, cf, W2, D2, color)
end

-- 맞배지붕
function M.gable(par, cf, w, d, h, color, mat)
	color = color or C.TILE
	for _, s in { -1, 1 } do
		W(par, Vector3.new(w, h, d / 2), wedgeCF(cf, 0, h / 2, s * d / 4, 0, s), color, mat)
	end
	if not mat then
		P(par, Vector3.new(w + 0.6, 0.9, 1), cf * CFrame.new(0, h + 0.2, 0), C.RIDGE, Mat.Slate, "Ridge", false)
		for _, s in { -1, 1 } do
			P(par, Vector3.new(0.9, 2, 1), cf * CFrame.new(s * (w / 2 + 0.1), h + 1, 0) * CFrame.Angles(0, 0, s * math.rad(-12)), C.RIDGE, Mat.Slate, "RidgeEnd", false)
		end
		P(par, Vector3.new(w - 0.4, 0.5, d - 0.4), cf * CFrame.new(0, -0.25, 0), C.DARKWOOD, Mat.Wood, "Eaves", false)
		corners(par, cf, w / 2, d / 2, color)
	end
end

-- 한 층: 벽체 + 붉은 기둥 + 창살 + (문)
function M.storey(par, cf, w, d, h, opt)
	opt = opt or {}
	local colC = opt.col or C.RED
	P(par, Vector3.new(w - 1.6, h, d - 1.6), cf * CFrame.new(0, h / 2, 0), opt.wall or C.PLASTER, opt.wallMat or Mat.Plaster, "Body")
	local span = opt.span or 6
	local n = math.max(1, math.floor(w / span))
	for i = 0, n do
		local x = -w / 2 + 0.6 + (w - 1.2) * i / n
		for _, s in { -1, 1 } do
			P(par, Vector3.new(1, h, 1), cf * CFrame.new(x, h / 2, s * (d / 2 - 0.6)), colC, Mat.Wood, "Column", false)
		end
	end
	local m = math.max(1, math.floor(d / span))
	for i = 1, m - 1 do
		local z = -d / 2 + 0.6 + (d - 1.2) * i / m
		for _, s in { -1, 1 } do
			P(par, Vector3.new(1, h, 1), cf * CFrame.new(s * (w / 2 - 0.6), h / 2, z), colC, Mat.Wood, "Column", false)
		end
	end
	P(par, Vector3.new(w, 0.8, d), cf * CFrame.new(0, h - 0.4, 0), colC, Mat.Wood, "Beam", false)
	local door = opt.door
	if not opt.noWindow then
		local lw = door and (w - door - 4) / 2 or (w - 3)
		if lw > 1 then
			local xs = door and { -(door / 2 + 1 + lw / 2), door / 2 + 1 + lw / 2 } or { 0 }
			for _, x in xs do
				for _, s in { -1, 1 } do
					P(par, Vector3.new(lw, h * 0.32, 0.2), cf * CFrame.new(x, h * 0.58, s * (d / 2 - 0.75)), C.DARKWOOD, Mat.Wood, "Lattice", false)
				end
			end
		end
	end
	if door then
		local dh = math.min(h - 1.4, 8)
		P(par, Vector3.new(door, dh, 0.3), cf * CFrame.new(0, dh / 2, -(d / 2 - 0.7)), C.DARKRED, Mat.Wood, "Door", false)
	end
end

function M.plinth(par, cf, w, d, h)
	P(par, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), C.STONE, Mat.Slate, "Plinth")
	return cf * CFrame.new(0, h, 0)
end

-- 계단: cf = 단 위 가장자리(바닥 높이), 로컬 -Z 쪽으로 내려간다
function M.stairs(par, cf, width, n, dp, color, mat)
	for i = 1, n do
		local top = n - i + 1
		P(par, Vector3.new(width, top, dp), cf * CFrame.new(0, top / 2, -(i - 0.5) * dp), color or C.STONE, mat or Mat.Slate, "Step")
	end
end

-- 탑(누각)
function M.pagoda(par, cf, size, tiers, th, opt)
	opt = opt or {}
	local step = opt.step or 1.5
	local c = M.plinth(par, cf, size + 2, size + 2, 1)
	for i = 1, tiers do
		local s = size - (i - 1) * step * 2
		M.storey(par, c, s, s, th, { span = 4, wall = (i > 1) and C.RED or nil, noWindow = i > 1 })
		local top = c * CFrame.new(0, th, 0)
		if i < tiers then
			M.skirt(par, top, s, s, step, 2, opt.o or 2.4)
			c = top
		else
			local rh = opt.roofH or s * 0.42
			M.hipRoof(par, top, s, s, rh, opt.o or 2.4)
			P(par, Vector3.new(0.5, 3.4, 0.5), top * CFrame.new(0, rh + 1.7, 0), C.GOLD, Mat.Metal, "Finial", false)
			M.Ball(par, 1.4, top * CFrame.new(0, rh + 1.1, 0), C.GOLD, Mat.Metal, "FinialBall")
		end
	end
end

function M.sign(par, cf, size, text, bg, fg)
	local p = P(par, size, cf, bg or Color3.fromRGB(40, 30, 24), Mat.Wood, "Sign", false)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.MaxDistance = 200
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.Antique
	t.TextColor3 = fg or Color3.fromRGB(240, 210, 120)
	t.Parent = g
	return p
end

function M.lantern(par, cf)
	P(par, Vector3.new(0.2, 1, 0.2), cf * CFrame.new(0, 1.4, 0), C.DARKWOOD, Mat.Wood, "LanternRope", false)
	P(par, Vector3.new(1.4, 1.8, 1.4), cf, Color3.fromRGB(214, 62, 42), Mat.Fabric, "Lantern", false)
	P(par, Vector3.new(1.6, 0.3, 1.6), cf * CFrame.new(0, 1.05, 0), C.DARKWOOD, Mat.Wood, "LanternCap", false)
end

function M.stoneLantern(par, pos)
	local cf = CFrame.new(pos)
	P(par, Vector3.new(2.6, 0.8, 2.6), cf * CFrame.new(0, 0.4, 0), C.STONE, Mat.Slate, "SL_Base")
	P(par, Vector3.new(1, 3, 1), cf * CFrame.new(0, 2.3, 0), C.STONE, Mat.Slate, "SL_Post")
	P(par, Vector3.new(1.8, 1.6, 1.8), cf * CFrame.new(0, 4.6, 0), Color3.fromRGB(255, 214, 140), Mat.Neon, "SL_Light", false)
	P(par, Vector3.new(3, 0.7, 3), cf * CFrame.new(0, 5.75, 0), C.STONE, Mat.Slate, "SL_Cap", false)
	P(par, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(0, 6.5, 0), C.STONE, Mat.Slate, "SL_Top", false)
end

function M.tree(par, pos, s)
	s = s or 1
	P(par, Vector3.new(1.4 * s, 9 * s, 1.4 * s), CFrame.new(pos + Vector3.new(0, 4.5 * s, 0)), Color3.fromRGB(100, 74, 52), Mat.Wood, "Trunk")
	for _, b in { { 0, 10, 0, 8 }, { 2.4, 8.6, 1.2, 6 }, { -2.2, 8.8, -1.4, 6.2 } } do
		local l = M.Ball(par, b[4] * s, CFrame.new(pos + Vector3.new(b[1] * s, b[2] * s, b[3] * s)), C.LEAF, Mat.Grass, "Leaves")
		l.CanCollide = false
	end
end

function M.flag(par, cf, h, color)
	P(par, Vector3.new(0.4, h, 0.4), cf * CFrame.new(0, h / 2, 0), C.DARKWOOD, Mat.Wood, "FlagPole", false)
	P(par, Vector3.new(0.12, h * 0.4, 2.6), cf * CFrame.new(0, h * 0.72, -1.5), color, Mat.Fabric, "Flag", false)
end

function M.house(par, cf, w, d, opt)
	opt = opt or {}
	local base = M.plinth(par, cf, w + 2, d + 2, 1)
	local h = opt.h or 9
	M.storey(par, base, w, d, h, { door = 5, span = 5 })
	local top = base * CFrame.new(0, h, 0)
	if opt.two then
		M.skirt(par, top, w, d, 2, 2, 2.4)
		M.storey(par, top, w - 4, d - 4, 6, { span = 5 })
		top = top * CFrame.new(0, 6, 0)
		M.hipRoof(par, top, w - 4, d - 4, (d - 4) * 0.42, 2.6)
	elseif opt.hip then
		M.hipRoof(par, top, w, d, d * 0.4, 2.4)
	else
		M.gable(par, top, w + 4, d + 4, d * 0.42)
		for _, sx in { -1, 1 } do for _, sz in { -1, 1 } do
			W(par, Vector3.new(0.6, d * 0.4, d / 2 - 0.6), wedgeCF(top, sx * (w / 2 - 1), d * 0.2, sz * (d / 2 - 0.6) / 2, 0, sz), C.PLASTER, Mat.Plaster, "GableEnd")
		end end
	end
	if opt.sign then
		M.sign(par, base * CFrame.new(0, h - 2.3, -(d / 2 + 0.15)), Vector3.new(math.min(w * 0.42, 7.5), 2, 0.3), opt.sign)
	end
	for _, s in { -1, 1 } do M.lantern(par, base * CFrame.new(s * (w / 2 - 2.5), h - 3.4, -(d / 2 + 0.9))) end
end

function M.gatehouse(par, cf, w, d)
	P(par, Vector3.new(w + 2, 0.8, d + 2), cf * CFrame.new(0, 0.4, 0), C.STONE, Mat.Slate, "Base")
	local b = cf * CFrame.new(0, 0.8, 0)
	M.storey(par, b, w, d, 6.5, { span = 5 })
	local t = b * CFrame.new(0, 6.5, 0)
	M.skirt(par, t, w, d, 2.5, 2.2, 2.8)
	M.storey(par, t, w - 5, d - 5, 4.5, { span = 4, wall = C.RED, noWindow = true })
	M.hipRoof(par, t * CFrame.new(0, 4.5, 0), w - 5, d - 5, 3.6, 3)
end

return M
