-- ModuleScript | 위치: ServerScriptService > PlayerData
-- 계정 데이터 로드/저장 (DataStore). 한 계정에 캐릭터 5개까지.
-- Studio 테스트 시: 플레이스를 게시한 뒤 게임 설정 > 보안에서 API 서비스 액세스를 켜야 저장됨
--
-- 저장 형태: { chars = { ["1"] = 캐릭터데이터, ["2"] = ... } }
-- (DataStore는 빈 칸이 있는 배열을 저장하지 못해서 슬롯 번호를 문자열 키로 쓴다)
-- 예전(캐릭터 1개) 데이터는 자동으로 1번 슬롯으로 옮겨진다.
--
-- PlayerData.Get(player) = 지금 플레이 중인 캐릭터의 데이터 (선택 전에는 nil)

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JobData = require(ReplicatedStorage:WaitForChild("JobData"))
local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))

local store = DataStoreService:GetDataStore("PlayerData_v1")

local PlayerData = {}
PlayerData.MAX_CHARS = 5

local accounts = {} -- [player] = 계정 데이터
local active = {} -- [player] = 선택한 슬롯 번호
local loadFailed = {} -- 로드 실패한 플레이어는 저장 금지 (기존 데이터 덮어쓰기 방지)

local function deepCopy(t)
	local copy = {}
	for k, v in pairs(t) do
		copy[k] = type(v) == "table" and deepCopy(v) or v
	end
	return copy
end

local function newCharacter(jobId)
	local job = JobData.jobs[jobId]
	return {
		job = jobId,
		level = 1,
		exp = 0,
		gold = 100,
		nextUid = 1,
		equippedUid = 1,
		statPoints = 5,
		stats = table.clone(job.baseStats),
		inventory = {
			{ uid = 1, id = ItemData.starterWeapons[jobId] or "wooden_sword", enhance = 0 },
		},
		equipment = {},
		hotbar = {}, -- ["1"] = "스킬id" 또는 "item:아이템id"
		lawful = 0,
	}
end

-- 예전 저장 데이터에 새로 생긴 항목을 채워 넣는다
local function fillCharacter(c)
	c.equipment = c.equipment or {}
	c.hotbar = c.hotbar or {}
	c.lawful = c.lawful or 0
	c.stats = c.stats or { str = 10, dex = 10, con = 10, int = 10, wis = 10 }

	-- 이름이 바뀜 아이템 (예: 도목검 → 종이 부채, 죽적 → 소가야금)
	if c.inventory and ItemData.renamed then
		for _, it in ipairs(c.inventory) do
			local newId = ItemData.renamed[it.id]
			if newId then
				it.id = newId
			end
		end
	end

	-- 이름·자리가 바뀐 스킬이 단축창에 있으면 새 스킬로 옮긴다
	if JobData.renamedSkills then
		for key, entry in pairs(c.hotbar) do
			if type(entry) == "string" and JobData.renamedSkills[entry] then
				c.hotbar[key] = JobData.renamedSkills[entry]
			end
		end
	end

	-- 보조 칸에 그 직업이 못 쓰는 물건(예: 궁수의 방패)을 차고 있으면 벗긴다 (가방에는 그대로 남는다)
	local offUid = c.equipment.shield
	if offUid and c.inventory then
		for _, it in ipairs(c.inventory) do
			if it.uid == offUid then
				local def = ItemData.items[it.id]
				if def and def.jobs and not def.jobs[c.job] then
					c.equipment.shield = nil
				end
				break
			end
		end
	end

	-- 직업별 무기 도입 전 데이터: 다른 직업이 갖고 있던 목검은 그 직업의 시작 무기로 바꾼다 (강화 수치 유지)
	local starter = ItemData.starterWeapons[c.job]
	if starter and starter ~= "wooden_sword" and c.inventory then
		for _, it in ipairs(c.inventory) do
			if it.id == "wooden_sword" then
				it.id = starter
			end
		end
	end
	-- 장착 중인 무기가 다른 직업 전용이면 해제
	if c.equippedUid and c.inventory then
		for _, it in ipairs(c.inventory) do
			if it.uid == c.equippedUid then
				local def = ItemData.items[it.id]
				if def and def.job and def.job ~= c.job then
					c.equippedUid = nil
				end
				break
			end
		end
	end
end

local function keyOf(player)
	return "P_" .. player.UserId
end

