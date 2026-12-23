-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > TeleportUI
-- 순간이동 주문서 창과 시전 막대 (서버: Teleport)
--   주문서를 쓰면 서버가 TeleportOpen으로 지역 목록을 보낸다 → 가 본 지역은 「이동」, 가 보지 않은 지역은 흐리게.
--   고르면 TeleportPick → 서버가 TeleportCast로 시전 시작(3초)을 알리면 화면 아래 가운데에 시전 막대.
--   도착(TeleportArrive)하면 화면이 잠깐 하얗게 번쩍인 뒤 지역 이름이 뜬다. 끊기면(false) 막대가 붉게 사라진다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local openRemote = remotes:WaitForChild("TeleportOpen")
local pickRemote = remotes:WaitForChild("TeleportPick")
local castRemote = remotes:WaitForChild("TeleportCast")
local arriveRemote = remotes:WaitForChild("TeleportArrive")

local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile
local BAR_HEIGHT = isMobile and 118 or 156

local C = {
	panel = Color3.fromRGB(24, 18, 16),
	row = Color3.fromRGB(46, 34, 26),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	locked = Color3.fromRGB(110, 98, 84),
	btn = Color3.fromRGB(40, 90, 140),
	btnOff = Color3.fromRGB(70, 60, 52),
	btnText = Color3.fromRGB(235, 245, 255),
	cast = Color3.fromRGB(120, 196, 255),
	red = Color3.fromRGB(220, 90, 70),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = make("ScreenGui", { Name = "TeleportUI", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = false }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------------
-- 지역 목록 창
---------------------------------------------------------------------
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
	Text = "🌀  순간이동 주문서",
	Font = Enum.Font.GothamBlack,
	TextSize = 21,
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
	sub.Text = string.format("가 본 지역으로 이동 (3초 시전, 맞거나 움직이면 끊김) · 주문서 %d장 · 발견 %d/%d", v.scrolls or 0, nKnown, #v.list)
	for i, s in ipairs(v.list) do
		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundColor3 = C.row,
			BackgroundTransparency = s.known and 0 or 0.4,
			LayoutOrder = i,
		}, list)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
		make("TextLabel", {
			Size = UDim2.new(1, -140, 0, 22),
			Position = UDim2.fromOffset(12, 3),
			BackgroundTransparency = 1,
			Text = s.known and s.name or (s.name .. "  · 미발견"),
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextColor3 = s.known and C.text or C.locked,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
		make("TextLabel", {
			Size = UDim2.new(1, -140, 0, 16),
			Position = UDim2.fromOffset(12, 24),
			BackgroundTransparency = 1,
			Text = string.format("%s · %d보", tostring(s.level or ""), s.dist),
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextColor3 = C.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
		local near = s.dist < 60
		local can = s.known and not near and ((v.scrolls or 0) > 0 or s.free)
		local b = make("TextButton", {
			Size = UDim2.fromOffset(118, 32),
			Position = UDim2.new(1, -126, 0.5, -16),
			BackgroundColor3 = can and C.btn or C.btnOff,
			Text = (not s.known) and "직접 찾아가기" or (near and "가까이 있음" or (s.free and "⚑ 무료 이동" or "이동")),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = C.btnText,
			AutoButtonColor = can,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		if can then
			b.Activated:Connect(function()
				Sfx.play2D("click")
				close()
				pickRemote:FireServer(s.id)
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

---------------------------------------------------------------------
-- 시전 막대
---------------------------------------------------------------------
local castFrame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -(BAR_HEIGHT + 70)),
	Size = UDim2.fromOffset(300, 34),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, castFrame)
local castStroke = make("UIStroke", { Color = C.edge, Thickness = 1.5 }, castFrame)
local castFill = make("Frame", {
	Size = UDim2.new(0, 0, 1, -8),
	Position = UDim2.fromOffset(4, 4),
	BackgroundColor3 = C.cast,
	BorderSizePixel = 0,
}, castFrame)
make("UICorner", { CornerRadius = UDim.new(0, 4) }, castFill)
local castText = make("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = C.text,
	TextStrokeTransparency = 0.4,
	ZIndex = 2,
}, castFrame)

local castToken = 0
castRemote.OnClientEvent:Connect(function(info)
	castToken += 1
	local my = castToken
	if info == false then
		castFill.BackgroundColor3 = C.red
		castText.Text = "끊김"
		task.delay(0.6, function()
			if my == castToken then
				castFrame.Visible = false
			end
		end)
		return
	end
	close()
	Sfx.play2D("cast")
	castFill.BackgroundColor3 = info.kind == "귀환" and Color3.fromRGB(255, 196, 90) or C.cast
	castStroke.Color = C.edge
	castFrame.Visible = true
	local t0 = os.clock()
	local total = tonumber(info.time) or 3
	task.spawn(function()
		while my == castToken do
			local a = math.clamp((os.clock() - t0) / total, 0, 1)
			castFill.Size = UDim2.new(a, -8 * a, 1, -8)
			castText.Text = string.format("%s · %s  %.1f초", info.kind or "순간이동", tostring(info.name or ""), math.max(0, total - (os.clock() - t0)))
			if a >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end)

---------------------------------------------------------------------
-- 도착 연출
---------------------------------------------------------------------
local fadeGui = make("ScreenGui", { Name = "TeleportFlash", ResetOnSpawn = false, DisplayOrder = 50, IgnoreGuiInset = true }, player.PlayerGui)
local flash = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(220, 236, 255),
	BackgroundTransparency = 1,
	Visible = false,
}, fadeGui)
local title = make("TextLabel", {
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

arriveRemote.OnClientEvent:Connect(function(name)
	castToken += 1
	castFrame.Visible = false
	if not name then
		return
	end
	Sfx.play2D("levelup")
	flash.Visible = true
	flash.BackgroundTransparency = 0.1
	TweenService:Create(flash, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
	title.Text = tostring(name)
	title.TextTransparency = 0
	title.TextStrokeTransparency = 0.4
	local ti = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.4)
	TweenService:Create(title, ti, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.9, function()
		flash.Visible = false
	end)
end)

-- 죽으면 창과 막대를 닫는다
task.spawn(function()
	while true do
		task.wait(0.5)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			close()
			castFrame.Visible = false
		end
	end
end)
