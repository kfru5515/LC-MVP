-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > ShopUI
-- 로벅스 상점 창 (왼쪽 위 ⚙ 옆 「寶」 버튼, 또는 P 키). 목록은 ReplicatedStorage.RobuxShop.
-- 사기 버튼을 누르면 서버(Monetization)에 ShopBuy를 보내고, 서버가 Roblox 구매 창을 띄운다.
-- 가격은 Roblox에 등록된 값을 불러와 보여 준다 (불러오지 못하면 목록의 기본값).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local GuiService = game:GetService("GuiService")

local RobuxShop = require(ReplicatedStorage:WaitForChild("RobuxShop"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyRemote = remotes:WaitForChild("ShopBuy")

local C = {
	panel = Color3.fromRGB(24, 18, 16),
	row = Color3.fromRGB(46, 34, 26),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	buy = Color3.fromRGB(46, 120, 62),
	owned = Color3.fromRGB(70, 60, 44),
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

local gui = make("ScreenGui", { Name = "ShopUI", ResetOnSpawn = false, DisplayOrder = 7, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------------
-- 왼쪽 위 「寶」 버튼 (설정 ⚙ 바로 오른쪽)
---------------------------------------------------------------------
local openBtn = make("TextButton", {
	BackgroundColor3 = Color3.fromRGB(18, 14, 12),
	BackgroundTransparency = 0.25,
	Text = "寶",
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	TextColor3 = C.gold,
	AutoButtonColor = true,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, openBtn)
make("UIStroke", { Color = C.edge, Thickness = 1.5, Transparency = 0.2 }, openBtn)
local function placeButton()
	local r = GuiService.TopbarInset
	local h = r.Height > 0 and r.Height or 58
	local size = math.clamp(h - 14, 36, 44)
	openBtn.Size = UDim2.fromOffset(size, size)
	-- ⚙ 버튼(SettingsUI)이 같은 공식으로 r.Min.X + 8 에 있다
	openBtn.Position = UDim2.fromOffset(math.max(r.Min.X, 0) + 8 + size + 8, math.max(r.Min.Y, 0) + (h - size) / 2)
end
placeButton()
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeButton)

-- 수련 단약이 남아 있으면 둥근 버튼 줄(⚙ 寶 黨 友) 오른쪽에 남은 시간 (2026-12-30: 寶 바로 옆이라 黨·友를 가렸다)
local boostPill = make("TextLabel", {
	AnchorPoint = Vector2.new(0, 0.5),
	Size = UDim2.fromOffset(104, 26),
	BackgroundColor3 = Color3.fromRGB(18, 14, 12),
	BackgroundTransparency = 0.25,
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(140, 230, 160),
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, boostPill)
task.spawn(function()
	while true do
		local left = (player:GetAttribute("ExpBoostUntil") or 0) - workspace:GetServerTimeNow()
		if left > 0 and openBtn.Visible then
			boostPill.Visible = true
			boostPill.Position = UDim2.fromOffset(openBtn.Position.X.Offset + (openBtn.Size.X.Offset + 8) * 3, openBtn.Position.Y.Offset + openBtn.Size.Y.Offset / 2)
			local m = math.floor(left / 60)
			boostPill.Text = m >= 60 and string.format("丹 경험치2배 %d:%02d:%02d", m // 60, m % 60, math.floor(left) % 60)
				or string.format("丹 경험치2배 %d:%02d", m, math.floor(left) % 60)
			boostPill.Size = UDim2.fromOffset(m >= 60 and 150 or 130, 26)
		else
			boostPill.Visible = false
		end
		task.wait(1)
	end
end)

---------------------------------------------------------------------
-- 창
---------------------------------------------------------------------
local W = isMobile and 400 or 480
local H = 470
local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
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
	Text = "寶  상점",
	Font = Enum.Font.GothamBlack,
	TextSize = 21,
	TextColor3 = C.gold,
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
make("TextLabel", {
	Size = UDim2.new(1, -36, 0, 18),
	Position = UDim2.new(0, 18, 1, -26),
	BackgroundTransparency = 1,
	Text = "상품은 지금 플레이 중인 캐릭터에게 지급됩니다. 확률형 상품(보따리)은 확률을 모두 공개합니다. (P 키)",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = C.textDim,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, panel)

local list = make("ScrollingFrame", {
	Size = UDim2.new(1, -24, 1, -86),
	Position = UDim2.fromOffset(12, 52),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 5,
	ScrollBarImageColor3 = C.edge,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingRight = UDim.new(0, 8) }, list)

local function header(order, text)
	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = C.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
	}, list)
end

local refreshers = {}

local function row(order, kind, entry)
	local r = make("Frame", {
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = C.row,
		BackgroundTransparency = 0.2,
		LayoutOrder = order,
	}, list)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, r)
	local icon = make("TextLabel", {
		Size = UDim2.fromOffset(42, 42),
		Position = UDim2.fromOffset(8, 8),
		BackgroundColor3 = Color3.fromRGB(30, 22, 18),
		Text = entry.icon or "寶",
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = C.gold,
	}, r)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, icon)
	make("UIStroke", { Color = C.edge, Thickness = 1, Transparency = 0.4 }, icon)
	make("TextLabel", {
		Size = UDim2.new(1, -170, 0, 22),
		Position = UDim2.fromOffset(58, 7),
		BackgroundTransparency = 1,
		Text = entry.name,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, r)
	make("TextLabel", {
		Size = UDim2.new(1, -170, 0, 22),
		Position = UDim2.fromOffset(58, 29),
		BackgroundTransparency = 1,
		Text = entry.desc,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, r)
	local btn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(98, 36),
		Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = C.buy,
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = true,
	}, r)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)

	local price = entry.price
	local function refresh()
		if entry.id == 0 then
			btn.Text = "준비 중"
			btn.BackgroundColor3 = C.off
			btn.TextColor3 = C.textDim
		elseif kind == "pass" and player:GetAttribute(entry.attr) then
			btn.Text = "보유 중"
			btn.BackgroundColor3 = C.owned
			btn.TextColor3 = C.gold
		else
			btn.Text = "R$ " .. tostring(price)
			btn.BackgroundColor3 = C.buy
			btn.TextColor3 = Color3.new(1, 1, 1)
		end
	end
	refresh()
	table.insert(refreshers, refresh)
	if kind == "pass" then
		player:GetAttributeChangedSignal(entry.attr):Connect(refresh)
	end

	-- Roblox에 등록된 실제 가격
	if entry.id ~= 0 then
		task.spawn(function()
			local infoType = kind == "pass" and Enum.InfoType.GamePass or Enum.InfoType.Product
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(entry.id, infoType)
			end)
			if not ok then
				ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(entry.id, infoType)
				end)
			end
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				price = info.PriceInRobux
				refresh()
			end
		end)
	end

	btn.Activated:Connect(function()
		if entry.id == 0 or (kind == "pass" and player:GetAttribute(entry.attr)) then
			return
		end
		Sfx.play2D("click")
		buyRemote:FireServer(kind, entry.key)
	end)
end

header(1, "게임패스 (한 번 사면 영구)")
for i, pass in ipairs(RobuxShop.passes) do
	row(1 + i, "pass", pass)
end
-- 「강화 빛 물들이기」를 가진 사람만: 색 고르기 줄
do
	local pick = make("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = C.row,
		BackgroundTransparency = 0.4,
		LayoutOrder = 10,
		Visible = false,
	}, list)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, pick)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
	}, pick)
	for i, g in ipairs(RobuxShop.glowColors) do
		local b = make("TextButton", {
			Size = UDim2.fromOffset(70, 28),
			BackgroundColor3 = g.color or C.off,
			Text = g.name,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = g.color and Color3.fromRGB(20, 16, 14) or C.text,
			LayoutOrder = i,
		}, pick)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(function()
			Sfx.play2D("click")
			buyRemote:FireServer("glow", g.key)
		end)
	end
	local function show()
		pick.Visible = player:GetAttribute("PassGlow") == true
	end
	show()
	player:GetAttributeChangedSignal("PassGlow"):Connect(show)