---------------------------------------------------------------------
-- 세션 잠금: 한 계정을 두 서버가 동시에 쓰지 못하게 한다 (재접속 직후 옛 서버의 저장이
-- 새 서버의 데이터를 덮어써 아이템이 복사되거나 사라지는 것을 막는다).
--   저장 기록에 _lock = { job = 서버 JobId, t = 마지막 갱신 시각 } 을 함께 둔다.
--   - 불러올 때: 다른 서버의 잠금이 살아 있으면 잠시 기다리며 다시 시도, 오래 안 풀리면 가져온다
--   - 저장할 때: 잠금이 다른 서버로 넘어갔으면 저장하지 않는다 (이후 이 서버에서는 저장 중단)
--   - 나갈 때: 마지막 저장과 함께 잠금을 푼다
---------------------------------------------------------------------
local SERVER_ID = game.JobId ~= "" and game.JobId or ("studio-" .. game:GetService("HttpService"):GenerateGUID(false))
local AUTOSAVE_SECONDS = 120
local LOCK_STALE_SECONDS = 330 -- 이보다 오래 갱신되지 않은 잠금은 죽은 서버의 것으로 본다
local LOCK_WAIT_TRIES = 6 -- 살아 있는 잠금이면 5초 간격으로 이만큼 기다린 뒤 가져온다
local LOCK_WAIT_SECONDS = 5

-- 시험용: 가짜 저장소로 바꿔 끼운다 (Studio에서는 실제 DataStore를 못 쓰므로)
function PlayerData._setStore(s, serverId)
	store = s
	if serverId then
		SERVER_ID = serverId
	end
end

local function lockHeldByOther(rec, now)
	local lock = type(rec) == "table" and rec._lock
	return type(lock) == "table" and lock.job ~= SERVER_ID and type(lock.t) == "number" and now - lock.t < LOCK_STALE_SECONDS
end

-- 불러오면서 잠금을 잡는다. 성공하면 (true, 기록), 실패하면 (false, 오류)
-- DataStore가 잠깐 실패해도(요청 한도·일시 오류) 바로 포기하지 않고 1·2·4초 쉬고 다시 해 본다
--   (예전에는 한 번 실패하면 접속하자마자 내보내졌다)
local ERROR_RETRIES = 3
-- 권한 오류(403: Studio API 꺼짐 등)는 다시 해도 같으므로 바로 포기한다
local function retryable(err)
	local e = tostring(err)
	return not (e:find("403") or e:find("NotAllowed") or e:find("not allowed"))
end

local function acquire(key)
	local errors = 0
	local try = 1
	while try <= LOCK_WAIT_TRIES + 1 do
		local busy = false
		local ok, rec = pcall(function()
			return store:UpdateAsync(key, function(old)
				local now = os.time()
				if try <= LOCK_WAIT_TRIES and lockHeldByOther(old, now) then
					busy = true
					return nil -- 바꾸지 않음
				end
				old = type(old) == "table" and old or {}
				old._lock = { job = SERVER_ID, t = now }
				return old
			end)
		end)
		if not ok then
			errors += 1
			if errors > ERROR_RETRIES or not retryable(rec) then
				return false, rec
			end
			warn("[PlayerData] 불러오기 재시도", errors, key, rec)
			task.wait(2 ^ (errors - 1))
			continue -- 오류는 잠금 대기 횟수에 세지 않는다
		end
		if not busy then
			return true, rec
		end
		try += 1
		task.wait(LOCK_WAIT_SECONDS)
	end
	return false, "잠금을 얻지 못함"
end

-- 잠금이 이 서버의 것일 때만 쓴다. release면 잠금을 푼다. 반환: "ok" | "stolen" | "error"
local function writeRecord(key, data, release)
	local stolen = false
	local ok, err
	for attempt = 1, ERROR_RETRIES + 1 do
		ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				local lock = type(old) == "table" and old._lock
				if type(lock) == "table" and lock.job ~= SERVER_ID then
					stolen = true
					return nil
				end
				local rec = {}
				for k, v in pairs(data) do
					rec[k] = v
				end
				rec._lock = (not release) and { job = SERVER_ID, t = os.time() } or nil
				return rec
			end)
		end)
		if ok or attempt > ERROR_RETRIES or not retryable(err) then
			break
		end
		task.wait(2 ^ (attempt - 1)) -- 잠깐 실패: 1·2·4초 쉬고 다시 (나갈 때 마지막 저장을 놓치지 않게)
	end
	if not ok then
		warn("[PlayerData] 저장 실패:", key, err)
		return "error"
	end
	return stolen and "stolen" or "ok"
end

