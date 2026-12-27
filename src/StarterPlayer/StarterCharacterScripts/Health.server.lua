-- Script | 위치: StarterPlayer > StarterCharacterScripts > Health
-- 체력 자연 회복 (Roblox 기본 Health 스크립트를 대신한다).
-- 기본 스크립트는 싸우는 중에도 초당 최대 체력의 1%씩 채워서, 몬스터 한 마리에게는 절대 쓰러지지 않았다.
--   전투 중(마지막으로 맞은 뒤 COMBAT초 안): 회복 없음
--   전투 밖: 초당 최대 체력의 OUT_RATE, 마을(안전지대) 안: TOWN_RATE
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local COMBAT = 5
local OUT_RATE = 0.03
local TOWN_RATE = 0.08
local STEP = 0.5

local character = script.Parent
local hum = character:WaitForChild("Humanoid")
local root = character:WaitForChild("HumanoidRootPart")

local lastHurt = -math.huge
local prev = hum.Health
hum.HealthChanged:Connect(function(h)
	if h < prev - 0.01 then
		lastHurt = os.clock()
	end
	prev = h
end)

while hum.Parent and hum.Health > 0 do
	task.wait(STEP)
	if hum.Health > 0 and hum.Health < hum.MaxHealth and os.clock() - lastHurt >= COMBAT then
		local rate = WorldConfig.isInSafeZone(root.Position) and TOWN_RATE or OUT_RATE
		local h = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * rate * STEP)
		prev = h
		hum.Health = h
	end
end
