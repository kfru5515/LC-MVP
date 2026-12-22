-- Script | 위치: ServerScriptService > Hq
-- 문파·세가 본거지: 대전 안으로 들어가기/나오기, 장문인(가주) NPC, 점령전, 가호.
--
--  들어가기 : 바깥 본거지 정전의 "HqEntrance" 문 → 대전 내부(workspace.World.HqInteriors.<id>)의 "HqSpawn"
--  나오기   : 대전 안 "HqExit" 문 → 바깥 정전 문 앞
--  장문인   : 대전 안 "MasterSpot" 자리에 세운다 (WorldConfig.npcs 중 hq가 있는 것, kind = "master")
--  점령전   : 대전 안 "HqSeal"(문파 인장석)을 WorldConfig.hq.captureHold초 동안 눌러 버티면
--             그 플레이어의 문파(data.clan)가 본거지를 차지한다. 버티는 동안 피해를 받으면 실패.
--             점령 직후 protectSeconds 동안은 다시 빼앗을 수 없다. 점령 현황은 DataStore에 저장된다.
--             인장석 둘레의 호법 무사(MonsterSpawner, Attribute "HqId")를 모두 쓰러뜨려야 점령할 수 있다.
--  가호     : 장문인에게 받는 버프. 점령 문파원은 무료, 그 밖에는 blessCost 금전.
--  녹봉     : incomeInterval마다 본거지 하나당 incomeGold 금전을 접속한 점령 문파원에게 지급.
--  사냥 보너스: GameServer가 처리 (본거지 근처에서 점령 문파원 경험치·금전 +huntBonus).
--  현황 공유: ReplicatedStorage.HqState 의 속성  <id>_owner (문파 이름) / <id>_until (보호 끝나는 os.time)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local NpcLooks = require(ReplicatedStorage:WaitForChild("NpcLooks"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local npcOpenRemote = remotes:WaitForChild("NpcOpen")
local hqServiceRemote = Instance.new("RemoteEvent")
hqServiceRemote.Name = "HqService" -- C -> S (본거지 id, "bless")
hqServiceRemote.Parent = remotes

local talkedEvent = ServerStorage:FindFirstChild("NpcTalked")
if not talkedEvent then
	talkedEvent = Instance.new("BindableEvent")
	talkedEvent.Name = "NpcTalked"
	talkedEvent.Parent = ServerStorage
end

local state = Instance.new("Folder")
state.Name = "HqState"
state.Parent = ReplicatedStorage

local CFG = WorldConfig.hq
local MASTER_RANGE = 24

local world = workspace:WaitForChild("World")
local interiors = world:WaitForChild("HqInteriors", 30)
local villages = world:WaitForChild("Villages")
local npcFolder = workspace:FindFirstChild("NPCs") or Instance.new("Folder")
npcFolder.Name = "NPCs"
npcFolder.Parent = workspace

local mastersByHq = {}
for _, def in ipairs(WorldConfig.npcs) do
	if def.hq then
		mastersByHq[def.hq] = def
	end
end

---------------------------------------------------------------------
-- 점령 현황 저장
---------------------------------------------------------------------
local store
pcall(function()
	store = DataStoreService:GetDataStore("HqOwners_v1")
end)
local owners = {} -- [id] = { clan = 문파 이름, since = os.time() }

local function publish(id)
	local o = owners[id]
	state:SetAttribute(id .. "_owner", o and o.clan or "")
	state:SetAttribute(id .. "_until", o and (o.since + CFG.protectSeconds) or 0)
end

-- 서버가 여러 개라 전체 표를 덮어쓰면 다른 서버의 점령이 지워진다: 바뀐 본거지 한 곳만 합쳐 쓴다
local function saveOwners(id)
	if not store then
		return
	end
	local mine = owners[id]
	task.spawn(function()
		pcall(function()
			store:UpdateAsync("owners", function(old)
				old = type(old) == "table" and old or {}
				local cur = old[id]
				if type(cur) == "table" and type(cur.since) == "number" and mine and cur.since > mine.since then
					return nil -- 다른 서버가 더 나중에 점령했다
				end
				old[id] = mine
				return old
			end)
		end)
	end)
end

if store then
	local ok, saved = pcall(function()
		return store:GetAsync("owners")
	end)
	if ok and type(saved) == "table" then
		owners = saved
	end
end

---------------------------------------------------------------------
-- 순간이동 (StreamingEnabled라서 목적지 주변을 먼저 불러온다)
---------------------------------------------------------------------
local function teleport(player, cf)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 5)
	end)
	char:PivotTo(cf + Vector3.new(0, 3, 0))
