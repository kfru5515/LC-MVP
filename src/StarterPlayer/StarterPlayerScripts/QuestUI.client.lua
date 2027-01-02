-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > QuestUI
-- 의뢰 추적창 (오른쪽 위). 지금 의뢰의 내용·진행·보상과, 목적지 방향·거리를 보여 준다.
-- 목적지는 LocalPlayer 속성 QuestTarget(Vector3)으로도 알려 주어 지도(WorldMapUI)에 표시된다.
-- 줄거리(Story): 머리에 지금 장 이름, 새 장에 들어서면 화면 가운데 장 제목 카드. 장 번호는 LocalPlayer 속성 StoryChapter(HUD의 NPC 대사가 읽는다).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local QuestData = require(ReplicatedStorage:WaitForChild("QuestData"))
local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local Story = require(ReplicatedStorage:WaitForChild("Story"))
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local updateRemote = remotes:WaitForChild("QuestUpdate")
local claimRemote = remotes:WaitForChild("QuestClaim")

local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile

-- 이름표 (몬스터·NPC·지역·아이템)
local names = { monster = {}, npc = {}, region = {} }
for id, d in pairs(MonsterData) do
	names.monster[id] = d.name
end
for _, n in ipairs(WorldConfig.npcs) do
	names.npc[n.id] = n.name
end
for _, r in ipairs(WorldMap.regions) do
	names.region[r.id] = r.name
end
local itemNames = {}
for id, d in pairs(ItemData.items) do
	itemNames[id] = d.name
end

local C = {
	panel = Color3.fromRGB(24, 18, 16),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	green = Color3.fromRGB(130, 230, 150),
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

local gui = make("ScreenGui", { Name = "QuestUI", ResetOnSpawn = false, DisplayOrder = 2 }, player:WaitForChild("PlayerGui"))
-- 인벤토리(같은 오른쪽 위)가 열려 있는 동안은 숨는다 (HUD가 LocalPlayer 속성 PanelRight로 알려 준다)
local function syncHidden()
	gui.Enabled = not player:GetAttribute("PanelRight")
end
player:GetAttributeChangedSignal("PanelRight"):Connect(syncHidden)
syncHidden()
local W = isMobile and 210 or 260

local panel = make("Frame", {
	Name = "QuestPanel", -- BossUI가 겹치지 않게 위치를 본다
	Size = UDim2.new(0, W, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(1, -W - 10, 0, isMobile and 8 or 12),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.12,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, panel)
local st = make("UIStroke", { Color = C.edge, Thickness = 2 }, panel)
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(140, 140, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 230, 230)),
	}),
}, st)
make("UIPadding", {
	PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
	PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8),
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

local function label(order, size, color, bold, wrap)
	return make("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = "",
		TextSize = size,
		Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = wrap or false,
		RichText = true,
	}, panel)
end

