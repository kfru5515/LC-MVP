-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > SkillFxClient
-- 서버가 보낸 스킬 연출 신호를 받아 SkillFx 모듈로 그린다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SkillFx = require(ReplicatedStorage:WaitForChild("SkillFx"))
SkillFx.start()

local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SkillFx")
remote.OnClientEvent:Connect(function(id, character, info)
	local ok, err = pcall(SkillFx.play, id, character, info)
	if not ok then
		warn("[SkillFx]", id, err)
	end
end)

-- 몬스터·NPC 무공 연출 (서버 CombatFx.mob)
local mobRemote = ReplicatedStorage:WaitForChild("MobFx")
mobRemote.OnClientEvent:Connect(function(kind, info)
	local ok, err = pcall(SkillFx.mob, kind, info)
	if not ok then
		warn("[MobFx]", kind, err)
	end
end)
