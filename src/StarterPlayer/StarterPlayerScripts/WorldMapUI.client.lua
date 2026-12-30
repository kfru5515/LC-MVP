-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > WorldMapUI
-- 강호 지도: M 키(또는 화면의 「지도」 버튼)로 열고 닫는다.
-- ReplicatedStorage.WorldMap 데이터(지역·산·강·사냥터)를 그대로 그리므로, 지역을 추가하면 지도에도 자동으로 나온다.
-- 지도는 한 번만 만들고, 열려 있을 때만 내 위치 표시를 움직인다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- HUD와 같은 무림 테마 색
local C = {
	panel = Color3.fromRGB(28, 21, 19),
	paper = Color3.fromRGB(236, 222, 186),
	edge = Color3.fromRGB(206, 162, 84),
	text = Color3.fromRGB(62, 42, 28),
	textDim = Color3.fromRGB(104, 78, 54),
	header = Color3.fromRGB(166, 146, 116),
	gold = Color3.fromRGB(240, 198, 112),
	btn = Color3.fromRGB(120, 28, 24),
	btnText = Color3.fromRGB(255, 249, 236),
	water = Color3.fromRGB(110, 160, 190),
	road = Color3.fromRGB(196, 168, 120),
	mountain = Color3.fromRGB(130, 120, 104),
	snow = Color3.fromRGB(235, 240, 245),
	desert = Color3.fromRGB(200, 160, 100),
	hunt = Color3.fromRGB(190, 60, 50),
	me = Color3.fromRGB(230, 40, 40),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(o, r)
	make("UICorner", { CornerRadius = r or UDim.new(0, 10) }, o)
end

---------------------------------------------------------------------
-- 창
---------------------------------------------------------------------
local gui = make("ScreenGui", { Name = "WorldMapUI", ResetOnSpawn = false, DisplayOrder = 5, IgnoreGuiInset = false }, playerGui)

local b = WorldMap.bounds
local W, H = b.maxX - b.minX, b.maxZ - b.minZ

local panel = make("Frame", {
	Name = "MapPanel",
	Size = UDim2.new(0, 640, 0, 616 * H / W + 58), -- 지도 칸 = 616 x (616*H/W)
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	Visible = false,
	Active = true,
}, gui)
corner(panel, UDim.new(0, 16))
make("UIStroke", { Color = C.edge, Thickness = 4 }, panel)
local scale = make("UIScale", {}, panel)
local function fit()
	local s = math.min((gui.AbsoluteSize.X - 20) / panel.Size.X.Offset, (gui.AbsoluteSize.Y - 20) / panel.Size.Y.Offset)
	scale.Scale = math.clamp(s, 0.35, 1.2)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

make("TextLabel", {
	Size = UDim2.new(1, -120, 0, 36),
	Position = UDim2.new(0, 16, 0, 8),
	BackgroundTransparency = 1,
	Text = "강호 지도",
	Font = Enum.Font.GothamBold,
	TextSize = 24,
	TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local here = make("TextLabel", {
	Size = UDim2.new(0, 300, 0, 20),
	Position = UDim2.new(1, -360, 0, 16),
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = C.header,
	TextXAlignment = Enum.TextXAlignment.Right,
}, panel)
local closeBtn = make("TextButton", {
	Size = UDim2.new(0, 36, 0, 36),
	Position = UDim2.new(1, -46, 0, 8),
	BackgroundColor3 = C.btn,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = C.btnText,
	AutoButtonColor = true,
}, panel)
corner(closeBtn, UDim.new(0.5, 0))

-- 점령 본거지로 순간이동 (내 문파가 본거지를 가지고 있을 때만 보인다)
local closeMap -- 아래 setOpen이 정해지면 채운다
local hqGoBtn = make("TextButton", {
	Size = UDim2.new(0, 132, 0, 30),
	Position = UDim2.new(0, 150, 0, 11),
	BackgroundColor3 = Color3.fromRGB(120, 34, 28),
	Text = "旗 본거지로 이동",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = Color3.fromRGB(255, 236, 190),
	AutoButtonColor = true,
	Visible = false,
}, panel)
corner(hqGoBtn, UDim.new(0, 8))
make("UIStroke", { Color = C.gold, Thickness = 1.5 }, hqGoBtn)

local map = make("Frame", {
	Name = "Map",
	Size = UDim2.new(1, -24, 1, -58),
	Position = UDim2.new(0, 12, 0, 48),
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, panel)
corner(map, UDim.new(0, 10))
make("UIStroke", { Color = C.edge, Thickness = 2, Transparency = 0.4 }, map)

-- 지도 그림은 모두 canvas 안에 그린다. 확대하면 canvas 크기만 키우고(글자·점 크기는 그대로), 끌어서 옮긴다.
local BASE_W, BASE_H = 616, 616 * H / W
local canvas = make("Frame", {
	Name = "Canvas",
	Size = UDim2.fromOffset(BASE_W, BASE_H),
	BackgroundTransparency = 1,
	ZIndex = 1,
}, map)
local zoomLevel = 1 -- 아래 「확대·이동」에서 바꾼다
local declutter = {} -- { label, priority, mx, my, offsetY } : 확대 배율마다 겹치는 작은 글자를 숨긴다

-- 월드 좌표(x, z) → 지도 안 비율 (북쪽 -Z가 위)
local function toMap(x, z)
	return (x - b.minX) / W, (z - b.minZ) / H
end

local function line(a, bb, thickness, color, z, transparency)
	local ax, ay = toMap(a.X, a.Z)
	local bx, by = toMap(bb.X, bb.Z)
	local mapW, mapH = 616, 616 * H / W -- 기준 크기 (UIScale가 키운다)
	local dx, dy = (bx - ax) * mapW, (by - ay) * mapH
	local len = math.sqrt(dx * dx + dy * dy)
	make("Frame", {
		Size = UDim2.new((len + thickness * 0.5) / BASE_W, 0, 0, thickness), -- 길이는 canvas 비율이라 확대해도 맞는다
		Position = UDim2.new((ax + bx) / 2, 0, (ay + by) / 2, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = math.deg(math.atan2(dy, dx)),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	}, canvas)
end

local function label(text, x, z, size, color, zIndex, offsetY, bold, priority)
	local mx, my = toMap(x, z)
	local t = make("TextLabel", {
		Size = UDim2.new(0, 140, 0, size + 4),
		Position = UDim2.new(mx, 0, my, offsetY or 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Text = text,
		Font = bold and Enum.Font.GothamBold or Enum.Font.GothamBold,
		TextSize = size,
		TextColor3 = color or C.text,
		TextStrokeColor3 = C.paper,
		TextStrokeTransparency = 0.2,
		ZIndex = zIndex or 5,
	}, canvas)
	if priority then
		table.insert(declutter, { t, priority, mx, my, offsetY or 0, size })
	end
	return t
end

local function dot(x, z, size, color, zIndex, round)
	local mx, my = toMap(x, z)
	local f = make("Frame", {
		Size = UDim2.new(0, size, 0, size),
		Position = UDim2.new(mx, 0, my, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = zIndex or 4,
	}, canvas)
	if round ~= false then
		corner(f, UDim.new(0.5, 0))
	end
	make("UIStroke", { Color = C.text, Thickness = 1.5 }, f)
	return f
end

---------------------------------------------------------------------
-- 지도 그리기 (한 번만)
---------------------------------------------------------------------
local pxPerStud = 616 / W

-- 바탕: 실제 지형을 위에서 본 색 지도 (MapRaster). 높이대·지면으로 색을 고르고 북서쪽 빛 음영을 넣은 뒤,
-- 옛 지도처럼 종이색을 살짝 섞는다
local MapRaster = require(ReplicatedStorage:WaitForChild("MapRaster"))

-- 그려 둔 지도 그림 (tools/mapimage/render_map.py → 1024x614 조각 4장, [가로][세로]).
-- 번호가 다 있으면 이 그림을 바탕으로 쓰고 칸 그림·길·강줄기·장성 선은 그리지 않는다 (그림 안에 있다).
-- 번호가 없으면(0) 예전처럼 칸 그림으로 그린다.
local MAP_TILES = {
	{ 0, 0 }, -- 왼쪽 열: 위, 아래
	{ 0, 0 }, -- 오른쪽 열: 위, 아래
}
local USE_IMAGE = MAP_TILES[1][1] ~= 0 and MAP_TILES[1][2] ~= 0 and MAP_TILES[2][1] ~= 0 and MAP_TILES[2][2] ~= 0
if USE_IMAGE then
	for tx = 1, 2 do
		for ty = 1, 2 do
			make("ImageLabel", {
				Name = "MapTile" .. tx .. ty,
				Size = UDim2.fromScale(0.5, 0.5),
				Position = UDim2.fromScale((tx - 1) * 0.5, (ty - 1) * 0.5),
				BackgroundTransparency = 1,
				Image = "rbxassetid://" .. MAP_TILES[tx][ty],
				ScaleType = Enum.ScaleType.Stretch,
				ZIndex = 1,
			}, canvas)
		end
	end
end
local GROUND = {
	G = { Color3.fromRGB(150, 178, 108), Color3.fromRGB(126, 154, 92), Color3.fromRGB(106, 128, 86) }, -- 풀 (낮음·중간·높음)
	D = { Color3.fromRGB(224, 198, 148), Color3.fromRGB(208, 176, 124), Color3.fromRGB(188, 154, 106) }, -- 모래·사암
	R = { Color3.fromRGB(152, 142, 126), Color3.fromRGB(134, 124, 110), Color3.fromRGB(118, 108, 98) }, -- 바위
	S = { Color3.fromRGB(226, 232, 238), Color3.fromRGB(212, 220, 230), Color3.fromRGB(202, 210, 222) }, -- 눈
	C = { Color3.fromRGB(198, 172, 132) }, -- 성·포장길
	W = { Color3.fromRGB(104, 152, 186) }, -- 물
	X = { Color3.fromRGB(196, 178, 140) }, -- 아직 없는 땅 (지형 없음)
}
local PAPER_MIX = 0.18
local function rasterColor(key)
	local set = GROUND[key:sub(1, 1)] or GROUND.G
	local c = set[math.min(tonumber(key:sub(2, 2)) or 1, #set)]
	local shade = tonumber(key:sub(3, 3)) or 2
	local k = shade == 3 and 1.12 or (shade == 1 and 0.76 or 1)
	c = Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k))
	return c:Lerp(C.paper, PAPER_MIX)
end
if not USE_IMAGE then
	local nx, nz = MapRaster.nx, MapRaster.nz
	local colors = {}
	local holder = make("Frame", { Name = "Terrain", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, canvas)
	local grid = {} -- [j][i] = 칸 종류 (산 그림을 놓을 자리 찾기용)
	for n, r in ipairs(MapRaster.rects()) do
		local key = r[5]
		colors[key] = colors[key] or rasterColor(key)
		make("Frame", {
			Position = UDim2.fromScale(r[1] / nx, r[2] / nz),
			Size = UDim2.new(r[3] / nx, 1, r[4] / nz, 1), -- 1px 겹쳐 틈이 안 보이게
			BackgroundColor3 = colors[key],
			BorderSizePixel = 0,
			ZIndex = 1,
		}, holder)
		for j = r[2], r[2] + r[4] - 1 do
			grid[j] = grid[j] or {}
			for i = r[1], r[1] + r[3] - 1 do
				grid[j][i] = key
			end
		end
	end

	-- 옛 지도식 산 그림: 높은 바위산·눈 덮인 땅에 작은 봉우리(▲)를 듬성듬성 그린다
	local rng = Random.new(7)
	local STEP = 5 -- 칸 (약 12px)
	for j = 2, nz - 3, STEP do
		for i = 2, nx - 3, STEP do
			local jj = math.clamp(j + rng:NextInteger(-1, 1), 0, nz - 1)
			local ii = math.clamp(i + rng:NextInteger(-1, 1), 0, nx - 1)
			local key = grid[jj] and grid[jj][ii]
			local g, band = key and key:sub(1, 1), key and tonumber(key:sub(2, 2)) or 1
			if (g == "R" and band >= 2) or g == "S" or (g == "G" and band >= 3) then
				make("TextLabel", {
					Size = UDim2.new(0, 12, 0, 12),
					Position = UDim2.fromScale((ii + 0.5) / nx, (jj + 0.5) / nz),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Text = "▲",
					Font = Enum.Font.GothamBold,
					TextSize = g == "S" and 10 or 11,
					TextColor3 = g == "S" and Color3.fromRGB(140, 152, 170) or Color3.fromRGB(96, 84, 72),
					TextTransparency = 0.35,
					ZIndex = 2,
				}, holder)
			end
		end
	end
end

-- 종이 질감: 가장자리로 갈수록 어두워지는 테두리(비네트)
for _, side in ipairs({
	{ UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), 90 },
	{ UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 1, -40), -90 },
	{ UDim2.new(0, 40, 1, 0), UDim2.new(0, 0, 0, 0), 0 },
	{ UDim2.new(0, 40, 1, 0), UDim2.new(1, -40, 0, 0), 180 },
}) do
	local f = make("Frame", {
		Size = side[1],
		Position = side[2],
		BackgroundColor3 = Color3.fromRGB(90, 62, 36),
		BorderSizePixel = 0,
		ZIndex = 4,
	}, map)
	make("UIGradient", {
		Rotation = side[3],
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	}, f)
end

-- 길 (낙양에서 각 지역까지): 옛 지도처럼 끊어진 흙빛 점선. 여러 길이 같이 지나는 구간은 한 번만 그린다
if not USE_IMAGE then
	local ROAD = Color3.fromRGB(110, 76, 44)
	local seen = {}
	local function key(v)
		return math.floor(v.X / 20 + 0.5) .. "," .. math.floor(v.Z / 20 + 0.5)
	end
	local DASH, GAP = 26, 26 -- 스터드
	for _, r in ipairs(WorldMap.regions) do
		if r.id ~= "luoyang" then
			local pts = { Vector3.zero }
			for _, v in ipairs(r.via or {}) do
				table.insert(pts, v)
			end
			table.insert(pts, r.pos)
			for i = 1, #pts - 1 do
				local a, c = pts[i], pts[i + 1]
				local k1, k2 = key(a), key(c)
				local sk = k1 < k2 and (k1 .. "|" .. k2) or (k2 .. "|" .. k1)
				if not seen[sk] then
					seen[sk] = true
					local d = Vector3.new(c.X - a.X, 0, c.Z - a.Z)
					local len = d.Magnitude
					if len > 1 then
						local u = d / len
						local s0 = 0
						while s0 < len do
							local s1 = math.min(s0 + DASH, len)
							line(a + u * s0, a + u * s1, 2.5, ROAD, 3, 0.15)
							s0 = s1 + GAP
						end
					end
				end
			end
		end
	end
end

-- 강: 지형 물빛 위에 물줄기를 또렷하게 (좁은 강은 칸 그림에서 빠질 수 있어서)
local RIVER = Color3.fromRGB(92, 142, 182)
for _, rv in ipairs(WorldMap.rivers) do
	for i = 1, #rv.points - 1 do
		if not USE_IMAGE then
			line(rv.points[i], rv.points[i + 1], math.max(3, rv.width * pxPerStud), RIVER, 3)
		end
	end
	local mid = rv.points[math.ceil(#rv.points / 2)]
	label(rv.name, mid.X, mid.Z, 12, Color3.fromRGB(34, 74, 120), 6, -10, nil, 1)
end
for _, lk in ipairs(WorldMap.lakes or {}) do
	label(lk.name, lk.at.X, lk.at.Z, 12, Color3.fromRGB(34, 74, 120), 6, 0, nil, 1)
end
for _, sea in ipairs(WorldMap.seas or {}) do
	label(sea.name, sea.at.X, sea.at.Z, 14, Color3.fromRGB(34, 74, 120), 6, 0, nil, 1)
end

-- 만리장성: 짙은 성벽 + 밝은 윗면, 군데군데 망루
local gw = WorldMap.greatWall
if gw then
	local x1 = WorldMap.coastX and WorldMap.coastX(gw.z) or b.maxX
	local prev
	local n = 0
	for x = gw.x0, USE_IMAGE and gw.x0 - 1 or x1, 60 do -- 그림을 쓰면 장성은 그림 안에 있다
		local p = Vector3.new(x, 0, gw.z + math.sin(x / 80) * 12)
		if prev then
			line(prev, p, 4, Color3.fromRGB(96, 70, 48), 3)
			line(prev, p, 1.5, Color3.fromRGB(214, 190, 150), 3)
		end
		n += 1
		if n % 4 == 0 then
			local mx, my = toMap(p.X, p.Z)
			make("Frame", {
				Size = UDim2.new(0, 6, 0, 6),
				Position = UDim2.new(mx, 0, my, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(96, 70, 48),
				BorderSizePixel = 0,
				ZIndex = 3,
			}, canvas)
		end
		prev = p
	end
	label(gw.label, -300, gw.z, 12, Color3.fromRGB(96, 64, 40), 6, 12, nil, 1)
end

-- 진마관: 서역 사막을 막는 성벽 + 성문 표시 (그림 지도에는 없어서 늘 그린다)
do
	local wg = WorldMap.westGate
	if wg then
	local a, c = Vector3.new(wg.x, 0, wg.z0), Vector3.new(wg.x, 0, wg.z1)
	line(a, c, 4, Color3.fromRGB(96, 70, 48), 4)
	line(a, c, 1.5, Color3.fromRGB(214, 190, 150), 4)
	local mx, my = toMap(wg.x, wg.gateZ)
	make("Frame", {
		Size = UDim2.new(0, 8, 0, 8),
		Position = UDim2.new(mx, 0, my, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(150, 34, 30),
		BorderSizePixel = 0,
		ZIndex = 5,
	}, canvas)
	label(wg.label, wg.x - 60, wg.gateZ - 30, 11, Color3.fromRGB(150, 40, 30), 6, 12, nil, 2)
	end
end

-- 도시·관문
for _, t in ipairs(WorldMap.towns or {}) do
	local mx, my = toMap(t.at.X, t.at.Z)
	local f = make("Frame", {
		Size = UDim2.new(0, 9, 0, 9),
		Position = UDim2.new(mx, 0, my, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 45,
		BackgroundColor3 = Color3.fromRGB(226, 206, 160),
		BorderSizePixel = 0,
		ZIndex = 5,
	}, canvas)
	make("UIStroke", { Color = C.text, Thickness = 1.5 }, f)
	label(t.name, t.at.X, t.at.Z, 11, C.text, 6, 12, nil, 2)
end

-- 산 이름 (산 모양은 지형 음영으로 보인다)
for _, r in ipairs(WorldMap.regions) do
	local m = r.mountain
	if m and m.label then
		label(m.label, m.at.X, m.at.Z, 11, Color3.fromRGB(70, 56, 44), 6, 0, nil, 1)
	end
end

-- 나침반 (오른쪽 위)
do
	local rose = make("Frame", {
		Size = UDim2.new(0, 46, 0, 46),
		Position = UDim2.new(1, -30, 0, 30),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(240, 228, 196),
		BackgroundTransparency = 0.15,
		ZIndex = 8,
	}, map)
	corner(rose, UDim.new(0.5, 0))
	make("UIStroke", { Color = Color3.fromRGB(96, 70, 48), Thickness = 2 }, rose)
	make("Frame", { Size = UDim2.new(0, 2, 0.8, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(96, 70, 48), BorderSizePixel = 0, ZIndex = 8 }, rose)
	make("Frame", { Size = UDim2.new(0.8, 0, 0, 2), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(96, 70, 48), BorderSizePixel = 0, ZIndex = 8 }, rose)
	make("TextLabel", {
		Size = UDim2.new(0, 20, 0, 18),
		Position = UDim2.new(0.5, 0, 0, -4),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Text = "北",
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		TextColor3 = Color3.fromRGB(150, 30, 24),
		TextStrokeColor3 = Color3.fromRGB(240, 228, 196),
		TextStrokeTransparency = 0,
		ZIndex = 9,
	}, rose)
end

-- 사냥터
for _, r in ipairs(WorldMap.regions) do
	for _, h in ipairs(r.hunt or {}) do
		local mx, my = toMap(h.at.X, h.at.Z)
		make("TextLabel", {
			Size = UDim2.new(0, 16, 0, 16),
			Position = UDim2.new(mx, 0, my, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Text = "⚔",
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = C.hunt,
			TextTransparency = 0.25,
			ZIndex = 4,
		}, canvas)
	end
end

-- 지역 (낙양·문파·세가·오악)
for _, r in ipairs(WorldMap.regions) do
	local p = r.pos
	if r.kind == "town" then
		p = WorldConfig.townBounds and WorldConfig.townBounds.center or p -- 성벽 가운데
		local d = math.max(14, (WorldConfig.townRadius or 50) * 2 * pxPerStud)
		local f = dot(p.X, p.Z, d, C.gold, 6, false)
		corner(f, UDim.new(0, 3))
		label("城", p.X, p.Z, 12, C.btnText, 7, 0, true)
		label(r.name .. "성", p.X, p.Z, 16, C.gold, 7, -d / 2 - 11, true, 3)
	else
		local col = r.color or (r.kind == "mountain" and C.mountain or C.text)
		dot(p.X, p.Z, r.kind == "clan" and 12 or 11, col, 6, r.kind ~= "clan")
		label(r.name, p.X, p.Z, 13, C.text, 7, -14, true, 3)
		if r.level then
			label(r.level, p.X, p.Z, 10, C.textDim, 7, 13, nil, 3)
		end
	end
end

-- 오늘의 수련장 (ReplicatedStorage.Growth): 지역 이름 위에 「★ 오늘의 수련장」. 자정(한국 시각)에 바뀐다
do
	local Growth = require(ReplicatedStorage:WaitForChild("Growth"))
	local tags = {}
	local function refreshDaily()
		for _, t in ipairs(tags) do
			t:Destroy()
		end
		table.clear(tags)
		for _, r in ipairs(Growth.dailyRegions()) do
			table.insert(tags, label("★ 오늘의 수련장", r.pos.X, r.pos.Z, 11, Color3.fromRGB(240, 120, 70), 8, -28, true))
		end
	end
	refreshDaily()
	task.spawn(function()
		local day = Growth.dayIndex()
		while true do
			task.wait(60)
			if Growth.dayIndex() ~= day then
				day = Growth.dayIndex()
				refreshDaily()
			end
		end
	end)
end

-- 본거지 주인 표시: 문파 이름 아래 "旗 [문파]" (문파 색). 주인이 바뀌면 바로 고친다
local ownerTags = {}
local function refreshOwners()
	local st = ReplicatedStorage:FindFirstChild("HqState")
	local myClan = player:GetAttribute("Clan")
	local mine = false
	for id, t in pairs(ownerTags) do
		local owner = st and st:GetAttribute(id .. "_owner") or ""
		local color = st and st:GetAttribute(id .. "_color")
		t.Text = owner ~= "" and ("旗 [" .. owner .. "]") or ""
		t.TextColor3 = typeof(color) == "Color3" and color or C.text
		if owner ~= "" and owner == myClan then
			mine = true
		end
	end
	hqGoBtn.Visible = mine
end
for _, r in ipairs(WorldMap.regions) do
	if r.hq then
		local t = label("", r.pos.X, r.pos.Z, 11, C.text, 8, r.level and 26 or 13, true)
		t.AutoLocalize = false
		t:SetAttribute("TrSkip", true) -- 플레이어가 지은 문파 이름
		ownerTags[r.id] = t
	end
end
task.spawn(function()
	local st = ReplicatedStorage:WaitForChild("HqState", 60)
	if st then
		st.AttributeChanged:Connect(refreshOwners)
	end
	player:GetAttributeChangedSignal("Clan"):Connect(refreshOwners)
	refreshOwners()
end)
hqGoBtn.MouseButton1Click:Connect(function()
	local r = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("TeleportOpenRequest")
	if r then
		r:FireServer()
	end
	if closeMap then
		closeMap() -- 지도는 닫는다 (열린 채로 두면 순간이동 목록 창과 겹친다)
	end
end)

-- 범례
local legend = make("TextLabel", {
	Size = UDim2.new(0, 400, 0, 18),
	Position = UDim2.new(0, 8, 1, -22),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.2,
	Text = "● 문파  ■ 세가  ◆ 도시·관문  ⚔ 사냥터  ▲(빨강) 나  ❗ 의뢰  凶 보스",
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	TextColor3 = C.textDim,
	ZIndex = 9,
}, map)
corner(legend, UDim.new(0, 6))

-- 내 위치 (바라보는 방향으로 돌아가는 화살표)
local me = make("TextLabel", {
	Size = UDim2.new(0, 22, 0, 22),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Text = "▲",
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = C.me,
	TextStrokeColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0,
	ZIndex = 10,
	Visible = false,
}, canvas)

-- 의뢰 목적지 (QuestUI가 LocalPlayer 속성 QuestTarget으로 알려 준다)
local questMark = make("TextLabel", {
	Size = UDim2.new(0, 26, 0, 26),
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Text = "❗",
	Font = Enum.Font.GothamBlack,
	TextSize = 22,
	TextColor3 = Color3.fromRGB(255, 210, 60),
	TextStrokeColor3 = Color3.fromRGB(60, 30, 0),
	TextStrokeTransparency = 0,
	ZIndex = 11,
	Visible = false,
}, canvas)

-- 필드 보스 위치 (MonsterSpawner가 ReplicatedStorage 속성 BossPos로 알려 준다)
local bossMark = make("TextLabel", {
	Size = UDim2.new(0, 30, 0, 30),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Text = "凶",
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	TextColor3 = Color3.fromRGB(255, 90, 60),
	TextStrokeColor3 = Color3.fromRGB(40, 0, 0),
	TextStrokeTransparency = 0,
	ZIndex = 11,
	Visible = false,
}, canvas)

-- 토벌 보스 천마 (MonsterSpawner: RaidPos / RaidAlive / RaidNextAt). 살아 있으면 붉게, 쓰러졌으면 회색과 남은 시간
local raidMark = make("TextLabel", {
	Size = UDim2.new(0, 60, 0, 34),
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Text = "天魔",
	Font = Enum.Font.GothamBlack,
	TextSize = 18,
	TextColor3 = Color3.fromRGB(255, 50, 50),
	TextStrokeColor3 = Color3.fromRGB(30, 0, 0),
	TextStrokeTransparency = 0,
	ZIndex = 11,
	Visible = false,
}, canvas)

-- 지역 보스 (MonsterSpawner: RB_<id>_Pos / _Alive / _Next). 살아 있으면 주황 "凶 이름", 쓰러졌으면 회색과 남은 시간
local regionBossMarks = {}
do
	local MonsterData = require(game:GetService("ReplicatedStorage"):WaitForChild("MonsterData"))
	for id, d in pairs(MonsterData) do
		if type(d) == "table" and d.regionBoss and not d.hideMark then
			regionBossMarks[id] = {
				name = d.name,
				label = make("TextLabel", {
					Size = UDim2.new(0, 110, 0, 34),
					AnchorPoint = Vector2.new(0.5, 1),
					BackgroundTransparency = 1,
					Text = "凶 " .. d.name,
					Font = Enum.Font.GothamBlack,
					TextSize = 11, -- 13이면 긴 이름(장강수로채주 철갑룡)이 옆 문파·세가 이름을 덮었다
					TextColor3 = Color3.fromRGB(255, 140, 60),
					TextStrokeColor3 = Color3.fromRGB(40, 10, 0),
					TextStrokeTransparency = 0,
					ZIndex = 11,
					Visible = false,
				}, canvas),
			}
		end
	end
end

---------------------------------------------------------------------
-- 확대·이동: 마우스 휠 / 두 손가락 벌리기 / +·- 버튼으로 1~3배, 끌어서 옮긴다. ◎은 내 위치로.
-- 확대하면 canvas 크기만 커지고 글자·표시 크기는 그대로라, 가까이 볼수록 겹치던 작은 이름들이 하나씩 드러난다.
---------------------------------------------------------------------
local mapPos -- 아래 「열기 / 닫기」에서 정한다 (◎ 버튼이 쓴다)
local ZOOM_MIN, ZOOM_MAX = 1, 3 -- 3배를 넘으면 지형 칸(16스터드)이 너무 각져 보인다
local panX, panY = 0, 0 -- canvas 왼쪽 위 (map 안, 기준 px)
local TextService = game:GetService("TextService")

-- 겹침 정리: 배율마다, 중요한 이름(지역 3 > 도시 2 > 산·강 1)부터 놓고 이미 놓인 글자와 겹치면 숨긴다
local LEVELS = { 1, 1.5, 2, 3, 4 }
local shownAt = {} -- [label] = { [levelIndex] = true }
do
	for _, d in ipairs(declutter) do
		local tb = TextService:GetTextSize(d[1].Text, d[6], d[1].Font, Vector2.new(400, 100))
		d.w, d.h = tb.X + 4, tb.Y + 2
	end
	table.sort(declutter, function(a, c)
		return a[2] > c[2]
	end)
	for li, z in ipairs(LEVELS) do
		local placed = {}
		for _, d in ipairs(declutter) do
			local cx, cy = d[3] * BASE_W * z, d[4] * BASE_H * z + d[5]
			local x0, y0, x1, y1 = cx - d.w / 2, cy - d.h / 2, cx + d.w / 2, cy + d.h / 2
			local hit = false
			if d[2] < 3 then
				for _, q in ipairs(placed) do
					if x0 < q[3] and x1 > q[1] and y0 < q[4] and y1 > q[2] then
						hit = true
						break
					end
				end
			end
			if not hit then
				table.insert(placed, { x0, y0, x1, y1 })
				shownAt[d[1]] = shownAt[d[1]] or {}
				shownAt[d[1]][li] = true
			end
		end
	end
end
local function applyDeclutter()
	local li = 1
	for i, z in ipairs(LEVELS) do
		if zoomLevel >= z - 1e-3 then
			li = i
		end
	end
	for lbl, set in pairs(shownAt) do
		lbl.Visible = set[li] == true
	end
	for _, d in ipairs(declutter) do
		if not shownAt[d[1]] then
			d[1].Visible = false
		end
	end
end

local function applyView()
	local cw, ch = BASE_W * zoomLevel, BASE_H * zoomLevel
	panX = math.clamp(panX, BASE_W - cw, 0)
	panY = math.clamp(panY, BASE_H - ch, 0)
	canvas.Size = UDim2.fromOffset(cw, ch)
	canvas.Position = UDim2.fromOffset(panX, panY)
	applyDeclutter()
end

-- (fx, fy) 지도 안 기준 px 지점을 그대로 둔 채 배율을 바꾼다
local function zoomAt(newZoom, fx, fy)
	newZoom = math.clamp(newZoom, ZOOM_MIN, ZOOM_MAX)
	local u = (fx - panX) / (BASE_W * zoomLevel)
	local v = (fy - panY) / (BASE_H * zoomLevel)
	zoomLevel = newZoom
	panX = fx - u * BASE_W * zoomLevel
	panY = fy - v * BASE_H * zoomLevel
	applyView()
end

local function centerOn(world)
	local mx, my = toMap(world.X, world.Z)
	panX = BASE_W / 2 - mx * BASE_W * zoomLevel
	panY = BASE_H / 2 - my * BASE_H * zoomLevel
	applyView()
end

-- 화면 좌표 → 지도 안 기준 px (창 전체에 걸린 UIScale를 되돌린다)
local function toLocal(screen)
	local s = scale.Scale
	return (screen.X - map.AbsolutePosition.X) / s, (screen.Y - map.AbsolutePosition.Y) / s
end

-- 버튼 (오른쪽 아래)
local function zoomButton(text, y, onClick)
	local btn = make("TextButton", {
		Size = UDim2.fromOffset(30, 30),
		Position = UDim2.new(1, -40, 0.5, y), -- 오른쪽 가운데 (바다 쪽이라 지명을 덜 가린다)
		BackgroundColor3 = Color3.fromRGB(240, 228, 196),
		BackgroundTransparency = 0.1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		TextColor3 = Color3.fromRGB(96, 70, 48),
		AutoButtonColor = true,
		ZIndex = 12,
	}, map)
	corner(btn, UDim.new(0, 6))
	make("UIStroke", { Color = Color3.fromRGB(96, 70, 48), Thickness = 1.5 }, btn)
	btn.Activated:Connect(onClick)
	return btn
end
zoomButton("+", -52, function()
	zoomAt(zoomLevel * 1.5, BASE_W / 2, BASE_H / 2)
end)
zoomButton("-", -18, function()
	zoomAt(zoomLevel / 1.5, BASE_W / 2, BASE_H / 2)
end)
zoomButton("◎", 16, function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		if zoomLevel < 2 then
			zoomLevel = 2
		end
		centerOn(mapPos(root.Position))
	end
end)

-- 끌기 (마우스 왼쪽 / 한 손가락)
do
	local dragging, lastPos = nil, nil
	local touches = {}
	map.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if input.UserInputType == Enum.UserInputType.Touch then
				touches[input] = true
			end
			dragging, lastPos = input, input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not panel.Visible or not dragging then
			return
		end
		local moveOk = (dragging.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
			or (input == dragging)
		if moveOk then
			local n = 0
			for _ in pairs(touches) do
				n += 1
			end
			if n <= 1 then
				local d = input.Position - lastPos
				panX += d.X / scale.Scale
				panY += d.Y / scale.Scale
				applyView()
			end
			lastPos = input.Position
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		touches[input] = nil
		if input == dragging or (dragging and dragging.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = nil
		end
	end)
	-- 마우스 휠: 커서 자리를 중심으로
	map.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local fx, fy = toLocal(input.Position)
			zoomAt(zoomLevel * (input.Position.Z > 0 and 1.25 or 0.8), fx, fy)
		end
	end)
	-- 두 손가락 벌리기 (폰)
	local pinchStart = nil
	UserInputService.TouchPinch:Connect(function(positions, pinchScale, _, state)
		if not panel.Visible then
			return
		end
		if state == Enum.UserInputState.Begin then
			pinchStart = zoomLevel
		elseif pinchStart and positions[1] and positions[2] then
			local mid = (positions[1] + positions[2]) / 2
			local fx, fy = toLocal(mid)
			if fx >= 0 and fy >= 0 and fx <= BASE_W and fy <= BASE_H then
				zoomAt(pinchStart * pinchScale, fx, fy)
			end
		end
	end)
end
applyView()
-- 다른 스크립트(시험·튜토리얼)에서 배율을 정할 수 있게: MapZoom:Fire(배율)
do
	local ev = Instance.new("BindableEvent")
	ev.Name = "MapZoom"
	ev.Parent = script
	ev.Event:Connect(function(z)
		if type(z) == "number" then
			zoomAt(z, BASE_W / 2, BASE_H / 2)
		end
	end)
end

---------------------------------------------------------------------
-- 열기 / 닫기
---------------------------------------------------------------------
-- 지도에 쓸 내 위치: 본거지 대전 안이면 바깥 정문 자리 (대전은 맵 밖 먼 곳에 따로 있다)
function mapPos(p)
	-- 던전 안: 바깥 굴 입구 자리
	local dg = player:GetAttribute("InDungeon")
	local dgGate = dg and ReplicatedStorage:GetAttribute("DG_" .. dg .. "_Gate")
	if typeof(dgGate) == "Vector3" then
		return dgGate
	end
	local hq = player:GetAttribute("InHq")
	local st = hq and ReplicatedStorage:FindFirstChild("HqState")
	local gate = st and st:GetAttribute(hq .. "_gate")
	return typeof(gate) == "Vector3" and gate or p
end

local function nearestRegionName(pos)
	-- 본거지 대전 안 (대전은 맵 바깥 먼 곳에 따로 있어서 가장 가까운 지역으로 찾으면 엉뚱한 이름이 나온다)
	local dg = player:GetAttribute("InDungeon")
	if dg then
		return ReplicatedStorage:GetAttribute("DG_" .. dg .. "_Name") or "던전"
	end
	local hq = player:GetAttribute("InHq")
	if hq and WorldMap.byId[hq] then
		return WorldMap.byId[hq].name .. " 대전"
	end
	if WorldConfig.isInTown(pos) then
		return "낙양성"
	end
	local best, bd = nil, math.huge
	for _, r in ipairs(WorldMap.regions) do
		local d = (Vector3.new(pos.X, 0, pos.Z) - r.pos).Magnitude
		if d < bd then
			best, bd = r, d
		end
	end
	if best and best.id ~= "luoyang" then
		return best.name .. " 부근"
	end
	return "낙양 성 밖"
end

local conn = nil
local function update()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		me.Visible = false
		here.Text = ""
		return
	end
	local p = mapPos(root.Position)
	local mx, my = toMap(math.clamp(p.X, b.minX, b.maxX), math.clamp(p.Z, b.minZ, b.maxZ))
	me.Position = UDim2.new(mx, 0, my, 0)
	local look = root.CFrame.LookVector
	me.Rotation = math.deg(math.atan2(look.X, -look.Z))
	me.Visible = true

	local qt = player:GetAttribute("QuestTarget")
	if typeof(qt) == "Vector3" then
		local qx, qy = toMap(math.clamp(qt.X, b.minX, b.maxX), math.clamp(qt.Z, b.minZ, b.maxZ))
		questMark.Position = UDim2.new(qx, 0, qy, -2)
		questMark.Visible = true
	else
		questMark.Visible = false
	end

	local bp = game:GetService("ReplicatedStorage"):GetAttribute("BossPos")
	if typeof(bp) == "Vector3" then
		local bx, by = toMap(math.clamp(bp.X, b.minX, b.maxX), math.clamp(bp.Z, b.minZ, b.maxZ))
		bossMark.Position = UDim2.new(bx, 0, by, 0)
		bossMark.Visible = true
	else
		bossMark.Visible = false
	end

	local RS = game:GetService("ReplicatedStorage")
	local rp = RS:GetAttribute("RaidPos")
	if typeof(rp) == "Vector3" then
		local rx, ry = toMap(math.clamp(rp.X, b.minX, b.maxX), math.clamp(rp.Z, b.minZ, b.maxZ))
		raidMark.Position = UDim2.new(rx, 0, ry, -6)
		raidMark.Visible = true
		if RS:GetAttribute("RaidAlive") then
			raidMark.Text = "天魔"
			raidMark.TextColor3 = Color3.fromRGB(255, 50, 50)
		else
			local left = math.max(0, (RS:GetAttribute("RaidNextAt") or 0) - workspace:GetServerTimeNow())
			raidMark.Text = string.format("天魔\n%d분 뒤", math.ceil(left / 60))
			raidMark.TextColor3 = Color3.fromRGB(160, 150, 150)
		end
	else
		raidMark.Visible = false
	end

	for id, mk in pairs(regionBossMarks) do
		local p = RS:GetAttribute("RB_" .. id .. "_Pos")
		if typeof(p) == "Vector3" then
			local x, y = toMap(math.clamp(p.X, b.minX, b.maxX), math.clamp(p.Z, b.minZ, b.maxZ))
			-- 지도 위쪽 끝에 붙은 자리(혈운동천 입구 z -860 등)는 글자를 점 아래로 내린다: 위로 올리면 지도 테두리 밖으로 잘려 안 보였다
			local nearTop = y < 0.06
			mk.label.AnchorPoint = Vector2.new(0.5, nearTop and 0 or 1)
			mk.label.Position = UDim2.new(x, 0, y, nearTop and 4 or -4)
			mk.label.Visible = true
			if RS:GetAttribute("RB_" .. id .. "_Alive") then
				mk.label.Text = "凶 " .. mk.name
				mk.label.TextColor3 = Color3.fromRGB(255, 140, 60)
			else
				local left = math.max(0, (RS:GetAttribute("RB_" .. id .. "_Next") or 0) - workspace:GetServerTimeNow())
				mk.label.Text = string.format("凶 %s\n%d분 뒤", mk.name, math.ceil(left / 60))
				mk.label.TextColor3 = Color3.fromRGB(160, 150, 150)
			end
		else
			mk.label.Visible = false
		end
	end
end

local function setOpen(open)
	if panel.Visible == open then
		return
	end
	panel.Visible = open
	Sfx.play2D(open and "page" or "click")
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if open then
		fit()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		here.Text = root and ("현재 위치: " .. nearestRegionName(root.Position)) or ""
		if root and zoomLevel > 1 then
			centerOn(mapPos(root.Position)) -- 확대해 둔 채 다시 열면 내 주변부터
		end
		update()
		local acc = 0
		conn = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 0.1 then
				acc = 0
				update()
			end
		end)
	end
end

local function toggle()
	setOpen(not panel.Visible)
end
closeMap = function()
	setOpen(false)
end
closeBtn.MouseButton1Click:Connect(function()
	setOpen(false)
end)

-- HUD 하단 바의 「지도 (M)」 버튼이 이 신호를 보낸다 (모바일용)
local toggleEvent = Instance.new("BindableEvent")
toggleEvent.Name = "ToggleMap"
toggleEvent.Parent = script
toggleEvent.Event:Connect(toggle)

-- M 키: HUD의 I/C/K와 같은 방식 (ContextActionService, 높은 우선순위, 글자 입력 중에는 무시됨)
game:GetService("ContextActionService"):BindActionAtPriority("LC_MapKey", function(_, state)
	if state == Enum.UserInputState.Begin then
		toggle()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.M)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Escape and panel.Visible and not UserInputService:GetFocusedTextBox() then
		setOpen(false)
	end
end)

---------------------------------------------------------------------
-- 미니맵 (왼쪽 위): 강호 지도를 크게 확대해 내 주변만 보여 준다. 누르면 큰 지도가 열린다.
-- 지도 그림은 위에서 만든 map을 그대로 복제해 쓰고(글자는 숨김), 내 위치를 따라 옮긴다.
---------------------------------------------------------------------
do
	local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile
	local MINI = isMobile and 120 or 168
	local ZOOM = 2.6 -- 큰 지도 기준(616px) 대비 확대
	local BASE_W, BASE_H = 616, 616 * H / W

	-- 캐릭터 창(GameUI) 아래에 깔리도록 낮은 DisplayOrder의 별도 화면
	local miniGui = make("ScreenGui", { Name = "MiniMapUI", ResetOnSpawn = false, DisplayOrder = 1 }, playerGui)
	local frame = make("Frame", {
		Name = "MiniMap",
		Size = UDim2.fromOffset(MINI, MINI),
		Position = UDim2.new(0, 10, 0, 10),
		BackgroundColor3 = C.paper,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, miniGui)
	corner(frame, UDim.new(0, 8))
	make("UIStroke", { Color = C.edge, Thickness = 3 }, frame)

	local inner = canvas:Clone()
	inner.Name = "MiniMapContent"
	inner.ClipsDescendants = false
	inner.AnchorPoint = Vector2.zero
	inner.BackgroundColor3 = C.paper
	inner.BackgroundTransparency = 0
	inner.Size = UDim2.fromOffset(BASE_W * ZOOM, BASE_H * ZOOM) -- 길·강은 canvas 비율로 그려서 크기만 키우면 된다
	for _, d in ipairs(inner:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			d.Visible = false -- 지역 이름 등 글자는 확대하면 너무 커서 숨긴다
		elseif d:IsA("UIStroke") or d:IsA("UICorner") then
			if d.Parent == inner then
				d:Destroy()
			end
		end
	end
	inner.Parent = frame

	-- 가운데 내 화살표 (카메라가 보는 쪽)
	local arrow = make("TextLabel", {
		Size = UDim2.fromOffset(20, 20),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Text = "▲",
		Font = Enum.Font.GothamBold, -- (GothamBlack에는 ▲ 글자가 없다)
		TextSize = 18,
		TextColor3 = C.me,
		TextStrokeColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.2,
		ZIndex = 20,
	}, frame)
	local function mark(text, color)
		return make("TextLabel", {
			Size = UDim2.fromOffset(18, 18),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Text = text,
			Font = Enum.Font.GothamBlack,
			TextSize = 15,
			TextColor3 = color,
			TextStrokeColor3 = Color3.fromRGB(40, 20, 0),
			TextStrokeTransparency = 0,
			ZIndex = 21,
			Visible = false,
		}, frame)
	end
	local qMark = mark("!", Color3.fromRGB(255, 210, 60))
	local bMark = mark("凶", Color3.fromRGB(255, 90, 60))

	-- 아래 지역 이름
	local caption = make("TextLabel", {
		Size = UDim2.fromOffset(MINI, 18),
		Position = UDim2.new(0, 10, 0, 10 + MINI + 2),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.25,
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.gold,
	}, miniGui)
	corner(caption, UDim.new(0, 5))

	-- 누르면 큰 지도
	local click = make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 30,
	}, frame)
	click.Activated:Connect(toggle)

	local function place(markLabel, world, mx, my)
		if typeof(world) ~= "Vector3" then
			markLabel.Visible = false
			return
		end
		local tx, ty = toMap(world.X, world.Z)
		local px = MINI / 2 + (tx - mx) * BASE_W * ZOOM
		local py = MINI / 2 + (ty - my) * BASE_H * ZOOM
		-- 미니맵 밖이면 가장자리에 붙여 방향만 알려 준다
		markLabel.Position = UDim2.fromOffset(math.clamp(px, 9, MINI - 9), math.clamp(py, 9, MINI - 9))
		markLabel.Visible = true
	end

	local acc, lastRegion = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.08 then
			return
		end
		acc = 0
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		miniGui.Enabled = root ~= nil and hum ~= nil and hum.Health > 0 and not player:GetAttribute("PanelLeft") -- 캐릭터 창(왼쪽 위)이 열리면 숨김
		if not root then
			return
		end
		local p = mapPos(root.Position)
		local mx, my = toMap(p.X, p.Z)
		inner.Position = UDim2.fromOffset(MINI / 2 - mx * BASE_W * ZOOM, MINI / 2 - my * BASE_H * ZOOM)
		local cam = workspace.CurrentCamera
		local look = cam and cam.CFrame.LookVector or root.CFrame.LookVector
		arrow.Rotation = math.deg(math.atan2(look.X, -look.Z))
		place(qMark, player:GetAttribute("QuestTarget"), mx, my)
		place(bMark, ReplicatedStorage:GetAttribute("BossPos"), mx, my)
		if os.clock() - lastRegion > 1 then
			lastRegion = os.clock()
			caption.Text = nearestRegionName(p)
		end
	end)
end
