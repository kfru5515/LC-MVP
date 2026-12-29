-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > SkillVoice
-- 기합 소리 (내 화면에서만, 실제 사람 목소리 녹음 = Sfx.kiai)
--   예전엔 음성 합성(TTS)으로 초식 이름을 읽었는데 기계 목소리 티가 너무 나서, 진짜 기합·함성으로 바꿨다.
--   초식 이름은 말풍선(보스)과 스킬 아이콘으로 보인다.
--   플레이어: 스킬마다 기합 종류가 정해져 있다
--     빠른 공격(Lv 6 이하) = 짧게 끊는 기합 / 무거운 공격(Lv 7~8)·버프 = 힘을 싣는 기합 / 큰 초식(Lv 12 이상) = 함성
--     회복과 악사의 가락은 기합 없이 (악사는 큰 초식만 함성). 같은 사람은 0.9초에 한 번
--     사람마다 정해진 목소리(기합 세 개 중에서)와 높낮이가 있다 (UserId로 정해 늘 같게)
--   보스·비무 상대·호법 무사: 서버 CombatFx.say가 말풍선을 띄울 때(모델 속성 "Shout") 함성.
--     MonsterAnim이 초식 시작에 낸 기합과 겹치면(0.8초 안) 건너뛴다. 보스마다 높낮이가 다르다 (천마가 가장 낮고 묵직)
-- 설정 창 "기합 소리": 모두 / 보스만 / 끄기 (LocalPlayer 속성 SkillVoice = "all" | "boss" | "off")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local JobData = require(ReplicatedStorage:WaitForChild("JobData"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local player = Players.LocalPlayer

-- [몬스터 id] = 높낮이
local BOSS_PITCH = {
	heavenly_demon = 0.8, -- 천마: 낮고 위엄 있게
	boss_demon_left = 0.85, -- 좌호법 파천권마: 굵고 거칠게
	boss_demon_right = 0.95, -- 우호법 혈영창마: 날카롭게
	boss_bloodtao = 0.9, -- 혈운도인
	boss_bandit = 0.84, -- 산적왕
	boss_pirate = 0.88, -- 수로채주
	boss_heuksa = 0.82, -- 흑사채주
}

local function mode()
	return player:GetAttribute("SkillVoice") or "all"
end

local function hash(s)
	local h = 0
	for i = 1, #s do
		h = (h * 31 + s:byte(i)) % 997
	end
	return h
end

local function monsterPitch(model)
	local id = model:GetAttribute("MonsterId") or ""
	if BOSS_PITCH[id] then
		return BOSS_PITCH[id]
	end
	local def = MonsterData[id]
	if def and def.sect == "emei" then
		return 1.25 -- 아미파 무인: 높은 목소리
	end
	return 0.94 + (hash(id) % 13) * 0.01
end

---------------------------------------------------------------------
-- 보스·무인
---------------------------------------------------------------------
local function watch(model)
	if not model:IsA("Model") then
		return
	end
	model:GetAttributeChangedSignal("Shout"):Connect(function()
		if mode() == "off" then
			return
		end
		local r = model.PrimaryPart or model:FindFirstChild("Head", true)
		if r then
			Sfx.kiai("big", r.Position, monsterPitch(model), 1.2, model, 0.8)
		end
	end)
end

local folder = workspace:WaitForChild("Monsters")
for _, m in ipairs(folder:GetChildren()) do
	watch(m)
end
folder.ChildAdded:Connect(watch)

---------------------------------------------------------------------
-- 플레이어 스킬
---------------------------------------------------------------------
local KIND = {} -- [스킬 id] = "short" | "mid" | "big" | nil(기합 없음)
for jobId, job in pairs(JobData.jobs) do
	for _, s in ipairs(job.skills or {}) do
		local lv = s.level or 1
		local k
		if s.kind == "heal" then
			k = nil
		elseif lv >= 12 then
			k = "big"
		elseif jobId == "musician" then
			k = nil -- 악사는 가락으로 싸운다
		elseif s.kind == "buff" or lv >= 7 then
			k = "mid"
		else
			k = "short"
		end
		KIND[s.id] = k
	end
end

local function playerPitch(plr)
	local id = plr and plr.UserId or 0
	return 0.94 + (math.abs(id) % 13) * 0.01
end

local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SkillFx")
remote.OnClientEvent:Connect(function(id, character)
	local kind = type(id) == "string" and KIND[id]
	if not kind or mode() ~= "all" or typeof(character) ~= "Instance" then
		return
	end
	local head = character:FindFirstChild("Head") or character.PrimaryPart
	if not head then
		return
	end
	local plr = Players:GetPlayerFromCharacter(character)
	Sfx.kiai(kind, head.Position, playerPitch(plr), plr == player and 0.95 or 0.75, character, 0.9)
end)
