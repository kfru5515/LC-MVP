-- Script | 위치: ServerScriptService > SectArts
-- 문파 비전(秘傳) 시련·전수·장착. 목록과 효과는 ReplicatedStorage.SectArts, 효과 반영은 GameServer(Api.refreshStats).
--   장문인 대화창(HUD)의 버튼 → Remotes.SectArt:FireServer(문파 id, action)
--     "trial"   : 시련 받기 (레벨이 되고, 아직 안 배웠을 때). 다른 시련 중이면 그것을 버리고 새로 받는다
--     "learn"   : 시련을 마쳤으면 전수 (그 문파 장문인 앞에서만)
--     "equip"   : 배운 비전 장착 (아무 장문인 앞에서나, 칸이 차 있으면 가장 먼저 낀 것을 빼고)
--     "unequip" : 장착 해제
--   시련 진행: 몬스터 처치(ServerStorage.MonsterKilled) 때 trial.monsters 중 하나면 +1

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local SectArts = require(ReplicatedStorage:WaitForChild("SectArts"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local MASTER_RANGE = 26

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local artRemote = remotes:FindFirstChild("SectArt") or Instance.new("RemoteEvent")
artRemote.Name = "SectArt" -- C -> S (문파 id, action)
artRemote.Parent = remotes

local masterIdOf = {} -- [문파 id] = 장문인 NPC id
local sectName = {} -- [문파 id] = 장문인 이름 앞부분 (알림용)
for _, npc in ipairs(WorldConfig.npcs) do
	if npc.kind == "master" and npc.hq then
		masterIdOf[npc.hq] = npc.id
	end
end
local regionName = {}
for _, r in ipairs(require(ReplicatedStorage:WaitForChild("WorldMap")).regions) do
	regionName[r.id] = r.name
end
for _, a in ipairs(SectArts.list) do
	sectName[a.sect] = regionName[a.sect] or a.sect
end

local function artsOf(data)
	if type(data.arts) ~= "table" then
		data.arts = { learned = {}, equipped = {} }
	end
	data.arts.learned = data.arts.learned or {}
	data.arts.equipped = data.arts.equipped or {}
	return data.arts
end

-- 지금 서 있는 곳 가까이에 있는 장문인의 문파 id (없으면 nil)
local function nearMaster(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local folder = workspace:FindFirstChild("NPCs")
	if not (root and folder) then
		return nil
	end
	for sect, npcId in pairs(masterIdOf) do
		local m = folder:FindFirstChild(npcId)
		if m and m.PrimaryPart and (m.PrimaryPart.Position - root.Position).Magnitude <= MASTER_RANGE then
			return sect
		end
	end
end

local function monsterNames(art)
	local names = {}
	for _, id in ipairs(art.trial.monsters) do
		local d = MonsterData[id]
		table.insert(names, d and d.name or id)
	end
	return table.concat(names, "·")
end

local function changed(player)
	if Api.refreshStats then
		Api.refreshStats(player) -- 최대 체력·이동·받는 피해 다시 계산 + 상태 전송
	else
		Api.pushState(player)
	end
end

artRemote.OnServerEvent:Connect(function(player, sect, action)
	if typeof(sect) ~= "string" or typeof(action) ~= "string" then
		return
	end
	local art = SectArts.bySect[sect]
	local data = Api.getData(player)
	if not (art and data) then
		return
	end
	local here = nearMaster(player)
	if not here then
		return
	end
	local a = artsOf(data)
	if action == "trial" then
		if here ~= sect or a.learned[sect] then
			return
		end
		if (data.level or 1) < art.level then
			Api.notify(player, string.format("%s의 시련은 Lv.%d부터 받을 수 있습니다.", sectName[sect], art.level))
			return
		end
		a.trial = { sect = sect, n = 0 }
		Api.notify(player, string.format("【%s 시련】 %s %d마리를 처치하고 돌아오라.", sectName[sect], monsterNames(art), art.trial.count))
		Api.pushState(player)
	elseif action == "learn" then
		local t = a.trial
		if here ~= sect or a.learned[sect] or not (t and t.sect == sect and t.n >= art.trial.count) then
			return
		end
		a.learned[sect] = true
		a.trial = nil
		-- 빈 칸이 있으면 바로 장착
		if #a.equipped < SectArts.slots(data.level) then
			table.insert(a.equipped, sect)
		end
		Api.notify(player, string.format("【비전 전수】 %s「%s(%s)」 — %s", sectName[sect], art.name, art.han, art.desc))
		if Api.addRecord then
			Api.addRecord(player, data, nil, 0) -- 비전 수 칭호 확인
		end
		changed(player)
	elseif action == "equip" then
		if not a.learned[sect] or table.find(a.equipped, sect) then
			return
		end
		local slots = SectArts.slots(data.level)
		while #a.equipped >= slots do
			table.remove(a.equipped, 1)
		end
		table.insert(a.equipped, sect)
		Api.notify(player, string.format("비전 「%s」 장착 (%d/%d)", art.name, #a.equipped, slots))
		changed(player)
	elseif action == "unequip" then
		local i = table.find(a.equipped, sect)
		if i then
			table.remove(a.equipped, i)
			Api.notify(player, string.format("비전 「%s」 해제", art.name))
			changed(player)
		end
	end
end)

-- 시련 진행: 몬스터 처치
ServerStorage:WaitForChild("MonsterKilled").Event:Connect(function(userId, monsterId)
	local player = userId and Players:GetPlayerByUserId(userId)
	local data = player and Api.getData(player)
	local t = data and type(data.arts) == "table" and data.arts.trial
	if not t then
		return
	end
	local art = SectArts.bySect[t.sect]
	if not art or t.n >= art.trial.count or not table.find(art.trial.monsters, monsterId) then
		return
	end
	t.n += 1
	if t.n >= art.trial.count then
		Api.notify(player, string.format("【%s 시련】 완료! 장문인에게 돌아가 「%s」를 전수받으세요.", sectName[t.sect], art.name))
		Api.pushState(player)
	elseif t.n % 5 == 0 then
		Api.notify(player, string.format("【%s 시련】 %d / %d", sectName[t.sect], t.n, art.trial.count))
		Api.pushState(player)
	end
end)
