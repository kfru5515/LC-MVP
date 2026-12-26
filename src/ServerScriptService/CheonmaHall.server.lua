-- Script | 위치: ServerScriptService > CheonmaHall
-- 천마전(天魔殿) 결전 진행 (설정: ReplicatedStorage.CheonmaHall, 건물: tools/_Saewoe S.mogyo / S.hall / S.camp)
--   드나들기 : 총단 천마전 문 "HallDoor" → 맵 밖 천마전 전실 "HallSpawn" / 전실 "HallExit" → 문 앞 "HallDoorOut"
--   차례     : guard(좌우호법이 옥좌 앞을 지킨다) → descend(둘 다 쓰러지면 강림 연출) → demon(천마) → rest(재정비, 결전장 문 봉인) → guard
--              안에 아무도 없이 RESET초가 지나면 guard로 처음부터 (다친 호법·천마는 치우고 새로 세운다)
--   연출     : Remotes.CheonmaEvent (S -> C) { stage = "descend"|"arrive"|"sealed"|"open", pos, dur } → CheonmaFx 클라이언트
--   야영지   : 정문 밖 무림맹 야영지 게시판(CampBoard)에 결전 현황을 적는다. 총단·천마전에서 쓰러지면 야영지에서 일어난다.
--   지도     : ReplicatedStorage 속성 RaidPos(천마전 문) · RaidAlive · RaidNextAt / DG_cheonma_Gate · DG_cheonma_Name

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local H = require(ReplicatedStorage:WaitForChild("CheonmaHall"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local world = workspace:WaitForChild("World")
local dungeons = world:WaitForChild("Dungeons", 30)
local interior = dungeons and dungeons:WaitForChild("cheonma", 30)
local saewoe = world:WaitForChild("Saewoe", 30)
local compound = saewoe and saewoe:WaitForChild("천마신교 총단", 30)
if not (interior and compound) then
	warn("[CheonmaHall] 천마전이 지어지지 않았습니다 (tools/_Saewoe S.mogyo / S.hall)")
	return
end
local camp = saewoe:WaitForChild("무림맹 야영지", 10)

local spawnScripted = ServerStorage:WaitForChild("SpawnScripted", 60)
local despawnScripted = ServerStorage:WaitForChild("DespawnScripted", 60)
local scriptedDied = ServerStorage:WaitForChild("ScriptedDied", 60)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fxRemote = remotes:FindFirstChild("CheonmaEvent") or Instance.new("RemoteEvent")
fxRemote.Name = "CheonmaEvent"
fxRemote.Parent = remotes

local hallSpawn = interior:WaitForChild("HallSpawn")
local hallExit = interior:WaitForChild("HallExit")
local sealDoor = interior:WaitForChild("SealDoor")
local sealedOrb = interior:FindFirstChild("SealedOrb") -- 옥좌 위 봉인 구슬: 호법전 동안만 보인다
local hallDoor = compound:WaitForChild("HallDoor")
local doorOut = compound:WaitForChild("HallDoorOut")
local campSpawn = camp and camp:FindFirstChild("CampSpawn")
local board = camp and camp:FindFirstChild("CampBoard")

ReplicatedStorage:SetAttribute("DG_" .. H.id .. "_Gate", doorOut.Position)
ReplicatedStorage:SetAttribute("DG_" .. H.id .. "_Name", H.name)
ReplicatedStorage:SetAttribute("RaidPos", doorOut.Position)

---------------------------------------------------------------- 도우미
local function teleport(player, cf)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 5)
	end)
	char:PivotTo(cf + Vector3.new(0, 3, 0))
	return true
end

local function prompt(parent, action, object, hold, dist)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object or ""
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = dist or 12
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hum.Health > 0 then
		return hrp
	end
	return nil
end

-- 대전(결전장) 안에 살아 있는 사람 / 천마전(전실 포함) 안에 있는 사람
local function inside(onlyHall)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local r = rootOf(p)
		if r and (onlyHall and H.inHall(r.Position) or (not onlyHall and H.at(r.Position))) then
			table.insert(list, p)
		end
	end
	return list
end

local function notifyAll(text)
	for _, p in ipairs(Players:GetPlayers()) do
		Api.notify(p, text)
	end
end

local function notifyInside(text)
	for _, p in ipairs(inside(false)) do
		Api.notify(p, text)
	end
end

