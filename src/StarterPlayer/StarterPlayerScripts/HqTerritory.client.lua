-- 본거지 점령의 클라이언트 쪽 표시
--   1) 영토 표시: 점령된 본거지 근처(본거지·그 사냥터 260 이내)에 들어가면 미니맵 아래에 띠가 뜬다.
--      내 문파 영토면 "旗 [문파] 영토 — 경험치·금전 +10%" (서버 GameServer.inOwnedLand와 같은 판정)
--   2) 점령 배너: 누군가 본거지를 점령하면 (HqCaptured) 화면 위쪽에 큰 배너가 4초 뜬다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local HQ = WorldConfig.hq or {}
local RANGE = HQ.huntBonusRange or 260
local BONUS = math.floor((HQ.huntBonus or 0.1) * 100 + 0.5)

local GOLD = Color3.fromRGB(232, 190, 92)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function skip(l) -- 직접 영어/한글을 고르니 자동 번역(Tr)은 건너뛴다
	l:SetAttribute("TrSkip", true)
	return l
end

----------------------------------------------------------------------
-- 1) 영토 띠
----------------------------------------------------------------------
local miniGui = playerGui:WaitForChild("MiniMapUI", 30)
local miniFrame = miniGui and miniGui:WaitForChild("MiniMap", 10)
local pillGui = miniGui or make("ScreenGui", { Name = "HqTerritoryUI", ResetOnSpawn = false }, playerGui)
local pill = make("Frame", {
	Name = "TerritoryPill",
	AnchorPoint = Vector2.new(0, 0),
	Size = UDim2.fromOffset(200, 24),
	BackgroundColor3 = Color3.fromRGB(40, 22, 18),
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Visible = false,
}, pillGui)
make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
local pillStroke = make("UIStroke", { Color = GOLD, Thickness = 1.5 }, pill)
local pillText = make("TextLabel", {
	Size = UDim2.new(1, -12, 1, 0),
	Position = UDim2.fromOffset(6, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextColor3 = Color3.fromRGB(255, 236, 190),
	TextScaled = false,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Text = "",
	AutoLocalize = false, -- 문파 이름이 섞인다 (아래에서 Tr로 앞뒤만 번역하지 않고 그대로 둔다)
}, pill)
skip(pillText)

local function placePill()
	if miniFrame then
		pill.Size = UDim2.fromOffset(math.max(miniFrame.Size.X.Offset, 170), 24)
		pill.Position = UDim2.new(
			miniFrame.Position.X.Scale,
			miniFrame.Position.X.Offset,
			miniFrame.Position.Y.Scale,
			miniFrame.Position.Y.Offset + miniFrame.Size.Y.Offset + 24 -- 아래 지역 이름 줄 밑
		)
	else
		pill.Position = UDim2.fromOffset(10, 200)
	end
end
placePill()
if miniFrame then
	miniFrame:GetPropertyChangedSignal("Size"):Connect(placePill)
	miniFrame:GetPropertyChangedSignal("Position"):Connect(placePill)
end

local function nearestHq(pos, st)
	local flat = Vector3.new(pos.X, 0, pos.Z)
	local bestId, bestDist = nil, RANGE
	for _, r in ipairs(WorldMap.regions) do
		if r.hq then
			local d = (Vector3.new(r.pos.X, 0, r.pos.Z) - flat).Magnitude
			for _, h in ipairs(r.hunt or {}) do
				d = math.min(d, (Vector3.new(h.at.X, 0, h.at.Z) - flat).Magnitude)
			end
			local gate = st and st:GetAttribute(r.id .. "_gate") -- 본거지 정문
			if typeof(gate) == "Vector3" then
				d = math.min(d, (Vector3.new(gate.X, 0, gate.Z) - flat).Magnitude)
			end
			if d < bestDist then
				bestId, bestDist = r.id, d
			end
		end
	end
	return bestId
end

local english = false
local function isEnglish()
	local ok, id = pcall(function()
		return player.LocaleId
	end)
	return ok and type(id) == "string" and id:sub(1, 2) ~= "ko"
end
english = isEnglish()

local lastKey = nil
task.spawn(function()
	local st = ReplicatedStorage:WaitForChild("HqState", 60)
	while true do
		task.wait(0.5)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local id = root and nearestHq(root.Position, st)
		local owner = id and st and st:GetAttribute(id .. "_owner") or ""
		local key = nil
		if owner ~= "" then
			local mine = owner == player:GetAttribute("Clan")
			key = owner .. (mine and "#me" or "")
			if key ~= lastKey then
				local color = st:GetAttribute(id .. "_color")
				pillStroke.Color = typeof(color) == "Color3" and color or GOLD
				pill.BackgroundColor3 = (typeof(color) == "Color3" and color or Color3.fromRGB(120, 30, 24)):Lerp(Color3.new(0, 0, 0), 0.6)
				if mine then
					pillText.Text = english and string.format("旗 [%s] territory — EXP·Gold +%d%%", owner, BONUS)
						or string.format("旗 [%s] 영토 — 경험치·금전 +%d%%", owner, BONUS)
				else
					pillText.Text = english and string.format("旗 [%s] territory", owner) or string.format("旗 [%s] 영토", owner)
				end
			end
		end
		if key ~= lastKey then
			lastKey = key
			pill.Visible = key ~= nil
		end
	end
end)

----------------------------------------------------------------------
-- 2) 점령 배너
----------------------------------------------------------------------
local bannerGui = make("ScreenGui", {
	Name = "HqCaptureBanner",
	ResetOnSpawn = false,
	DisplayOrder = 30,
	IgnoreGuiInset = false,
}, playerGui)
local banner = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.fromOffset(460, 78),
	BackgroundColor3 = Color3.fromRGB(36, 18, 14),
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	Visible = false,
}, bannerGui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, banner)
local bStroke = make("UIStroke", { Color = GOLD, Thickness = 2.5 }, banner)
make("UISizeConstraint", { MaxSize = Vector2.new(9999, 9999) }, banner)
local bScale = make("UIScale", {}, banner)
local stripe = make("Frame", {
	Size = UDim2.new(0, 10, 1, -16),
	Position = UDim2.fromOffset(10, 8),
	BorderSizePixel = 0,
	BackgroundColor3 = GOLD,
}, banner)
make("UICorner", { CornerRadius = UDim.new(0, 4) }, stripe)
local title = make("TextLabel", {
	Size = UDim2.new(1, -40, 0, 36),
	Position = UDim2.fromOffset(30, 8),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	TextColor3 = Color3.fromRGB(255, 232, 170),
	TextStrokeTransparency = 0.5,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	AutoLocalize = false,
	Text = "",
}, banner)
local sub = make("TextLabel", {
	Size = UDim2.new(1, -40, 0, 22),
	Position = UDim2.fromOffset(30, 46),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(230, 214, 186),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	AutoLocalize = false,
	Text = "",
}, banner)