end

local function prompt(parent, action, object, hold, dist)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object or ""
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = dist or 10
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

---------------------------------------------------------------------
-- 장문인 NPC (NpcLooks: 문파별 복식으로 정좌)
---------------------------------------------------------------------
local function buildMaster(def, spot, color)
	local model = Instance.new("Model")
	model.Name = def.id
	-- 방석 위에 정좌한 장문인: 문파마다 다른 복식 (NpcLooks.STYLES.master_<문파>)
	local style = NpcLooks.STYLES[def.id] or { robe = color, trim = Color3.fromRGB(214, 170, 70), beard = "long", beardColor = Color3.fromRGB(235, 235, 235), hat = "taoist", old = true }
	local torso, head = NpcLooks.build(model, spot, style, "sit")
	model.PrimaryPart = torso

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 220, 0, 40)
	gui.StudsOffset = Vector3.new(0, 2.4, 0)
	gui.MaxDistance = 80
	gui.Adornee = head
	gui.Parent = head -- 모델에 두면 대전이 스트리밍으로 빠졌을 때 이름표가 원점(시작 광장)에 뜬다
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = def.icon .. " " .. def.name
	label.TextColor3 = Color3.fromRGB(255, 225, 140)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.Parent = gui

	prompt(torso, "대화", def.name, 0, 14).Triggered:Connect(function(player)
		npcOpenRemote:FireClient(player, def.id)
		talkedEvent:Fire(player, def.id)
	end)
	model.Parent = npcFolder
	return model
end

---------------------------------------------------------------------
-- 바깥 본거지 이름표에 점령 문파 표시
---------------------------------------------------------------------
local function ownerLabel(id)
	for _, v in ipairs(villages:GetChildren()) do
		if v:GetAttribute("RegionId") == id then
			local gui = v:FindFirstChild("NameAnchor") and v.NameAnchor:FindFirstChildWhichIsA("BillboardGui", true)
				or v:FindFirstChildWhichIsA("BillboardGui", true)
			if gui then
				local l = gui:FindFirstChild("OwnerLabel")
				if not l then
					l = Instance.new("TextLabel")
					l.Name = "OwnerLabel"
					l.AutoLocalize = false -- 플레이어가 지은 문파 이름
					l.BackgroundTransparency = 1
					l.AnchorPoint = Vector2.new(0.5, 0)
					l.Position = UDim2.new(0.5, 0, 1, 0)
					l.Size = UDim2.new(1, 0, 0, 22)
					l.Font = Enum.Font.GothamBold
					l.TextSize = 16
					l.TextColor3 = Color3.fromRGB(255, 120, 100)
					l.TextStrokeTransparency = 0.3
					l.Parent = gui
				end
				return l
			end
		end
	end
end

local function refreshOwnerVisuals(id)
	publish(id)
	local o = owners[id]
	local l = ownerLabel(id)
	if l then
		l.Text = o and ("⚑ 점령: [" .. o.clan .. "]") or ""
	end
	local inside = interiors and interiors:FindFirstChild(id)
	local banner = inside and inside:FindFirstChild("OwnerBanner", true)
	if banner then
		local t = banner:FindFirstChildWhichIsA("TextLabel", true)
		if t then
			t.Text = o and ("점령 문파\n" .. o.clan) or "주인 없는 본거지"
		end
	end
end

---------------------------------------------------------------------
-- 본거지마다 연결
---------------------------------------------------------------------
local holding = {} -- [player] = { id, hp }

-- 살아 있는 호법 무사 수
local function guardsAlive(id)
	local n = 0
	local folder = workspace:FindFirstChild("Monsters")
	if folder then
		for _, m in ipairs(folder:GetChildren()) do
			if m:GetAttribute("HqId") == id then
				local hum = m:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					n += 1
				end
			end
		end
	end
	return n
end

local function regionName(id)
	local r = WorldMap.byId[id]
	return r and r.name or id
end

