-- Script | 위치: ServerScriptService > Quests
-- 의뢰(퀘스트) 진행. 목록은 ReplicatedStorage.QuestData.
-- 캐릭터 데이터에 data.quest = { i = 몇 번째 의뢰, n = 진행 수 } 로 저장된다 (다른 데이터와 함께 DataStore에 저장).
-- 목표를 채우면 추적창의 「보상 받기」로 보상을 받고 다음 의뢰로 넘어간다. (어디서든 받을 수 있음)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local QuestData = require(ReplicatedStorage:WaitForChild("QuestData"))
local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local Story = require(ReplicatedStorage:WaitForChild("Story")) -- 의뢰를 주는 사람의 대사
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local VISIT_RANGE = 70

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	return r
end
local updateRemote = remote("QuestUpdate") -- S -> C (의뢰 번호, 진행 수, 완료 여부) / 모두 끝났으면 번호 = 0
local claimRemote = remote("QuestClaim") -- C -> S

local list = QuestData.main

local indexOf = {} -- [의뢰 id] = 번호
for i, q in ipairs(list) do
	indexOf[q.id] = i
end

local function stateOf(data)
	if type(data.quest) ~= "table" then
		data.quest = { i = 1, n = 0 }
	end
	local st = data.quest
	-- 의뢰 id도 같이 저장한다: 중간에 의뢰를 끼워 넣어 번호가 밀려도 하던 의뢰를 그대로 잇는다
	if st.id and indexOf[st.id] and indexOf[st.id] ~= st.i then
		st.i = indexOf[st.id]
	end
	st.id = list[st.i] and list[st.i].id or nil
	-- 반복 의뢰 구간은 번호가 계속 늘어나기만 한다: 너무 커지지 않게 한 바퀴 안으로 접는다
	local reps = #QuestData.repeatables
	if st.i > #list + reps then
		st.i = #list + (st.i - #list - 1) % reps + 1
	end
	return st
end

local function current(data)
	local st = stateOf(data)
	return QuestData.get(st.i), st
end

local function isComplete(q, st, data)
	if not q then
		return false
	end
	if q.goal.kind == "level" then
		return data.level >= q.goal.level
	end
	return st.n >= QuestData.goalCount(q)
end

local lastSent = {} -- [player] = "i:n:done"
local function send(player, force)
	local data = Api.getData(player)
	if not data then
		return
	end
	local q, st = current(data)
	local done = isComplete(q, st, data)
	local sig = (q and st.i or 0) .. ":" .. st.n .. ":" .. tostring(done)
	if force or lastSent[player] ~= sig then
		-- 새 캐릭터의 첫 의뢰: 안내인의 첫 대사
		if lastSent[player] == nil and q and st.i == 1 and st.n == 0 then
			local line = Story.quests[q.id]
			if line then
				Api.notify(player, Story.say(line.who, line.start))
			end
		end
		lastSent[player] = sig
		updateRemote:FireClient(player, q and st.i or 0, st.n, done)
	end
end

local function progress(player, kind, key)
	local data = Api.getData(player)
	if not data then
		return
	end
	local q, st = current(data)
	if not q or q.goal.kind ~= kind then
		return
	end
	local g = q.goal
	if (kind == "kill" and g.monster == key) or (kind == "talk" and g.npc == key) or (kind == "visit" and g.region == key) then
		local goal = QuestData.goalCount(q)
		if st.n < goal then
			st.n += 1
			if st.n >= goal then
				Api.notify(player, "의뢰 달성: " .. q.title .. " (의뢰창에서 보상을 받으세요)")
			end
			send(player)
		end
	end
end

-- 몬스터 처치
ServerStorage:WaitForChild("MonsterKilled").Event:Connect(function(userId, monsterId)
	local player = userId and Players:GetPlayerByUserId(userId)
	if player then
		progress(player, "kill", monsterId)
	end
end)

-- NPC 대화
ServerStorage:WaitForChild("NpcTalked").Event:Connect(function(player, npcId)
	progress(player, "talk", npcId)
end)

-- 방문 / 레벨 / 캐릭터 선택 직후 상태 전송 (1초마다, 바뀐 것만 보낸다)
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = Api.getData(player)
			if data then
				local q = current(data)
				if q and q.goal.kind == "visit" then
					local region = WorldMap.byId[q.goal.region]
					local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					if region and root then
						local d = Vector3.new(root.Position.X - region.pos.X, 0, root.Position.Z - region.pos.Z).Magnitude
						if d <= VISIT_RANGE then
							progress(player, "visit", q.goal.region)
						end
					end
				end
				send(player)
			else
				lastSent[player] = nil -- 캐릭터 선택 화면: 다음에 고르면 다시 보낸다
			end
		end
	end
end)

-- 보상 받기
local lastClaim = {}
claimRemote.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if lastClaim[player] and now - lastClaim[player] < 0.5 then
		return
	end
	lastClaim[player] = now

	local data = Api.getData(player)
	if not data then
		return
	end
	local q, st = current(data)
	if not isComplete(q, st, data) then
		return
	end

	-- 다음 의뢰로 먼저 넘긴다 (보상 지급 중 오류가 나도 중복 수령 방지)
	st.i += 1
	st.n = 0
	st.id = list[st.i] and list[st.i].id or nil

	local r = q.reward or {}
	local names = {}
	if r.gold then
		data.gold += r.gold
	end
	for _, it in ipairs(r.items or {}) do
		if ItemData.items[it[1]] then
			Api.addItem(data, it[1], it[2])
		end
	end
	-- 직업 무기: 지금 쥔 무기보다 좋으면 바로 바꿔 쥔다 (상점 값으로 비교)
	if r.jobWeapon then
		local list = ItemData.jobWeapons[data.job]
		local id = list and list[r.jobWeapon]
		if id and ItemData.items[id] then
			local it = Api.addItem(data, id, 1)
			local held
			for _, x in ipairs(data.inventory or {}) do
				if x.uid == data.equippedUid then
					held = ItemData.items[x.id]
				end
			end
			if it and (not held or (held.price or 0) < (ItemData.items[id].price or 0)) then
				Api.equipWeapon(player, data, it.uid)
			end
		end
	end
	local itemNames = {}
	for id, def in pairs(ItemData.items) do
		itemNames[id] = def.name
	end
	Api.notify(player, "의뢰 완료: " .. q.title .. " → " .. QuestData.rewardText(q, itemNames))
	local doneLine = Story.quests[q.id]
	if doneLine and doneLine.done then
		Api.notify(player, Story.say(doneLine.who, doneLine.done))
	end
	if r.exp then
		Api.grantExp(player, data, r.exp)
	end
	local nextQ = QuestData.get(st.i) -- 주 의뢰 다음은 반복 의뢰
	if nextQ then
		Api.notify(player, "새 의뢰: " .. nextQ.title)
		local startLine = Story.quests[nextQ.id]
		if startLine then
			Api.notify(player, Story.say(startLine.who, startLine.start))
		end
	end
	Api.pushState(player)
	send(player, true)
end)

Players.PlayerRemoving:Connect(function(player)
	lastSent[player] = nil
	lastClaim[player] = nil
end)