-- 제목 줄 (접기 버튼 포함)
local header = make("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1 }, panel)
local headerText = make("TextLabel", {
	Size = UDim2.new(1, -24, 1, 0),
	BackgroundTransparency = 1,
	Text = "◆ 의뢰",
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	TextColor3 = C.textDim,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)
local foldBtn = make("TextButton", {
	-- 모바일은 손가락으로 누르기 쉽게 크게 (보이는 글자는 그대로, 누르는 영역만 넓다)
	Size = isMobile and UDim2.new(0, 40, 0, 32) or UDim2.new(0, 20, 0, 18),
	Position = isMobile and UDim2.new(1, -34, 0, -8) or UDim2.new(1, -20, 0, 0),
	BackgroundTransparency = 1,
	Text = "−",
	TextSize = isMobile and 22 or 16,
	Font = Enum.Font.GothamBold,
	TextColor3 = C.gold,
}, header)

local titleLabel = label(2, isMobile and 14 or 16, C.gold, true)
local descLabel = label(3, 12, C.textDim, false, true)
local goalLabel = label(4, isMobile and 13 or 14, C.text, true)
local hintLabel = label(5, isMobile and 11 or 12, Color3.fromRGB(150, 200, 255), false)
local rewardLabel = label(6, isMobile and 11 or 12, C.textDim, false, true)
local claimBtn = make("TextButton", {
	LayoutOrder = 7,
	Size = UDim2.new(1, 0, 0, isMobile and 28 or 30),
	BackgroundColor3 = C.btn,
	Text = "보상 받기",
	TextSize = 15,
	Font = Enum.Font.GothamBold,
	TextColor3 = C.btnText,
	Visible = false,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 5) }, claimBtn)
make("UIStroke", { Color = C.gold, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, claimBtn)

local folded = false
local function applyFold()
	for _, l in ipairs({ descLabel, rewardLabel }) do
		l.Visible = not folded
	end
	foldBtn.Text = folded and "+" or "−"
end
foldBtn.MouseButton1Click:Connect(function()
	folded = not folded
	applyFold()
end)
if isMobile then
	folded = true
	applyFold()
end

---------------------------------------------------------------------
-- 목적지 계산
---------------------------------------------------------------------
-- 내 레벨 (상태 갱신에서 받는다): 사냥터를 고를 때 지역 추천 레벨과 비교
local playerLevel = 1
ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StateUpdate").OnClientEvent:Connect(function(st)
	if type(st) == "table" and type(st.level) == "number" then
		playerLevel = st.level
	end
end)

-- 그 몬스터가 나오는 사냥터들: { at, count(그 몬스터 칸 수), minLevel(지역 추천 최소 레벨) }. 토벌 보스는 거처(lair)
local function huntSpotsOf(monsterId)
	local spots = {}
	local def = MonsterData[monsterId]
	if def and def.lair then
		table.insert(spots, { at = def.mapLair or def.lair, count = 1 }) -- 던전 보스는 바깥 입구
	end
	for _, r in ipairs(WorldMap.regions) do
		for _, h in ipairs(r.hunt or {}) do
			local c = 0
			for _, m in ipairs(h.monsters) do
				if m == monsterId then
					c += 1
				end
			end
			if c > 0 then
				table.insert(spots, { at = h.at, count = c, minLevel = tonumber(tostring(r.level):match("(%d+)")) or 1 })
			end
		end
	end
	return spots
end

local function targetOf(q, from, qi)
	local g = q.goal
	if g.kind == "visit" then
		local r = WorldMap.byId[g.region]
		return r and r.pos
	elseif g.kind == "talk" then
		for _, n in ipairs(WorldConfig.npcs) do
			if n.id == g.npc then
				return n.pos or (WorldConfig.townCenter + (n.offset or Vector3.zero))
			end
		end
	elseif g.kind == "kill" or g.kind == "level" then
		-- 레벨 달성 의뢰: 바로 앞 사냥 의뢰의 몬스터 사냥터를 알려 준다 (어디서 수련할지 몰라 헤매지 않게)
		local monster = g.monster
		if g.kind == "level" then
			for i = (qi or 1) - 1, 1, -1 do
				local prev = QuestData.get(i)
				if prev and prev.goal.kind == "kill" then
					monster = prev.goal.monster
					break
				end
			end
			if not monster then
				return nil
			end
		end
		-- 가까우면서 그 몬스터가 많은 사냥터 (거리 ÷ 칸 수가 가장 작은 곳)
		--   예전에는 가장 가까운 곳만 골라, 그 몬스터가 한 마리뿐인 사냥터로 보내기도 했다
		local best, bd = nil, math.huge
		for _, sp in ipairs(huntSpotsOf(monster)) do
			local p = sp.at
			local d = ((Vector3.new(p.X, 0, p.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude + 60) / sp.count
			if sp.minLevel and sp.minLevel > playerLevel + 2 then
				d *= 4 -- 추천 레벨보다 한참 높은 지역은 되도록 피한다 (Lv11에 Lv20~28 모용세가로 보내지 않게)
			end
			if d < bd then
				best, bd = p, d
			end
		end
		return best
	end
	return nil
end

local DIRS = { "북", "북동", "동", "남동", "남", "남서", "서", "북서" }
local function directionText(from, to)
	local dx, dz = to.X - from.X, to.Z - from.Z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 25 then
		return "목적지 근처"
	end
	-- -Z = 북쪽, +X = 동쪽
	local ang = math.deg(math.atan2(dx, -dz)) % 360
	local dir = DIRS[math.floor((ang + 22.5) / 45) % 8 + 1]
	return string.format("→ %s쪽으로 약 %d보", dir, math.floor(dist / 3 + 0.5))
end

---------------------------------------------------------------------
-- 상태 반영
---------------------------------------------------------------------
local cur = { i = 0, n = 0, done = false }

local function refresh()
	local q = QuestData.get(cur.i)
	if not q then
		if cur.i == 0 and panel.Visible then
			titleLabel.Text = "모든 의뢰를 마쳤다"
			descLabel.Text = "새 의뢰를 준비 중이다."
			goalLabel.Text = ""
			hintLabel.Text = ""
			rewardLabel.Text = ""
			claimBtn.Visible = false
		end
		player:SetAttribute("QuestTarget", nil)
		return
	end
	titleLabel.Text = q.title
	-- 의뢰를 준 사람의 한마디 (Story.quests): 예전엔 채팅에 한 번 지나가서 줄거리를 놓치기 쉬웠다
	local sl = Story.quests[q.id]
	local said = sl and (cur.done and sl.done or sl.start)
	if said then
		local who, line = sl.who, said
		local sp, rest = said:match("^%((.-)%)%s*(.+)$")
		if sp then
			who, line = sp, rest
		end
		descLabel.Text = string.format('<font color="#D8C39A"><i>「%s」</i> — %s</font>\n%s', line, who, q.desc)
	else
		descLabel.Text = q.desc
	end
	local gt = QuestData.goalText(q, cur.n, names)
	goalLabel.Text = cur.done and ('<font color="#82e696">[완료] ' .. gt .. "</font>") or ("• " .. gt)
	rewardLabel.Text = "보상: " .. QuestData.rewardText(q, itemNames)
	claimBtn.Visible = cur.done
end

---------------------------------------------------------------------
-- 장 제목 카드: 새 장에 들어서면 화면 가운데에 5초 (먹 띠 + 장 번호 + 제목 + 줄거리)
---------------------------------------------------------------------
local cardGui = make("ScreenGui", { Name = "StoryCard", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = true, Enabled = false }, player:WaitForChild("PlayerGui"))
local band = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.new(1, 0, 0, isMobile and 150 or 190),
	BackgroundColor3 = Color3.fromRGB(14, 10, 8), BackgroundTransparency = 1, BorderSizePixel = 0,
}, cardGui)
make("UIGradient", {
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.15), NumberSequenceKeypoint.new(0.78, 0.15), NumberSequenceKeypoint.new(1, 1) }),
}, band)
local function cardText(y, h, size, color, font)
	return make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.new(0.9, 0, 0, h),
		BackgroundTransparency = 1, Text = "", TextSize = size, Font = font, TextColor3 = color, TextTransparency = 1,
		TextWrapped = true, TextStrokeTransparency = 1, TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
	}, band)
