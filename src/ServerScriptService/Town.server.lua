-- Script | 위치: ServerScriptService > Town
-- 마을 안전지대 표시(바닥 원)와 부활 지점(SpawnLocation) 설정

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local center = WorldConfig.townCenter
local radius = WorldConfig.townRadius

-- 바닥 높이 찾기
local groundY = center.Y
local hit = workspace:Raycast(center + Vector3.new(0, 100, 0), Vector3.new(0, -300, 0))
if hit then
	groundY = hit.Position.Y
end

-- 안전지대 표시 (얇은 반투명 원판, 충돌/클릭 없음)
local marker = Instance.new("Part")
marker.Name = "SafeZoneMarker"
marker.Shape = Enum.PartType.Cylinder
marker.Size = Vector3.new(0.2, radius * 2, radius * 2)
marker.CFrame = CFrame.new(center.X, groundY + 0.15, center.Z) * CFrame.Angles(0, 0, math.rad(90))
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.Material = Enum.Material.SmoothPlastic
marker.Color = Color3.fromRGB(120, 200, 255)
marker.Transparency = 0.8
marker.Parent = workspace

-- 부활 지점은 마을 중앙에 둔다 (사망하면 여기서 부활)
local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if not spawn then
	spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Parent = workspace
end
spawn.Position = Vector3.new(center.X, groundY + spawn.Size.Y / 2, center.Z)
