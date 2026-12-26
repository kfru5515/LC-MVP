-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > SkillVoice
-- 초식 이름 외치기 (내 화면에서만, Sfx.speak = 로블록스 음성 합성)
--   보스·비무 상대·호법 무사: 서버 CombatFx.say가 말풍선을 띄울 때 모델 속성 "Shout"를 올린다 → 그 글을 외친다
--     (괄호 속 한자와 "! 금빛 원으로!" 같은 뒤쪽 안내는 빼고 첫 마디만)
--     서버가 "ShoutList"(초식 이름들)를 미리 붙여 주면 가까워질 때 목소리를 미리 불러 둔다
--   플레이어: 스킬을 쓰면 그 스킬 이름을 외친다 (같은 사람은 1.2초에 한 번)
-- 설정 창 "초식 외침": 모두 / 보스만 / 끄기 (LocalPlayer 속성 SkillVoice = "all" | "boss" | "off")
-- 목소리: 보스마다 높낮이가 다르다 (천마는 가장 낮고 묵직하게). 아미파 무인은 여자 목소리

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local JobData = require(ReplicatedStorage:WaitForChild("JobData"))
local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
local player = Players.LocalPlayer

local MALE, FEMALE = "2", "1"
-- [몬스터 id] = { 목소리, 높낮이 }
local BOSS_VOICE = {
	heavenly_demon = { MALE, 0.78 }, -- 천마: 낮고 위엄 있게
	boss_demon_left = { MALE, 0.84 }, -- 좌호법 파천권마: 굵고 거칠게
	boss_demon_right = { MALE, 0.94 }, -- 우호법 혈영창마: 날카롭게
	boss_bloodtao = { MALE, 0.9 }, -- 혈운도인
	boss_bandit = { MALE, 0.82 }, -- 산적왕
	boss_pirate = { MALE, 0.88 }, -- 수로채주
}

local function mode()
	return player:GetAttribute("SkillVoice") or "all"
end

local function voiceOf(model)
	local id = model:GetAttribute("MonsterId") or ""
	local v = BOSS_VOICE[id]
	if v then
		return v[1], v[2]
	end
	local def = MonsterData[id]
	local voice = (def and def.sect == "emei") and FEMALE or MALE
	-- 비무 상대마다 조금씩 다른 목소리 (모델 이름으로 정해 늘 같게)
	local h = 0
	for i = 1, #id do
		h = (h * 31 + id:byte(i)) % 997
	end
	return voice, 0.94 + (h % 13) * 0.01
end

-- "천마해체대법(天魔解體大法)! 금빛 원으로!" → "천마해체대법"
local function clean(text)
	text = tostring(text or ""):gsub("%b()", "")
	text = text:match("^%s*([^!]+)") or text
	return (text:gsub("%s+$", ""))
end

local function headOf(model)
	return model:FindFirstChild("Head", true) or model.PrimaryPart
end

local function near(part, dist)
	local cam = workspace.CurrentCamera
	return part and cam and (cam.CFrame.Position - part.Position).Magnitude < dist
end

---------------------------------------------------------------------
-- 보스·무인
---------------------------------------------------------------------
local preloaded = {} -- [model] = true
local function preload(model)
	if preloaded[model] or mode() == "off" then
		return
	end
	local list = model:GetAttribute("ShoutList")
	if type(list) ~= "string" or not near(headOf(model), 90) then
		return
	end
	preloaded[model] = true
	local voice = voiceOf(model)
	task.spawn(function()
		for _, name in ipairs(string.split(list, "|")) do
			Sfx.preloadSpeech(clean(name), voice)
			task.wait(0.15)
		end
	end)
end

local function watch(model)
	if not model:IsA("Model") then
		return
	end
	model:GetAttributeChangedSignal("ShoutList"):Connect(function()
		preload(model)
	end)
	preload(model)
	model:GetAttributeChangedSignal("Shout"):Connect(function()
		if mode() == "off" then
			return
		end
		local head = headOf(model)
		if not head then
			return
		end
		local voice, pitch = voiceOf(model)
		Sfx.speak(clean(model:GetAttribute("ShoutText")), head, { voice = voice, pitch = pitch, volume = 1.1 })
	end)
end

local folder = workspace:WaitForChild("Monsters")
for _, m in ipairs(folder:GetChildren()) do
	watch(m)
end
folder.ChildAdded:Connect(watch)
folder.ChildRemoved:Connect(function(m)
	preloaded[m] = nil
end)
-- 멀리서 붙은 보스는 가까워질 때 미리 부른다
task.spawn(function()
	while true do
		task.wait(2)
		for _, m in ipairs(folder:GetChildren()) do
			if not preloaded[m] and m:GetAttribute("ShoutList") then
				preload(m)
			end
		end
	end
end)

---------------------------------------------------------------------
-- 플레이어 스킬
---------------------------------------------------------------------
local SKILL_NAME, SKILL_JOB = {}, {}
for jobId, job in pairs(JobData.jobs) do
	for _, s in ipairs(job.skills or {}) do
		SKILL_NAME[s.id] = s.name
		SKILL_JOB[s.id] = jobId
	end
end

local lastShout = setmetatable({}, { __mode = "k" }) -- [character] = 시각
local myJobLoaded = false
local function playerVoice(plr)
	-- 사람마다 조금씩 다른 높낮이 (UserId로 정해 늘 같게)
	local id = plr and plr.UserId or 0
	return MALE, 0.93 + (math.abs(id) % 15) * 0.01
end

-- 내 직업을 알게 되면(StateUpdate) 그 직업 스킬 이름을 미리 불러 둔다: 첫 스킬부터 제때 외친다
local function preloadJob(jobId)
	local job = JobData.jobs[jobId]
	if myJobLoaded == jobId or not job then
		return
	end
	myJobLoaded = jobId
	local voice = playerVoice(player)
	task.spawn(function()
		for _, s in ipairs(job.skills or {}) do
			Sfx.preloadSpeech(s.name, voice)
			task.wait(0.2)
		end
	end)
end
ReplicatedStorage.Remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(state)
	if type(state) == "table" and type(state.job) == "string" and mode() == "all" then
		preloadJob(state.job)
	end
end)

local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SkillFx")
remote.OnClientEvent:Connect(function(id, character, _info)
	local name = type(id) == "string" and SKILL_NAME[id]
	if not name or mode() ~= "all" or typeof(character) ~= "Instance" then
		return
	end
	local plr = Players:GetPlayerFromCharacter(character)
	local voice, pitch = playerVoice(plr)
	if plr == player then
		preloadJob(SKILL_JOB[id])
	end
	local now = os.clock()
	if now - (lastShout[character] or 0) < 1.2 then
		return
	end
	lastShout[character] = now
	local head = character:FindFirstChild("Head")
	if head then
		Sfx.speak(name, head, { voice = voice, pitch = pitch, volume = plr == player and 0.9 or 0.7 })
	end
end)