local function setup(v)
	local id = v:GetAttribute("RegionId")
	local r = id and WorldMap.byId[id]
	if not r or not r.hq then
		return
	end
	local entrance = v:FindFirstChild("HqEntrance")
	local inside = interiors and interiors:FindFirstChild(id)
	if not (entrance and inside) then
		warn("[Hq] 본거지 준비 안 됨:", id, entrance, inside)
		return
	end
	local spawn = inside:FindFirstChild("HqSpawn")
	local exitDoor = inside:FindFirstChild("HqExit")
	local seal = inside:FindFirstChild("HqSeal")
	local spot = inside:FindFirstChild("MasterSpot")

	-- 들어가기 / 나오기 (예전 빈 "본거지 입장" 버튼이 남아 있으면 같은 E 키를 두고 겹치므로 지운다)
	for _, old in ipairs(entrance:GetChildren()) do
		if old:IsA("ProximityPrompt") then
			old:Destroy()
		end
	end
	prompt(entrance, "들어가기", r.name .. " 대전", 0.3, 12).Triggered:Connect(function(player)
		if spawn then
			teleport(player, spawn.CFrame)
			player:SetAttribute("InHq", id) -- 클라이언트 DayNight가 실내 조명으로 바꾼다
		end
	end)
	if exitDoor then
		prompt(exitDoor, "나가기", r.name, 0.3, 12).Triggered:Connect(function(player)
			local out = entrance.CFrame * CFrame.new(0, -entrance.Size.Y / 2, -10) -- 문 아래 바닥 높이
			teleport(player, CFrame.lookAt(out.Position, out.Position + entrance.CFrame.LookVector)) -- 정전 앞(-Z)이 바깥
			player:SetAttribute("InHq", nil)
		end)
	end

	-- 장문인
	local def = mastersByHq[id]
	if def and spot then
		-- 대전 안쪽 옥좌 위에 앉힌다 (MasterSpot 뒤 4스터드, 좌석 높이): 앞의 인장석에 가려지지 않게
		buildMaster(def, spot.CFrame * CFrame.new(0, 2.2, 3.6), r.color or Color3.fromRGB(120, 40, 34))
	end

	-- 점령전: 문파 인장석
	if seal then
		local p = prompt(seal, "점령", "문파 인장석", CFG.captureHold, 12)
		p.PromptButtonHoldBegan:Connect(function(player)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			holding[player] = { id = id, hp = hum and hum.Health or 0 }
			local data = Api.getData(player)
			local o = owners[id]
			local guards = guardsAlive(id)
			if guards > 0 and data and data.clan and not (o and o.clan == data.clan) then
				Api.notify(player, "호법 무사 " .. guards .. "명이 인장석을 지키고 있습니다. 먼저 모두 쓰러뜨리세요!")
			elseif data and data.clan then
				-- 같은 본거지 안의 모두에게 경고
				for _, other in ipairs(Players:GetPlayers()) do
					local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
					if root and (root.Position - seal.Position).Magnitude < 150 and other ~= player then
						Api.notify(other, "⚠ [" .. data.clan .. "] " .. player.DisplayName .. "님이 인장석을 점령하려 합니다!")
					end
				end
			end
		end)
		p.PromptButtonHoldEnded:Connect(function(player)
			-- 서버에서는 HoldEnded가 Triggered보다 먼저 온다. 바로 지우면 점령이 늘 실패하므로
			-- 끝난 시각만 적어 두고, Triggered가 곧바로 오지 않으면 그때 지운다.
			local h = holding[player]
			if h then
				h.ended = os.clock()
				task.delay(0.5, function()
					if holding[player] == h then
						holding[player] = nil
					end
				end)
			end
		end)
		p.Triggered:Connect(function(player)
			local h = holding[player]
			holding[player] = nil
			local data = Api.getData(player)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not data or not hum or hum.Health <= 0 then
				return
			end
			if not data.clan then
				Api.notify(player, "본거지를 점령하려면 문파에 소속되어 있어야 합니다. (문주는 캐릭터 창에서 문파를 만들 수 있어요)")
				return
			end
			local o = owners[id]
			if o and o.clan == data.clan then
				Api.notify(player, "이미 [" .. data.clan .. "] 문파의 본거지입니다.")
				return
			end
			if o and os.time() < o.since + CFG.protectSeconds then
				local left = o.since + CFG.protectSeconds - os.time()
				Api.notify(player, string.format("점령 직후 보호 중입니다. %d분 %d초 뒤에 다시 도전하세요.", left // 60, left % 60))
				return
			end
			local guards = guardsAlive(id)
			if guards > 0 then
				Api.notify(player, "호법 무사 " .. guards .. "명이 남아 있어 점령할 수 없습니다.")
				return
			end
			if not h or h.id ~= id or hum.Health < h.hp - 0.5 then
				Api.notify(player, "인장석을 지키는 동안 피해를 받아 점령에 실패했습니다!")
				return
			end
			owners[id] = { clan = data.clan, since = os.time() }
			saveOwners(id)
			refreshOwnerVisuals(id)
			for _, other in ipairs(Players:GetPlayers()) do
				Api.notify(other, "⚔ [" .. data.clan .. "] 문파가 " .. regionName(id) .. "을(를) 점령했습니다!")
			end
			-- 인장석이 번쩍
			local light = seal:FindFirstChildWhichIsA("PointLight")
			if light then
				light.Brightness = 6
				task.delay(1.2, function()
					light.Brightness = 1
				end)
			end
		end)
	end
	refreshOwnerVisuals(id)
end

for _, v in ipairs(villages:GetChildren()) do
	task.spawn(setup, v)
end

---------------------------------------------------------------------
-- 가호 (장문인 대화창의 버튼)
---------------------------------------------------------------------
hqServiceRemote.OnServerEvent:Connect(function(player, id, action)
	if typeof(id) ~= "string" or action ~= "bless" then
		return
	end
	local def = mastersByHq[id]
	local data = Api.getData(player)
	local model = def and npcFolder:FindFirstChild(def.id)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (data and model and model.PrimaryPart and root) or (model.PrimaryPart.Position - root.Position).Magnitude > MASTER_RANGE then
		return
	end
	local o = owners[id]
	local free = o and data.clan and o.clan == data.clan
	if not free then
		if data.gold < CFG.blessCost then
			Api.notify(player, "금전이 부족합니다. (" .. CFG.blessCost .. " 금전)")
			return
		end
		data.gold -= CFG.blessCost
	end
	local b = CFG.blessBuff
	Api.addBuff(player, "hq_bless", {
		name = regionName(id) .. " 가호",
		duration = CFG.blessDuration,
		dmg = b.dmg,
		hit = b.hit,
		speed = b.speed,
	})
	Api.notify(player, regionName(id) .. "의 가호를 받았습니다. (" .. math.floor(CFG.blessDuration / 60) .. "분)" .. (free and " — 점령 문파원 무료" or ""))
	Api.pushState(player)
end)

Players.PlayerRemoving:Connect(function(player)
	holding[player] = nil
end)

---------------------------------------------------------------------
-- 다른 서버의 점령을 주기적으로 받아온다 (더 나중의 점령이 이긴다). Studio는 서버가 하나뿐이라 하지 않는다
---------------------------------------------------------------------
if store and not game:GetService("RunService"):IsStudio() then
	task.spawn(function()
		while true do
			task.wait(60)
			local ok, saved = pcall(function()
				return store:GetAsync("owners")
			end)
			if ok and type(saved) == "table" then
				for id, o in pairs(saved) do
					local cur = owners[id]
					if type(o) == "table" and type(o.since) == "number" and (not cur or o.since > cur.since) then
						owners[id] = o
						refreshOwnerVisuals(id)
					end
				end
			end
		end
	end)
end

---------------------------------------------------------------------
-- 문파 녹봉: 주기마다 점령한 본거지 수만큼 접속 중인 문파원에게 금전
---------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(CFG.incomeInterval or 600)
		local count = {} -- [문파 이름] = 점령 본거지 수
		for _, o in pairs(owners) do
			count[o.clan] = (count[o.clan] or 0) + 1
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local data = Api.getData(player)
			local n = data and data.clan and count[data.clan]
			if n and n > 0 then
				local gold = n * (CFG.incomeGold or 100)
				data.gold += gold
				Api.notify(player, string.format("⚑ [%s] 본거지 %d곳의 녹봉 %d 금전을 받았습니다.", data.clan, n, gold))
				Api.pushState(player)
			end
		end
	end
end)

-- 죽거나 다른 곳으로 옮겨지면(부활·순간이동) 실내 표시를 지운다
local function watchInHq(player)
	player.CharacterAdded:Connect(function()
		player:SetAttribute("InHq", nil)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do
	watchInHq(p)
end
Players.PlayerAdded:Connect(watchInHq)