function PlayerData.Load(player)
	local key = keyOf(player)
	local ok, data = acquire(key)

	if not ok then
		warn("[PlayerData] 로드 실패:", player.Name, data)
		loadFailed[player] = true
		data = nil
	elseif not player.Parent then
		-- 불러오는 동안 나갔다: 잡은 잠금만 풀고 끝낸다
		if type(data) == "table" then
			data._lock = nil
			writeRecord(key, data, true)
		end
		return nil
	end

	if type(data) == "table" then
		data._lock = nil
	end
	if type(data) ~= "table" or next(data) == nil then
		data = { chars = {} }
	elseif not data.chars then
		-- 예전 형식(캐릭터 1개)을 1번 슬롯으로 이전
		local legacy = data
		legacy.job = legacy.job or "swordsman"
		data = { chars = { ["1"] = legacy } }
	end

	for _, c in pairs(data.chars) do
		fillCharacter(c)
	end

	accounts[player] = data
	return data
end

function PlayerData.LoadFailed(player)
	return loadFailed[player] == true
end

function PlayerData.Account(player)
	return accounts[player]
end

-- 지금 플레이 중인 캐릭터
function PlayerData.Get(player)
	local acc = accounts[player]
	local slot = active[player]
	return acc and slot and acc.chars[tostring(slot)] or nil
end

function PlayerData.ActiveSlot(player)
	return active[player]
end

function PlayerData.Select(player, slot)
	local acc = accounts[player]
	if not acc or not acc.chars[tostring(slot)] then
		return false
	end
	active[player] = slot
	return true
end

-- 캐릭터 선택 화면으로 돌아갈 때
function PlayerData.Deselect(player)
	PlayerData.Save(player)
	active[player] = nil
end

function PlayerData.Create(player, slot, jobId)
	local acc = accounts[player]
	if not acc or not JobData.jobs[jobId] then
		return nil
	end
	if type(slot) ~= "number" or slot < 1 or slot > PlayerData.MAX_CHARS or slot % 1 ~= 0 then
		return nil
	end
	if acc.chars[tostring(slot)] then
		return nil
	end
	local c = newCharacter(jobId)
	acc.chars[tostring(slot)] = c
	return c
end

function PlayerData.Delete(player, slot)
	local acc = accounts[player]
	if not acc or active[player] == slot then
		return false
	end
	if not acc.chars[tostring(slot)] then
		return false
	end
	acc.chars[tostring(slot)] = nil
	PlayerData.Save(player)
	return true
end

-- 캐릭터 선택 화면에 보낼 요약 목록 (슬롯 1~5)
function PlayerData.List(player)
	local list = {}
	local acc = accounts[player]
	for i = 1, PlayerData.MAX_CHARS do
		local c = acc and acc.chars[tostring(i)]
		if c then
			table.insert(list, { slot = i, job = c.job, level = c.level, clan = c.clan, lawful = c.lawful })
		else
			table.insert(list, { slot = i, empty = true })
		end
	end
	return list
end

local saving = {} -- [player] = true (같은 계정 저장이 겹치지 않게)

-- 저장에 성공하면 true (로벅스 구매 지급 확인에 쓴다)
local function saveInternal(player, release)
	local data = accounts[player]
	if not data or loadFailed[player] then
		return false
	end
	while saving[player] do
		task.wait(0.1)
	end
	saving[player] = true
	local result = writeRecord(keyOf(player), data, release)
	saving[player] = nil
	if result == "stolen" then
		-- 다른 서버가 이 계정을 가져갔다: 이 서버의 낡은 데이터로 덮어쓰지 않도록 저장을 멈춘다
		warn("[PlayerData] 다른 서버가 세션을 가져가 저장 중단:", player.Name)
		loadFailed[player] = true
	end
	return result == "ok"
end

function PlayerData.Save(player)
	return saveInternal(player, false)
end

function PlayerData.Release(player)
	saveInternal(player, true)
	accounts[player] = nil
	active[player] = nil
	loadFailed[player] = nil
end

-- 서버 종료: 모두 동시에 저장하고 잠금을 푼다 (차례로 하면 30초 안에 못 끝날 수 있다)
function PlayerData.ReleaseAll()
	local pending = 0
	for player in pairs(accounts) do
		pending += 1
		task.spawn(function()
			PlayerData.Release(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end

function PlayerData.NewUid(data)
	data.nextUid += 1
	return data.nextUid
end

-- 주기적 자동 저장 (2분)
task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS) -- 잠금 갱신도 겸한다 (LOCK_STALE_SECONDS보다 충분히 짧게)
		for player in pairs(accounts) do
			task.spawn(PlayerData.Save, player)
		end
	end
end)

return PlayerData
