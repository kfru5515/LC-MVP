-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > StationUI
-- 역참 창: 역참에서 E → 서버가 StationOpen으로 목록을 보내면 연다.
--   가 본 역참은 거리순으로 「이동 · N골드」 버튼, 가 보지 않은 역참은 흐리게 「미발견」.
--   이동을 누르면 화면이 어두워졌다가 도착(StationArrive)하면 밝아지며 지역 이름이 뜬다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local openRemote = remotes:WaitForChild("StationOpen")
local travelRemote = remotes:WaitForChild("StationTravel")
local arriveRemote = remotes:WaitForChild("StationArrive")

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local C = {
	panel = Color3.fromRGB(24, 18, 16),
	row = Color3.fromRGB(46, 34, 26),
	rowHere = Color3.fromRGB(70, 52, 30),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	locked = Color3.fromRGB(110, 98, 84),
	btn = Color3.fromRGB(150, 96, 36),
	btnOff = Color3.fromRGB(70, 60, 52),
	btnText = Color3.fromRGB(255, 240, 200),
	red = Color3.fromRGB(220, 110, 90),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = make("ScreenGui", { Name = "StationUI", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = false }, player:WaitForChild("PlayerGui"))

local W, H = isMobile and 460 or 520, isMobile and 280 or 380
local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.04,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
make("UIStroke", { Color = C.edge, Thickness = 2 }, panel)
make("TextLabel", {
	Size = UDim2.new(1, -60, 0, 40),
	Position = UDim2.fromOffset(18, 6),
	BackgroundTransparency = 1,
	Text = "驛站  역참",
	Font = Enum.Font.GothamBlack,
	TextSize = 22,
	TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local sub = make("TextLabel", {
	Size = UDim2.new(1, -36, 0, 18),
	Position = UDim2.fromOffset(18, 42),
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = C.textDim,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local closeBtn = make("TextButton", {
	Size = UDim2.fromOffset(32, 32),
	Position = UDim2.new(1, -40, 0, 8),
	BackgroundColor3 = C.row,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = C.text,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, closeBtn)
local list = make("ScrollingFrame", {
	Size = UDim2.new(1, -24, 1, -76),
	Position = UDim2.fromOffset(12, 66),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 5,
	ScrollBarImageColor3 = C.edge,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6) }, list)

local function close()
	panel.Visible = false
end
closeBtn.Activated:Connect(function()
	Sfx.play2D("click")
	close()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
		close()
	end
end)

---------------------------------------------------------------------
-- 화면 가림막 (이동 중 어둡게)
---------------------------------------------------------------------
local fadeGui = make("ScreenGui", { Name = "StationFade", ResetOnSpawn = false, DisplayOrder = 50, IgnoreGuiInset = true }, player.PlayerGui)
local fade = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 8, 6),
	BackgroundTransparency = 1,
	Visible = false,
}, fadeGui)
local fadeTitle = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.26),
	Size = UDim2.fromOffset(600, 60),
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.GothamBlack,
	TextSize = 36,
	TextColor3 = C.gold,
	TextTransparency = 1,
	TextStrokeTransparency = 1,
}, fadeGui)
local fadeSub = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromOffset(600, 24),
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.Gotham,
	TextSize = 16,
	TextColor3 = C.text,
	TextTransparency = 1,
}, fadeGui)
fadeSub.Position = UDim2.new(0.5, 0, 0.26, 40)

local fadeToken = 0
local function fadeOut()
	fadeToken += 1
	fade.Visible = true
	TweenService:Create(fade, TweenInfo.new(0.3), { BackgroundTransparency = 0 }):Play()
	local my = fadeToken
	task.delay(4, function() -- 서버가 거절하면 다시 밝힌다
		if my == fadeToken and fade.BackgroundTransparency < 0.5 then
			TweenService:Create(fade, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		end
	end)
end

arriveRemote.OnClientEvent:Connect(function(name)
	fadeToken += 1
	if name == false then -- 서버가 거절 (이유는 로그창에)
		TweenService:Create(fade, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		return
	end
	fadeTitle.Text = tostring(name or "")
	fadeSub.Text = "역참에 도착했습니다"
	task.wait(0.25)
	TweenService:Create(fade, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	for _, l in ipairs({ fadeTitle, fadeSub }) do
		l.TextTransparency = 0
		TweenService:Create(l, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.4), { TextTransparency = 1 }):Play()
	end
	fadeTitle.TextStrokeTransparency = 0.4
	TweenService:Create(fadeTitle, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.4), { TextStrokeTransparency = 1 }):Play()
end)

---------------------------------------------------------------------
-- 목록
---------------------------------------------------------------------
local function render(v)
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local nKnown = 0
	for _, s in ipairs(v.list) do
		if s.known then
			nKnown += 1
		end
	end
	sub.Text = string.format("현재: %s · 소지 골드 %d · 가 본 역참 %d/%d", v.hereName or "", v.gold or 0, nKnown, #v.list)
	for i, s in ipairs(v.list) do
		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundColor3 = s.here and C.rowHere or C.row,
			BackgroundTransparency = s.known and 0 or 0.4,
			LayoutOrder = i,
		}, list)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
		make("TextLabel", {
			Size = UDim2.new(1, -150, 0, 22),
			Position = UDim2.fromOffset(12, 3),
			BackgroundTransparency = 1,
			Text = s.known and s.name or (s.name .. "  · 미발견"),
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextColor3 = s.known and C.text or C.locked,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
		make("TextLabel", {
			Size = UDim2.new(1, -150, 0, 16),
			Position = UDim2.fromOffset(12, 24),
			BackgroundTransparency = 1,
			Text = string.format("%s · %d보", tostring(s.level or ""), s.dist),
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextColor3 = C.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
		local can = s.known and not s.here and (v.gold or 0) >= s.cost
		local label
		if s.here then
			label = "현재 위치"
		elseif not s.known then
			label = "직접 찾아가기"
		else
			label = string.format("이동 · %d골드", s.cost)
		end
		local b = make("TextButton", {
			Size = UDim2.fromOffset(128, 32),
			Position = UDim2.new(1, -136, 0.5, -16),
			BackgroundColor3 = can and C.btn or C.btnOff,
			Text = label,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = (s.known and not s.here and not can) and C.red or C.btnText,
			AutoButtonColor = can,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		if can then
			b.Activated:Connect(function()
				Sfx.play2D("click")
				close()
				fadeOut()
				travelRemote:FireServer(s.id)
			end)
		end
	end
	list.CanvasPosition = Vector2.zero
end

openRemote.OnClientEvent:Connect(function(v)
	if type(v) ~= "table" or type(v.list) ~= "table" then
		return
	end
	render(v)
	panel.Visible = true
	Sfx.play2D("click")
end)

-- 죽으면 창을 닫는다
task.spawn(function()
	while true do
		task.wait(0.5)
		if panel.Visible then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then
				close()
			end
		end
	end
end)
