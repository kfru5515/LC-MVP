-- Script | 위치: ServerScriptService > Bounties
-- 현상수배(尋賞急榜): 낙양성 광장 게시판에서 받는 반복 사냥 의뢰. 주 의뢰(Quests)와 따로 진행된다.
--   게시판의 ProximityPrompt → 내 레벨에 맞는 수배 3건(20분마다 바뀜)이 뜬다. 밤에는 밤 몬스터 수배가 하나 더 붙는다.
--   하나를 받으면 data.bounty = { id, need, n, exp, gold, night } 로 저장되고, 잡을 때마다 진행된다.
--   다 잡으면 게시판에 돌아와 보상을 받는다. 다섯 번째 완료마다 강화 주문서(무기·방어구·장신구 차례로)를 덤으로 준다.
-- 밤 수배는 Lv.6부터 (흑풍랑, Lv.14부터 원귀).
-- 보상 기준: 경험치 = 몬스터 경험치 × 마리수 × 0.6, 골드 = 평균 골드 × 마리수 × 1.2 + 40 (밤 수배 × 1.5)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local GameClock = require(ReplicatedStorage:WaitForChild("GameClock"))
local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local Api = require(script.Parent:WaitForChild("ServerApi")).waitReady()

local BOARD_RANGE = 14
local WINDOW = 20 * 60 -- 수배 목록이 바뀌는 간격 (초)
local OFFERS = 3
local BONUS_EVERY = 5
local buildView -- 아래에서 정의 (게시판 프롬프트가 먼저 참조)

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
local openRemote = remote("BountyOpen") -- S -> C : { offers, active, done, window }
local updateRemote = remote("BountyUpdate") -- S -> C : 진행 중인 수배 (없으면 nil)
local actionRemote = remote("BountyAction") -- C -> S : "accept", i / "abandon" / "claim"

---------------------------------------------------------------------
-- 게시판
---------------------------------------------------------------------
local board = nil
task.spawn(function()
	local plaza = workspace:WaitForChild("World", 60)
	plaza = plaza and plaza:WaitForChild("낙양성", 60)
	plaza = plaza and plaza:WaitForChild("SpawnPlaza", 60)
	local nb = plaza and plaza:WaitForChild("NoticeBoard", 60)
	board = nb and nb:FindFirstChild("Board")
	if not board then
		warn("[Bounties] 광장 게시판(NoticeBoard.Board)을 찾지 못했습니다")
		return
	end
	local prompt = board:FindFirstChild("BountyPrompt") or Instance.new("ProximityPrompt")
	prompt.Name = "BountyPrompt"
	prompt.ActionText = "현상수배 보기"
	prompt.ObjectText = "현상수배 게시판"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = board
	prompt.Triggered:Connect(function(player)
		local data = Api.getData(player)
		if data then
			openRemote:FireClient(player, buildView(player, data))
		end
	end)
end)

local function nearBoard(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return board ~= nil and root ~= nil and (root.Position - board.Position).Magnitude <= BOARD_RANGE + 8
end

---------------------------------------------------------------------
-- 수배 후보: 사냥터 레벨(WorldMap "Lv.a~b")과 그곳 몬스터
---------------------------------------------------------------------
local candidates = {} -- { id, lo, hi }
do
	local seen = {}
	for _, r in ipairs(WorldMap.regions) do
		local lo, hi = tostring(r.level or ""):match("(%d+)%D+(%d+)")
		lo, hi = tonumber(lo), tonumber(hi)
		if lo and hi and r.hunt then
			for _, h in ipairs(r.hunt) do
				for _, id in ipairs(h.monsters or {}) do
					local def = MonsterData[id]
					if def and not def.night then
						local c = seen[id]
						if not c then
							c = { id = id, lo = lo, hi = hi }
							seen[id] = c
							table.insert(candidates, c)
						else
							c.lo, c.hi = math.min(c.lo, lo), math.max(c.hi, hi)
						end
					end
				end
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.lo < b.lo or (a.lo == b.lo and a.id < b.id)
	end)
end

local function makeBounty(id, need, night)
	local def = MonsterData[id]
	local goldAvg = type(def.gold) == "table" and (def.gold[1] + def.gold[2]) / 2 or (def.gold or 5)
	local k = night and 1.5 or 1
	return {
		id = id,
		need = need,
		n = 0,
		night = night or nil,
		exp = math.floor(def.exp * need * 0.6 * k),
		gold = math.floor((goldAvg * need * 1.2 + 40) * k),
	}
end

