-- Script | 위치: ServerScriptService > Stations
-- 역참 순간이동과 문파·세가 본거지 입장 지점
--   역참: World/Stations 의 StationPrompt를 누르면 목적지 목록이 뜨고, 고르면 그 역참로 이동한다.
--   본거지: World/Villages 의 HqEntrance. HqPlaceId(속성)에 본거지 맵의 placeId를 넣으면 그 맵으로 순간이동.
--         아직 0이면 "준비 중" 안내만 한다. (본거지 맵은 점령전과 함께 만들 예정)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local notifyRemote = remotes:WaitForChild("Notify")

local openRemote = Instance.new("RemoteEvent")
openRemote.Name = "StationOpen" -- S -> C (현재 역참 id, 목적지 목록)
openRemote.Parent = remotes
local travelRemote = Instance.new("RemoteEvent")
travelRemote.Name = "StationTravel" -- C -> S (현재 역참 id, 목적지 id)
travelRemote.Parent = remotes

local USE_RANGE = 16
local lastTravel = {}

-- 목적지 목록 (낙양에서 가까운 순)
local destinations = {}
for _, r in ipairs(WorldMap.regions) do
	if not r.noStation then
		table.insert(destinations, { id = r.id, name = r.name, level = r.level or "", dist = r.pos.Magnitude })
	end
end
table.sort(destinations, function(a, b)
	return a.dist < b.dist
end)

local function rootOf(player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	return c:FindFirstChild("HumanoidRootPart")
end

local stationsFolder = workspace:WaitForChild("World"):WaitForChild("Stations")
for _, post in ipairs(stationsFolder:GetDescendants()) do
	if post:IsA("BasePart") and post:GetAttribute("StationId") then
		local pp = post:FindFirstChildOfClass("ProximityPrompt")
		if pp then
			pp.Triggered:Connect(function(player)
				openRemote:FireClient(player, post:GetAttribute("StationId"), destinations)
			end)
		end
	end
end

travelRemote.OnServerEvent:Connect(function(player, fromId, toId)
	if typeof(fromId) ~= "string" or typeof(toId) ~= "string" or fromId == toId then
		return
	end
	local from, to = WorldMap.byId[fromId], WorldMap.byId[toId]
	if not from or not to or to.noStation then
		return
	end
	local root = rootOf(player)
	if not root then
		return
	end
	-- 역참 가까이에 있어야 한다
	local here = WorldMap.stationPos(from)
	if (Vector3.new(root.Position.X, 0, root.Position.Z) - here).Magnitude > USE_RANGE then
		notifyRemote:FireClient(player, "역참 가까이에서 이용하세요.")
		return
	end
	local now = os.clock()
	if (lastTravel[player] or 0) + 2 > now then
		return
	end
	lastTravel[player] = now

	-- 도착: 목적지 역참 앞 (낙양 쪽으로 8 스터드)
	local dest = WorldMap.stationPos(to)
	local toward = Vector3.new(-dest.X, 0, -dest.Z)
	local offset = toward.Magnitude > 1 and toward.Unit * 9 or Vector3.new(0, 0, 9)
	local pos = dest + offset + Vector3.new(0, 4, 0)
	root.CFrame = CFrame.lookAt(pos, pos + offset)
	notifyRemote:FireClient(player, to.name .. "(으)로 이동했습니다.")
end)

Players.PlayerRemoving:Connect(function(player)
	lastTravel[player] = nil
end)

-- 본거지 입장
local villages = workspace.World:WaitForChild("Villages")
for _, door in ipairs(villages:GetDescendants()) do
	if door:IsA("BasePart") and door.Name == "HqEntrance" then
		local pp = door:FindFirstChildOfClass("ProximityPrompt")
		if pp then
			pp.Triggered:Connect(function(player)
				local region = WorldMap.byId[door:GetAttribute("RegionId")]
				local placeId = door:GetAttribute("HqPlaceId") or 0
				if placeId > 0 then
					local ok, err = pcall(function()
						TeleportService:TeleportAsync(placeId, { player })
					end)
					if not ok then
						notifyRemote:FireClient(player, "본거지로 이동하지 못했습니다: " .. tostring(err))
					end
				else
					notifyRemote:FireClient(player, (region and region.name or "본거지") .. " 본거지는 준비 중입니다. (점령전 업데이트 예정)")
				end
			end)
		end
	end
end
