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

function PlayerData.Load(player)
	local ok, data = pcall(function()
		return store:GetAsync(keyOf(player))
	end)

	if not ok then
		warn("[PlayerData] 로드 실패:", player.Name, data)
		loadFailed[player] = true
		data = nil
	end

	if type(data) ~= "table" then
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

function PlayerData.Save(player)
	local data = accounts[player]
	if not data or loadFailed[player] then
		return
	end

	local ok, err = pcall(function()
		store:SetAsync(keyOf(player), data)
	end)
	if not ok then
		warn("[PlayerData] 저장 실패:", player.Name, err)
	end
end

function PlayerData.Release(player)
	PlayerData.Save(player)
	accounts[player] = nil
	active[player] = nil
	loadFailed[player] = nil
end

function PlayerData.NewUid(data)
	data.nextUid += 1
	return data.nextUid
end

-- 주기적 자동 저장 (5분)
task.spawn(function()
	while true do
		task.wait(300)
		for player in pairs(accounts) do
			PlayerData.Save(player)
		end
	end
end)

return PlayerData
