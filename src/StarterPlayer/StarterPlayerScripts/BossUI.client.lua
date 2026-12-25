-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > BossUI
-- 필드 보스 알림: 나타나면 화면 가운데 위에 큰 띠(징 소리)를 띄우고, 살아 있는 동안 위쪽 가운데에
-- 보스 이름·지역·방향·거리와 (가까우면) 체력 바를 보여 준다. 쓰러지면 기여도 순위를 잠깐 보여 준다.
-- 서버(MonsterSpawner): Remotes.BossEvent, ReplicatedStorage 속성 BossName/BossRegion/BossPos (늦게 들어온 사람용)
-- 지역 보스·천마: 가까이(NEAR_SHOW) 가면 같은 자리에 이름과 체력 바를 보여 준다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local NEAR_SHOW = 140 -- 이 거리 안에 보스가 있으면 이름·체력 바

local player = Players.LocalPlayer
local bossRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BossEvent")
local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile

local GOLD = Color3.fromRGB(255, 200, 80)
local PANEL = Color3.fromRGB(24, 16, 14)
local EDGE = Color3.fromRGB(206, 162, 84)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = make("ScreenGui", { Name = "BossUI", ResetOnSpawn = false, DisplayOrder = 4 }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------------
-- 큰 알림 띠
---------------------------------------------------------------------
local banner = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.26),
	Size = UDim2.new(0, isMobile and 360 or 560, 0, 74),
	BackgroundColor3 = Color3.fromRGB(40, 10, 8),
	BackgroundTransparency = 0.15,
	Visible = false,
}, gui)
make("UIStroke", { Color = GOLD, Thickness = 2 }, banner)
make("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0),
		NumberSequenceKeypoint.new(0.85, 0),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, banner)
local bannerTitle = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 36),
	Position = UDim2.fromOffset(0, 6),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = isMobile and 22 or 28,
	TextColor3 = GOLD,
	TextStrokeTransparency = 0.3,
	Text = "",
}, banner)
local bannerSub = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.fromOffset(0, 44),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(240, 226, 200),
	Text = "",
}, banner)

local bannerToken = 0
local function showBanner(title, sub, seconds)
	bannerToken += 1
	local token = bannerToken
	bannerTitle.Text = title
	bannerSub.Text = sub or ""
	banner.Visible = true
	banner.Size = UDim2.new(0, isMobile and 300 or 460, 0, 74)
	TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, isMobile and 360 or 560, 0, 74),
	}):Play()
	task.delay(seconds or 5, function()
		if token == bannerToken then
			banner.Visible = false
		end
	end)
end

---------------------------------------------------------------------
-- 위쪽 가운데: 보스 추적 줄 + 체력 바
---------------------------------------------------------------------
-- 추적 줄은 따로 된 화면: 스킬·상점 창(같은 위쪽 가운데)이 열려 있으면 숨는다
local trackerGui = make("ScreenGui", { Name = "BossTracker", ResetOnSpawn = false, DisplayOrder = 4 }, player:WaitForChild("PlayerGui"))
local function syncHidden()
	trackerGui.Enabled = not player:GetAttribute("PanelCenter")
end
player:GetAttributeChangedSignal("PanelCenter"):Connect(syncHidden)
syncHidden()
local tracker = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(0, isMobile and 280 or 360, 0, 30),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.15,
	Visible = false,
}, trackerGui)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, tracker)
make("UIStroke", { Color = EDGE, Thickness = 1.5 }, tracker)
-- 오른쪽 위 의뢰창과 겹치지 않는 너비 (화면이 좁으면 줄인다)
local function trackW()
	local base = isMobile and 280 or 360
	local q = player.PlayerGui:FindFirstChild("QuestUI")
	local qp = q and q:FindFirstChild("QuestPanel")
	if qp and qp.Visible then
		local center = trackerGui.AbsoluteSize.X / 2
		base = math.min(base, math.floor(2 * (qp.AbsolutePosition.X - center) - 16))
	end
	return math.max(base, 200)
end
local trackText = make("TextLabel", {
	Size = UDim2.new(1, -12, 0, 26),
	Position = UDim2.fromOffset(6, 2),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextScaled = true, -- 좁아지면 글자를 줄인다 (최대 14)
	TextColor3 = GOLD,
	RichText = true,
	Text = "",
}, tracker)
make("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 9 }, trackText)
local hpBack = make("Frame", {
	Size = UDim2.new(1, -16, 0, 10),
	Position = UDim2.fromOffset(8, 30),
	BackgroundColor3 = Color3.fromRGB(18, 10, 8),
	Visible = false,
}, tracker)
make("UICorner", { CornerRadius = UDim.new(0, 4) }, hpBack)
local hpFill = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(206, 44, 38),
}, hpBack)
make("UICorner", { CornerRadius = UDim.new(0, 4) }, hpFill)