local function alive(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	return model ~= nil and model.Parent ~= nil and hum ~= nil and hum.Health > 0
end

local function hurt(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health < hum.MaxHealth
end

---------------------------------------------------------------- 상태
local state = "guard" -- guard / descend / demon / rest
local guards = {} -- [id] = model
local demon = nil
local restUntil = 0
local emptySince = nil

local function setSeal(on, untilAt)
	sealDoor.CanCollide = on
	sealDoor.Transparency = on and 0.25 or 1
	for _, d in ipairs(sealDoor:GetDescendants()) do
		if d:IsA("SurfaceGui") or d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = on
		end
	end
	sealDoor:SetAttribute("SealedUntil", on and untilAt or nil)
	fxRemote:FireAllClients({ stage = on and "sealed" or "open", pos = sealDoor.Position })
end

local function setOrb(on)
	if not sealedOrb then
		return
	end
	sealedOrb.Transparency = on and 0 or 1
	for _, d in ipairs(sealedOrb:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = on
		end
	end
end

local function clearHallMonsters()
	-- 보스가 불러낸 부하까지 대전 안 몬스터를 모두 치운다 (보상 없이)
	for _, m in ipairs(workspace:GetDescendants()) do
		if m:IsA("Model") and m:GetAttribute("MonsterId") and m.PrimaryPart and H.at(m.PrimaryPart.Position) then
			despawnScripted:Invoke(m)
		end
	end
	guards = {}
	demon = nil
end

local function spawnGuards()
	for id, off in pairs(H.guards) do
		if not alive(guards[id]) then
			guards[id] = spawnScripted:Invoke(id, H.world(off))
		end
	end
	ReplicatedStorage:SetAttribute("RaidAlive", true)
	ReplicatedStorage:SetAttribute("RaidNextAt", nil)
end

local function startGuard()
	state = "guard"
	setSeal(false)
	setOrb(true)
	spawnGuards()
end

local function startDescend()
	state = "descend"
	local pos = H.world(H.descend)
	fxRemote:FireAllClients({ stage = "descend", pos = pos, throne = H.world(H.throne), dur = H.DESCEND_TIME })
	notifyInside("【천마전】 두 호법이 쓰러지자 옥좌의 봉인이 갈라진다… 천마가 깨어난다!")
	task.delay(H.DESCEND_TIME - 1, function()
		-- 빛기둥이 떨어질 때 봉인 구슬이 깨진다 (클라이언트 연출의 구슬이 그 자리에서 터진다)
		if state == "descend" then
			setOrb(false)
		end
	end)
	task.delay(H.DESCEND_TIME, function()
		if state ~= "descend" then
			return
		end
		demon = spawnScripted:Invoke("heavenly_demon", pos)
		state = "demon"
		fxRemote:FireAllClients({ stage = "arrive", pos = pos })
		notifyAll("【천마】 천마전 옥좌에서 천마가 강림했습니다! (권장 Lv.28 이상, 여럿이 함께)")
	end)
end

local function startRest()
	state = "rest"
	restUntil = os.clock() + H.REST
	local at = workspace:GetServerTimeNow() + H.REST
	ReplicatedStorage:SetAttribute("RaidAlive", false)
	ReplicatedStorage:SetAttribute("RaidNextAt", at)
	setSeal(true, at)
	notifyInside(string.format("【천마전】 천마의 마기가 흩어졌습니다. 결전장 문은 %d분 뒤 다시 열립니다.", math.floor(H.REST / 60)))
end

scriptedDied.Event:Connect(function(model, id)
	if id == "heavenly_demon" and model == demon then
		demon = nil
		task.delay(3, startRest)
		return
	end
	if guards[id] == model then
		guards[id] = nil
		local def = MonsterData[id]
		if state == "guard" then
			local left = 0
			for gid in pairs(H.guards) do
				if alive(guards[gid]) then
					left += 1
				end
			end
			if left > 0 then
				notifyInside(string.format("【천마전】 %s이(가) 쓰러졌다! 남은 호법 %d명.", def and def.name or id, left))
			else
				task.delay(1.5, startDescend)
			end
		end
	end
end)

---------------------------------------------------------------- 드나들기
prompt(hallDoor, "들어가기", "천마전 (天魔殿) · 결전", 1, 16).Triggered:Connect(function(player)
	if teleport(player, hallSpawn.CFrame) then
		player:SetAttribute("InDungeon", H.id)
		if state == "rest" then
			Api.notify(player, string.format("천마전에 들어섰습니다. 결전장 문이 봉인되어 있습니다 (%d초 뒤 열림).", math.max(0, math.ceil(restUntil - os.clock()))))
		elseif state == "guard" then
			Api.notify(player, "천마전에 들어섰습니다. 좌호법·우호법이 옥좌를 지키고 있습니다. 둘을 쓰러뜨리면 천마가 깨어납니다.")
		else
			Api.notify(player, "천마전에 들어섰습니다. 천마가 깨어나 있습니다!")
		end
		local data = Api.getData(player)
		if data and data.level < 26 then
			Api.notify(player, "권장 레벨은 Lv.28 이상입니다. 혼자서는 버티기 어렵습니다. 파티를 꾸려 오십시오.")
		end
		-- 파티원에게 알림
		local pid = player:GetAttribute("PartyId")
		if pid then
			for _, o in ipairs(Players:GetPlayers()) do
				if o ~= player and o:GetAttribute("PartyId") == pid then
					Api.notify(o, string.format("【파티】 %s님이 천마전에 들어섰습니다.", player.DisplayName))
				end
			end
		end
	end
end)
prompt(hallExit, "밖으로 나가기", "천마신교 총단", 0.3, 12).Triggered:Connect(function(player)
	if teleport(player, doorOut.CFrame) then
		player:SetAttribute("InDungeon", nil)
	end
end)

---------------------------------------------------------------- 야영지에서 부활
local function inReviveArea(pos)
	local a = H.reviveArea
	return H.at(pos) or (math.abs(pos.X - a.center.X) <= a.half.X and math.abs(pos.Z - a.center.Z) <= a.half.Z)
end
local reviveAtCamp = {}
local function hookCharacter(player, char)
	if reviveAtCamp[player] and campSpawn then
		reviveAtCamp[player] = nil
		task.spawn(function()
			local hrp = char:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.3)
			if hrp and char.Parent then
				pcall(function()
					player:RequestStreamAroundAsync(campSpawn.Position, 5)
				end)
				char:PivotTo(campSpawn.CFrame + Vector3.new(0, 3, 0))
				Api.notify(player, "무림맹 야영지에서 정신을 차렸습니다.")
			end
		end)
	end
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Died:Connect(function()
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp and inReviveArea(hrp.Position) then
				reviveAtCamp[player] = true
			end
		end)
	end
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(char)
		hookCharacter(player, char)
	end)
	if player.Character then
		task.spawn(hookCharacter, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end
Players.PlayerRemoving:Connect(function(p)
	reviveAtCamp[p] = nil
end)

---------------------------------------------------------------- 게시판 · 처음 상태로
local boardLabel = board and board:FindFirstChild("Status", true)
local function boardText()
	local n = #inside(true)
	local m = #inside(false)
	if state == "guard" then
		local names = {}
		for id in pairs(H.guards) do
			local g = guards[id]
			if alive(g) then
				local hum = g:FindFirstChildOfClass("Humanoid")
				table.insert(names, string.format("%s %d%%", MonsterData[id].name, math.floor(hum.Health / hum.MaxHealth * 100)))
			end
		end
		table.sort(names)
		return string.format("<b>호법전</b>\n%s\n\n결전장 %d명 · 천마전 %d명", table.concat(names, "\n"), n, m)
	elseif state == "descend" then
		return "<b><font color=\"#FF4040\">천마 강림 중!</font></b>"
	elseif state == "demon" then
		local hum = demon and demon:FindFirstChildOfClass("Humanoid")
		local pct = hum and math.floor(hum.Health / hum.MaxHealth * 100) or 0
		return string.format("<b><font color=\"#FF4040\">천마 결전</font></b>\n천마 %d%%\n\n결전장 %d명", pct, n)
	end
	local left = math.max(0, math.ceil(restUntil - os.clock()))
	return string.format("<b>재정비</b>\n결전장 문 봉인\n%d분 %02d초 뒤 열림", left // 60, left % 60)
end

startGuard()

while true do
	task.wait(1)
	local now = os.clock()
	if state == "rest" and now >= restUntil then
		startGuard()
		notifyAll("【천마전】 결전장 문이 다시 열렸습니다. 좌호법·우호법이 옥좌를 지킵니다.")
	end
	-- 안이 비었으면 처음 상태로 (다친 호법·깨어난 천마를 치우고 호법을 새로 세운다)
	if #inside(false) == 0 and (state == "demon" or state == "guard") then
		emptySince = emptySince or now
		if now - emptySince >= H.RESET then
			emptySince = nil
			local needs = state == "demon"
			for id in pairs(H.guards) do
				if not alive(guards[id]) or hurt(guards[id]) then
					needs = true
				end
			end
			if needs then
				clearHallMonsters()
				startGuard()
			end
		end
	else
		emptySince = nil
	end
	if boardLabel then
		boardLabel.Text = boardText()
	end
end