skip(title)
skip(sub)

local function fitBanner()
	local w = bannerGui.AbsoluteSize.X
	bScale.Scale = math.clamp((w - 24) / 460, 0.55, 1)
end
bannerGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBanner)
fitBanner()

local showToken = 0
local function showCapture(info)
	if type(info) ~= "table" or type(info.clan) ~= "string" then
		return
	end
	showToken += 1
	local my = showToken
	local color = typeof(info.color) == "Color3" and info.color or GOLD
	stripe.BackgroundColor3 = color
	bStroke.Color = color:Lerp(GOLD, 0.4)
	local mine = info.clan == player:GetAttribute("Clan")
	if english then
		title.Text = string.format("旗 [%s] captured %s!", info.clan, tostring(info.region))
		sub.Text = mine and "Our sect's land — EXP·Gold bonus, free teleport, stipend"
			or ("Seal broken by " .. tostring(info.by))
	else
		title.Text = string.format("旗 [%s] %s 점령!", info.clan, tostring(info.region))
		sub.Text = mine and "우리 문파 영토 — 경험치·금전 보너스 · 무료 순간이동 · 녹봉"
			or (tostring(info.by) .. " 님이 인장을 차지했습니다")
	end
	banner.Visible = true
	banner.Position = UDim2.new(0.5, 0, 0, 40)
	banner.BackgroundTransparency = 1
	TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 70),
		BackgroundTransparency = 0.08,
	}):Play()
	pcall(function()
		Sfx.play2D("levelup")
	end)
	task.delay(4, function()
		if my ~= showToken then
			return
		end
		local t = TweenService:Create(banner, TweenInfo.new(0.4), { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0, 50) })
		t:Play()
		t.Completed:Wait()
		if my == showToken then
			banner.Visible = false
		end
	end)
end

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local captured = remotes:WaitForChild("HqCaptured", 60)
if captured then
	captured.OnClientEvent:Connect(showCapture)
end