end
local cardNo = cardText(isMobile and 10 or 16, 20, isMobile and 14 or 16, Color3.fromRGB(200, 160, 90), Enum.Font.GothamBold)
local cardTitle = cardText(isMobile and 30 or 40, isMobile and 34 or 44, isMobile and 28 or 38, Color3.fromRGB(245, 214, 140), Enum.Font.Antique)
local cardBody = cardText(isMobile and 70 or 92, isMobile and 72 or 86, isMobile and 12 or 15, Color3.fromRGB(225, 212, 190), Enum.Font.Gotham)
local cardToken = 0
local function showChapter(c)
	local ch = Story.chapters[c]
	if not ch then
		return
	end
	cardToken += 1
	local token = cardToken
	cardNo.Text = "— " .. ch.no .. " —"
	cardTitle.Text = ch.title
	cardBody.Text = ch.text
	cardGui.Enabled = true
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad)
	TweenService:Create(band, info, { BackgroundTransparency = 0 }):Play()
	for _, l in ipairs({ cardNo, cardTitle, cardBody }) do
		TweenService:Create(l, info, { TextTransparency = 0, TextStrokeTransparency = 0.6 }):Play()
	end
	Sfx.play2D("levelup", 0.7)
	task.delay(6, function()
		if token ~= cardToken then
			return
		end
		local out = TweenInfo.new(1.2, Enum.EasingStyle.Quad)
		TweenService:Create(band, out, { BackgroundTransparency = 1 }):Play()
		for _, l in ipairs({ cardNo, cardTitle, cardBody }) do
			TweenService:Create(l, out, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
		task.delay(1.3, function()
			if token == cardToken then
				cardGui.Enabled = false
			end
		end)
	end)
end
-- 개발 시험: player:SetAttribute("StoryCardTest", 장 번호)
player:GetAttributeChangedSignal("StoryCardTest"):Connect(function()
	showChapter(player:GetAttribute("StoryCardTest"))
end)

local shownChapter = nil
updateRemote.OnClientEvent:Connect(function(i, n, done)
	local wasDone = cur.done
	local oldI = cur.i
	cur.i, cur.n, cur.done = i, n, done
	panel.Visible = true
	-- 지금 장: 의뢰창 머리 + NPC 대사용 속성. 장이 바뀌었으면 (또는 새 캐릭터의 첫 의뢰면) 제목 카드
	if i and i > 0 then
		local c = Story.chapterOf(i)
		local ch = Story.chapters[c]
		headerText.Text = ch and ("◆ " .. ch.no .. " · " .. ch.title) or "◆ 의뢰"
		player:SetAttribute("StoryChapter", c)
		if (shownChapter and c > shownChapter) or (shownChapter == nil and i == 1 and n == 0) then
			task.delay(shownChapter and 1.5 or 3, showChapter, c)
		end
		shownChapter = c
	end
	refresh()
	if done and not wasDone and oldI == i then
		Sfx.play2D("coin")
	end
end)

claimBtn.MouseButton1Click:Connect(function()
	if cur.done then
		claimRemote:FireServer()
		Sfx.play2D("levelup", 1.25)
	end
end)

-- 말을 걸어야 하는 NPC 머리 위에 금색 ❗ (위아래로 둥실). 누구에게 가야 하는지 한눈에 보이게
local marker = Instance.new("BillboardGui")
marker.Name = "QuestMarker"
marker.Size = UDim2.fromOffset(44, 54)
marker.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
marker.AlwaysOnTop = true
marker.LightInfluence = 0
marker.MaxDistance = 220
marker.ResetOnSpawn = false
local mark = Instance.new("TextLabel")
mark.Size = UDim2.fromScale(1, 1)
mark.BackgroundTransparency = 1
mark.Font = Enum.Font.GothamBlack
mark.Text = "!"
mark.TextScaled = true
mark.TextColor3 = Color3.fromRGB(255, 214, 92)
mark.TextStrokeColor3 = Color3.fromRGB(70, 34, 10)
mark.TextStrokeTransparency = 0
mark.AutoLocalize = false
mark.Parent = marker
marker.Parent = player:WaitForChild("PlayerGui")
local function updateMarker(q)
	local npc = nil
	if q and not cur.done and q.goal.kind == "talk" then
		local folder = workspace:FindFirstChild("NPCs")
		local m = folder and folder:FindFirstChild(q.goal.npc)
		npc = m and (m:FindFirstChild("Head") or m.PrimaryPart)
	end
	marker.Adornee = npc
	marker.Enabled = npc ~= nil
end
game:GetService("RunService").RenderStepped:Connect(function()
	if marker.Enabled then
		marker.StudsOffsetWorldSpace = Vector3.new(0, 3.4 + math.sin(os.clock() * 3) * 0.35, 0)
	end
end)

-- 방향·거리 안내 + 지도 표시용 목적지 (0.5초마다)
task.spawn(function()
	while true do
		task.wait(0.5)
		local q = QuestData.get(cur.i)
		updateMarker(q)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		-- 본거지 대전 안은 맵 밖 먼 곳에 있다: 거리·방향은 바깥 정문 기준으로 (안 그러면 "2018보" 같은 엉뚱한 값)
		local here = root and root.Position
		local inHq = player:GetAttribute("InHq")
		local hqState = inHq and ReplicatedStorage:FindFirstChild("HqState")
		local gate = hqState and hqState:GetAttribute(inHq .. "_gate")
		if typeof(gate) == "Vector3" then
			here = gate
		end
		-- 던전 안도 맵 밖: 바깥 입구 기준
		local dg = player:GetAttribute("InDungeon")
		local dgGate = dg and ReplicatedStorage:GetAttribute("DG_" .. dg .. "_Gate")
		if typeof(dgGate) == "Vector3" then
			here = dgGate
		end
		if q and root and not cur.done then
			local t = targetOf(q, here, cur.i)
			player:SetAttribute("QuestTarget", t)
			hintLabel.Text = t and directionText(here, t) or ""
			if t and q.goal.kind == "level" and hintLabel.Text ~= "목적지 근처" then
				hintLabel.Text = hintLabel.Text .. " (추천 사냥터)"
			end
		else
			player:SetAttribute("QuestTarget", nil)
			hintLabel.Text = ""
		end
		hintLabel.Visible = hintLabel.Text ~= ""
	end
end)
