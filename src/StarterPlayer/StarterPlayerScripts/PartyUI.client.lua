-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > PartyUI
-- 파티(동행) 화면 (서버: ServerScriptService.Party)
--   왼쪽 위 「黨」 버튼(또는 G 키): 파티 창 — 파티원 목록, 근처 무인 초대, 나가기, (파티장) 내보내기
--   파티에 있으면 미니맵 아래에 파티원 체력 막대가 늘 보인다 (파티장은 冠)
--   누가 초대하면 화면 위쪽에 수락·거절 창 (30초)
-- 파티원은 플레이어 속성 PartyId가 같은 사람들이다. 레벨은 접속자 목록(leaderstats 「레벨」)에서 읽는다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local inviteRemote = remotes:WaitForChild("PartyInvite")
local respondRemote = remotes:WaitForChild("PartyRespond")
local leaveRemote = remotes:WaitForChild("PartyLeave")
local kickRemote = remotes:WaitForChild("PartyKick")
local eventRemote = remotes:WaitForChild("PartyEvent")

local MAX_MEMBERS = 5
local INVITE_RANGE = 120 -- 초대 목록: 이 거리 안의 무인 먼저 (먼 사람도 아래에 나온다)

local C = {
	panel = Color3.fromRGB(24, 18, 16),
	row = Color3.fromRGB(46, 34, 26),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	ok = Color3.fromRGB(46, 120, 62),
	no = Color3.fromRGB(130, 40, 34),
	hp = Color3.fromRGB(200, 54, 46),
	hpBg = Color3.fromRGB(40, 20, 18),
	off = Color3.fromRGB(52, 44, 38),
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
	make("UICorner", { CornerRadius = r or UDim.new(0, 8) }, o)
end
local function stroke(o, t)
	make("UIStroke", { Color = C.edge, Thickness = t or 1.5, Transparency = 0.2 }, o)
end
local function button(text, color, parent, props)
	local b = make("TextButton", {
		BackgroundColor3 = color or C.row,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = C.text,
		AutoButtonColor = true,
	}, parent)
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	corner(b, UDim.new(0, 6))
	return b
end

local gui = make("ScreenGui", { Name = "PartyUI", ResetOnSpawn = false, DisplayOrder = 7, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------------
-- 왼쪽 위 「黨」 버튼 (⚙ · 寶 오른쪽)
---------------------------------------------------------------------
local openBtn = make("TextButton", {
	BackgroundColor3 = Color3.fromRGB(18, 14, 12),
	BackgroundTransparency = 0.25,
	Text = "黨",
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	TextColor3 = C.gold,
	AutoButtonColor = true,
	Visible = false,
}, gui)
corner(openBtn, UDim.new(1, 0))
stroke(openBtn)
local badge = make("TextLabel", {
	Size = UDim2.fromOffset(18, 18),
	Position = UDim2.new(1, -12, 0, -4),
	BackgroundColor3 = Color3.fromRGB(190, 40, 34),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextColor3 = Color3.new(1, 1, 1),
	Visible = false,
}, openBtn)
corner(badge, UDim.new(1, 0))
local function placeButton()
	local r = GuiService.TopbarInset
	local h = r.Height > 0 and r.Height or 58
	local size = math.clamp(h - 14, 36, 44)
	openBtn.Size = UDim2.fromOffset(size, size)
	openBtn.Position = UDim2.fromOffset(math.max(r.Min.X, 0) + 8 + (size + 8) * 2, math.max(r.Min.Y, 0) + (h - size) / 2)
end
placeButton()
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeButton)

---------------------------------------------------------------------
-- 파티 창
---------------------------------------------------------------------
local W = isMobile and 340 or 380
local panel = make("Frame", {
	Size = UDim2.fromOffset(W, 430),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.05,
	Visible = false,
}, gui)
corner(panel, UDim.new(0, 12))
stroke(panel, 2)
make("TextLabel", {
	Size = UDim2.new(1, -50, 0, 40),
	Position = UDim2.fromOffset(16, 6),
	BackgroundTransparency = 1,
	Text = "黨  파티 (동행)",
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local closeBtn = button("X", C.row, panel, { Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -42, 0, 10), Font = Enum.Font.GothamBlack })
make("TextLabel", {
	Size = UDim2.new(1, -32, 0, 34),
	Position = UDim2.fromOffset(16, 44),
	BackgroundTransparency = 1,
	Text = "근처(80보) 파티원은 처치 경험치를 70% 나눠 받고, 파티원끼리는 서로 공격할 수 없습니다. 최대 5명.",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextWrapped = true,
	TextColor3 = C.textDim,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local memberHeader = make("TextLabel", {
	Size = UDim2.new(1, -32, 0, 20),
	Position = UDim2.fromOffset(16, 82),
	BackgroundTransparency = 1,
	Text = "파티원",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local memberList = make("Frame", {
	Size = UDim2.new(1, -32, 0, 150),
	Position = UDim2.fromOffset(16, 104),
	BackgroundTransparency = 1,
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, memberList)

make("TextLabel", {
	Size = UDim2.new(1, -32, 0, 20),
	Position = UDim2.fromOffset(16, 260),
	BackgroundTransparency = 1,
	Text = "초대하기 (가까운 무인부터)",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local inviteList = make("ScrollingFrame", {
	Size = UDim2.new(1, -32, 0, 96),
	Position = UDim2.fromOffset(16, 282),
	BackgroundColor3 = Color3.fromRGB(16, 12, 10),
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, panel)
corner(inviteList, UDim.new(0, 6))
make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, inviteList)
make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 10) }, inviteList)

local leaveBtn = button("파티 나가기", C.no, panel, { Size = UDim2.new(1, -32, 0, 34), Position = UDim2.new(0, 16, 1, -46) })

---------------------------------------------------------------------
-- 미니맵 아래 파티원 체력 막대
---------------------------------------------------------------------
local hudGui = make("ScreenGui", { Name = "PartyFrames", ResetOnSpawn = false, DisplayOrder = 2 }, player.PlayerGui)
local frames = make("Frame", {
	Size = UDim2.fromOffset(isMobile and 150 or 176, 0),
	Position = UDim2.fromOffset(10, 250),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Visible = false,
}, hudGui)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, frames)
local function placeFrames()
	-- 미니맵(WorldMapUI의 MiniMap) 바로 아래 지역 이름표 밑
	local mm = player.PlayerGui:FindFirstChild("MiniMapUI")
	local f = mm and mm:FindFirstChild("MiniMap")
	if f then
		frames.Position = UDim2.fromOffset(f.AbsolutePosition.X, f.AbsolutePosition.Y + f.AbsoluteSize.Y + 34)
	end
end

local function members()
	local id = player:GetAttribute("PartyId")
	local list = {}
	if not id then
		return list
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("PartyId") == id then
			table.insert(list, p)
		end
	end
	table.sort(list, function(a, b)
		local la, lb = a:GetAttribute("PartyLeader") and 0 or 1, b:GetAttribute("PartyLeader") and 0 or 1
		if la ~= lb then
			return la < lb
		end
		return a.UserId < b.UserId
	end)
	return list
end
local function levelOf(p)
	local ls = p:FindFirstChild("leaderstats")
	local lv = ls and ls:FindFirstChild("레벨")
	return lv and lv.Value or 0
end
local function hpOf(p)
	local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if not h or h.MaxHealth <= 0 then
		return 0, 1
	end
	return math.max(0, h.Health), h.MaxHealth
end

local hpRows = {} -- [Player] = { frame, bar, label }
local function rebuildFrames()
	for _, r in pairs(hpRows) do
		r.frame:Destroy()
	end
	hpRows = {}
	local list = members()
	frames.Visible = #list > 0
	for i, p in ipairs(list) do
		local f = make("Frame", {
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundColor3 = C.panel,
			BackgroundTransparency = 0.2,
			LayoutOrder = i,
		}, frames)
		corner(f, UDim.new(0, 6))
		make("UIStroke", { Color = p == player and C.gold or C.edge, Thickness = 1, Transparency = p == player and 0.1 or 0.5 }, f)
		local name = make("TextLabel", {
			Size = UDim2.new(1, -10, 0, 16),
			Position = UDim2.fromOffset(6, 2),
			BackgroundTransparency = 1,
			Text = (p:GetAttribute("PartyLeader") and "冠 " or "") .. p.DisplayName .. "  Lv." .. levelOf(p),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = p:GetAttribute("PartyLeader") and C.gold or C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, f)
		local bg = make("Frame", { Size = UDim2.new(1, -12, 0, 10), Position = UDim2.fromOffset(6, 20), BackgroundColor3 = C.hpBg }, f)
		corner(bg, UDim.new(0, 4))
		local bar = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.hp }, bg)
		corner(bar, UDim.new(0, 4))
		hpRows[p] = { frame = f, bar = bar, name = name }
	end
	placeFrames()
end

local function refreshPanel()
	for _, c in ipairs(memberList:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local list = members()
	local amLeader = player:GetAttribute("PartyLeader") == true
	memberHeader.Text = #list > 0 and string.format("파티원 %d/%d", #list, MAX_MEMBERS) or "파티원 (아직 파티가 없습니다 — 아래에서 초대하면 만들어집니다)"
	for i, p in ipairs(list) do
		local row = make("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.row, LayoutOrder = i }, memberList)
		corner(row, UDim.new(0, 6))
		make("TextLabel", {
			Size = UDim2.new(1, -90, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1,
			Text = (p:GetAttribute("PartyLeader") and "冠 " or "") .. p.DisplayName .. "  Lv." .. levelOf(p) .. (p == player and "  (나)" or ""),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = p:GetAttribute("PartyLeader") and C.gold or C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		if amLeader and p ~= player then
			local kick = button("내보내기", C.no, row, { Size = UDim2.fromOffset(74, 20), Position = UDim2.new(1, -78, 0, 3), TextSize = 12 })
			kick.Activated:Connect(function()
				kickRemote:FireServer(p.UserId)
			end)
		end
	end
	leaveBtn.Visible = #list > 0

	for _, c in ipairs(inviteList:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local canInvite = #list == 0 or (amLeader and #list < MAX_MEMBERS)
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local others = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and not p:GetAttribute("PartyId") then
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local d = (r and myRoot) and (r.Position - myRoot.Position).Magnitude or math.huge
			table.insert(others, { p = p, d = d })
		end
	end
	table.sort(others, function(a, b)
		return a.d < b.d
	end)
	if #others == 0 then
		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Text = "초대할 수 있는 무인이 없습니다.",
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = C.textDim,
		}, inviteList)
	end
	for i, o in ipairs(others) do
		local row = make("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.row, BackgroundTransparency = 0.2, LayoutOrder = i }, inviteList)
		corner(row, UDim.new(0, 6))
		local dist = o.d < math.huge and (o.d <= INVITE_RANGE and string.format("  · %d보", o.d) or "  · 멀리") or ""
		make("TextLabel", {
			Size = UDim2.new(1, -80, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1,
			Text = o.p.DisplayName .. "  Lv." .. levelOf(o.p) .. dist,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		local inv = button("초대", canInvite and C.ok or C.off, row, { Size = UDim2.fromOffset(64, 20), Position = UDim2.new(1, -68, 0, 3), TextSize = 12, Active = canInvite, AutoButtonColor = canInvite })
		inv.Activated:Connect(function()
			if canInvite then
				inviteRemote:FireServer(o.p.UserId)
				inv.Text = "보냄"
			end
		end)
	end
end

local function setOpen(open)
	panel.Visible = open
	if open then
		refreshPanel()
		Sfx.play2D("click")
	end
end
openBtn.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeBtn.Activated:Connect(function()
	setOpen(false)
end)
leaveBtn.Activated:Connect(function()
	leaveRemote:FireServer()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.G then
		setOpen(not panel.Visible)
	elseif input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
		setOpen(false)
	end
end)

---------------------------------------------------------------------
-- 초대 받음: 위쪽 가운데 수락·거절 (여러 개면 차례로 쌓인다)
---------------------------------------------------------------------
local inviteStack = make("Frame", {
	Size = UDim2.fromOffset(360, 0),
	Position = UDim2.new(0.5, 0, 0, 90),
	AnchorPoint = Vector2.new(0.5, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, inviteStack)
local pending = 0
local function updateBadge()
	badge.Visible = pending > 0
	badge.Text = tostring(pending)
end

eventRemote.OnClientEvent:Connect(function(ev)
	if type(ev) ~= "table" or ev.kind ~= "invite" then
		return
	end
	pending += 1
	updateBadge()
	Sfx.play2D("page")
	local box = make("Frame", { Size = UDim2.new(1, 0, 0, 84), BackgroundColor3 = C.panel, BackgroundTransparency = 0.05 }, inviteStack)
	corner(box, UDim.new(0, 10))
	stroke(box, 2)
	make("TextLabel", {
		Size = UDim2.new(1, -20, 0, 34),
		Position = UDim2.fromOffset(10, 6),
		BackgroundTransparency = 1,
		Text = "黨  " .. tostring(ev.name) .. "님이 파티에 초대했습니다.",
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = C.text,
		TextWrapped = true,
	}, box)
	local timeLbl = make("TextLabel", {
		Size = UDim2.fromOffset(40, 18),
		Position = UDim2.new(1, -46, 0, 4),
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.textDim,
	}, box)
	local yes = button("수락", C.ok, box, { Size = UDim2.new(0.5, -15, 0, 32), Position = UDim2.new(0, 10, 1, -40) })
	local no = button("거절", C.no, box, { Size = UDim2.new(0.5, -15, 0, 32), Position = UDim2.new(0.5, 5, 1, -40) })
	local done = false
	local function finish(accept)
		if done then
			return
		end
		done = true
		pending -= 1
		updateBadge()
		if accept ~= nil then
			respondRemote:FireServer(ev.from, accept)
		end
		box:Destroy()
	end
	yes.Activated:Connect(function()
		finish(true)
	end)
	no.Activated:Connect(function()
		finish(false)
	end)
	local untilT = os.clock() + (ev.seconds or 30)
	task.spawn(function()
		while not done and os.clock() < untilT do
			timeLbl.Text = string.format("%d초", math.ceil(untilT - os.clock()))
			task.wait(0.25)
		end
		finish(nil) -- 시간이 지나면 조용히 닫는다 (서버 쪽 초대도 끝난다)
	end)
end)

---------------------------------------------------------------------
-- 파티가 바뀌면 다시 그린다 (누가 PartyId·PartyLeader를 바꾸거나, 들어오고 나갈 때)
---------------------------------------------------------------------
local dirty = true
local function watch(p)
	p:GetAttributeChangedSignal("PartyId"):Connect(function()
		dirty = true
	end)
	p:GetAttributeChangedSignal("PartyLeader"):Connect(function()
		dirty = true
	end)
end
for _, p in ipairs(Players:GetPlayers()) do
	watch(p)
end
Players.PlayerAdded:Connect(function(p)
	watch(p)
	dirty = true
end)
Players.PlayerRemoving:Connect(function()
	dirty = true
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.2 then
		return
	end
	acc = 0
	if dirty then
		dirty = false
		rebuildFrames()
		if panel.Visible then
			refreshPanel()
		end
	end
	for p, r in pairs(hpRows) do
		local hp, max = hpOf(p)
		r.bar.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
	end
end)

-- 캐릭터가 있을 때만 버튼을 보인다 (캐릭터 선택 화면에서는 숨김)
local function onChar()
	openBtn.Visible = player.Character ~= nil
	hudGui.Enabled = player.Character ~= nil
	if not player.Character then
		setOpen(false)
	end
end
player.CharacterAdded:Connect(onChar)
player.CharacterRemoving:Connect(function()
	task.defer(onChar)
end)
onChar()