-- 플레이어 레벨에 맞는 수배 (같은 20분 동안은 같은 목록)
local function offersFor(player, data)
	local window = math.floor(os.time() / WINDOW)
	local rng = Random.new(window * 7919 + player.UserId % 100003 + data.level * 31)
	local lv = data.level
	local pool = {}
	for _, c in ipairs(candidates) do
		if c.lo <= lv + 2 and c.hi >= lv - 4 then
			table.insert(pool, c)
		end
	end
	if #pool == 0 then
		-- 맞는 사냥터가 없으면 레벨이 가장 가까운 몬스터들
		local sorted = table.clone(candidates)
		table.sort(sorted, function(a, b)
			return math.abs((a.lo + a.hi) / 2 - lv) < math.abs((b.lo + b.hi) / 2 - lv)
		end)
		for i = 1, math.min(OFFERS, #sorted) do
			table.insert(pool, sorted[i])
		end
	end
	local offers = {}
	local left = table.clone(pool)
	for _ = 1, math.min(OFFERS, #left) do
		local c = table.remove(left, rng:NextInteger(1, #left))
		table.insert(offers, makeBounty(c.id, rng:NextInteger(6, 10)))
	end
	-- 밤에는 밤 몬스터 수배 (보상 1.5배)
	if lv >= 6 and GameClock.night() > 0.7 then
		local nightId = lv >= 14 and "wraith" or "night_wolf"
		if MonsterData[nightId] then
			table.insert(offers, makeBounty(nightId, rng:NextInteger(3, 5), true))
		end
	end
	return offers, window
end

buildView = function(player, data)
	local offers, window = offersFor(player, data)
	return { offers = offers, active = data.bounty, done = data.bountyDone or 0, window = window }
end

local function sendUpdate(player, data)
	updateRemote:FireClient(player, data and data.bounty or nil)
end

---------------------------------------------------------------------
-- 진행
---------------------------------------------------------------------
ServerStorage:WaitForChild("MonsterKilled").Event:Connect(function(userId, monsterId)
	local player = userId and Players:GetPlayerByUserId(userId)
	local data = player and Api.getData(player)
	local b = data and data.bounty
	if b and b.id == monsterId and b.n < b.need then
		b.n += 1
		if b.n >= b.need then
			Api.notify(player, "현상수배 달성! 낙양성 광장 게시판에서 보상을 받으세요.")
		end
		sendUpdate(player, data)
	end
end)

-- 캐릭터를 고른 뒤 진행 상황을 한 번 보낸다
local sentFor = {}
task.spawn(function()
	while true do
		task.wait(2)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = Api.getData(player)
			if data and sentFor[player] ~= data then
				sentFor[player] = data
				sendUpdate(player, data)
			elseif not data then
				sentFor[player] = nil
			end
		end
	end
end)

local lastAction = {}
actionRemote.OnServerEvent:Connect(function(player, action, index)
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.5 then
		return
	end
	lastAction[player] = now
	local data = Api.getData(player)
	if not data or typeof(action) ~= "string" then
		return
	end

	if action == "accept" then
		if data.bounty or typeof(index) ~= "number" or not nearBoard(player) then
			return
		end
		local offers = offersFor(player, data)
		local pick = offers[math.floor(index)]
		if not pick then
			return
		end
		data.bounty = pick
		Api.notify(player, string.format("현상수배를 받았습니다: %s %d마리", MonsterData[pick.id].name, pick.need))
	elseif action == "abandon" then
		if not data.bounty then
			return
		end
		data.bounty = nil
		Api.notify(player, "현상수배를 포기했습니다.")
	elseif action == "claim" then
		local b = data.bounty
		if not b or b.n < b.need or not nearBoard(player) then
			return
		end
		data.bounty = nil -- 먼저 지운다 (중복 수령 방지)
		data.bountyDone = (data.bountyDone or 0) + 1
		data.gold += b.gold
		local extra = ""
		if data.bountyDone % BONUS_EVERY == 0 then
			local order = { "scroll_enhance", "scroll_armor", "scroll_accessory" }
			local scroll = order[(data.bountyDone // BONUS_EVERY - 1) % #order + 1]
			Api.addItem(data, scroll, 1)
			extra = " + " .. ItemData.items[scroll].name
		end
		Api.notify(player, string.format("현상수배 완료! 경험치 %d · 골드 %d%s (누적 %d건)", b.exp, b.gold, extra, data.bountyDone))
		Api.grantExp(player, data, b.exp)
		Api.pushState(player)
	else
		return
	end
	sendUpdate(player, data)
	if nearBoard(player) then
		openRemote:FireClient(player, buildView(player, data))
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
	sentFor[player] = nil
end)
