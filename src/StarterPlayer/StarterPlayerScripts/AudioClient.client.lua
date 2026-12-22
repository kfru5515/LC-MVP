-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > AudioClient
-- 게임 상황에 맞춰 배경음악과 효과음을 튼다. (소리 목록은 ReplicatedStorage.Sfx)
--   배경음악 : 낙양성 안(안전지대) = town, 밖 = field
--   공격      : 모션 신호(CombatMotion)가 오면 휘두르는 순간에 직업별 소리
--   타격      : HitFx(몬스터 맞음), hurt 모션(플레이어 맞음)
--   스킬      : SkillFx 신호
--   상태      : 레벨업(징), 금전 증가(동전), 아이템 획득, 사망
--   환경음    : 비·밤 풀벌레·낮 새소리 (날씨·시각을 따라 서서히 바뀐다)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
Sfx.start()

local player = Players.LocalPlayer

local function rootOf(model)
	return typeof(model) == "Instance" and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart) or nil
end

---------------------------------------------------------------------
-- 공격 모션 → 휘두르는 소리 (모션 안에서 실제로 내리치는 시점에 맞춰 튼다)
---------------------------------------------------------------------
local PLUCKS = { "pluck_a", "pluck_b", "pluck_e" }
local SWING = {
	slash = { "slash", 0.17 },
	slash2 = { "slash", 0.16 },
	slash3 = { "slash", 0.24 },
	thrust = { "thrust", 0.24 },
	thrust2 = { "thrust", 0.2, 0.39 }, -- 두 번 찌르기: 두 번 소리
	thrust3 = { "spin", 0.22, 0.58 }, -- 휘두르는 소리 + 마지막 찌르기
	bow = { "bow", 0.41 },
	bow2 = { "bow", 0.3 },
	bow3 = { "bow", 0.46 },
	fan = { "fan", 0.22 },
	fan2 = { "fan", 0.36 },
	fan3 = { "spin", 0.2, 0.56 },
	strum = { "strum", 0.12 },
	strum2 = { "strum", 0.12, 0.33 },
	strum3 = { "strum", 0.3 },
	spin = { "spin", 0.12 },
	hurt = { "hurt", 0 },
}

ReplicatedStorage:WaitForChild("CombatMotion").OnClientEvent:Connect(function(character, key, speed)
	local s = SWING[key]
	local root = rootOf(character)
	if not s or not root then
		return
	end
	speed = typeof(speed) == "number" and speed or 1
	local pitch = 0.95 + math.random() * 0.1
	-- s[2], s[3]... = 소리를 낼 시점들 (연속 찌르기처럼 한 모션에 두 번 칠 때)
	for i = 2, #s do
		task.delay(s[i] / speed, function()
			if root.Parent then
				local name = s[1]
				if name == "strum" then
					name = PLUCKS[math.random(#PLUCKS)] -- 하프 단음 셋 중 하나 (매번 같은 음이면 단조롭다)
				end
				Sfx.play3D(name, root.Position, pitch + (i - 2) * 0.06)
			end
		end)
	end
end)

-- 몬스터가 맞음
ReplicatedStorage:WaitForChild("HitFx").OnClientEvent:Connect(function(model, root)
	if typeof(model) ~= "Instance" or Players:GetPlayerFromCharacter(model) then
		return -- 플레이어는 hurt 모션 소리로 처리
	end
	if typeof(root) == "Instance" and root:IsA("BasePart") then
		Sfx.play3D("hit", root.Position, 0.9 + math.random() * 0.25)
	end
end)

-- 스킬
local remotes = ReplicatedStorage:WaitForChild("Remotes")
remotes:WaitForChild("SkillFx").OnClientEvent:Connect(function(id, character, info)
	if typeof(id) ~= "string" or id:sub(1, 6) == "basic:" then
		return -- 기본 공격은 모션 소리로 충분
	end
	local pos = typeof(info) == "table" and typeof(info.from) == "Vector3" and info.from or nil
	local root = rootOf(character)
	pos = pos or (root and root.Position)
	if not pos then
		return
	end
	if id:sub(1, 3) == "mu_" then
		Sfx.play3D("song", pos)
		task.delay(0.14, function()
			Sfx.play3D("song2", pos)
		end)
	else
		Sfx.play3D("cast", pos, 0.9 + math.random() * 0.2)
	end
end)

---------------------------------------------------------------------
-- 내 상태 변화: 레벨업 / 금전 / 아이템
---------------------------------------------------------------------
local last = nil
remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(state)
	if typeof(state) ~= "table" then
		return
	end
	local now = {
		level = state.level or 0,
		gold = state.gold or 0,
		items = typeof(state.inventory) == "table" and #state.inventory or 0,
		name = state.name or state.charName,
		job = state.job,
	}
	-- 캐릭터가 바뀌면(선택·교체) 비교하지 않는다
	if last and last.name == now.name and last.job == now.job then
		if now.level > last.level then
			Sfx.play2D("levelup")
		elseif now.items > last.items then
			Sfx.play2D("pickup")
		elseif now.gold > last.gold then
			Sfx.play2D("coin")
		end
	end
	last = now
end)

-- 사망
local function watchCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Died:Connect(function()
			Sfx.play2D("death")
		end)
	end
end
if player.Character then
	task.spawn(watchCharacter, player.Character)
end
player.CharacterAdded:Connect(watchCharacter)

---------------------------------------------------------------------
-- 배경음악: 성 안/밖
---------------------------------------------------------------------
task.spawn(function()
	while true do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			Sfx.setBgm(WorldConfig.isInSafeZone(root.Position) and "town" or "field")
		else
			Sfx.setBgm("town") -- 캐릭터 선택 화면
		end
		task.wait(1)
	end
end)

---------------------------------------------------------------------
-- 환경음: 비(GameClock.rain) / 밤 풀벌레 / 낮 새소리. 지붕 아래(대전 안 등)에서는 줄어든다.
---------------------------------------------------------------------
local GameClock = require(ReplicatedStorage:WaitForChild("GameClock"))
local roofRay = RaycastParams.new()
roofRay.FilterType = Enum.RaycastFilterType.Exclude
roofRay.IgnoreWater = true
task.spawn(function()
	local STEP = 0.5
	while true do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local rain, night, birds = 0, 0, 0
		if root then
			local r = GameClock.rain()
			local n = GameClock.night()
			roofRay.FilterDescendantsInstances = { char }
			local roof = workspace:Raycast(root.Position + Vector3.new(0, 3, 0), Vector3.new(0, 40, 0), roofRay)
			local open = roof and 0.35 or 1 -- 지붕 아래면 바깥 소리가 작게 들린다
			rain = r * (roof and 0.45 or 1)
			night = n * (1 - r * 0.8) * open
			birds = (1 - n) * (1 - r) * open * (WorldConfig.isInSafeZone(root.Position) and 0.5 or 1)
		end
		Sfx.setAmbience("rain", rain, STEP)
		Sfx.setAmbience("night", night, STEP)
		Sfx.setAmbience("birds", birds, STEP)
		task.wait(STEP)
	end
end)
