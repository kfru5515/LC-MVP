-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > BountyUI
-- 현상수배 게시판 창과, 진행 중인 수배 추적 줄(의뢰 추적창 바로 아래).
--   게시판에서 E → 서버가 BountyOpen으로 수배 목록을 보내면 창을 연다.
--   수배 카드의 「받기」, 진행 중이면 「보상 받기」/「포기」 → BountyAction.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local openRemote = remotes:WaitForChild("BountyOpen")
local updateRemote = remotes:WaitForChild("BountyUpdate")
local actionRemote = remotes:WaitForChild("BountyAction")

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local C = {
	panel = Color3.fromRGB(24, 18, 16),
	card = Color3.fromRGB(58, 40, 30),
	paper = Color3.fromRGB(232, 214, 176),
	ink = Color3.fromRGB(46, 30, 22),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	green = Color3.fromRGB(130, 230, 150),
	red = Color3.fromRGB(196, 60, 48),
	night = Color3.fromRGB(70, 90, 150),
	btn = Color3.fromRGB(150, 96, 36),
	btnText = Color3.fromRGB(255, 240, 200),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = make("ScreenGui", { Name = "BountyUI", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = false }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------------
-- 게시판 창
---------------------------------------------------------------------
local W, H = isMobile and 520 or 640, isMobile and 300 or 340
local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.4),
	Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.05,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
make("UIStroke", { Color = C.edge, Thickness = 2 }, panel)
make("TextLabel", {
	Size = UDim2.new(1, -60, 0, 40),
	Position = UDim2.fromOffset(18, 6),
	BackgroundTransparency = 1,
	Text = "尋賞急榜  현상수배",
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
	BackgroundColor3 = C.card,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = C.text,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, closeBtn)
local body = make("Frame", {
	Size = UDim2.new(1, -36, 1, -78),
	Position = UDim2.fromOffset(18, 66),
	BackgroundTransparency = 1,
}, panel)

local function button(parent, text, color, size, pos)
	local b = make("TextButton", {
		Size = size,
		Position = pos,
		BackgroundColor3 = color or C.btn,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = C.btnText,
		AutoButtonColor = true,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	return b
end

local function close()
	panel.Visible = false
end
closeBtn.Activated:Connect(function()
	Sfx.play2D("click")
	close()
end)

local view = nil
local function render()
	body:ClearAllChildren()
	if not view then
		return
	end
	sub.Text = string.format("내 레벨에 맞는 수배가 20분마다 바뀝니다 · 완료 %d건 (5건마다 강화 주문서)", view.done or 0)
	local a = view.active
	if a then
		-- 진행 중인 수배 한 장 (방문서 모양)
		local def = MonsterData[a.id]
		local card = make("Frame", {
			Size = UDim2.new(1, 0, 1, -50),
			BackgroundColor3 = a.night and C.night or C.paper,
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, card)
		local ink = a.night and C.text or C.ink
		make("TextLabel", {
			Size = UDim2.new(1, -24, 0, 34),
			Position = UDim2.fromOffset(12, 10),
			BackgroundTransparency = 1,
			Text = (a.night and "🌙 밤의 수배 · " or "수배 · ") .. (def and def.name or a.id),
			Font = Enum.Font.GothamBlack,
			TextSize = 22,
			TextColor3 = ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, card)
		local done = a.n >= a.need
		make("TextLabel", {
			Size = UDim2.new(1, -24, 0, 60),
			Position = UDim2.fromOffset(12, 50),
			BackgroundTransparency = 1,
			Text = string.format("퇴치 %d / %d\n보상: 경험치 %d · 금전 %d", a.n, a.need, a.exp, a.gold),
			Font = Enum.Font.GothamBold,
			TextSize = 17,
			TextColor3 = done and (a.night and C.green or Color3.fromRGB(40, 120, 50)) or ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}, card)
		local claim = button(body, done and "보상 받기" or "아직 덜 잡았습니다", done and C.btn or C.card, UDim2.new(0.6, -6, 0, 40), UDim2.new(0, 0, 1, -40))
		claim.Active = done
		claim.Activated:Connect(function()
			if done then
				Sfx.play2D("coin")
				actionRemote:FireServer("claim")
			end
		end)
		local quit = button(body, "포기", C.red, UDim2.new(0.4, -6, 0, 40), UDim2.new(0.6, 6, 1, -40))
		quit.Activated:Connect(function()
			Sfx.play2D("click")
			actionRemote:FireServer("abandon")
		end)
		return
	end
	-- 수배 카드들
	local n = #view.offers
	if n == 0 then
		make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "지금은 붙은 수배가 없습니다.",
			Font = Enum.Font.Gotham,
			TextSize = 16,
			TextColor3 = C.textDim,
		}, body)
		return
	end
	local gap = 10
	for i, o in ipairs(view.offers) do
		local def = MonsterData[o.id]
		local card = make("Frame", {
			Size = UDim2.new(1 / n, -gap * (n - 1) / n, 1, 0),
			Position = UDim2.new((i - 1) / n, (i - 1) * gap / n, 0, 0),
			BackgroundColor3 = o.night and C.night or C.paper,
			Rotation = (i % 2 == 0) and 1.2 or -1.2, -- 게시판에 붙은 종이처럼 살짝 비뚤게
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, card)
		local ink = o.night and C.text or C.ink
		make("TextLabel", {
			Size = UDim2.new(1, -12, 0, 26),
			Position = UDim2.fromOffset(6, 8),
			BackgroundTransparency = 1,
			Text = o.night and "🌙 밤의 수배" or "懸賞",
			Font = Enum.Font.GothamBlack,
			TextSize = 18,
			TextColor3 = o.night and C.gold or C.red,
		}, card)
		make("TextLabel", {
			Size = UDim2.new(1, -12, 0, 30),
			Position = UDim2.fromOffset(6, 38),
			BackgroundTransparency = 1,
			Text = def and def.name or o.id,
			Font = Enum.Font.GothamBlack,
			TextSize = isMobile and 18 or 22,
			TextColor3 = ink,
			TextScaled = false,
		}, card)
		make("TextLabel", {
			Size = UDim2.new(1, -12, 0, 70),
			Position = UDim2.fromOffset(6, 74),
			BackgroundTransparency = 1,
			Text = string.format("%d마리 퇴치\n\n경험치 %d\n금전 %d", o.need, o.exp, o.gold),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = ink,
			TextYAlignment = Enum.TextYAlignment.Top,
		}, card)
		local take = button(card, "받기", C.btn, UDim2.new(1, -16, 0, 34), UDim2.new(0, 8, 1, -42))
		take.Activated:Connect(function()
			Sfx.play2D("page")
			actionRemote:FireServer("accept", i)
		end)
	end
end

openRemote.OnClientEvent:Connect(function(v)
	view = v
	render()
	if not panel.Visible then
		Sfx.play2D("page")
	end
	panel.Visible = true
end)

-- 게시판에서 멀어지면 창을 닫는다
RunService.Heartbeat:Connect(function()
	if not panel.Visible then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local prompt = workspace:FindFirstChild("BountyPrompt", true)
	local board = prompt and prompt.Parent
	if not root or (board and board:IsA("BasePart") and (root.Position - board.Position).Magnitude > 26) then
		close()
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
		close()
	end
end)

---------------------------------------------------------------------
-- 추적 줄: 의뢰 추적창(QuestUI) 바로 아래에 붙는다
---------------------------------------------------------------------
local TW = isMobile and 210 or 260
-- 추적 줄은 따로 된 화면: 인벤토리(오른쪽 위)가 열려 있으면 의뢰 추적창과 함께 숨는다
local trackerGui = make("ScreenGui", { Name = "BountyTracker", ResetOnSpawn = false, DisplayOrder = 2 }, player:WaitForChild("PlayerGui"))
local function syncHidden()
	trackerGui.Enabled = not player:GetAttribute("PanelRight")
end
player:GetAttributeChangedSignal("PanelRight"):Connect(syncHidden)
syncHidden()
local tracker = make("TextLabel", {
	Size = UDim2.fromOffset(TW, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(1, -TW - 10, 0, 140),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
	Text = "",
	RichText = true,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	Visible = false,
}, trackerGui)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, tracker)
make("UIStroke", { Color = C.edge, Thickness = 1, Transparency = 0.3 }, tracker)
make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, tracker)

updateRemote.OnClientEvent:Connect(function(b)
	if not b then
		tracker.Visible = false
		return
	end
	local def = MonsterData[b.id]
	local done = b.n >= b.need
	tracker.Text = string.format(
		'<font color="#A69274">◆ 현상수배%s</font>\n%s %d/%d%s',
		b.night and " 🌙" or "",
		def and def.name or b.id,
		b.n,
		b.need,
		done and '  <font color="#82E696">달성! 광장 게시판으로</font>' or ""
	)
	tracker.Visible = true
	if view and view.active then
		view.active = b
		if panel.Visible then
			render()
		end
	end
end)

-- 의뢰 추적창 높이에 맞춰 바로 아래에 둔다
RunService.Heartbeat:Connect(function()
	if not tracker.Visible then
		return
	end
	local qg = player.PlayerGui:FindFirstChild("QuestUI")
	local qp = qg and qg:FindFirstChildOfClass("Frame")
	local y = 12
	if qp and qp.Visible then
		y = qp.AbsolutePosition.Y + qp.AbsoluteSize.Y + 6 -- 두 창 모두 IgnoreGuiInset=false라 같은 좌표계
	end
	tracker.Position = UDim2.new(1, -TW - 10, 0, y)
end)
