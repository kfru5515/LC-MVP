-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > CombatMotionClient
-- 서버가 보낸 모션 신호(CombatMotion)를 받아 해당 캐릭터에 동작을 그린다. (ReplicatedStorage.Motions)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Motions = require(ReplicatedStorage:WaitForChild("Motions"))
local remote = ReplicatedStorage:WaitForChild("CombatMotion")

Motions.start()

remote.OnClientEvent:Connect(function(character, key, speed)
	if typeof(character) == "Instance" and typeof(key) == "string" then
		Motions.play(character, key, typeof(speed) == "number" and speed or 1)
	end
end)
