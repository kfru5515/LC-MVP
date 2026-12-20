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
		Size = UDim2.new(0, len + thickness * 0.5, 0, thickness),
		Position = UDim2.new((ax + bx) / 2, 0, (ay + by) / 2, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = math.deg(math.atan2(dy, dx)),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	}, map)
end

local function label(text, x, z, size, color, zIndex, offsetY, bold)
	local mx, my = toMap(x, z)
	return make("TextLabel", {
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
	}, map)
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
	}, map)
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

-- 길 (낙양에서 각 지역까지)
for _, r in ipairs(WorldMap.regions) do
	if r.id ~= "luoyang" then
		local pts = { Vector3.zero }
		for _, v in ipairs(r.via or {}) do
			table.insert(pts, v)
		end
		table.insert(pts, r.pos)
		for i = 1, #pts - 1 do
			line(pts[i], pts[i + 1], 2, C.road, 1, 0.1)
		end
	end
end

-- 강 / 호수
for _, rv in ipairs(WorldMap.rivers) do
	for i = 1, #rv.points - 1 do
		line(rv.points[i], rv.points[i + 1], math.max(3, rv.width * pxPerStud), C.water, 2)
	end
	local mid = rv.points[math.ceil(#rv.points / 2)]
	label(rv.name, mid.X, mid.Z, 12, Color3.fromRGB(60, 100, 140), 3, -10)
end
for _, lk in ipairs(WorldMap.lakes or {}) do
	local mx, my = toMap(lk.at.X, lk.at.Z)
	local d = lk.radius * 2 * pxPerStud
	local f = make("Frame", {
		Size = UDim2.new(0, d, 0, d),
		Position = UDim2.new(mx, 0, my, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.water,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, map)
	corner(f, UDim.new(0.5, 0))
	label(lk.name, lk.at.X, lk.at.Z, 12, Color3.fromRGB(40, 80, 120), 3)
end

-- 바다 (해안선 동쪽): 띠를 쌓아 칠한다
if WorldMap.coastX then
	for z = b.minZ, b.maxZ, 20 do
		local cx = WorldMap.coastX(z + 10)
		if cx < b.maxX then
			local x0, y0 = toMap(cx, z)
			local x1, y1 = toMap(b.maxX, z + 20)
			make("Frame", {
				Size = UDim2.new(x1 - x0, 0, y1 - y0, 1),
				Position = UDim2.new(x0, 0, y0, 0),
				BackgroundColor3 = C.water,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, map)
		end
	end
	for _, s in ipairs(WorldMap.seas or {}) do
		label(s.name, s.at.X, s.at.Z, 13, Color3.fromRGB(40, 80, 120), 3)
	end
end

-- 만리장성
local gw = WorldMap.greatWall
if gw then
	local x1 = WorldMap.coastX and WorldMap.coastX(gw.z) or b.maxX
	local prev
	for x = gw.x0, x1, 60 do
		local p = Vector3.new(x, 0, gw.z + math.sin(x / 80) * 12)
		if prev then
			line(prev, p, 3, Color3.fromRGB(120, 96, 70), 3)
		end
		prev = p
	end
	label(gw.label, -300, gw.z, 12, Color3.fromRGB(110, 80, 56), 4, 12)
end

-- 도시·관문
for _, t in ipairs(WorldMap.towns or {}) do
	local mx, my = toMap(t.at.X, t.at.Z)
	local f = make("Frame", {
		Size = UDim2.new(0, 9, 0, 9),
		Position = UDim2.new(mx, 0, my, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(150, 130, 100),
		BorderSizePixel = 0,
		ZIndex = 4,
	}, map)
	make("UIStroke", { Color = C.text, Thickness = 1.5 }, f)
	label(t.name, t.at.X, t.at.Z, 11, C.textDim, 5, 11)
end

-- 산
for _, r in ipairs(WorldMap.regions) do
	local m = r.mountain
	if m then
		local mx, my = toMap(m.at.X, m.at.Z)
		local size = math.clamp(m.radius * 2 * pxPerStud, 26, 60)
		local col = m.snow and C.snow or (m.desert and C.desert or C.mountain)
		make("TextLabel", {
			Size = UDim2.new(0, size, 0, size),
			Position = UDim2.new(mx, 0, my, 0),
			AnchorPoint = Vector2.new(0.5, 0.6),
			BackgroundTransparency = 1,
			Text = "▲",
			Font = Enum.Font.GothamBold,
			TextScaled = true,
			TextColor3 = col,
			TextStrokeColor3 = C.mountain,
			TextStrokeTransparency = m.snow and 0 or 0.6,
			ZIndex = 3,
		}, map)
		if m.label then
			label(m.label, m.at.X, m.at.Z, 11, C.textDim, 3, size * 0.45)
		end
	end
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
		}, map)
	end
end

-- 지역 (낙양·문파·세가·오악)
for _, r in ipairs(WorldMap.regions) do
	local p = r.pos
	if r.kind == "town" then
		local d = math.max(14, (WorldConfig.townRadius or 50) * 2 * pxPerStud)
		local f = dot(p.X, p.Z, d, C.gold, 6, false)
		corner(f, UDim.new(0, 3))
		label("城", p.X, p.Z, 12, C.btnText, 7, 0, true)
		label(r.name .. "성", p.X, p.Z, 16, C.gold, 7, -d / 2 - 11, true)
	else
		local col = r.color or (r.kind == "mountain" and C.mountain or C.text)
		dot(p.X, p.Z, r.kind == "clan" and 12 or 11, col, 6, r.kind ~= "clan")
		label(r.name, p.X, p.Z, 13, C.text, 7, -14, true)
		if r.level then
			label(r.level, p.X, p.Z, 10, C.textDim, 7, 13)
		end
	end
end

-- 범례
local legend = make("TextLabel", {
	Size = UDim2.new(0, 310, 0, 18),
	Position = UDim2.new(0, 8, 1, -22),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.2,
	Text = "● 문파  ■ 세가  ▲ 산  ⚔ 사냥터  ▲(빨강) 나  ❗ 의뢰",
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
}, map)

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
}, map)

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
}, map)

---------------------------------------------------------------------
-- 열기 / 닫기
---------------------------------------------------------------------
local function nearestRegionName(pos)
	if WorldConfig.isInSafeZone(pos) then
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
	local p = root.Position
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
	local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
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

	local inner = map:Clone()
	inner.Name = "MiniMapContent"
	inner.ClipsDescendants = false
	inner.AnchorPoint = Vector2.zero
	inner.Size = UDim2.fromOffset(BASE_W, BASE_H)
	for _, d in ipairs(inner:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			d.Visible = false -- 지역 이름 등 글자는 확대하면 너무 커서 숨긴다
		elseif d:IsA("UIStroke") or d:IsA("UICorner") then
			if d.Parent == inner then
				d:Destroy()
			end
		end
	end
	make("UIScale", { Scale = ZOOM }, inner)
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
		local p = root.Position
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