end

header(20, "상품")
for i, product in ipairs(RobuxShop.products) do
	if product.retired then
		continue -- 판매 중지 상품
	end
	row(20 + i * 2, "product", product)
	-- 확률 상품(보따리): 사기 전에 나올 수 있는 것과 확률을 모두 보여 준다 (상위 보따리까지)
	if product.grant and product.grant.bundle then
		local function pct(c)
			return math.floor(c * 10000 + 0.5) / 100
		end
		local lines = {}
		for _, key in ipairs(RobuxShop.bundleOrder) do
			local B = RobuxShop.bundles[key]
			table.insert(lines, string.format("<b>【%s】</b> %d번 열기 (한 번 열면 %d분 뒤에 다시) — 한 번 열 때 하나:", B.name, RobuxShop.BUNDLE_USES, RobuxShop.BUNDLE_COOLDOWN // 60))
			for _, e in ipairs(B.draws) do
				table.insert(lines, string.format("  %s %s  %g%%", e.rare and "★" or "·", e.label, pct(e.chance)))
			end
			if B.lucky then
				table.insert(lines, string.format("  10번째에 「%s」 확정 — 그 안에서 하나:", B.lucky.name))
				for _, e in ipairs(B.lucky) do
					table.insert(lines, string.format("    %s %s  %g%%", e.rare and "★" or "·", e.label, pct(e.chance)))
				end
			end
			if B.upgrade then
				table.insert(lines, string.format("  10번째에 %g%% 확률로 ★%s %d개 추가", pct(B.upgrade.chance), RobuxShop.bundles[B.upgrade.to].name, B.upgrade.count))
			end
		end
		local oddsLabel = make("TextLabel", {
			Size = UDim2.new(1, -12, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			RichText = true,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextColor3 = C.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			LayoutOrder = 21 + i * 2,
		}, list)
		local function refreshOdds()
			local head
			if player:GetAttribute("NoPaidRandom") == true then
				head = '<font color="#E86A5A">이 지역에서는 확률형 상품을 살 수 없습니다.</font>'
			else
				head = string.format("이번 주 구매 %d/%d개 (수요일 0시 초기화)", player:GetAttribute("BundleWeek") or 0, product.weekly or 0)
			end
			oddsLabel.Text = head .. "\n확률 공개:\n" .. table.concat(lines, "\n")
		end
		refreshOdds()
		player:GetAttributeChangedSignal("BundleWeek"):Connect(refreshOdds)
		player:GetAttributeChangedSignal("NoPaidRandom"):Connect(refreshOdds)
	end
end

-- 화면이 낮으면(폰) 남은 높이에 맞춰 창을 줄인다
do
	local scale = make("UIScale", {}, panel)
	local function fit()
		local top = math.max(GuiService.TopbarInset.Height, 0)
		local room = gui.AbsoluteSize.Y - top - 12
		local roomX = gui.AbsoluteSize.X - 12
		scale.Scale = math.clamp(math.min(room / H, roomX / W), 0.5, 1)
		panel.Position = UDim2.new(0.5, 0, 0.5, top / 2)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
end

local function setOpen(open)
	panel.Visible = open
	if open then
		for _, f in ipairs(refreshers) do
			f()
		end
	end
end
openBtn.Activated:Connect(function()
	Sfx.play2D("click")
	setOpen(not panel.Visible)
end)
closeBtn.Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.P then
		setOpen(not panel.Visible)
	elseif input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
		setOpen(false)
	end
end)

-- 캐릭터가 있을 때만 버튼을 보인다 (캐릭터 선택 화면에서는 숨김)
local function onChar()
	openBtn.Visible = player.Character ~= nil
	if not player.Character then
		setOpen(false)
	end
end
player.CharacterAdded:Connect(onChar)
player.CharacterRemoving:Connect(function()
	task.defer(onChar)
end)
onChar()
