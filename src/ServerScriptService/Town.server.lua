-- Script | 위치: ServerScriptService > Town
-- 마을 부활 지점(SpawnLocation) 설정 (안전지대는 성벽 안 전체: WorldConfig.townBounds)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local center = WorldConfig.townCenter

-- 바닥 높이 찾기
local groundY = center.Y
local hit = workspace:Raycast(center + Vector3.new(0, 100, 0), Vector3.new(0, -300, 0))
if hit then
	groundY = hit.Position.Y
end

-- 안전지대는 낙양성 성벽 안 전체다 (WorldConfig.townBounds). 성벽이 경계라 바닥 표시는 두지 않는다.
-- (예전 반경 50 원판이 남아 있으면 지운다)
local oldMarker = workspace:FindFirstChild("SafeZoneMarker")
if oldMarker then
	oldMarker:Destroy()
end

-- 부활 지점은 마을 중앙에 둔다 (사망하면 여기서 부활)
local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if not spawn then
	spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Parent = workspace
end
spawn.Position = Vector3.new(center.X, groundY + spawn.Size.Y / 2, center.Z)
-- 처음 들어온 사람이 첫 의뢰를 주는 안내인 장삼을 바로 보도록 그쪽을 향하게 한다 (캐릭터는 부활 지점이 보는 쪽으로 선다)
do
	local guidePos
	for _, def in ipairs(WorldConfig.npcs) do
		if def.id == "guide" and def.offset then
			guidePos = Vector3.new(center.X + def.offset.X, spawn.Position.Y, center.Z + def.offset.Z)
		end
	end
	if guidePos then
		spawn.CFrame = CFrame.lookAt(spawn.Position, guidePos)
	end
end