local DIRS = { "북", "북동", "동", "남동", "남", "남서", "서", "북서" }
local function dirName(v)
	-- 지도 기준: -Z가 북쪽
	local ang = math.deg(math.atan2(v.X, -v.Z)) % 360
	return DIRS[math.floor((ang + 22.5) / 45) % 8 + 1]
end

-- 가장 가까운 (살아 있는) 보스 모델. from이 없으면 처음 찾은 것
local function findBossModel(from, maxDist)
	local folder = workspace:FindFirstChild("Monsters")
	if not folder then
		return nil
	end
	local best, bestD = nil, maxDist or math.huge
	for _, m in ipairs(folder:GetChildren()) do
		if m:GetAttribute("Boss") and m.PrimaryPart then
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				if not from then
					return m
				end
				local d = (m.PrimaryPart.Position - from).Magnitude
				if d < bestD then
					best, bestD = m, d
				end
			end
		end
	end
	return best
end

-- 체력 바 채우기 (보스 모델이 있으면)
local function showHp(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if hum and hum.MaxHealth > 0 then
		hpFill.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
		hpBack.Visible = true
		tracker.Size = UDim2.new(0, trackW(), 0, 46)
	else
		hpBack.Visible = false
		tracker.Size = UDim2.new(0, trackW(), 0, 30)
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.2 then
		return
	end
	acc = 0
	if not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then
		tracker.Visible = false -- 캐릭터 선택 화면에서는 보이지 않는다
		return
	end
	local name = ReplicatedStorage:GetAttribute("BossName")
	local pos = ReplicatedStorage:GetAttribute("BossPos")
	local myRoot = player.Character.HumanoidRootPart
	if not name or typeof(pos) ~= "Vector3" then
		-- 가까이 있는 지역 보스·천마: 이름과 체력 바
		local near = findBossModel(myRoot.Position, NEAR_SHOW)
		if near then
			local def = MonsterData[near:GetAttribute("MonsterId") or ""]
			local kind = def and def.raid and "토벌 보스" or "지역 보스"
			trackText.Text = string.format("<font color=\"#FF6A4A\">凶</font> %s <b>%s</b>%s", kind, def and def.name or near.Name, (def and def.lairName) and (" <font color=\"#D8C8A8\">· " .. def.lairName .. "</font>") or "")
			showHp(near)
			tracker.Visible = true
			return
		end
		-- 보스가 없을 때: 다음 보스가 3분 안에 나오면 미리 알려 준다
		local nextAt = ReplicatedStorage:GetAttribute("BossNextAt")
		local left = typeof(nextAt) == "number" and nextAt - workspace:GetServerTimeNow() or nil
		if left and left > 0 and left <= 180 then
			trackText.Text = string.format("<font color=\"#FF6A4A\">凶</font> 곧 필드 보스가 나타납니다 <font color=\"#D8C8A8\">· %d:%02d</font>", math.floor(left / 60), math.floor(left % 60))
			hpBack.Visible = false
			tracker.Size = UDim2.new(0, trackW(), 0, 30)
			tracker.Visible = true
		else
			tracker.Visible = false
		end
		return
	end
	local model = findBossModel(pos, 80)
	local bossPos = (model and model.PrimaryPart and model.PrimaryPart.Position) or pos
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local info = ""
	if root then
		local off = bossPos - root.Position
		local d = Vector3.new(off.X, 0, off.Z).Magnitude
		info = d < 30 and " · 가까이 있다!" or string.format(" · %s %dm", dirName(off), math.floor(d))
	end
	trackText.Text = string.format("<font color=\"#FF6A4A\">凶</font> 필드 보스 <b>%s</b> <font color=\"#D8C8A8\">· %s%s</font>", name, ReplicatedStorage:GetAttribute("BossRegion") or "", info)
	showHp(model)
	tracker.Visible = true
end)

bossRemote.OnClientEvent:Connect(function(ev)
	if typeof(ev) ~= "table" then
		return
	end
	if ev.state == "spawn" then
		Sfx.play2D("levelup") -- 징
		showBanner("【필드 보스】 " .. tostring(ev.name), tostring(ev.region) .. "에 나타났다! 함께 토벌하면 기여도만큼 보상", 6)
	elseif ev.state == "dead" then
		local parts = {}
		for i, r in ipairs(ev.ranking or {}) do
			if i > 3 then
				break
			end
			table.insert(parts, string.format("%d위 %s %d%%", i, r.name, r.pct))
		end
		Sfx.play2D("levelup")
		showBanner(tostring(ev.name) .. " 토벌!", #parts > 0 and table.concat(parts, "   ") or ("마지막 일격: " .. tostring(ev.killer or "?")), 7)
	elseif ev.state == "gone" then
		showBanner(tostring(ev.name) .. "이(가) 사라졌다", "다음 보스를 기다리자", 4)
	end
end)
