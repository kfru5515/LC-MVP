-- Script | 위치: ServerScriptService > Wanderers
-- 강호인: 들판의 구파일방·오대세가 무인 (목록 ReplicatedStorage.Wanderers, 모습은 Npcs 스크립트가 세운다).
-- 대화창(HUD) 버튼 → Remotes.WandererAct:FireServer(npc id, action)
--   "duel"    : 비무. 무인이 사라지고 그 자리에 비무 상대(MonsterData duel_<문파>)가 나온다
--   "provoke" : 시비. 싸움은 같지만 화를 내며 덤비고, 이기면 협의 -10
--   "quest"   : 부탁 받기 (data.wq = { npc, n }) — 한 번에 하나, 다른 부탁 중이면 바뀐다
--   "claim"   : 부탁을 마쳤으면 보상 (data.wqDone[npc] = 끝낸 시각 → COOLDOWN 뒤 다시)
-- 비무 결과: 비무 상대를 쓰러뜨리면 무인이 승복하고 보상(경험치·금전은 처치로 이미 받음 + 주문서 확률 + 그 문파 비전 시련 +5).
--   도전자가 쓰러지거나 멀리 가거나 DUEL_TIME이 지나면 무인이 물러나 원래 자리로 돌아온다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Wanderers = require(ReplicatedStorage:WaitForChild("Wanderers"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local SectArts = require(ReplicatedStorage:WaitForChild("SectArts"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local TALK_RANGE = 16
local LEAVE_RANGE = 90 -- 도전자가 이만큼 멀어지면 비무가 끝난다

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actRemote = remotes:FindFirstChild("WandererAct") or Instance.new("RemoteEvent")
actRemote.Name = "WandererAct"
actRemote.Parent = remotes

local hidden = ServerStorage:FindFirstChild("HiddenNpcs") or Instance.new("Folder")
hidden.Name = "HiddenNpcs"
hidden.Parent = ServerStorage

local duels = {} -- [npc id] = { player, model, npcModel, provoked, endAt }
local duelCooldown = {} -- [userId .. npcId] = 다시 비무할 수 있는 시각

local function npcModel(id)
	local f = workspace:FindFirstChild("NPCs")
	return f and f:FindFirstChild(id)
end

local function rootOf(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

local function near(player, w)
	local m = npcModel(w.id)
	local r = rootOf(player)
	return m and r and (m:GetPivot().Position - r.Position).Magnitude <= TALK_RANGE, m
end

-- 무인을 원래 자리로 되돌린다
local function endDuel(w, text)
	local d = duels[w.id]
	if not d then
		return
	end
	duels[w.id] = nil
	if d.model and d.model.Parent then
		local despawn = ServerStorage:FindFirstChild("DespawnDuel")
		if despawn then
			despawn:Invoke(d.model)
		end
	end
	if d.npcModel then
		d.npcModel.Parent = workspace:FindFirstChild("NPCs")
	end
	if text and d.player and d.player.Parent then
		Api.notify(d.player, string.format("%s: \"%s\"", w.name, text))
	end
end

local function startDuel(player, w, provoked)
	if duels[w.id] then
		Api.notify(player, w.name .. "은(는) 지금 다른 이와 겨루는 중이다.")
		return
	end
	local key = player.UserId .. w.id
	if (duelCooldown[key] or 0) > os.clock() then
		Api.notify(player, string.format("%s: \"조금 쉬었다 하세. (%d초 뒤)\"", w.name, math.ceil(duelCooldown[key] - os.clock())))
		return
	end
	local ok, m = near(player, w)
	if not ok then
		return
	end
	local spawn = ServerStorage:FindFirstChild("SpawnDuel")
	if not spawn then
		return
	end
	local pos = m:GetPivot().Position
	m.Parent = hidden -- 무인은 잠시 숨고, 그 자리에 비무 상대가 선다
	local model = spawn:Invoke(w.duelId, pos)
	if not model then
		m.Parent = workspace:FindFirstChild("NPCs")
		return
	end
	duelCooldown[key] = os.clock() + Wanderers.DUEL_COOLDOWN
	duels[w.id] = { player = player, model = model, npcModel = m, provoked = provoked, endAt = os.clock() + Wanderers.DUEL_TIME }
	Api.notify(player, string.format("%s: \"%s\"", w.name, provoked and w.provokeLine or w.duelLine))
	model:SetAttribute("DuelWith", player.UserId)

	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function()
			local d = duels[w.id]
			if not d or d.model ~= model then
				return
			end
			d.model = nil -- MonsterSpawner가 쓰러진 모델을 치운다
			local winner = d.player
			local data = winner and winner.Parent and Api.getData(winner)
			if data then
				local extra = {}
				if math.random() < 0.08 then -- 주문서는 귀하다 (예전 35%)
					Api.addItem(data, "scroll_enhance", 1)
					table.insert(extra, "강화부적 1장")
				end
				-- 그 문파 비전 시련 중이면 +5
				local a = type(data.arts) == "table" and data.arts or nil
				local t = a and a.trial
				local art = SectArts.bySect[w.sect]
				if t and t.sect == w.sect and art and t.n < art.trial.count then
					t.n = math.min(art.trial.count, t.n + 5)
					table.insert(extra, string.format("시련 +5 (%d/%d)", t.n, art.trial.count))
				end
				if d.provoked then
					data.lawful = math.max(-500, (data.lawful or 0) - 10)
					table.insert(extra, "협의 -10")
				end
				task.delay(1.2, function()
					Api.notify(winner, string.format("%s: \"%s\"%s", w.name, w.winLine, #extra > 0 and ("  (" .. table.concat(extra, " · ") .. ")") or ""))
				end)
				Api.pushState(winner)
			end
			task.delay(4, function()
				endDuel(w, nil)
			end)
		end)
	end
end

local function questOf(data)
	return type(data.wq) == "table" and data.wq or nil
end

actRemote.OnServerEvent:Connect(function(player, npcId, action)
	if typeof(npcId) ~= "string" or typeof(action) ~= "string" then
		return
	end
	local w = Wanderers.byId[npcId]
	local data = Api.getData(player)
	if not (w and data) then
		return
	end
	if action == "duel" or action == "provoke" then
		startDuel(player, w, action == "provoke")
		return
	end
	if not near(player, w) then
		return
	end
	data.wqDone = type(data.wqDone) == "table" and data.wqDone or {}
	if action == "quest" then
		local left = (data.wqDone[w.id] or 0) + Wanderers.COOLDOWN - os.time()
		if left > 0 then
			Api.notify(player, string.format("%s: \"지금은 부탁할 일이 없소. (%d분 뒤)\"", w.name, math.ceil(left / 60)))
			return
		end
		data.wq = { npc = w.id, n = 0 }
		local md = MonsterData[w.quest.monster]
		if w.quest.story then
			Api.notify(player, string.format("【%s】 「%s」", w.name, w.quest.story)) -- 무인의 사연
		end
		Api.notify(player, string.format("【%s의 부탁】 %s %d마리", w.name, md and md.name or w.quest.monster, w.quest.count))
		Api.pushState(player)
	elseif action == "claim" then
		local q = questOf(data)
		if not (q and q.npc == w.id and q.n >= w.quest.count) then
			return
		end
		local md = MonsterData[w.quest.monster]
		local exp = math.floor((md and md.exp or 50) * w.quest.count * 1.4)
		local gold = math.floor((md and (md.gold[1] + md.gold[2]) / 2 or 20) * w.quest.count * 1.3)
		data.gold += gold
		-- 주문서는 귀하다: 부탁을 들어주면 넷 중 한 번꼴로 (예전에는 늘)
		local scroll = math.random() < 0.25
		if scroll then
			Api.addItem(data, "scroll_enhance", 1)
		end
		data.wq = nil
		data.wqDone[w.id] = os.time()
		Api.notify(player, string.format("%s: \"%s\"  (경험치 %d · 금전 %d%s)", w.name, w.quest.done, exp, gold, scroll and " · 강화부적 1장" or ""))
		if w.quest.after then
			task.delay(1.5, function()
				if player.Parent then
					Api.notify(player, string.format("【%s】 「%s」", w.name, w.quest.after)) -- 부탁 끝에 드러나는 단서
				end
			end)
		end
		Api.grantExp(player, data, exp)
		Api.pushState(player)
	end
end)

-- 부탁 진행: 몬스터 처치
ServerStorage:WaitForChild("MonsterKilled").Event:Connect(function(userId, monsterId)
	local player = userId and Players:GetPlayerByUserId(userId)
	local data = player and Api.getData(player)
	local q = data and questOf(data)
	local w = q and Wanderers.byId[q.npc]
	if not (w and monsterId == w.quest.monster and q.n < w.quest.count) then
		return
	end
	q.n += 1
	if q.n >= w.quest.count then
		Api.notify(player, string.format("【%s의 부탁】 완료! %s에게 돌아가자.", w.name, w.name))
		Api.pushState(player)
	elseif q.n % 4 == 0 then
		Api.notify(player, string.format("【%s의 부탁】 %d / %d", w.name, q.n, w.quest.count))
		Api.pushState(player)
	end
end)

-- 비무 감시: 도전자가 쓰러지거나 멀어지거나 시간이 다 되면 무인이 물러난다
task.spawn(function()
	while true do
		task.wait(1)
		for id, d in pairs(duels) do
			local w = Wanderers.byId[id]
			if d.model then
				local r = d.player and d.player.Parent and rootOf(d.player)
				local hum = d.player and d.player.Character and d.player.Character:FindFirstChildOfClass("Humanoid")
				local mr = d.model.PrimaryPart
				if not r or not hum or hum.Health <= 0 then
					endDuel(w, "승부는 났소. 다음엔 더 강해져서 오시오.")
				elseif not mr or (mr.Position - r.Position).Magnitude > LEAVE_RANGE then
					endDuel(w, "도망치는 자와는 겨루지 않소.")
				elseif os.clock() > d.endAt then
					endDuel(w, "오늘은 여기까지 합시다. 좋은 승부였소.")
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	for id, d in pairs(duels) do
		if d.player == player then
			endDuel(Wanderers.byId[id], nil)
		end
	end
end)
